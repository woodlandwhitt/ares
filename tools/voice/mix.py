#!/usr/bin/env python3
"""Picks the best take of every line, finds when each word is said, and writes the game's voices and its lip-sync.
python mix.py MODEL_DIR TAKES_DIR TAKES.json GAME_DIR [--only id,...]     (TAKES.json is judge.py's)"""
import json, os, re, subprocess, sys, glob, warnings, shutil
warnings.filterwarnings("ignore")
import numpy as np, soundfile as sf, torch
from scipy.signal import resample, resample_poly
import perform as P
SR = 48000; OUT = 32000
_, TAKES, JUDGED, GAME = sys.argv[1:5]; ONLY = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else []
R = json.load(open(JUDGED)); L = P.script(); import judge
for k_ in R:                                             # judged again from what was heard, in case the spelling rules have changed
	i_ = k_.split("@")[0]
	if i_ in L: R[k_]["right"] = judge.heard(L[i_]["text"], R[k_]["heard"])
ALL = json.load(open(GAME + "/data/lines.json"))
# how far from a character's own pitch a mood is allowed to take them (times), and how fast it should go (words a second)
RISE = {"shout": 1.9, "scream": 1.5, "sharp": 1.35, "panic": 1.1, "glad": 1.15, "bright": 1.35, "sleepy": .95, "hushed": 1.0, "whisper": 1.0, "quiet": 1.15, "plea": 1.1}
HUSH = {"whisper", "hushed", "plea", "afraid"}
def score(k, l):
	return rate(k, l) + (.35 if 60 <= int(k.split("@")[1]) < 70 else 0)         # said for a reason (carry.py), rather than out of nowhere
def rate(k, l):
	r = R[k]; w = P.base(l["who"]); ref = R["REF-" + w]; s = 6.0 * min(0.0, r["right"] - 1.0) * 1.5 + 1.2 * float(np.dot(r["id"], ref["id"])) + 0.8 * max(-1.5, r["sure"])
	if r["f0"] > 0: s -= 1.4 * max(0.0, abs(np.log2(r["f0"] / (ref["f0"] * RISE.get(l["mood"], 1.05)))) - .25)
	elif l["mood"] not in HUSH: s -= 2.0
	if r["secs"] < .25 or r["wps"] > 14: s -= 6
	n = len(l["text"].split()); want = {"gary": 2.4, "nibs": 5.0, "buttons": 3.0, "kepler": 3.2, "reg": 3.6}.get(w, 4.2) * (.70 if l.get("slow") else 1); s -= .9 * max(0.0, abs(np.log2(max(.3, r["wps"]) / want)) - .55)
	return s - .12 * max(0.0, r["out"] - r["in"] - n / want * 1.8)
def best(i, l):
	c = [k for k in R if k.split("@")[0] == i]; return max(c, key=lambda k: score(k, l)) if c else None
# ---- when is each letter said ------------------------------------------------------------------------------------------------
import torchaudio
AL = torchaudio.pipelines.WAV2VEC2_ASR_BASE_960H; CTC = AL.get_model().eval(); LAB = {c: i for i, c in enumerate(AL.get_labels())}
NUM = "zero one two three four five six seven eight nine ten".split()
def letters(t): return re.sub(r"[^A-Z' ]", "", t.upper().replace("-", " ")).split()
@torch.inference_mode()
def align(a, text):
	"""[(word, start, end, [(letter, start)])] in seconds."""
	x = torch.from_numpy(resample_poly(a, 1, 3).astype(np.float32))[None]; e = torch.log_softmax(CTC(x)[0], -1); ws = letters(text); t = [LAB[c] for c in "|".join(ws)]
	if e.shape[1] < len(t) + 4: return []
	path, sc = torchaudio.functional.forced_align(e, torch.tensor([t]), blank=0); sp = torchaudio.functional.merge_tokens(path[0], sc[0].exp()); h = x.shape[1] / 16000 / e.shape[1]; out = []; i = 0
	for w in ws: q = sp[i:i + len(w)]; out.append((w, q[0].start * h, q[-1].end * h, [(c, s.start * h) for c, s in zip(w, q)])); i += len(w) + 1
	return out
