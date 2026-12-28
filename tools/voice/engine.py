"""VoxCPM2 (OpenBMB, Apache 2.0) on an ordinary processor, many lines at once. The model's own loop speaks one line at a time and re-reads an
8,192-slot memory on every step; this one packs its weights, keeps only the memory it's used, and says up to two dozen lines side by side."""
import json, math, os, warnings
import torch, torch.nn as nn, torch.nn.functional as F
warnings.filterwarnings("ignore")
HALF = torch.bfloat16

def _threads():
	# Respect explicit CPU limits, particularly on hosts sharing physical cores.
	if not os.getenv("OMP_NUM_THREADS") and not os.getenv("MKL_NUM_THREADS"):
		torch.set_num_threads(os.cpu_count() or 1)

class Packed(nn.Module):
	def __init__(self, w, b):
		super().__init__()
		self.w = torch.ops.mkldnn._reorder_linear_weight(w.to(HALF).contiguous(), 16); self.b = None if b is None else b.to(HALF).clone()
	def forward(self, x): return torch.ops.mkldnn._linear_pointwise(x.to(HALF), self.w, self.b, "none", [], "")

def _config(path):
	from voxcpm.model.voxcpm2 import VoxCPMConfig
	return VoxCPMConfig.model_validate_json(open(os.path.join(path, "config.json")).read())

def vae(path):
	"""Only the part that turns sound into the model's notes and back."""
	from voxcpm.modules.audiovae import AudioVAEV2
	_threads()
	c = _config(path); v = AudioVAEV2(config=c.audio_vae_config) if c.audio_vae_config else AudioVAEV2()
	s = torch.load(os.path.join(path, "audiovae.pth"), map_location="cpu", weights_only=True, mmap=True); v.load_state_dict(s.get("state_dict", s)); v.eval()
	v.patch = c.patch_size; v.sr_in = v.sample_rate; v.sr_out = getattr(v, "out_sample_rate", v.sample_rate)
	return v

@torch.inference_mode()
def notes(v, wav16):
	"""A recording (mono, at v.sr_in) as notes: [steps, patch, 64]."""
	a = torch.as_tensor(wav16, dtype=torch.float32).reshape(1, 1, -1); n = v.patch * v.chunk_size
	if a.shape[-1] % n: a = F.pad(a, (0, n - a.shape[-1] % n))
	z = v.encode(a, v.sr_in); return z.transpose(1, 2).reshape(-1, v.patch, z.shape[1]).clone()

