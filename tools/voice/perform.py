#!/usr/bin/env python3
"""Records the script. Each line is spoken several times, in the character's own voice, with a note on how to play it; mix.py picks the best.
A whole session:  script.py (writes the lines), perform.py --takes 2, judge.py (scores them), mix.py (writes the game's files and lists the weak ones),
then perform.py --takes 5 --from 5 --only those, judge.py, mix.py. The voices are in voices/ and were invented by cast.py. An actor's recording with the
same file name in game/voice replaces any line. Needs: pip install voxcpm "torch==2.8.0" "torchaudio==2.8.0" faster-whisper speechbrain praat-parselmouth
python perform.py MODEL_DIR TAKES_DIR [--takes 3] [--only id,who,...] [--from 0]
For a few lines on a shared CPU, try OMP_NUM_THREADS=3 OMP_WAIT_POLICY=PASSIVE and --only id,id,...
Run script.py again after editing dialogue and pass the same IDs to mix.py --only to preserve the other mouth tracks."""
import json, os, re, sys, torch, soundfile as sf
from scipy.signal import resample_poly
HERE = os.path.dirname(os.path.abspath(__file__))
# who they are, in a few words, on every line
SELF = {
	"ares": "big, booming, warm showman's voice", "zebra": "dry, precise, crisp voice", "kepler": "soft, airy, gentle voice", "buttons": "low, gravelly, drowsy voice",
	"reg": "elderly, deep, velvety, composed voice", "nibs": "tiny, squeaky, high-pitched, jittery voice", "gary": "extremely deep, slow, mellow voice", "spokes": "polished broadcaster's voice",
	"reporter": "sharp, clear voice", "control": "level radio voice", "ship": "pleasant artificial announcement voice", "okafor": "low, tired, close voice", "crewman": "tired, shaken, close voice", "human": "weak, trembling voice",
	"marsh": "warm, brisk, husky voice", "pruitt": "deep, steady, fatherly voice", "delacroix": "light, playful, grinning voice",
	"ian": "warm, easygoing, mellow young husband's voice", "shelby": "warm, soft, slightly husky young wife's voice", "ballgame": "folksy, quick, nasal radio sportscaster's voice",
	"mica": "quick, bright, earthy young woman's voice", "sedge": "very old, soft, hooting grandmother's voice", "brass": "gruff, fussy, nasal little old man's voice", "pip": "twitchy, raspy, whispering young man's voice",
	"wmrd": "bright, quick nineteen-twenties radio announcer's voice", "operator": "crisp, polite nineteen-twenties telephone operator's voice"}
# and how this line is played
PLAY = {
	"dazed": "groggy and dazed, coming round slowly, talking to himself", "bright": "big cheerful confidence, upbeat, grinning", "flat": "deadpan, flat, matter-of-fact, unimpressed",
	"patient": "gentle, patient, kindly, talking someone down", "panic": "panicking, very fast, breathless, words tumbling out", "dreamy": "dreamy, slow, wondering, faraway", "calm": "calm, unhurried, dry, faintly amused",
	"sleepy": "half asleep, mumbling, slow, barely awake", "slow": "extremely slow and relaxed, long drawn-out vowels, completely unbothered", "awe": "hushed with wonder, slow, breath taken away", "brave": "formal, sincere, trying hard to sound brave",
	"awake": "suddenly wide awake, quiet, serious, uneasy", "hushed": "hushed, low, uneasy, almost a whisper", "afraid": "frightened, shaky, quiet, voice trembling", "sharp": "sharp, urgent, raised voice",
	"glad": "thrilled, delighted, fast, excited", "shout": "shouting at full volume, projecting across a stadium", "plea": "pleading, desperate, weak, slow, close to tears", "chime": "perky, perfectly even, cheerful recording",
	"smooth": "smooth, reassuring, insincere, media-trained", "whisper": "whispering close to someone's ear", "scream": "screaming in terror, yelling as loud as possible", "control": "clipped, professional, level",
	"tired": "exhausted, low, quiet, steady", "quiet": "quiet, subdued, honest, all the show gone out of the voice"}