SHAPES = [("TH", "T"), ("SH", "S"), ("CH", "S"), ("PH", "F"), ("CK", "K"), ("NG", "K"), ("OO", "W"), ("OU", "A"), ("OW", "O"), ("EE", "I"), ("EA", "I"), ("AI", "E"), ("AY", "E"), ("AW", "O"), ("ER", "R"), ("IR", "R"), ("UR", "R"), ("QU", "W"), ("WH", "W")]
ONE = dict(zip("ABCDEFGHIJKLMNOPQRSTUVWXYZ", "AMKTEFK-ASKLMTOMKRSTAFWSIS"))
def mouth(al, secs, mood):
	ev = []                                               # (time, shape)
	for w, s, e, ls in al:
		i = 0
		while i < len(ls):
			two = "".join(c for c, _ in ls[i:i + 2]); sh = dict(SHAPES).get(two)
			if sh: ev.append((ls[i][1], sh)); i += 2; continue
			c = ls[i][0]
			if c == "E" and i == len(ls) - 1 and len(ls) > 2: i += 1; continue             # nobody says the e on the end
			if c in ONE: ev.append((ls[i][1], ONE[c]))
			i += 1
		ev.append((e + .05, "-"))
	ev.sort(key=lambda x: x[0]); s = mood[0]; out = []; t0 = 0.0; cur = "-"
	for t, sh in ev + [(secs, "-")]:
		t = max(t0, t - .04)
		if t > t0: out.append([cur, t - t0]); t0 = t
		cur = sh
	carry = 0.0
	for sh, d in out:
		cs = d * 100 + carry; k = int(round(cs)); carry = cs - k
		while k > 0: st = min(k, 90); s += sh + chr(35 + st); k -= st
	return s
# ---- what the voice goes through -----------------------------------------------------------------------------------------------
MASTER = "highpass=f=60,acompressor=threshold=-22dB:ratio=2:attack=8:release=160,loudnorm=I=-17:TP=-1.5:LRA=11"
CHAIN = {"ares": "equalizer=f=130:t=q:w=0.9:g=2.5", "gary": "equalizer=f=95:t=q:w=1:g=3", "reg": "equalizer=f=160:t=q:w=1:g=1.5", "ship": "equalizer=f=1800:t=q:w=1:g=2.5",
	**{w: "highpass=f=240,lowpass=f=3600,acrusher=bits=11:mix=0.08,vibrato=f=%s:d=0.03" % f for w, f in (("crewman", .9), ("okafor", .8), ("marsh", .7), ("pruitt", .6), ("delacroix", 1.0), ("tape", .8))}}
LOUD = {"shout": 1.2, "scream": 1.25, "hushed": .8, "whisper": .72, "afraid": .88, "quiet": .82, "awe": .85, "dazed": .82, "sleepy": .9, "tired": .88, "sharp": 1.1}
LEAD = {"u10": 1.4, "v15": .5, "v17": 1.1, "u86": 1.6, "u66": 0.7, "u78": 0.9, "u68": 0.6, "o20": 1.4, "e05": 0.9, "e15": 1.2, "e29": 1.5, "e46": 0.4, "e55": 0.9, "e57": 1.3, "e53": 0.1, "m10": 1.3, "m26": 1.2, "m28": 2.6, "t5": 1.6, "r5": 1.8, "g23": 1.0, "g39": 1.0, "g57": 0.6, "g58": 0.8, "g90": 1.0, "j19": .8, "j21": 1.0, "j50": 1.2, "n07": 1.5, "n35": 1.6, "n70": 0.5, "q08": .8, "q57": 1.6, "q59": 1.2, "q64": .6, "q65": 1.0, "q66": .5, "q67": .9, "q74": 1.0, "a01": .6, "a22": .5, "a24": .6, "a25": .3, "a27": .3, "a29": .5, "a36": .3, "a72": 1.0, "a85": 1.2, "a92": .9, "a94": .8, "a98": 1.0, "f12": 1.0, "f26": .8, "f47": 1.1, "f60": .4, "f61": .7, "f62": .6, "f63": .5, "f64": .6, "f65": .5, "f66": .5, "f67": 1.2, "f68": .6, "f70": .7, "f74": .4}     # Gary takes his time
def write(i, a, l, w):
	d = LOUD.get(l["mood"], 1.0); f = ",".join([x for x in (CHAIN.get(w, ""), MASTER, "volume=%.2f" % d) if x])
	p = subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "pipe:0", "-af", f, "-ac", "1", "-ar", str(OUT), "-f", "f32le", "-"], input=a.astype(np.float32).tobytes(), capture_output=True); assert p.returncode == 0, i
	x = np.frombuffer(p.stdout, np.float32).copy(); e = np.sqrt(np.convolve(x ** 2, np.ones(1600) / 1600, "same")); on = e > max(.004, .12 * e.max())          # the short ones come out all over the place: everybody at the same distance
	g = 0.0 if not on.any() else -16.8 + 20 * np.log10(d) - 20 * np.log10(np.sqrt((x[on] ** 2).mean()) + 1e-9)
	if abs(g) > 1.0: x *= 10 ** (np.clip(g, -4, 7) / 20); m = .84; big = np.abs(x) > m; x[big] = np.sign(x[big]) * (m + (1 - m) * .8 * np.tanh((np.abs(x[big]) - m) / (1 - m)))
	# Leave headroom for peaks introduced by Vorbis on short, loud replies.
	peak = np.max(np.abs(x), initial=0.0)
	if peak > 0.88: x *= 0.88 / peak
	p = subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(OUT), "-ac", "1", "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "5", GAME + "/voice/%s.ogg" % i], input=x.astype(np.float32).tobytes()); assert p.returncode == 0, i
