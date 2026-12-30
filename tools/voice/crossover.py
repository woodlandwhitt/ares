#!/usr/bin/env python3
"""Off the Dial's voices: every line whose id starts "xo", into game/voice/<id>.ogg, with its lip-sync in game/voice/mouths.json.

WMRD's announcer is the same man Ashfall: Meridian has on the air: Piper (MIT) with its LibriTTS voice (CC BY 4.0, from
the Piper GitHub release v0.0.2), speaker 288, read for mood from his words, through Ashfall's own WMRD filter, a carbon
microphone and an AM set (Ashfall's tools/voice/gen.py). xo70 to xo81 are Ashfall's own recordings of him, copied over.
The Exchange's operator is voiced the way Ashfall's later people are (its kgen.py): Kokoro (82M, Apache 2.0,
github.com/thewh1teagle/kokoro-onnx), two of its voices blended.

The crew should be voiced like the rest of ARES, by perform.py, judge.py and mix.py with VoxCPM2:
    perform.py MODEL TAKES --only xo01,xo02,...    then judge.py and mix.py --only the same ids
That model downloads from huggingface.co. Where it can't be reached, this gives each of the crew a stand-in: a Kokoro
voice chosen for them, brought to their own pitch (measured from their reference in voices/), at their own pace.
Pass --meridian-only to leave the crew's files alone once they've been done properly.

    python3 crossover.py KOKORO_DIR [--libritts PIPER_VOICE_DIR] [--only id,id] [--meridian-only]
Needs: pip install kokoro-onnx soundfile scipy, and ffmpeg."""
import json, os, re, subprocess, sys, io
import numpy as np, soundfile as sf
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "../../game")
SR_OUT = 32000
KDIR = sys.argv[1]
arg = lambda n, d="": sys.argv[sys.argv.index(n) + 1] if n in sys.argv else d
ONLY = [x for x in arg("--only").split(",") if x]
MERIDIAN_ONLY = "--meridian-only" in sys.argv
# [first voice, second, how much of the first, pace, language, the pitch to bring it to (Hz, 0 = leave it), filter]
CAST = {
	"wmrd": ["am_adam", "am_michael", 0.6, 1.06, "en-us", 0, "highpass=f=380,lowpass=f=2900,acrusher=bits=11:mix=0.2,aecho=0.8:0.5:18:0.15,volume=1.5"],
	"operator": ["af_bella", "bf_emma", 0.55, 1.0, "en-us", 0, "highpass=f=420,lowpass=f=3100,acrusher=bits=12:mix=0.12"],
	# the crew's stand-ins, pitched from voices/<who>.ogg
	"ares": ["am_onyx", "am_michael", 0.55, 0.96, "en-us", 128, "equalizer=f=130:t=q:w=0.9:g=2.5"],
	"buttons": ["bm_lewis", "bm_george", 0.6, 0.86, "en-gb", 110, "equalizer=f=200:t=q:w=1:g=1.5"],
	"gary": ["am_onyx", "am_fenrir", 0.7, 0.74, "en-us", 82, "equalizer=f=95:t=q:w=1:g=3"],
	"kepler": ["af_nicole", "af_sky", 0.6, 0.9, "en-us", 198, ""],
	"nibs": ["af_sky", "am_puck", 0.7, 1.12, "en-us", 360, ""],
	"zebra": ["bf_emma", "bf_isabella", 0.6, 1.0, "en-gb", 181, ""],
	"reg": ["bm_george", "bm_fable", 0.6, 0.86, "en-gb", 116, "equalizer=f=160:t=q:w=1:g=1.5"]}
PACE = {"panic": 1.25, "glad": 1.1, "bright": 1.05, "shout": 1.0, "sharp": 1.06, "slow": 0.8, "sleepy": 0.88, "dreamy": 0.9, "awe": 0.9, "tired": 0.9, "quiet": 0.95, "whisper": 0.95, "hushed": 0.95, "calm": 0.97}
LOUD = {"shout": 1.2, "hushed": .8, "whisper": .72, "afraid": .88, "quiet": .82, "awe": .85, "sleepy": .9, "tired": .88, "sharp": 1.1}
MASTER = "highpass=f=60,acompressor=threshold=-22dB:ratio=2:attack=8:release=160,loudnorm=I=-17:TP=-1.5:LRA=11"
SAY = [(r"\bReg\b", "Redge"), (r"\bWMRD\b", "W M R D"), (r"\bOkafor\b", "Oh-KAH-for"), (r"\bMeridian\b", "Meridian")]
L = json.load(open(os.path.join(GAME, "data/lines.json")))
COPIED = ["xo%d" % n for n in range(70, 82)]          # Ashfall's own WMRD recordings: not voiced here
LIBRITTS = arg("--libritts")
# Ashfall's announcer: the tenth-lowest of LibriTTS's men by pitch (its f0.json), at 0.92, and how gen.py reads a mood
WMRD_SPEAKER = 288
AF_MOODS = {"angry": [0.9, 0.86, "asetrate=22050*1.03,aresample=22050,atempo=0.971,volume=1.3"], "afraid": [0.87, 0.9, "asetrate=22050*1.045,aresample=22050,atempo=0.957,vibrato=f=6.5:d=0.1"],
	"sad": [1.13, 0.6, "asetrate=22050*0.965,aresample=22050,atempo=1.036,volume=0.85"], "glad": [0.95, 0.8, "asetrate=22050*1.035,aresample=22050,atempo=0.966"], "wry": [1.0, 0.78, ""], "calm": [1.0, 0.72, ""]}
