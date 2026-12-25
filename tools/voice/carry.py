#!/usr/bin/env python3
"""A word on its own comes out like a word on its own. So for the very short lines the actor says something first, to have a reason for saying it,
and then only the line is kept. python carry.py MODEL_DIR TAKES_DIR [--takes 8] [--from 60]   (then judge.py and mix.py as usual)"""
import os, sys, numpy as np, torch, soundfile as sf
import perform as P
CARRY = {"u66": "Theirs has one more word than ours, and I can read it from here.", "q17": "Look at that! I'm doing it!", "m13": "My seat is on fire, and that's fine.", "q14": "Now, what's this one doing here?",
	"e10": "Are we making it now? All right.", "e34": "Thank you. The following item is now on.", "e42": "Hello? Can you hear us?", "j25": "Kepler, slow down.", "j64": "It says never?", "j66": "They stopped?", "j69": "I won't say anything else.",
	"j41": "You don't need to worry about me.", "u86": "Would you look at that.", "u05": "The half is there for a reason.", "j20": "You like sunsets, Gary?", "n16": "Don't put it away, Zebra.", "o08": "Is this one on?", "g05": "Somebody slept. Who slept?",
	"u44": "Three, two, one!", "s03": "Please stand by.", "v05": "You asked if it was a good one.", "v14": "That's a kind thing to say.", "v02": "I can see that you did.",
	"a81": "You heard that? Well, it's true.", "a85": "You're frightened? All right.", "a66": "Wait a minute. Listen.", "a67": "Something clicked?", "a89": "Number twenty?", "f61": "Am I still here?", "f63": "The good spoon?", "f67": "May you sit down?", "f60": "Well, hello there.", "a59": "You wrote it down.", "a72": "I know that thumb.",
	"f75": "Did you hear that?", "a24": "It's going up.", "a46": "Hold on. Listen.", "a31": "Somebody's here.", "a15": "That's not nerves, Reg."}
if __name__ == "__main__":
	import engine as E
	path, out = sys.argv[1:3]; arg = lambda n, d: sys.argv[sys.argv.index(n) + 1] if n in sys.argv else d; N, first = int(arg("--takes", 6)), int(arg("--from", 60)); tmp = out + "/carry"; os.makedirs(tmp, exist_ok=True)
	from scipy.signal import resample_poly
	L = P.script(); v = E.vae(path); refs = {}; rows = []
	for i in CARRY:
		w = P.base(L[i]["who"])
		if w not in refs: a, sr = sf.read(os.path.join(P.HERE, "voices", w + ".ogg"), dtype="float32"); refs[w] = E.notes(v, resample_poly(a, v.sr_in, sr))
		t = P.spoken(CARRY[i] + " " + L[i]["text"]); n = len(t.split())
		for k in range(first, first + N):
			f = "%s@%d" % (i, k)
			if not os.path.exists("%s/%s.pt" % (tmp, f)): rows.append((n, f, {"text": P.direction(L[i]) + t, "ref": refs[w], "most": int(18 + n * (7 if w == "gary" else 3.8))}))
	rows.sort(key=lambda r: r[0]); B = int(arg("--batch", 10)); print(len(rows), "takes", flush=True)
	if rows:
		s = E.Speaker(path)
		for b in range(0, len(rows), B):
			for (_, f, _), z in zip(rows[b:b + B], s.say([r[2] for r in rows[b:b + B]], cfg=2.0, seed=int.from_bytes(rows[b][1].encode(), "big") % 2 ** 31)): torch.save(z, "%s/%s.pt" % (tmp, f))
			print(b, "/", len(rows), flush=True)
		del s
	print("CARRIED", flush=True)
