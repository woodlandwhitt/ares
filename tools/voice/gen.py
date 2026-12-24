#!/usr/bin/env python3
"""Voices the script. python gen.py GAME_DIR MODEL_DIR [--all] [--only m01,ares,...]
Writes game/voice/<id>.ogg and game/voice/mouths.json. File names are the line ids, so an actor's recording can replace any of
them without touching the game. Needs the kokoro-onnx v1.0 model files in MODEL_DIR (see README)."""
import sys, os, json, re, subprocess, multiprocessing as mp
import numpy as np
GAME, MODEL = sys.argv[1:3]
ALL = "--all" in sys.argv
ONLY = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else []
argv = sys.argv; sys.argv = ["directed.py", "-", GAME, MODEL]
import directed as D
sys.argv = argv
R = D.RATE
CHEST = "equalizer=f=140:t=q:w=0.9:g=3,equalizer=f=2800:t=q:w=1.2:g=1.5"
D.NAMED = {
	"ares": [{"am_michael": 0.5, "am_fenrir": 0.32, "am_onyx": 0.18}, 1.05, 0.95, CHEST],
	"zebra": [{"af_kore": 0.52, "am_echo": 0.48}, 1.06, 0.97, ""],
	"kepler": [{"af_heart": 0.45, "am_liam": 0.3, "af_aoede": 0.25}, 0.9, 0.98, ""],
	"buttons": [{"am_eric": 0.55, "bm_lewis": 0.45}, 0.86, 0.95, "equalizer=f=250:t=q:w=1:g=2"],
	"reg": [{"bm_george": 0.62, "bm_fable": 0.38}, 0.93, 0.91, "equalizer=f=170:t=q:w=1:g=2.5"],
	"nibs": [{"am_puck": 0.38, "af_sky": 0.36, "af_jessica": 0.26}, 1.14, 1.17, ""],
	"gary": [{"am_onyx": 0.7, "am_adam": 0.3}, 0.66, 0.86, "equalizer=f=110:t=q:w=1:g=4"],
	"human": [{"af_sarah": 0.5, "am_michael": 0.5}, 0.9, 0.98, ""],
	"crewman": [{"am_liam": 0.5, "am_adam": 0.5}, 0.92, 0.97, "highpass=f=260,lowpass=f=3400,acrusher=bits=11:mix=0.1,vibrato=f=0.9:d=0.035"],
	"ship": [{"af_alloy": 0.5, "af_sarah": 0.5}, 1.0, 1.04, "equalizer=f=1800:t=q:w=1:g=2.5"],
}
D.NAMED.update({
	"spokes": [{"am_michael": 0.35, "am_eric": 0.35, "am_liam": 0.3}, 1.0, 0.96, "equalizer=f=160:t=q:w=1:g=2.5,equalizer=f=3400:t=q:w=1.2:g=2"],
	"reporter": [{"af_nova": 0.6, "bf_emma": 0.4}, 1.06, 1.0, ""],
	"okafor": [{"af_sarah": 0.5, "bf_isabella": 0.3, "af_kore": 0.2}, 0.97, 0.94, ""],
	"control": [{"am_echo": 0.55, "am_onyx": 0.45}, 1.04, 0.97, ""]})