def trim(a, before=.05, after=.16, squeeze=.75):
	"""Off with the silence at both ends, and no hole in the middle longer than a breath."""
	e = np.sqrt(np.convolve(a ** 2, np.ones(960) / 960, "same")); q = e > max(.006, .03 * e.max()); on = np.flatnonzero(q)
	if not len(on): return a
	a = a[max(0, on[0] - int(before * SR)):on[-1] + int(after * SR)]; q = q[max(0, on[0] - int(before * SR)):on[-1] + int(after * SR)]; out = []; i = 0; most = int(squeeze * SR)
	while i < len(a):
		j = i
		while j < len(a) and q[j] == q[i]: j += 1
		if not q[i] and j - i > most: h = most // 2; f = np.linspace(1, 0, 480); x = np.concatenate([a[i:i + h], a[j - h:j]]).copy(); x[h - 480:h] *= f; x[h:h + 480] *= f[::-1]; out.append(x)
		else: out.append(a[i:j])
		i = j
	a = np.concatenate(out); n = 480; a[:n] *= np.linspace(0, 1, n); a[-n:] *= np.linspace(1, 0, n); return a
def ding():
	t = np.arange(int(SR * .95)) / SR; x = np.zeros_like(t)
	for at, f in ((0, 783.99), (.34, 587.33)): u = np.maximum(0, t - at); x += (t >= at) * np.exp(-u * 5.5) * (np.sin(2 * np.pi * f * u) + .35 * np.sin(4 * np.pi * f * u) * np.exp(-u * 6)) * .3
	return x.astype(np.float32)
