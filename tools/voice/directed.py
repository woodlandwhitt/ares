# How a line is directed and spoken: Kokoro-82M (Apache 2.0) told how long to hold each sound and which note to say it on.
# Taken from the voice tool Ian and Claude made for See Through Me. gen.py casts ARES and calls record().
import json, sys, os, re, hashlib, subprocess, io, multiprocessing as mp
LINES, GAME, MODEL = sys.argv[1:4]
WORKERS = int(sys.argv[4]) if len(sys.argv) > 4 and sys.argv[4].isdigit() else 2
ALL = "--all" in sys.argv
ONLY = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else []
OUT = os.path.join(GAME, "voice")
CAST = {}
RATE = 24000

# named voices: the blend, the pace (above 1 is faster), the pitch, and an ffmpeg filter for how they're heard
MASK = "lowpass=f=6200,equalizer=f=420:t=q:w=1.1:g=2.2,equalizer=f=2600:t=q:w=1.4:g=-2,aecho=0.9:0.35:9:0.16"
NAMED = {
	# Orla: warm, low and close to the ear (her thoughts and her notebook)
	"orla": [{"af_heart": 0.5, "bf_emma": 0.5}, 0.87, 0.975, "equalizer=f=210:t=q:w=1.0:g=1.6"],
	"hollis": [{"bf_alice": 0.5, "af_sarah": 0.3, "af_kore": 0.2}, 1.03, 0.94, ""],
	# Wardens: from behind a porcelain half-mask, close and a little boxed in
	"warden": [{"bm_george": 0.6, "am_onyx": 0.4}, 1.02, 0.98, MASK],
	"warden_f": [{"bf_alice": 0.55, "af_nova": 0.45}, 1.02, 0.98, MASK],
	"severine": [{"bf_isabella": 0.7, "af_nicole": 0.3}, 0.92, 0.97, ""],
	"corwin": [{"bm_fable": 0.6, "am_fenrir": 0.4}, 1.06, 1.0, ""],
	"juno": [{"bf_lily": 0.45, "af_bella": 0.55}, 1.04, 1.02, ""],
	"fenn": [{"bm_lewis": 0.65, "am_michael": 0.35}, 0.95, 0.97, ""],
	"marchbanks": [{"bf_emma": 0.55, "bf_isabella": 0.45}, 0.9, 0.89, ""],
	"teodora": [{"bf_isabella": 0.5, "af_heart": 0.3, "bf_lily": 0.2}, 0.88, 0.92, "aecho=0.9:0.5:46|92:0.1|0.06"],
	# Ilse Kell on wax cylinders: a phonograph's narrow horn, and a worn groove
	"ilse": [{"bf_emma": 0.55, "af_bella": 0.45}, 1.0, 1.03, "highpass=f=320,lowpass=f=3300,equalizer=f=1500:t=q:w=1:g=4,acrusher=bits=10:mix=0.12,volume=1.2"],
	# the schoolmistress Orla was going to be: the same voice, rested, and used to being heard at the back
	"vane": [{"af_heart": 0.42, "bf_emma": 0.58}, 0.9, 0.95, "equalizer=f=190:t=q:w=1.0:g=1.8"],
	"child": [{"bf_lily": 0.5, "af_sky": 0.5}, 1.0, 1.2, ""],
	"announcer": [{"bm_daniel": 0.7, "am_onyx": 0.3}, 1.05, 1.0, "highpass=f=380,lowpass=f=3200,equalizer=f=1400:t=q:w=1:g=3,volume=1.3"],
}
# how a mood is spoken: the pace, whose intonation is borrowed (a woman's, a man's), how much of it, and the loudness
MOODS = {
	"angry": [1.05, "af_bella", "am_fenrir", 0.45, "volume=1.2"],
	"afraid": [1.08, "af_nicole", "am_puck", 0.35, "volume=0.95"],
	"sad": [0.9, "af_heart", "am_michael", 0.35, "volume=0.85"],
	"glad": [1.03, "af_bella", "am_puck", 0.45, ""],
	"wry": [0.98, "af_heart", "bm_fable", 0.25, ""],
	"calm": [0.98, "af_heart", "bm_george", 0.0, ""],
}
CUES = {
	"angry": r"\b(damn|hell|get out|back off|kill|shut up|idiot|fool|how dare|enough|liar|thief|move it|last warning|halt|stop there)\b",
	"afraid": r"\b(please|help me|help us|don'?t hurt|scared|afraid|run\b|they'?re coming|oh god|no,? no|hide|who'?s there|who said that)\b",
	"sad": r"\b(sorry|died|dead|gone|lost|miss (him|her|them)|grave|buried|never came back|alone|tears|cried|mourn|forgot|forget)\b",
	"glad": r"\b(ha(ha)*|great|wonderful|thank you|thanks|glad|welcome|good to see|lovely|brilliant|beautiful|liberating)\b",
	"wry": r"\b(of course|naturally|figures|funny|joke|at least|really)\b",
}
def mood(t):
	low = t.lower()
	score = {m: len(re.findall(rx, low)) for m, rx in CUES.items()}
	score["angry"] += t.count("!") * 0.6 if score["glad"] == 0 else 0
	score["sad"] += t.count("...") * 0.5
	best = max(score, key=lambda m: score[m])
	return best if score[best] >= 1 else "calm"

