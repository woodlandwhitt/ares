#!/usr/bin/env python3
"""The other half of carry.py: turn those into sound, find where the line itself starts, and keep only that. python carrycut.py MODEL_DIR TAKES_DIR"""
import glob, os, sys
path, takes = sys.argv[1:3]
import numpy as np, torch, soundfile as sf, torchaudio, re
from scipy.signal import resample_poly
import engine as E, perform as P, carry as C
AL = torchaudio.pipelines.WAV2VEC2_ASR_BASE_960H; CTC = AL.get_model().eval(); LAB = {c: i for i, c in enumerate(AL.get_labels())}; L = P.script(); v = E.vae(path); n = 0
letters = lambda t: re.sub(r"[^A-Z' ]", "", t.upper().replace("-", " ")).split()
for f in sorted(glob.glob(takes + "/carry/*.pt")):
	k = os.path.basename(f)[:-3]; i = k.split("@")[0]
	if os.path.exists("%s/%s.wav" % (takes, k)): continue
	a = np.asarray(E.sound(v, torch.load(f)), np.float32); sr = v.sr_out; x = torch.from_numpy(resample_poly(a, 16000, sr).astype(np.float32))[None]
	with torch.inference_mode(): e = torch.log_softmax(CTC(x)[0], -1)
	pre, ws = letters(C.CARRY[i]), letters(C.CARRY[i] + " " + L[i]["text"]); t = [LAB[c] for c in "|".join(ws)]
	if e.shape[1] < len(t) + 4: continue
	p, sc = torchaudio.functional.forced_align(e, torch.tensor([t]), blank=0); sp = torchaudio.functional.merge_tokens(p[0], sc[0].exp()); h = x.shape[1] / 16000 / e.shape[1]; j = len("|".join(pre)); end, start = sp[j - 1].end * h, sp[j + 1].start * h
	env = np.sqrt(np.convolve(a ** 2, np.ones(int(sr * .02)) / int(sr * .02), "same")); s, q = int(max(0, end - .02) * sr), int((start + .02) * sr)
	if q - s < sr * .05: continue                      # said in one breath: there's nowhere to cut
	m = s + int(np.argmin(env[s:q])); b = a[m:].copy(); r = int(.012 * sr); b[:r] *= np.linspace(0, 1, r)
	sf.write("%s/%s.wav" % (takes, k), b, sr); open("%s/%s.pt" % (takes, k), "w").close(); n += 1
print("cut", n)