D.NAMED["zebra_copy"] = D.NAMED["zebra"]
# pace, whose way of speaking is borrowed (a woman's, a man's), how much, a filter  |  width of the tune, lean, fall, how long it waits
M = {
	"dazed": ([0.9, "af_heart", "am_michael", 0.1, "volume=0.8"], (1.1, 1.0, 1.6, 1.5)),
	"bright": ([1.04, "af_bella", "am_puck", 0.45, ""], (1.42, 1.9, 0.6, 0.9)),
	"flat": ([1.04, "af_kore", "am_echo", 0.0, ""], (0.82, 0.8, 1.5, 0.9)),
	"patient": ([0.95, "af_heart", "am_michael", 0.1, ""], (1.2, 1.5, 0.9, 1.1)),
	"panic": ([1.16, "af_bella", "am_fenrir", 0.5, "volume=1.1"], (1.5, 1.9, 0.0, 0.55)),
	"dreamy": ([0.9, "af_nicole", "am_michael", 0.2, "volume=0.95"], (1.15, 1.0, 1.0, 1.35)),
	"calm": ([0.97, "af_heart", "bm_george", 0.0, ""], (0.98, 0.9, 1.9, 1.25)),
	"sleepy": ([0.88, "af_nicole", "bm_lewis", 0.1, "volume=0.9"], (0.78, 0.5, 2.4, 1.3)),
	"slow": ([0.95, "af_heart", "am_onyx", 0.0, ""], (0.7, 0.3, 2.0, 1.6)),
	"awe": ([0.84, "af_heart", "am_michael", 0.25, "volume=0.85"], (1.1, 1.0, 1.2, 1.7)),
	"brave": ([0.96, "af_bella", "am_michael", 0.2, ""], (1.22, 1.6, 1.6, 1.5)),
	"awake": ([0.95, "af_heart", "bm_lewis", 0.0, ""], (1.05, 1.2, 0.4, 1.2)),
	"hushed": ([0.92, "af_nicole", "am_michael", 0.25, "volume=0.8"], (0.92, 0.8, 1.4, 1.2)),
	"afraid": ([0.95, "af_nicole", "am_puck", 0.35, "volume=0.85"], (1.15, 1.2, 0.4, 1.3)),
	"sharp": ([1.12, "af_bella", "am_fenrir", 0.3, "volume=1.1"], (1.2, 1.8, 0.8, 0.7)),
	"glad": ([1.08, "af_bella", "am_puck", 0.45, ""], (1.45, 1.6, 0.5, 0.75)),
	"shout": ([1.02, "af_bella", "am_fenrir", 0.75, "volume=1.25,acompressor=threshold=-20dB:ratio=4"], (1.5, 2.2, 0.4, 0.8)),
	"plea": ([0.86, "af_nicole", "am_puck", 0.3, ""], (1.1, 1.2, 0.8, 1.8)),
	"chime": ([1.02, "af_bella", "am_puck", 0.35, ""], (1.35, 1.2, 1.1, 1.1)),
	"smooth": ([0.96, "af_bella", "am_puck", 0.12, ""], (1.3, 1.5, 1.7, 1.25)),
	"whisper": ([0.96, "af_nicole", "am_puck", 0.4, "volume=0.7"], (0.95, 1.0, 0.8, 0.9)),
	"scream": ([1.2, "af_bella", "am_fenrir", 0.85, "volume=1.3,acompressor=threshold=-20dB:ratio=5"], (1.7, 2.4, -0.4, 0.45)),
	"control": ([1.05, "af_kore", "am_echo", 0.0, ""], (0.85, 0.7, 1.0, 0.8)),
	"tired": ([0.9, "af_heart", "am_michael", 0.1, "volume=0.9"], (0.8, 0.7, 2.2, 1.4)),
}
for k, (a, b) in M.items():
	D.MOODS[k] = a; D.PLAY[k] = b
LEAD = {"u10": 1.4, "u86": 1.6, "u66": 0.7, "u78": 0.9, "u68": 0.6, "o20": 1.4, "e05": 0.9, "e15": 1.2, "e29": 1.5, "e46": 0.4, "e55": 0.9, "e57": 1.3, "e53": 0.1, "m10": 1.3, "m26": 1.2, "m28": 2.6, "t5": 1.6, "r5": 1.8}         # Gary takes his time
RUN = {"mood": "calm"}
D.mood = lambda t: RUN["mood"]
D.focus.__globals__["SMALL"] |= {"commander", "everybody"}

def ding():
	t = np.arange(int(R * 0.95)) / R
	x = np.zeros_like(t)
	for at, f in ((0.0, 783.99), (0.34, 587.33)):
		u = np.maximum(0, t - at)
		x += (t >= at) * np.exp(-u * 5.5) * (np.sin(2 * np.pi * f * u) + 0.35 * np.sin(4 * np.pi * f * u) * np.exp(-u * 6)) * 0.3
	return x.astype(np.float32)

def words(align):
	"""[(start, end)] of each word, in seconds."""
	out, t, a, on = [], 0.0, 0.0, False
	for c, d in align:
		if c in " .,!?;:$—…":
			if on: out.append((a, t)); on = False
		elif not on:
			a, on = t, True
		t += d
	if on: out.append((a, t))
	return out

