#!/usr/bin/env python3
"""Has a speech recogniser listen to every line and lists the ones it heard differently. python check.py GAME_DIR   (pip install faster-whisper)"""
import json, re, sys, difflib, numpy as np, soundfile as sf
from scipy.signal import resample_poly
from faster_whisper import WhisperModel
def wav(p): a, r = sf.read(p, dtype='float32'); return resample_poly(a, 2, 3).astype(np.float32) if r == 24000 else a
G = sys.argv[1]; L = json.load(open(G + "/data/lines.json")); m = WhisperModel("small.en", device="cpu", compute_type="int8", cpu_threads=2); W = lambda t: re.sub(r"[^a-z0-9 ]", "", t.lower().replace("-", " ")).split(); tot = ok = 0; bad = []
for k, v in L.items():
	seg, _ = m.transcribe(wav("%s/voice/%s.ogg" % (G, k)), beam_size=3, initial_prompt="Commander Ares, Zebra, Nibs, Kepler, Reg, Buttons, Gary, Pruitt."); h = " ".join(s.text for s in seg).strip(); a, b = W(v["text"]), W(h); s = difflib.SequenceMatcher(None, a, b); n = sum(x.size for x in s.get_matching_blocks()); tot += len(a); ok += n
	if n < len(a) - max(0, len(a) // 9): bad.append((n / len(a), k, v["text"], h))
print("%.1f%% of words heard right" % (100 * ok / tot)); [print("%.2f %s | %s | %s" % b) for b in sorted(bad)[:24]]