def key(t):
	return hashlib.md5(re.sub(r"[^a-z0-9]", "", t.lower()).encode()).hexdigest()[:16]

def spoken(t):
	t = re.sub(r"\[[^\]]*\]", " ", t)
	t = re.sub(r"\*[^*]*\*", " ", t)
	t = t.replace("—", ", ").replace("…", "...").replace("·", ",")
	return re.sub(r"\s+", " ", t).strip()

# every sound the voice makes, by the shape a mouth takes to make it
SHAPE = {}
for shape, sounds in {"M": "mbp", "F": "fvɱʋ", "T": "θð", "L": "ltdnɾɫɲ", "S": "szʃʒɕʑʂʐ", "R": "ɹrɚɝɻ", "K": "kɡghŋxç",
		"W": "wuʊʉy", "O": "oɔø", "A": "aɑɒʌæ", "E": "eɛəɐɜɘœ", "I": "iɪjᵻɨ"}.items():
	for ch in sounds:
		SHAPE[ch] = shape

# a diphthong is two shapes, one gliding into the other
GLIDE = {"A": "EI", "I": "AI", "O": "OW", "Q": "OW", "W": "AW", "Y": "OI"}
for ch, sh in {"ʤ": "S", "ʧ": "S", "ᵊ": "E", "ʔ": "K", "ɾ": "L", "T": "L"}.items():
	SHAPE[ch] = sh

LATE = 5.0
def mouth(align, md):
	"""The track for one line, from the model's [(sound, seconds)]."""
	out = []
	def put(sh, cs):
		if out and out[-1][0] == sh:
			out[-1][1] += cs
		else:
			out.append([sh, cs])
	held = 0.0
	for ph, secs in align:
		cs = secs * 100.0
		if ph in "ˈˌ":                      # a stress mark's time is the start of the sound it stresses
			held += cs
			continue
		if ph == "ː" and out:
			out[-1][1] += cs
			continue
		if ph == " " and cs < 9 and out:    # words run together: the lips don't close for a space
			out[-1][1] += cs
			continue
		cs += held
		held = 0.0
		if ph in GLIDE:
			put(GLIDE[ph][0], cs * 0.6)
			put(GLIDE[ph][1], cs * 0.4)
		else:
			put(SHAPE.get(ph, "-"), cs)
	# measured against the sound itself, the model's timings run about a twentieth of a second late, and lips are never late
	late = LATE
	while out and late > 0:
		took = min(late, out[0][1])
		out[0][1] -= took
		late -= took
		if out[0][1] <= 0.001:
			out.pop(0)
	put("-", LATE)
	# whole hundredths, carrying the remainder so the track never drifts from the voice
	s, carry = md[0], 0.0
	for sh, cs in out:
		cs += carry
		k = int(round(cs))
		carry = cs - k
		while k > 0:
			step = min(k, 90)
			s += sh + chr(35 + step)
			k -= step
	return s