def cut_up(a, align, rng):
	"""How the Repeater says it: the same voice, but every word taken from somewhere else and laid end to end."""
	from scipy.signal import resample
	out = []
	for i, (s, e) in enumerate(words(align)):
		w = a[int(max(0, s - 0.012) * R):int((e + 0.03) * R)].copy()
		k = 2 ** (rng.choice([-1.6, -0.8, 0.0, 0.7, 1.5]) / 12)
		w = resample(w, max(8, int(len(w) / k))).astype(np.float32) * rng.uniform(0.75, 1.1)
		n = 40
		w[:n] *= np.linspace(0.2, 1, n); w[-n:] *= np.linspace(1, 0.1, n)
		out += [w, np.zeros(int(R * rng.choice([0.0, 0.015, 0.05, 0.09])), np.float32)]
	return np.concatenate(out)

def master(a, chain, out):
	p = subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "pipe:0", "-af", ",".join(chain + [D.MASTER]),
		"-ac", "1", "-ar", str(R), "-c:a", "libvorbis", "-q:a", "5", out], input=a.astype(np.float32).tobytes())
	assert p.returncode == 0, out

def count_down(l):
	"""One number a second, as they do."""
	out = np.zeros(int(R * 10.4), np.float32); al = []
	for k, w in enumerate(l["text"].replace(".", "").split()):
		RUN["mood"] = l["mood"]; a, g, _, _ = D.record(l["who"], w + "."); n = min(len(a), int(R * .95)); out[k * R:k * R + n] += a[:n]; al += [(c, d) for c, d in g] + [("$", max(0.0, 1 - sum(d for _, d in g)))]
	return out, al

def work(job):
	i, l = job
	out = os.path.join(GAME, "voice", i + ".ogg")
	rng = np.random.default_rng(abs(hash(i)) % 2 ** 31 if False else int.from_bytes(i.encode(), "big") % 2 ** 31)
	RUN["mood"] = l["mood"]
	if i == "e11":
		a, align = count_down(l); master(a, [], out); return i, D.mouth(align, l["mood"])
	a, align, _, chain = D.record(l["who"], l["text"])
	scale = sum(d for _, d in align) / (len(a) / R)      # the times are after any change of pitch; the samples are before
	raw = [(c, d / scale) for c, d in align]
	if l["who"] == "zebra_copy":
		a = cut_up(a, raw, rng); align = [("a", 0.12), ("m", 0.08)] * int(len(a) / R / 0.2)
	if i == "m33":
		w = words(raw)                                   # "...We are not afraid": the last four words
		we, are, no, af = w[-4:]
		q = lambda s, e: a[int(max(0, s - 0.01) * R):int((e + 0.05) * R)]
		fade = lambda x: np.concatenate([x[:-200], x[-200:] * np.linspace(1, 0, 200)])
		x = np.concatenate([fade(q(we[0], are[1] - 0.03)), np.zeros(int(0.42 * R)), fade(q(af[0], af[1] + 0.05))])
		master(x, chain + ["acrusher=bits=12:mix=0.08"], os.path.join(GAME, "voice", "x1.ogg"))
	if i in LEAD: a = np.concatenate([np.zeros(int(LEAD[i] * R), np.float32), a]); align = [("$", LEAD[i])] + align
	if l["who"] == "ship": a = np.concatenate([ding(), a * 0.9]); align = [("$", 0.95)] + align
	master(a, chain, out)
	return i, D.mouth(align, l["mood"])

if __name__ == "__main__":
	L = {k: v for k, v in json.load(open(os.path.join(GAME, "data", "lines.json"))).items() if "cut_from" not in v}
	mp_ = os.path.join(GAME, "voice", "mouths.json")
	mouths = json.load(open(mp_)) if os.path.exists(mp_) else {}
	said = os.path.join(GAME, "voice", ".said.json"); was = json.load(open(said)) if os.path.exists(said) else {}
	todo = [(k, v) for k, v in L.items() if (ALL or was.get(k) != [v["text"], v["mood"], v["who"]] or not os.path.exists(os.path.join(GAME, "voice", k + ".ogg"))) and (not ONLY or k in ONLY or v["who"] in ONLY)]
	D.timed_model()
	with mp.Pool(2) as pool:
		for n, (k, m) in enumerate(pool.imap_unordered(work, todo)):
			mouths[k] = m; was[k] = [L[k]["text"], L[k]["mood"], L[k]["who"]]
			if n % 10 == 0: print(n, "/", len(todo), flush=True)
	json.dump({k: mouths[k] for k in L if k in mouths}, open(mp_, "w"), indent=0, ensure_ascii=False)
	json.dump(was, open(said, "w"))
	print("voiced", len(todo))
