#!/usr/bin/env python3
"""Listens to takes and puts numbers on them, because nobody here has ears. python judge.py MODEL_DIR TAKES_DIR TOOLS_DIR script OUT.json
(or, for auditions, a WORDS.json in place of "script": {file stem: [who, words]}. TOOLS_DIR holds speechbrain/spkrec-ecapa-voxceleb as "ecapa"). For each take: were the words right, how sure the recogniser was of them, how high and how lively the voice is, how fast, how clean,
and a fingerprint of who's speaking (ECAPA)."""
import json, os, re, sys, glob, difflib, warnings; warnings.filterwarnings("ignore")
import numpy as np, soundfile as sf, torch
from scipy.signal import resample_poly
W = lambda t: re.sub(r"[^a-z0-9 ]", "", t.lower().replace("-", " ").replace("...", " ")).split()
ONES = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split(); TENS = "zero ten twenty thirty forty fifty sixty seventy eighty ninety".split()
def number(n):
	if n < 20: return ONES[n]
	if n < 100: return TENS[n // 10] + ("" if n % 10 == 0 else " " + ONES[n % 10])
	return ONES[n // 100] + " hundred" + ("" if n % 100 == 0 else " and " + number(n % 100)) if n < 1000 else str(n)
def words(t):
	t = re.sub(r"\b0?\.(\d)", lambda m: "point " + ONES[int(m[1])], t).replace("%", " percent"); t = re.sub(r"\b[Hh]?[Mm]{1,}\b\.?", "mm ", t)
	t = re.sub(r"\bgonna\b", "going to", t); t = re.sub(r"\bRedge\b", "Reg", t)
	return [q for w in W(t) for q in (number(int(w)) if w.isdigit() else w).split()]
def heard(a, b):
	a, b = words(a), words(b); j = "".join(a), "".join(b)
	if j[0] == j[1] or (len(a) == len(b) == 1 and {a[0], b[0]} <= {"to", "two", "too"}): return 1.0
	s = difflib.SequenceMatcher(None, a, b); return sum(x.size for x in s.get_matching_blocks()) / max(len(a), len(b), 1)
class Ear:
	def __init__(self, tools):
		import parselmouth; self.pm = parselmouth
		from faster_whisper import WhisperModel
		local = os.path.join(tools, "whisper")
		self.asr = WhisperModel(local if os.path.isfile(os.path.join(local, "model.bin")) else "small.en", device="cpu", compute_type="int8", cpu_threads=2)
		from speechbrain.lobes.models.ECAPA_TDNN import ECAPA_TDNN
		from speechbrain.lobes.features import Fbank
		self.fb = Fbank(n_mels=80); self.ec = ECAPA_TDNN(80, 192, channels=[1024, 1024, 1024, 1024, 3072], kernel_sizes=[5, 3, 3, 3, 1], dilations=[1, 2, 3, 4, 1], attention_channels=128)
		self.ec.load_state_dict(torch.load(tools + "/ecapa/embedding_model.ckpt", map_location="cpu")); self.ec.eval()
	@torch.inference_mode()
	def hear(self, w, sr, text):
		a = resample_poly(w, 16000, sr).astype(np.float32); a /= max(1e-6, abs(a).max()) / 0.8; t = torch.from_numpy(a)[None]
		seg, _ = self.asr.transcribe(a, beam_size=3, initial_prompt="Commander Ares, Zebra, Nibs, Kepler, Reg, Buttons, Gary, Pruitt, Okafor, Marsh. Providence."); seg = list(seg); h = " ".join(s.text.strip() for s in seg); sure = float(np.mean([s.avg_logprob for s in seg])) if seg else -9.0
		f = self.fb(t); f = f - f.mean(1, keepdim=True); e = self.ec(f)[0, 0]; e = (e / e.norm()).tolist()
		s = self.pm.Sound(a.astype(np.float64), 16000); p = s.to_pitch_ac(time_step=0.01, pitch_floor=50, pitch_ceiling=700).selected_array["frequency"]; v = p[p > 0]
		hn = s.to_harmonicity(time_step=0.01).values; hn = hn[hn > -100]
		env = np.sqrt(np.convolve(a ** 2, np.ones(400) / 400, "same")); loud = env > 0.02; on = np.flatnonzero(loud)
		sp = np.abs(np.fft.rfft(a)) ** 2; fr = np.fft.rfftfreq(len(a), 1 / 16000)
		return {"heard": h, "right": heard(text, h), "sure": sure, "f0": float(np.median(v)) if len(v) else 0.0, "lively": float(np.std(12 * np.log2(v / np.median(v)))) if len(v) > 4 else 0.0,
			"hnr": float(np.median(hn)) if len(hn) else 0.0, "wps": len(words(text)) / max(0.2, loud.sum() / 16000), "secs": len(a) / 16000, "in": on[0] / 16000 if len(on) else 0, "out": on[-1] / 16000 if len(on) else 0, "bright": float((sp * fr).sum() / sp.sum()), "id": e}
def from_script(takes):
	"""Which words belong to which take; and the voices themselves, to compare with."""
	import perform as P, subprocess
	L = P.script(); o = {}; N = "Ten Nine Eight Seven Six Five Four Three Two One".split()
	for f in glob.glob(takes + "/*@*.pt"): k = os.path.basename(f)[:-3]; i = k.split("@")[0]; o[k] = ["control", N[int(i.split("-")[1])]] if i.startswith("e11-") else [L[i]["who"], L[i]["text"]]
	# Crossover guests can have finished clips without being in this recording session.
	for w in sorted({P.base(who) for who, _ in o.values()}):
		p = "%s/REF-%s" % (takes, w); o["REF-" + w] = [w, ""]
		if not os.path.exists(p + ".wav"): subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", os.path.join(P.HERE, "voices", w + ".ogg"), p + ".wav"], check=True); open(p + ".pt", "w").close()
	return o
if __name__ == "__main__":
	import engine as E
	path, takes, tools, wj, out = sys.argv[1:6]; T = json.load(open(wj)) if wj != "script" else from_script(takes); done = json.load(open(out)) if os.path.exists(out) else {}
	todo = [k for k in T if k not in done and os.path.exists("%s/%s.pt" % (takes, k))]; v = None
	for k in todo:                                       # first all the sound, then all the listening
		if os.path.exists("%s/%s.wav" % (takes, k)): continue
		if v is None: v = E.vae(path)
		sf.write("%s/%s.wav" % (takes, k), E.sound(v, torch.load("%s/%s.pt" % (takes, k))), v.sr_out)
	del v; ear = Ear(tools)
	import time; t0 = time.time(); most = float(sys.argv[sys.argv.index("--minutes") + 1]) * 60 if "--minutes" in sys.argv else 1e9
	for n, k in enumerate(todo):
		if time.time() - t0 > most: break
		w, sr = sf.read("%s/%s.wav" % (takes, k), dtype="float32"); done[k] = ear.hear(w, sr, T[k][1])
		if n % 20 == 19: json.dump(done, open(out, "w")); print(n + 1, "/", len(todo), flush=True)
	json.dump(done, open(out, "w")); print("JUDGED", len(todo))