BRIT = {"m": ["bm_george", "bm_fable", "bm_lewis", "bm_daniel"], "f": ["bf_emma", "bf_isabella", "bf_alice", "bf_lily"]}
ELSE = {"m": ["am_michael", "am_fenrir", "am_puck", "am_onyx", "am_eric", "am_liam", "am_echo"],
	"f": ["af_heart", "af_bella", "af_aoede", "af_kore", "af_sarah", "af_nova", "af_nicole", "af_jessica", "af_river"]}

def pool(v, seed):
	"""A townsperson's voice: two of the city's voices and one from elsewhere, in proportions of their own."""
	h = int(hashlib.md5(seed.encode()).hexdigest(), 16)
	m = re.match(r"pool_[mf](\d+)$", seed)
	n = int(m.group(1)) if m else h % 97          # numbered voices walk through every pairing, so neighbours differ
	b, e = BRIT[v], ELSE[v]
	one, two, three = b[n % 4], b[(n + 1 + (n // 4) % 3) % 4], e[n % len(e)]
	w = 0.42 + (h >> 8) % 14 / 100.0
	x = 0.2 + (h >> 16) % 16 / 100.0
	blend = {one: w, three: x}
	blend[two] = blend.get(two, 0.0) + 1.0 - w - x
	return [blend, 0.94 + (h >> 24) % 13 / 100.0, 0.93 + (h >> 32) % 13 / 100.0, ""]

def profile(who):
	# "v_<voice>" is a line shared by everyone who speaks with that voice (reactions); a "pool_*" voice is a
	# townsperson's, mixed from the pool's name so the person and their reactions sound the same
	v = who[2:] if who.startswith("v_") else CAST.get(who, {}).get("voice", "m")
	if v in NAMED:
		return NAMED[v]
	seed = v if v.startswith("pool_") else who
	return pool("f" if v == "f" or v.startswith("pool_f") else "m", seed)

MASTER = "highpass=f=65,acompressor=threshold=-22dB:ratio=1.8:attack=12:release=180,loudnorm=I=-17:TP=-1.5:LRA=11"
ECHO = "highpass=f=160,aecho=0.8:0.6:55|130|210:0.22|0.13|0.07"      # people remembered: a little way off, in a bigger room

# names the dictionary doesn't know how the city says
SAY = {r"\bIlse\b": "[Ilse](/ˈɪlsə/)", r"\bAubade\b": "[Aubade](/Qbˈɑːd/)", r"\bErrata\b": "[Errata](/ɛɹˈɑːtə/)"}

DUR, NOTE = "/encoder/Clip_output_0", "/encoder/F0_proj/Conv_output_0"
def timed_model():
	"""The model, able to be told two things it would otherwise decide for itself: how many frames to hold each sound, and
	the note at each half frame. It can also be asked what it would have decided. Three files: ask, tune and speak."""
	import onnx
	from onnx import helper, TensorProto as T
	src = os.path.join(MODEL, "kokoro-v1.0.onnx")
	paths = [os.path.join(MODEL, "kokoro-%s.onnx" % n) for n in ("ask", "tune", "speak")]
	for k, path in enumerate(paths):
		if os.path.exists(path):
			continue
		m = onnx.load(src)
		g = m.graph
		def instead(name, new):          # whatever read `name` reads the new input
			for n in g.node:
				for q in range(len(n.input)):
					if n.input[q] == name: n.input[q] = new
		if k > 0:
			instead(DUR, "held")
			g.input.append(helper.make_tensor_value_info("held", T.FLOAT, [1, None]))
		if k == 2:
			instead(NOTE, "note")
			g.input.append(helper.make_tensor_value_info("note", T.FLOAT, [1, 1, None]))
		if k < 2:
			del g.output[:]
			g.output.append(helper.make_tensor_value_info([DUR, NOTE][k], T.FLOAT, None))
			# only what leads there
			need, keep = {[DUR, NOTE][k]}, []
			for n in reversed(g.node):
				if any(o in need for o in n.output):
					keep.append(n); need.update(x for x in n.input if x)
			del g.node[:]
			g.node.extend(reversed(keep))
			for x in [x for x in g.initializer if x.name not in need]: g.initializer.remove(x)
			for x in [x for x in g.input if x.name not in need]: g.input.remove(x)
		onnx.save(m, path + ".part")
		os.replace(path + ".part", path)
	return paths

eng = None
def engine():
	"""(session, voices, g2p, symbols), once for each worker, on one thread: workers that each take every core only
	get in each other's way."""
	global eng
	if eng is None:
		import onnxruntime, numpy as np
		from misaki import en, espeak
		o = onnxruntime.SessionOptions()
		o.intra_op_num_threads = 1
		o.inter_op_num_threads = 1
		sess = [onnxruntime.InferenceSession(x, o, providers=["CPUExecutionProvider"]) for x in timed_model()]
		g = en.G2P(trf=False, british=False, fallback=espeak.EspeakFallback(british=False))
		vocab = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "symbols.json"), encoding="utf-8"))
		eng = (sess, np.load(os.path.join(MODEL, "voices-v1.0.bin")), g, vocab)
	return eng