AF_CUES = {"angry": r"\b(damn|hell|get out|back off|kill|shut up|idiot|fool|enough|liar)\b", "afraid": r"\b(please|help me|scared|afraid|hide)\b",
	"sad": r"\b(sorry|died|dead|gone|lost|alone|tears)\b", "glad": r"\b(ha(ha)*|great|wonderful|thank you|thanks|glad|welcome|lovely|brilliant|beautiful)\b", "wry": r"\b(of course|naturally|figures|funny|joke)\b"}
def af_mood(t):
	low = t.lower(); score = {m: len(re.findall(rx, low)) for m, rx in AF_CUES.items()}
	score["angry"] += t.count("!") * 0.6 if score["glad"] == 0 else 0
	best = max(score, key=lambda m: score[m]); return best if score[best] >= 1 else "calm"
_piper = None
def piper_wmrd(text):
	"""The announcer as Ashfall makes him, at 22,050 a second."""
	global _piper
	import wave
	from piper import PiperVoice, SynthesisConfig
	if _piper is None: _piper = PiperVoice.load(os.path.join(LIBRITTS, "en-us-libritts-high.onnx"))
	md = AF_MOODS[af_mood(text)]; buf = io.BytesIO()
	with wave.open(buf, "wb") as w:
		_piper.synthesize_wav(text, w, syn_config=SynthesisConfig(speaker_id=WMRD_SPEAKER, length_scale=0.92 * md[0], noise_scale=md[1], noise_w_scale=0.85))
	a, sr = sf.read(io.BytesIO(buf.getvalue()), dtype="float32")
	return a, sr, [f for f in (md[2], CAST["wmrd"][6]) if f]
IDS = [k for k in L if k.startswith("xo") and k not in COPIED and (not ONLY or k in ONLY) and not (MERIDIAN_ONLY and L[k]["who"] not in ("wmrd", "operator"))]

def f0(a, sr):
	"""The middle of how high a recording's voice is, by autocorrelation."""
	a = a - a.mean(); fr = int(sr * 0.04); hop = int(sr * 0.01); out = []
	for i in range(0, len(a) - fr, hop):
		x = a[i:i + fr] * np.hanning(fr)
		if np.sqrt((x ** 2).mean()) < 0.01: continue
		c = np.correlate(x, x, "full")[fr - 1:]
		lo, hi = int(sr / 500), int(sr / 55)
		k = lo + int(np.argmax(c[lo:hi]))
		if c[k] > 0.35 * c[0]: out.append(sr / k)
	return float(np.median(out)) if out else 0.0

# ---- the lip-sync: the letters said, spread over where the sound is, the way mix.py writes it --------------------------------
SHAPES = [("TH", "T"), ("SH", "S"), ("CH", "S"), ("PH", "F"), ("CK", "K"), ("NG", "K"), ("OO", "W"), ("OU", "A"), ("OW", "O"), ("EE", "I"), ("EA", "I"), ("AI", "E"), ("AY", "E"), ("AW", "O"), ("ER", "R"), ("IR", "R"), ("UR", "R"), ("QU", "W"), ("WH", "W")]
ONE = dict(zip("ABCDEFGHIJKLMNOPQRSTUVWXYZ", "AMKTEFK-ASKLMTOMKRSTAFWSIS"))
def shapes(word):
	out = []; i = 0; w = word
	while i < len(w):
		two = w[i:i + 2]; sh = dict(SHAPES).get(two)
		if sh: out.append(sh); i += 2; continue
		if w[i] == "E" and i == len(w) - 1 and len(w) > 2: i += 1; continue
		if w[i] in ONE and ONE[w[i]] != "-": out.append(ONE[w[i]])
		i += 1
	return out or ["A"]