SAY = [(r"\bReg\b", "Redge"), (r"\bNibses\b", "Nibzes"), (r"\bT minus\b", "tee minus"), (r"\bMm\b", "Mmm"), (r"Uh\b", "uh")]
def spoken(t):
	for a, b in SAY: t = re.sub(a, b, t)
	return t
def base(w): return {"zebra_copy": "zebra", "ares_copy": "ares"}.get(w, w)
SLOWLY = "b09 b10 b11 b12 b13 b14 b15 b16 b17 b18 a59 a60 a61 a62 a63 a64 a81 a86 a87 a97 f41 f46 f53 f73".split()             # the ones where he, or she, is finding the words
def script():
	L = json.load(open(os.path.join(HERE, "../../game/data/lines.json"))); return {k: dict(v, slow=k in SLOWLY) for k, v in L.items() if "cut_from" not in v}
def direction(v): return "(%s, %s%s)" % (SELF[base(v["who"])], PLAY[v["mood"]], ", speaking slowly, with pauses, finding the words" if v.get("slow") else "")
if __name__ == "__main__":
	import engine as E
	path, out = sys.argv[1:3]; arg = lambda n, d: sys.argv[sys.argv.index(n) + 1] if n in sys.argv else d
	N, only, first = int(arg("--takes", 3)), arg("--only", ""), int(arg("--from", 0)); only = only.split(",") if only else []
	os.makedirs(out, exist_ok=True); L = script()
	if only:
		L = {k: x for k, x in L.items() if k in only or x["who"] in only}
		if not L: sys.exit("No matching lines or characters")
	refs = {}; v = E.vae(path)
	for w in {base(x["who"]) for x in L.values()}:
		a, sr = sf.read(os.path.join(HERE, "voices", w + ".ogg"), dtype="float32"); refs[w] = E.notes(v, resample_poly(a, v.sr_in, sr))
	del v; rows = []
	for k, x in L.items():
		n = len(x["text"].split()); w = base(x["who"])
		for t in range(first, first + N + (1 if n <= 3 else 0)):
			f = "%s@%d" % (k, t)
			if k != "e11" and not os.path.exists("%s/%s.pt" % (out, f)): rows.append((n * (2.0 if w == "gary" else 1.0), f, {"text": direction(x) + spoken(x["text"]), "ref": refs[w], "most": int(16 + n * (7 if w == "gary" else 3.6))}))
	if not only or "e11" in only or "control" in only:       # the countdown, a number at a time
		for i, w in enumerate("Ten Nine Eight Seven Six Five Four Three Two One".split()):
			for t in range(first, first + 4):
				if not os.path.exists("%s/e11-%d@%d.pt" % (out, i, t)): rows.append((1, "e11-%d@%d" % (i, t), {"text": "(level radio voice, clipped, counting down)%s." % w, "ref": refs["control"], "most": 9}))
	rows.sort(key=lambda r: r[0]); s = E.Speaker(path); B = int(arg("--batch", 20)); print(len(rows), "takes", flush=True)
	import time; t0 = time.time(); limit = float(arg("--minutes", 1e9)) * 60
	for b in range(0, len(rows), B):
		if time.time() - t0 > limit: print("stopping at", b, "of", len(rows), "- run it again to go on"); sys.exit()
		for (_, f, _), z in zip(rows[b:b + B], s.say([r[2] for r in rows[b:b + B]], cfg=2.0, seed=int.from_bytes(rows[b][1].encode(), 'big') % 2 ** 31)): torch.save(z, "%s/%s.pt" % (out, f))
		print(min(b+B, len(rows)), "/", len(rows), flush=True)
	print("PERFORMED", flush=True)