def style(blend, md, fem):
	"""A voice's timbre, and its way of speaking: the first half of a style says who, the second half how."""
	import numpy as np
	_, voices, _, _ = engine()
	total = sum(blend.values())
	s = sum(voices[k].astype(np.float32) * (w / total) for k, w in blend.items())
	if md[3] > 0.0:
		how = voices[md[1] if fem else md[2]]
		s = s.copy()
		s[:, :, 128:] = s[:, :, 128:] * (1.0 - md[3]) + how[:, :, 128:] * md[3]
	return s

# how wide the tune is, how much a word is leaned on (semitones), how far the voice falls over a sentence, how long it waits
PLAY = {"calm": (1.12, 1.0, 1.4, 1.0), "sad": (0.92, 0.6, 2.0, 1.35), "angry": (1.30, 1.9, 1.0, 0.8), "afraid": (1.28, 1.4, 0.5, 0.85), "glad": (1.32, 1.6, 0.9, 0.9), "wry": (1.22, 1.5, 1.5, 1.15)}
SMALL = set("the a an of to in and or but for on at by with from is was it he she we you i my your his her our their that this as be been had has have do did not no so if then than there here what who when where why how all me him them us".split())

def focus(part):
	"""Which word in each sentence is leaned on: one in capitals, else the last that isn't a small one, now and then the first."""
	out = []
	for sent in re.split(r"(?<=[.!?])\s+", part):
		w = re.findall(r"[A-Za-z']+", re.sub(r"\]\([^)]*\)", "]", sent))
		big = [i for i, x in enumerate(w) if x.lower() not in SMALL]
		caps = [i for i, x in enumerate(w) if len(x) > 2 and x.isupper()]
		out.append((len(w), caps[0] if caps else (big[0] if big and len(big) > 3 and int(hashlib.md5(sent.encode()).hexdigest(), 16) % 4 == 0 else (big[-1] if big else -1))))
	return out

def perform(ph, held, part, mname, rng):
	"""How long each sound is really held, and where the stress goes. `held` is in frames of a fortieth of a second."""
	import numpy as np
	wide, lean, fall, wait = PLAY[mname]
	d = held.astype(np.float64).copy()
	seq = "$" + ph + "$"
	# word by word, nobody keeps time
	k, word, at, sents, here = 0, 0, [], [], 0
	drift = 1.0
	gaps = {}           # sound -> seconds of quiet to put in it
	marks = []          # (sentence, word) of each sound
	for c in seq:
		if c == " ":
			word += 1; drift = 1.0 + float(np.clip(rng.normal(0, 0.05), -0.1, 0.1))
		marks.append((here, word))
		d[k] *= drift
		if c in ".!?" and k < len(seq) - 2:
			here += 1; word = -1
		k += 1
	# toward the end of a clause everything lengthens, and then there's a gap the length of a thought
	for i, c in enumerate(seq):
		if c in ",;:.!?—…":
			end = c in ".!?…"
			n = 0
			for q in range(i - 1, max(0, i - 7), -1):
				if seq[q] in ",;:.!?": break
				d[q] *= 1.0 + (0.17 if end else 0.10) * (1.0 - n / 6.0); n += 1
			if i < len(seq) - 2:
				# (the wait itself is put in afterwards, as quiet: a comma held too long is a noise)
				want = (rng.uniform(15, 24) if end else (rng.uniform(13, 20) if c in "—…;" else rng.uniform(5, 9.5))) * wait
				gaps[i] = max(0.0, want - d[i]) / 40.0
	f = focus(part)
	lean_at = []
	d = np.maximum(1, np.round(d))
	for si, (nw, fw) in enumerate(f):
		idx = [i for i, m in enumerate(marks) if m == (si, fw)]
		st = [i for i in idx if seq[i] == "ˈ"]
		if st:
			for q in range(st[0] + 1, min(st[0] + 4, len(seq))):
				if seq[q] in "aɑɒʌæeɛəɐɜiɪoɔuʊAIOQWY": d[q] *= 1.22
			lean_at.append(st[0] + 1)
	return np.maximum(1, np.round(d)), marks, lean_at, gaps