def mouth(a, sr, text, mood):
	words = re.sub(r"[^A-Z' ]", "", text.upper().replace("-", " ")).split()
	e = np.sqrt(np.convolve(a ** 2, np.ones(int(sr * 0.02)) / int(sr * 0.02), "same"))
	on = e > max(0.006, 0.08 * e.max())
	# the stretches of sound, longest gaps between them are between words
	segs = []; i = 0; n = len(on)
	while i < n:
		if on[i]:
			j = i
			while j < n and on[j]: j += 1
			if j - i > sr * 0.04: segs.append([i / sr, j / sr])
			i = j
		else: i += 1
	if not segs: return mood[0]
	total = sum(b - a_ for a_, b in segs); want = [len(w) + 1 for w in words]; letters = float(sum(want))
	ev = []; t_seg = 0; pos = segs[0][0]; used = 0.0
	def place(d):
		"""d seconds of speech further on, as a time in the recording."""
		nonlocal t_seg, pos, used
		while t_seg < len(segs):
			a_, b = segs[t_seg]; left = b - pos
			if d <= left + 1e-6: pos += d; return pos
			d -= left; t_seg += 1
			if t_seg < len(segs): pos = segs[t_seg][0]
		return segs[-1][1]
	for w, k in zip(words, want):
		dur = total * k / letters; sh = shapes(w); start = pos if t_seg < len(segs) else segs[-1][1]
		step = dur * (len(w) / float(k)) / max(1, len(sh))
		for s in sh: ev.append((start, s)); start = place(step)
		end = place(dur / float(k)); ev.append((end, "-"))
	ev.sort(key=lambda x: x[0]); secs = len(a) / sr; s = mood[0]; out = []; t0 = 0.0; cur = "-"
	for t, sh in ev + [(secs, "-")]:
		t = max(t0, t - .04)
		if t > t0: out.append([cur, t - t0]); t0 = t
		cur = sh
	carry = 0.0
	for sh, d in out:
		cs = d * 100 + carry; k = int(round(cs)); carry = cs - k
		while k > 0: st = min(k, 90); s += sh + chr(35 + st); k -= st
	return s

def run(af, a, sr, rate_out=None):
	args = ["ffmpeg", "-loglevel", "error", "-f", "f32le", "-ar", str(sr), "-ac", "1", "-i", "pipe:0", "-af", af, "-ac", "1", "-ar", str(rate_out or sr), "-f", "f32le", "-"]
	p = subprocess.run(args, input=a.astype(np.float32).tobytes(), capture_output=True)
	assert p.returncode == 0, p.stderr.decode()[:400]
	return np.frombuffer(p.stdout, np.float32).copy()

if __name__ == "__main__":
	from kokoro_onnx import Kokoro
	kk = Kokoro(os.path.join(KDIR, "kokoro-v1.0.onnx"), os.path.join(KDIR, "voices-v1.0.bin"))
	styles = {}
	mp = os.path.join(GAME, "voice/mouths.json"); M = json.load(open(mp))
	report = {}
	for k in IDS:
		l = L[k]; who = l["who"]; c = CAST[who]
		key = (c[0], c[1], c[2])
		if key not in styles: styles[key] = kk.get_voice_style(c[0]) * c[2] + kk.get_voice_style(c[1]) * (1 - c[2])
		t = l["text"]
		for x, y in SAY: t = re.sub(x, y, t)
		chain = []
		if who == "wmrd" and LIBRITTS:
			audio, sr, chain = piper_wmrd(l["text"])
		else:
			speed = max(0.6, min(1.45, c[3] * PACE.get(l["mood"], 1.0)))
			audio, sr = kk.create(t, voice=styles[key], speed=speed, lang=c[4])
			audio = np.asarray(audio, np.float32)
		if c[5]:
			now = f0(audio, sr); ratio = c[5] / now if now > 0 else 1.0
			ratio = float(np.clip(ratio, 0.55, 2.2))
			if abs(np.log2(ratio)) > 0.03:
				tempo = 1.0 / ratio
				steps = "atempo=%.4f" % tempo if tempo >= 0.5 else "atempo=%.4f,atempo=%.4f" % (tempo ** 0.5, tempo ** 0.5)
				chain.append("asetrate=%d,aresample=%d,%s" % (int(sr * ratio), sr, steps))
			report[k] = (round(now), c[5])
		if c[6] and not (who == "wmrd" and LIBRITTS): chain.append(c[6])
		chain.append(MASTER)
		chain.append("volume=%.2f" % LOUD.get(l["mood"], 1.0))
		x = run(",".join(chain), audio, sr, SR_OUT)
		# a little air at each end, and nothing louder than the rest of the game's voices
		pad = np.zeros(int(SR_OUT * 0.06), np.float32); x = np.concatenate([pad, x, pad])
		peak = float(np.max(np.abs(x), initial=0.0))
		if peak > 0.88: x *= 0.88 / peak
		out = os.path.join(GAME, "voice/%s.ogg" % k)
		p = subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR_OUT), "-ac", "1", "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "5", out], input=x.tobytes())
		assert p.returncode == 0, k
		M[k] = mouth(x, SR_OUT, l["text"], l["mood"])
		print(k, who, "%.1fs" % (len(x) / SR_OUT), report.get(k, ""), flush=True)
	# in the script's order, as mix.py keeps it
	json.dump({k: M[k] for k in L if k in M}, open(mp, "w"), indent=0, ensure_ascii=False)
	print("voiced", len(IDS))