@torch.inference_mode()
def sound(v, feat, piece=40, lap=8):
	"""Notes back into sound, a few seconds at a time so it doesn't need gigabytes."""
	z = feat.float(); hop = None; out = []; T = z.shape[0]; at = 0
	while at < T:
		a, b = max(0, at - lap), min(T, at + piece + lap // 2); end = min(T, at + piece)
		w = v.decode(z[a:b].reshape(1, -1, z.shape[-1]).transpose(1, 2).contiguous())[0, 0]; hop = w.shape[0] // (b - a)
		out.append(w[(at - a) * hop:(end - a) * hop].clone()); at = end
	return torch.cat(out).numpy()

class Speaker:
	def __init__(self, path):
		_threads()
		from voxcpm.model import voxcpm2 as V
		from transformers import LlamaTokenizerFast
		from safetensors import safe_open
		cfg = _config(path); tok = LlamaTokenizerFast.from_pretrained(path); f = safe_open(os.path.join(path, "model.safetensors"), "pt")
		class Quiet(nn.Module):
			latent_dim, chunk_size, sample_rate, decode_chunk_size, out_sample_rate = 64, 640, 16000, 1920, 48000
		cfg.max_length = 8
		real = nn.Linear.__init__
		def hollow(s, i, o, bias=True, device=None, dtype=None):          # a shape with nothing in it; the weights come straight from the file
			nn.Module.__init__(s); s.in_features, s.out_features = i, o
			s.weight = nn.Parameter(torch.empty(o, i, device="meta"), requires_grad=False); s.bias = nn.Parameter(torch.empty(o, device="meta"), requires_grad=False) if bias else None
		emb = nn.Embedding.reset_parameters
		nn.Linear.__init__ = hollow; nn.Embedding.reset_parameters = lambda s: None
		try: m = V.VoxCPM2Model(cfg, tok, Quiet(), None, device="cpu")
		finally: nn.Linear.__init__ = real; nn.Embedding.reset_parameters = emb
		keys = set(f.keys())
		for name, mod in list(m.named_modules()):
			for cn, c in list(mod.named_children()):
				if isinstance(c, nn.Linear):
					k = (name + "." if name else "") + cn
					setattr(mod, cn, Packed(f.get_tensor(k + ".weight"), f.get_tensor(k + ".bias") if k + ".bias" in keys else None)); keys -= {k + ".weight", k + ".bias"}
		own = dict(m.named_parameters())
		for k in keys:
			if k in own: own[k].data = f.get_tensor(k).to(HALF).clone()
			else: print("not used:", k)
		assert not [k for k, p in m.named_parameters() if p.is_meta]
		self.m = m.eval(); self.cfg = cfg; self.P = cfg.patch_size; self.D = cfg.feat_dim; self.tok = m.text_tokenizer
		self._heard = {}; self.scale = cfg.lm_config.scale_emb if cfg.lm_config.use_mup else 1.0

	def _row(self, text, ref, lead=None, lead_text=""):
		"""One line's beginning: the voice to use, what to say, and optionally something it has just said."""
		t = torch.tensor(self.tok(lead_text + text) + [self.m.audio_start_token]); z = lambda n: torch.zeros(n, self.P, self.D)
		T, A, X = [t], [z(len(t))], [torch.ones(len(t))]
		if ref is not None:
			rt, rf, tm, am = self.m._make_ref_prefix(ref.float(), t.device); T, A, X = [rt] + T, [rf.float()] + A, [tm.float()] + X
		if lead is not None: T.append(torch.zeros(len(lead), dtype=torch.long)); A.append(lead.float()); X.append(torch.zeros(len(lead)))
		return torch.cat(T).long()[None], torch.cat(A)[None].to(HALF), torch.cat(X)[None].to(HALF)

	def _begin(self, lm, x, n, N):
		"""Read everybody's opening at once. Shorter ones start late and are told to ignore what's before them."""
		B, L, _ = x.shape; at = torch.arange(L)[None] - (L - torch.tensor(n))[:, None]; real = at >= 0; p = at.clamp(min=0)
		mask = (torch.tril(torch.ones(L, L, dtype=torch.bool))[None] & real[:, None, :]) | torch.eye(L, dtype=torch.bool)[None]; mask = mask[:, None]; cache = []
		if lm.rope_emb is not None: cos, sin = lm.rope_emb.cos_cached[p][:, None], lm.rope_emb.sin_cached[p][:, None]
		for l in lm.layers:
			h = l.input_layernorm(x); a = l.self_attn; f = lambda y, k: y.view(B, L, k, a.head_dim).transpose(1, 2)
			q, k, v = f(a.q_proj(h), a.num_heads), f(a.k_proj(h), a.num_key_value_heads), f(a.v_proj(h), a.num_key_value_heads)
			if lm.rope_emb is not None:
				rot = lambda u: ((u.float() * cos) + torch.cat((-u.float()[..., a.head_dim // 2:], u.float()[..., :a.head_dim // 2]), -1) * sin).to(HALF)
				q, k = rot(q), rot(k)
			K = torch.zeros(B, k.shape[1], N, k.shape[3], dtype=HALF); W = K.clone(); K[:, :, :L] = k; W[:, :, :L] = v; cache.append([K, W])
			o = F.scaled_dot_product_attention(q, k.repeat_interleave(a.num_key_value_groups, 1), v.repeat_interleave(a.num_key_value_groups, 1), attn_mask=mask)
			s = l.scale_depth / math.sqrt(l.num_hidden_layers) if l.use_mup else 1.0
			x = x + a.o_proj(o.transpose(1, 2).reshape(B, L, -1)) * s; x = x + l.mlp(l.post_attention_layernorm(x)) * s
		return lm.norm(x), cache

	def _step(self, lm, x, cache, at, mask, pos):
		"""One word-ish forward for every line at once."""
		B = x.shape[0]
		if lm.rope_emb is not None: cos, sin = lm.rope_emb.cos_cached[pos][:, None, None], lm.rope_emb.sin_cached[pos][:, None, None]
		for i, l in enumerate(lm.layers):
			h = l.input_layernorm(x); a = l.self_attn
			q = a.q_proj(h).view(B, 1, a.num_heads, a.head_dim).transpose(1, 2); k = a.k_proj(h).view(B, 1, a.num_key_value_heads, a.head_dim).transpose(1, 2); v = a.v_proj(h).view(B, 1, a.num_key_value_heads, a.head_dim).transpose(1, 2)
			if lm.rope_emb is not None:
				rot = lambda u: ((u.float() * cos) + torch.cat((-u.float()[..., a.head_dim // 2:], u.float()[..., :a.head_dim // 2]), -1) * sin).to(HALF)
				q, k = rot(q), rot(k)
			K, W = cache[i]; K[:, :, at:at + 1] = k; W[:, :, at:at + 1] = v
			o = F.scaled_dot_product_attention(q, K[:, :, :at + 1].repeat_interleave(a.num_key_value_groups, 1), W[:, :, :at + 1].repeat_interleave(a.num_key_value_groups, 1), attn_mask=mask[:, None, None, :at + 1])
			s = l.scale_depth / math.sqrt(l.num_hidden_layers) if l.use_mup else 1.0
			x = x + a.o_proj(o.transpose(1, 2).reshape(B, -1)) * s; x = x + l.mlp(l.post_attention_layernorm(x)) * s
		return lm.norm(x)

	@torch.inference_mode()
	def say(self, rows, cfg=2.0, steps=10, seed=0, most=260, heat=1.0, tell=None):
		"""rows: [{text, ref, lead, lead_text, most}] -> [notes], one for each. cfg can be a number for each row."""
		m = self.m; B = len(rows); gen = torch.Generator().manual_seed(seed); parts = [self._row(r["text"], r.get("ref"), r.get("lead"), r.get("lead_text", "")) for r in rows]
		n = [p[0].shape[1] for p in parts]; L = max(n); N = L + most + 1; pos = torch.tensor(n); e = torch.zeros(B, L, m.base_lm.embed_tokens.weight.shape[1], dtype=HALF); fe = e.clone(); tm = torch.zeros(B, L, 1, dtype=HALF); am = tm.clone(); cond = []
		for b, (t, a, x) in enumerate(parts):              # everybody lined up so that they finish together
			o = L - n[b]; tm[b, o:, 0] = x[0]; am[b, o:, 0] = 1 - x[0]; on = (x[0] == 0).nonzero()[:, 0]; cond.append(a[:, -1])
			if len(on):
				k = id(rows[b].get("ref")) if rows[b].get("lead") is None else None; f = self._heard.get(k)
				if f is None: f = m.enc_to_lm_proj(m.feat_encoder(a[:, on]))[0]; self._heard.update({k: f} if k else {})
				fe[b, o + on] = f
			e[b, o:] = m.base_lm.embed_tokens(t)[0] * self.scale
		e = tm * e + am * fe; cond = torch.cat(cond)
		h, base = self._begin(m.base_lm, e, n, N); h = m.fsq_layer(h) * am + h * tm
		rh, res = self._begin(m.residual_lm, m.fusion_concat_proj(torch.cat((h, am * fe), -1)), n, N); lm = h[:, -1]; rs = rh[:, -1]
		mask = torch.arange(N)[None] >= (L - pos)[:, None]; who = list(range(B)); out = [[] for _ in rows]
		g = torch.tensor([float(c) for c in cfg]) if isinstance(cfg, (list, tuple)) else torch.full((B,), float(cfg)); cap = [r.get("most", most) for r in rows]
		for i in range(most):
			mu = torch.cat((m.lm_to_dit_proj(lm), m.res_to_dit_proj(rs)), -1)
			f = self._draw(mu, cond, g, steps, gen, heat)                                     # [b, patch, 64]
			for j, b in enumerate(who): out[b].append(f[j])
			stop = m.stop_head(m.stop_actn(m.stop_proj(lm))).argmax(-1).tolist()
			keep = [j for j, b in enumerate(who) if not ((i > 2 and stop[j]) or len(out[b]) >= cap[b])]
			if not keep: break
			ce = m.enc_to_lm_proj(m.feat_encoder(f[:, None]))[:, 0]; cond = f
			if len(keep) < len(who):
				who = [who[j] for j in keep]; ix = torch.tensor(keep); ce, cond, pos, mask, g = ce[ix], cond[ix], pos[ix], mask[ix], g[ix]
				base = [[K[ix], W[ix]] for K, W in base]; res = [[K[ix], W[ix]] for K, W in res]
			at = L + i
			lm = m.fsq_layer(self._step(m.base_lm, ce, base, at, mask, pos)); rs = self._step(m.residual_lm, m.fusion_concat_proj(torch.cat((lm, ce), -1)), res, at, mask, pos); pos = pos + 1
			if tell and i % 25 == 24: tell(i, len(who))
		return [torch.stack(o).float() for o in out]

	def _draw(self, mu, cond, g, steps, gen, heat):
		d = self.m.feat_decoder; b = mu.shape[0]
		x = (torch.randn(b, self.D, self.P, generator=gen) * heat); ts = torch.linspace(1, 0, steps + 1); ts = ts + (torch.cos(torch.pi / 2 * ts) - 1 + ts)
		c = cond.transpose(1, 2).contiguous(); c2 = torch.cat((c, c)); mu2 = torch.cat((mu, torch.zeros_like(mu))); zero = max(1, int(len(ts) * 0.04)); gg = g[:, None, None]
		for s in range(1, len(ts)):
			if s > zero:
				t = ts[s - 1].to(HALF).expand(2 * b)
				y = d.estimator(torch.cat((x, x)).to(HALF), mu2, t, c2, torch.zeros_like(t)).float(); p, q = y[:b], y[b:]
				st = ((p * q).flatten(1).sum(1) / (q.flatten(1).pow(2).sum(1) + 1e-8))[:, None, None]
				x = x - (ts[s - 1] - ts[s]) * (q * st + gg * (p - q * st))
		return x.transpose(1, 2).contiguous().to(HALF)