def tune(note, held, marks, lean_at, mname, rng):
	"""The notes, changed: `note` has two to a frame."""
	import numpy as np
	wide, lean, fall, wait = PLAY[mname]
	n = note.copy().astype(np.float64)
	voiced = n > 60
	if voiced.sum() < 8: return note
	mid = np.median(n[voiced])
	st = np.zeros_like(n)
	st[voiced] = 12 * np.log2(n[voiced] / mid)
	st *= wide
	t1 = np.cumsum(held) * 2; t0 = t1 - held * 2
	for s in sorted({m[0] for m in marks}):
		i = [k for k, m in enumerate(marks) if m[0] == s]
		a, b = int(t0[i[0]]), min(int(t1[i[-1]]), len(n))
		if b - a > 20: st[a:b] += np.linspace(fall * 0.45, -fall * 0.55, b - a) * min(1.0, (b - a) / 160.0)
	x = np.arange(len(n))
	for k in lean_at:
		c = (t0[k] + t1[min(k + 1, len(t1) - 1)]) / 2
		st += lean * np.exp(-((x - c) / 9.0) ** 2)
	# the small unsteadiness of anybody's throat
	walk = np.cumsum(rng.normal(0, 1, len(n))); walk -= np.linspace(walk[0], walk[-1], len(n))
	ker = np.hanning(25); ker /= ker.sum()
	walk = np.convolve(walk, ker, "same")
	st += walk / (np.abs(walk).max() + 1e-6) * 0.35
	st = np.clip(st, -11, 12)
	n[voiced] = mid * 2 ** (st[voiced] / 12)
	return n

def say(ph, st, speed, part, mname, rng):
	"""(samples, [(sound, seconds)]) for a run of sounds."""
	import numpy as np
	sess, _, _, vocab = engine()
	ph = "".join(c for c in ph if c in vocab)[:508]
	ids = np.array([[0] + [vocab[c] for c in ph] + [0]], np.int64)
	ref = st[min(max(len(ph) - 1, 12), 509)].astype(np.float32)
	give = {"tokens": ids, "style": ref, "speed": np.array([speed], np.float32)}
	pick = lambda s, x: {i.name: x[i.name] for i in s.get_inputs()}
	held = sess[0].run(None, pick(sess[0], give))[0].reshape(-1)
	held, marks, lean_at, gaps = perform(ph, held, part, mname, rng)
	give["held"] = held[None].astype(np.float32)
	note = sess[1].run(None, pick(sess[1], give))[0].reshape(-1)
	give["note"] = tune(note, held, marks, lean_at, mname, rng)[None, None].astype(np.float32)
	audio = sess[2].run(None, pick(sess[2], give))[0].reshape(-1)
	each = len(audio) / RATE / float(held.sum())
	al = [[c, float(n) * each] for c, n in zip("$" + ph + "$", held)]
	ends = np.cumsum([x[1] for x in al])
	for i in sorted(gaps, reverse=True):
		if gaps[i] < 0.02: continue
		# at the quietest place in the mark
		a, b = int((ends[i] - al[i][1]) * RATE), min(int((ends[i] + 0.03) * RATE), len(audio) - 1)
		w = 240
		if b - a < 2 * w: continue
		e = np.convolve(audio[a:b] ** 2, np.ones(w), "valid")
		q = a + int(e.argmin()) + w // 2
		f = np.linspace(1, 0, 120, dtype=np.float32)
		left, right = audio[:q].copy(), audio[q:].copy()
		if len(left) < 120 or len(right) < 120: continue
		left[-120:] *= f; right[:120] *= f[::-1]
		audio = np.concatenate([left, np.zeros(int(gaps[i] * RATE), np.float32), right])
		al[i][1] += gaps[i]
	return audio, [tuple(x) for x in al]