def load(k): return sf.read("%s/%s.wav" % (TAKES, k), dtype="float32")[0]
def cut(a, s, e, lead=.03, tail=.06):
	x = a[int(max(0, s - lead) * SR):int((e + tail) * SR)].copy(); n = min(480, len(x) // 3); x[:n] *= np.linspace(0, 1, n); x[-n:] *= np.linspace(1, 0, n); return x
def cut_up(a, al, rng):
	"""How the Repeater says it: the same voice, but every word taken from somewhere else and laid end to end."""
	out = []
	for w, s, e, _ in al: x = cut(a, s, e, .02, .04); x = resample(x, int(len(x) / 2 ** (rng.choice([-1.6, -.8, 0, .7, 1.5]) / 12))).astype(np.float32) * rng.uniform(.75, 1.1); out += [x, np.zeros(int(SR * rng.choice([0, .015, .05, .09])), np.float32)]
	return np.concatenate(out)
GREAT = ("j39", "YOU'RE DOING GREAT")
COPIES = {                                                  # what the Repeater says in chapters 5 and 6: only words he's already said that day, in the wrong order
	"x5": [("j38", "KEPLER"), .38, ("j43", "KEEP LEFT"), .30, ("j43", "KEEP LEFT")],
	"x6": [("j75", "RIGHT"), .42, GREAT, .36, ("j43", "KEEP GOING")],
	"x7": [("j77", "I CAN'T SEE YOU"), .5, ("j77", "I'M"), .02, ("j77", "WORRIED"), .55, ("j77", "COME"), .07, ("j01", "HOME")],
	"x8": [("j79", "LEFT"), .32, ("j43", "LEFT"), .42, GREAT],
	"x9": [("j41", "I'M OKAY")],
	"x10": [("j73", "IT'S ARES"), .46, ("n17", "OPEN THE DOOR")], "x11": [("j41", "I'M OKAY"), .62, ("j47", "I CAN SEE CAMP"), .70, ("j41", "I'M OKAY")],
	"x12": [("n81", "IT'S ME"), .55, ("n99", "EVERYTHING'S FINE"), .62, ("n83", "OPEN THE DOOR")], "x13": [("n99", "GOOD NIGHT EVERYBODY")],
	"x14": [("n17", "OPEN THE DOOR"), .30, ("n17", "AND JUST STAND IN IT")], "x15": [("n81", "IT'S ME"), .50, ("n99", "I'M STILL TALKING")],
	# chapter 7: the ring of helmets, and what it's saving from the living
	"ring1": [("six2", "WHO'S GOT THE GOOD SPOON")], "ring2": [("six4", "I'VE GOT IT")], "ring3": [("six3", "IT'S YOUR MOVE DELACROIX")], "ring4": [("six4", "I'M IN THE HOLD IF ANYBODY WANTS ME")],
	"ring5": [("six6", "IS ANYONE THERE")], "ring6": [("six5", "WE'RE ALL IN HERE")], "ring7": [("six5", "COME AND SIT DOWN")], "ring8": [("six1", "GOODNIGHT EVERYBODY")], "ring9": [("six2", "GOODNIGHT THEN")], "ring10": [("six1", "SOMEBODY SAY IT BACK")],
	"ring11": [("six6", "WE CAN HEAR YOU BOTH SINGING")], "ring12": [("six3", "ALL'S WELL")],
	"ring13": [GREAT], "ring14": [("e02", "I WANT IT ON THE RECORD")], "ring15": [("o10", "FIVE MORE MINUTES")], "ring16": [("u29", "WE HAVE A SPARE")], "ring17": [("q49", "I'M COMING UP")], "ring18": [("q65", "NIGHT")], "ring19": [("q41", "SAY SOMETHING")],
	"c1": [("j60", "THANK YOU FOR CALLING THE FIRST FRONTIER INITIATIVE")], "c2": [("o11", "WONDERFUL WONDERFUL")], "c3": [("o06", "THERE IS NO RISK")], "c4": [("o07", "IS THERE ANYTHING YOU'D LIKE TO SAY TO THE PEOPLE OF EARTH")], "c5": [("o13", "NEXT QUESTION")],
	"c6": [("f65", "MAY I")], "c7": [("f65", "MAY I"), .55, ("six5", "SIT DOWN")], "c8": [("six1", "GOODNIGHT"), .42, ("q68", "GARY")],
	"c9": [("b01", "BOYS AND GIRLS")], "c10": [("b04", "COME ON UP"), .30, ("b04", "THERE'S PLENTY OF ROOM UP HERE")], "c11": [("b18", "YOU'VE BEEN A TERRIFIC CROWD")]}
def copies():
	done = {}
	for x, bits in COPIES.items():
		if ONLY and x not in ONLY and not any(b[0] in ONLY for b in bits if isinstance(b, tuple)): continue
		out = []
		for b in bits:
			if not isinstance(b, tuple): out.append(np.zeros(int(b * SR), np.float32)); continue
			i, words = b[0], b[1].split()
			if i not in done: a = trim(load(best(i, L[i]))); done[i] = (a / max(1e-3, float(np.sqrt((a[np.abs(a) > .02] ** 2).mean()))) * .12, align(a, L[i]["text"]))
			a, al = done[i]; got = [w[0] for w in al]; j = next((n for n in range(len(got)) if got[n:n + len(words)] == words), None)
			if j is None: print("can't find", words, "in", i, got); break
			nxt = al[j + len(words)][1] if j + len(words) < len(al) else 1e9; e = al[j + len(words) - 1][2]
			out.append(cut(a, al[j][1], e, .02, min(.10, max(.02, nxt - e - .01))))
		else: w = ALL[x]["who"]; write(x, np.concatenate(out), {"mood": "cut"}, "tape" if w == "human" else w if w in CHAIN and x.startswith("ring") else "copy"); print("cut", x)
if __name__ == "__main__":
	mp = GAME + "/voice/mouths.json"; M = json.load(open(mp)) if ONLY and os.path.exists(mp) else {}; weak = []; pick = {}
	for i, l in L.items():
		if (ONLY and i not in ONLY) or i in COPIES or i == "arc05": continue
		w = P.base(l["who"]); rng = np.random.default_rng(int.from_bytes(i.encode(), "big") % 2 ** 31)
		if i == "e11":                                     # one number a second, as they do
			a = np.zeros(int(SR * 10.4), np.float32); al = []
			for n, t in enumerate(l["text"].replace(".", "").split()):
				c = [k for k in R if k.startswith("e11-%d@" % n)]; k = max(c, key=lambda k: 4 * R[k]["right"] + R[k]["sure"] + float(np.dot(R[k]["id"], R["REF-control"]["id"])) - abs(np.log2(max(60, R[k]["f0"]) / R["REF-control"]["f0"]))); x = trim(load(k), .02, .06)[:int(SR * .92)]; a[n * SR:n * SR + len(x)] += x / max(1e-3, abs(x).max()) * .6
				al += [(q, s + n, min(e, .9) + n, [(c_, z + n) for c_, z in ls]) for q, s, e, ls in align(x, t)]
			write(i, a, l, w); M[i] = mouth(al, len(a) / SR, l["mood"]); continue
		k = best(i, l)
		if k is None: print("no take of", i); continue
		pick[i] = k; r = R[k]; sc = score(k, l)
		if r["right"] < .9 or sc < -1.2: weak.append((round(sc, 2), i, l["who"], l["text"][:50], r["heard"][:50]))
		a = trim(load(k), squeeze=1.1 if w == "gary" else .75); al = align(a, l["text"])
		if l["who"] == "zebra_copy" and al: a = cut_up(a, al, rng); al = [("AH", n * .2, n * .2 + .12, [("A", n * .2), ("M", n * .2 + .12)]) for n in range(int(len(a) / SR / .2))]
		if i == "m33" and al:                              # "Mission Control, this is Ares Actual. We are down. We are alive. We are not afraid."
			W = al; j = next(n for n in range(len(W) - 3) if [x[0] for x in W[n:n + 4]] == ["THIS", "IS", "ARES", "ACTUAL"])
			write("x2", cut(a, W[j][1], W[j + 3][2], .02, .12), {"mood": "cut"}, "copy")
			we, are, _, af = W[-4:]; write("x1", np.concatenate([cut(a, we[1], are[2], .02, .0), np.zeros(int(.42 * SR), np.float32), cut(a, af[1], af[2], .03, .12)]), {"mood": "cut"}, "copy")
		if i == "y2" and al: j = next(n for n in range(len(al)) if al[n][0] == "ALL" and al[n + 1][0] == "SIX"); write("x3", cut(a, al[j][1], al[j + 1][2], .10, .12), {"mood": "cut"}, "copy")
		if i == "g87" and al: write("x4", cut_up(a, al, rng), {"mood": "cut"}, "copy")
		lead = LEAD.get(i, 0.0); pre = ding() if w == "ship" else np.zeros(int(lead * SR), np.float32); lead = len(pre) / SR; a = np.concatenate([pre, a * (.9 if w == "ship" else 1)]); al = [(q, s + lead, e + lead, [(c, z + lead) for c, z in ls]) for q, s, e, ls in al]
		write(i, a, l, "tape" if w == "human" and l["ch"] == "tape" else w); M[i] = mouth(al, len(a) / SR, l["mood"])
	# The Meridian hears this exact shout nineteen minutes before Ares makes it.
	# Keep separate history IDs. Voice applies the radio filter at playback.
	if "arc51" in pick or "arc05" in ONLY:
		assert L["arc05"]["text"] == L["arc51"]["text"]
		shutil.copyfile(GAME + "/voice/arc51.ogg", GAME + "/voice/arc05.ogg")
		M["arc05"] = M["arc51"]
	copies()
	json.dump({k: M[k] for k in L if k in M}, open(mp, "w"), indent=0, ensure_ascii=False)
	json.dump(pick, open(os.path.join(TAKES, "picked.json"), "w"), indent=0)
	low = sorted((score(k, L[i]), i) for i, k in pick.items()); print("lowest:", ",".join(i for _, i in low[:70]))
	print("mixed", len(pick)); print("weak:", len(weak)); [print("  ", *x, sep=" | ") for x in sorted(weak)[:60]]