def breath(rng):
	"""Somebody taking one, quietly."""
	import numpy as np
	n = int(RATE * rng.uniform(0.2, 0.32))
	x = rng.standard_normal(n)
	f = np.fft.rfft(x); q = np.fft.rfftfreq(n, 1 / RATE)
	f *= np.exp(-((np.log(np.maximum(q, 1) / 1500.0)) / 0.75) ** 2) + 0.35 * np.exp(-((np.log(np.maximum(q, 1) / 4300.0)) / 0.4) ** 2)
	x = np.fft.irfft(f, n); t = np.linspace(0, 1, n)
	return (x / np.abs(x).max() * np.sin(np.pi * t ** 0.7) ** 1.5 * rng.uniform(0.010, 0.020)).astype(np.float32)

def record(who, text):
	"""(samples at RATE, sounds and their lengths, mood, filters) for one line, before it's mastered."""
	import numpy as np
	_, _, g2p, vocab = engine()
	t = spoken(text)
	blend, pace, pitch, fx = profile(who)
	mname = mood(t)
	md = MOODS[mname]
	fem = sum(w for k, w in blend.items() if k[1] == "f") >= 0.5
	st = style(blend, md, fem)
	rng = np.random.default_rng(int(hashlib.md5((who + "|" + t).encode()).hexdigest()[:12], 16))
	for a, b in SAY.items():
		t = re.sub(a, b, t)
	# sentences are read together, so one leads into the next, up to about as much as a person says in a breath or two
	parts, run = [], ""
	for sent in re.split(r"(?<=[.!?])\s+", t):
		if run and len(run) + len(sent) > 230:
			parts.append(run)
			run = ""
		run = (run + " " + sent).strip()
	parts.append(run)
	audio, align = [], []
	for i, part in enumerate(parts):
		ph = g2p(part)[0].strip()
		if not re.search(r"[^\W_]", ph):
			continue
		# a word or two on their own go by too fast to catch: they're given the time a person would give them
		a, al = say(ph, st, pace * md[0] / pitch * (0.82 + 0.18 * min(1.0, len(ph) / 36.0)), part, mname, rng)
		# the model leaves a silence at each end: keep a little of it
		loud = np.flatnonzero(np.abs(a) > 0.012)
		if len(loud) == 0:
			continue
		lo = max(0, loud[0] - int(0.05 * RATE))
		hi = min(len(a), loud[-1] + int((0.12 if i == len(parts) - 1 else 0.26) * RATE))
		if i == len(parts) - 1:
			# nothing after the last sound but its own dying away: the model sometimes mutters into a full stop
			said, t0 = 0.0, 0.0
			for c, d in al:
				t0 += d
				if c not in "$.,!?;:…— ": said = t0
			hi = max(lo + RATE // 10, min(hi, int((said + 0.075) * RATE)))
		cut, end, t0, kept = lo / RATE, hi / RATE, 0.0, []
		for c, d in al:
			d2 = min(t0 + d, end) - max(t0, cut)
			t0 += d
			if d2 > 0:
				kept.append((c, d2))
		a = a[lo:hi].copy()
		n = int(0.012 * RATE)
		a[:n] *= np.linspace(0, 1, n)
		a[-n * 3:] *= np.linspace(1, 0, n * 3)
		if len(part) > 70 and not fx and rng.random() < 0.45:
			b = breath(rng)
			gap = np.zeros(int(0.05 * RATE), np.float32)
			audio += [b, gap]
			align.append(("$", (len(b) + len(gap)) / RATE))
		audio.append(a)
		align += kept
	a = np.concatenate(audio)
	chain = []
	if abs(pitch - 1.0) > 0.004:       # an older or a younger throat: the whole voice, not just its note
		chain.append("asetrate=%d,aresample=%d" % (round(RATE * pitch), RATE))
		align = [(c, d / pitch) for c, d in align]
	return a, align, mname, chain + [f for f in (md[4], fx) if f]

