#!/usr/bin/env python3
"""Every sound that isn't a voice, made from arithmetic. python make.py GAME_DIR [only,...]"""
import numpy as np, sys, subprocess, os
from scipy.signal import butter, sosfilt, fftconvolve
GAME = sys.argv[1]; ONLY = sys.argv[2].split(",") if len(sys.argv) > 2 else None; R = 44100; rng = np.random.default_rng(1)
def T(s): return np.arange(int(R * s)) / R
def N(s): return rng.standard_normal(int(R * s))
def bp(x, lo, hi, o=2):
	if lo and hi: return sosfilt(butter(o, [lo, hi], "band", fs=R, output="sos"), x)
	return sosfilt(butter(o, lo or hi, "high" if lo else "low", fs=R, output="sos"), x)
def env(n, a, d, p=1.0): t = np.arange(n) / R; return np.minimum(t / max(a, 1e-4), 1) * np.exp(-np.maximum(t - a, 0) / d) ** p
def pad(*xs):
	n = max(len(x) for x in xs); o = np.zeros(n)
	for x in xs: o[:len(x)] += x
	return o
def at(x, s): return np.concatenate([np.zeros(int(R * s)), x])
def loopable(x, f=1.0): n = int(R * f); w = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(w) + x[-n:] * np.sqrt(1 - w); return y
def room(x, s=1.6, wet=.35, lo=200, hi=5000): ir = bp(N(s) * np.exp(-T(s) * 6.9 / s), lo, hi); ir /= np.sqrt((ir ** 2).sum()); return pad(x, fftconvolve(x, ir)[:len(x) + int(R * s)] * wet)
def sweep(f0, f1, s, shape=1.0): t = T(s); f = f0 * (f1 / f0) ** ((t / s) ** shape); return np.sin(2 * np.pi * np.cumsum(f) / R)
def save(name, x, peak=.8, q=5, stereo=False):
	if ONLY and not any(name.startswith(o) for o in ONLY): return
	x = np.asarray(x); x = x / (np.abs(x).max() + 1e-9) * peak; p = GAME + "/audio/%s.ogg" % name
	subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "2" if x.ndim > 1 else "1", "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", str(q), p], input=x.astype(np.float32).tobytes(), check=True)
os.makedirs(GAME + "/audio", exist_ok=True)
# boots: grit, then the suit around them; and the ship's deck
for i in range(4):
	n = N(.28); g = bp(n, 700, 4200) * env(len(n), .012, .05) * (1 + .8 * np.abs(bp(N(.28), None, 60)) * 9); th = np.sin(2 * np.pi * (62 + i * 4) * T(.28)) * env(len(n), .004, .045); save("step_dust_%d" % i, pad(g * .5, th * .9, at(bp(N(.18), 1500, 6000) * env(int(R * .18), .03, .05) * .18, .09)), .7)
	c = sum(np.sin(2 * np.pi * f * T(.5)) * env(int(R * .5), .001, d) * a for f, d, a in ((118 + i * 5, .06, 1), (337 + i * 9, .05, .35), (791 - i * 17, .035, .2), (1622, .02, .08))); save("step_metal_%d" % i, pad(c, bp(N(.12), 300, 2600) * env(int(R * .12), .002, .03) * .5), .7)
save("land_dust", pad(np.sin(2 * np.pi * 47 * T(.6)) * env(int(R * .6), .004, .12), bp(N(.7), 300, 3200) * env(int(R * .7), .02, .16) * .7)); save("land_metal", room(pad(np.sin(2 * np.pi * 70 * T(.7)) * env(int(R * .7), .003, .14), sum(np.sin(2 * np.pi * f * T(.9)) * env(int(R * .9), .001, .14) * .2 for f in (211, 467, 903))), 1.1, .25))
save("suit_move", bp(N(.35), 900, 5200) * env(int(R * .35), .09, .09) * (1 + .5 * np.sin(2 * np.pi * 23 * T(.35))), .5)
# the radio: opening, and the click that says it was a person
save("click_on", pad(bp(N(.05), 1200, 6000) * env(int(R * .05), .0006, .008), at(bp(N(.14), 900, 4200) * env(int(R * .14), .01, .05) * .35, .02)), .6); save("click", pad(bp(N(.03), 1500, 7000) * env(int(R * .03), .0004, .004), at(bp(N(.10), 1300, 4200) * env(int(R * .10), .002, .022) * .6, .015), at(bp(N(.02), 2500, 8000) * env(int(R * .02), .0003, .003) * .8, .085)), .8)
save("tick", pad(np.sin(2 * np.pi * 2100 * T(.03)) * env(int(R * .03), .0004, .004), bp(N(.02), 2500, 9000) * env(int(R * .02), .0003, .002)), .5); save("button", pad(np.sin(2 * np.pi * 310 * T(.09)) * env(int(R * .09), .001, .016), bp(N(.05), 900, 5200) * env(int(R * .05), .0006, .006), at(bp(N(.05), 700, 3800) * env(int(R * .05), .0006, .005) * .6, .07)), .7)
save("pick", pad(bp(N(.12), 500, 4500) * env(int(R * .12), .003, .02), at(np.sin(2 * np.pi * 523 * T(.25)) * env(int(R * .25), .004, .07) * .3, .04), at(np.sin(2 * np.pi * 784 * T(.4)) * env(int(R * .4), .004, .1) * .3, .11)), .6)
save("air_in", bp(N(1.3), 1200, 7500) * np.sin(np.pi * np.clip(T(1.3) / 1.3, 0, 1)) ** .6 * (1 + .25 * np.sin(2 * np.pi * 9 * T(1.3))), .5)
a = N(3.4); k = np.exp(-T(3.4) * 1.35); save("air_out", bp(a, 250, 9000) * k * np.minimum(T(3.4) / .05, 1) + bp(a, 60, 240) * k * 1.3, .75)
save("hatch", room(pad(sum(np.sin(2 * np.pi * f * T(1.2)) * env(int(R * 1.2), .002, d) * q for f, d, q in ((83, .22, 1), (171, .16, .6), (402, .1, .3), (957, .05, .16))), bp(N(.3), 200, 3000) * env(int(R * .3), .002, .05), at(sweep(140, 74, .9) * np.sin(np.pi * T(.9) / .9) * .25, .45), at(bp(N(.3), 150, 2200) * env(int(R * .3), .002, .06) * .8, 1.25)), 1.2, .22))
save("first_step", pad(np.sin(2 * np.pi * 41 * T(1.6)) * env(int(R * 1.6), .006, .32), bp(N(.8), 350, 2600) * env(int(R * .8), .02, .16) * .45), .8)
# breathing inside a helmet, twice, so it loops
b = np.zeros(int(R * 8.4))
for s, up, d, g in ((.2, 1, 1.5, .8), (2.1, 0, 1.7, 1), (4.4, 1, 1.4, .75), (6.2, 0, 1.75, .95)): n = N(d); w = np.sin(np.pi * T(d) / d) ** 1.4; q = bp(n, 700 if up else 300, 3300 if up else 1500) * w * g + bp(n, 2200, 5200) * w * .22 * g; b[int(s * R):int(s * R) + len(q)] += q
save("breath", b, .6)
w = N(22); m = bp(N(22), None, .5, 1); m = m / np.abs(m).max(); save("wind", loopable(bp(w, 70, 420) * (.6 + .4 * m) + bp(w, 420, 1100) * (.35 + .35 * m) * .25, 2), .5)
n = N(9); cr = (rng.random(len(n)) > .9994) * rng.standard_normal(len(n)); save("static", loopable(bp(n, 500, 5200) * (.7 + .3 * bp(N(9), None, 3, 1) / .02 * .02) + bp(cr, 800, 7000) * 12, .5), .5)
save("listen", room(pad(at(bp(N(.02), 1500, 7000) * env(int(R * .02), .0004, .004), 0), at(sweep(320, 190, 2.4) * np.sin(np.pi * T(2.4) / 2.4) ** 2 * .22, .3), at(sweep(321.7, 193, 2.4) * np.sin(np.pi * T(2.4) / 2.4) ** 2 * .22, .3)), 2.4, .5), .5)
t = T(3.2); f = 92 + 26 * np.sin(2 * np.pi * .7 * t) + 14 * bp(N(3.2), None, 6, 1) / .01 * .01; cr = np.sign(np.sin(2 * np.pi * np.cumsum(f) / R)) * (.5 + .5 * np.sin(2 * np.pi * 17 * t) ** 2); save("creak", room(bp(cr, 180, 2100) * np.sin(np.pi * t / 3.2) ** 1.5 * .7 + np.sin(2 * np.pi * 44 * t) * np.exp(-t * 1.2) * .3, 3.2, .6, 80, 2600), .8)
save("title_hit", room(pad(np.sin(2 * np.pi * np.cumsum(38 + 40 * np.exp(-T(3) * 9)) / R) * env(int(R * 3), .003, .8), bp(N(.4), 80, 1400) * env(int(R * .4), .002, .08) * .8), 3, .4, 60, 2500), .9)
save("caught", pad(bp(N(.9), 100, 5000) * (T(.9) / .9) ** 3 * .8, at(np.sin(2 * np.pi * 36 * T(1.4)) * env(int(R * 1.4), .002, .4), .9), at(bp(N(.2), 200, 4000) * env(int(R * .2), .001, .03), .9)), .95)
save("clunk", pad(sum(np.sin(2 * np.pi * f * T(.2)) * env(int(R * .2), .0008, .025) for f in (420, 987, 1730)) * .3, bp(N(.06), 500, 6000) * env(int(R * .06), .0005, .01)), .7); save("throw", bp(N(.3), 500, 3000) * np.sin(np.pi * T(.3) / .3) ** 2, .35)
save("breaker", room(pad(np.sin(2 * np.pi * 88 * T(.5)) * env(int(R * .5), .001, .08), bp(N(.1), 300, 6000) * env(int(R * .1), .0005, .015), at(np.sin(2 * np.pi * 60 * T(1.6)) * np.minimum(T(1.6) * 3, 1) * np.exp(-T(1.6) * 1.2) * .4, .12), at(np.sign(np.sin(2 * np.pi * 120 * T(1.2))) * np.minimum(T(1.2) * 3, 1) * np.exp(-T(1.2) * 1.8) * .10, .12)), 1.8, .35))
dm = lambda s, f0: bp(np.sign(np.sin(2 * np.pi * np.cumsum(f0 + 5 * np.sin(2 * np.pi * 3 * T(s))) / R)), 60, 900) * np.minimum(T(s) * 6, 1) * np.minimum((s - T(s)) * 5, 1)
save("door", room(pad(dm(2.3, 71) * .5, bp(N(2.3), 200, 1800) * .25 * np.minimum(T(2.3) * 5, 1), at(np.sin(2 * np.pi * 58 * T(.6)) * env(int(R * .6), .002, .1), 2.25), at(bp(N(.15), 200, 3500) * env(int(R * .15), .001, .03), 2.25)), 1.8, .3))
x = dm(13, 52) * .5 + bp(N(13), 150, 1500) * .3; rat = np.zeros(len(x))
for k in range(int(13 * 3.2)): h = bp(N(.07), 300, 3800) * env(int(R * .07), .0008, .012); i = int(k / 3.2 * R + rng.integers(0, 2500)); rat[i:i + len(h)] += h[:len(rat) - i]
save("shutter", room(x + rat * .8, 2.2, .4), .85)
save("slam", room(pad(np.sin(2 * np.pi * np.cumsum(46 + 60 * np.exp(-T(1.2) * 20)) / R) * env(int(R * 1.2), .001, .22), sum(np.sin(2 * np.pi * f * T(1.4)) * env(int(R * 1.4), .001, .2) * .16 for f in (173, 291, 533, 811)), bp(N(.2), 150, 5000) * env(int(R * .2), .0006, .03)), 2.6, .5), .95); save("knock", room(pad(np.sin(2 * np.pi * 96 * T(.5)) * env(int(R * .5), .001, .06), sum(np.sin(2 * np.pi * f * T(.6)) * env(int(R * .6), .001, .08) * .2 for f in (241, 517)), bp(N(.06), 200, 2500) * env(int(R * .06), .0008, .01)), 2.4, .45), .8)
for i in range(3): save("host_step_%d" % i, pad(bp(N(.5), 900, 6500) * env(int(R * .5), .05, .11) * (1 + 1.4 * np.abs(bp(N(.5), None, 40)) * 12) * .35, np.sin(2 * np.pi * (54 + 3 * i) * T(.4)) * env(int(R * .4), .003, .07), at(bp(N(.3), 2500, 9000) * env(int(R * .3), .06, .09) * .18, .16)), .7)
n = N(16); h = sum(np.sin(2 * np.pi * f * T(16) + p) * a for f, p, a in ((58, 0, 1), (116.3, 1, .4), (174.6, 2, .16), (59.1, .5, .6))); save("hum", loopable(h * .5 + bp(n, 40, 260) * 1.2 + bp(n, 1800, 2600) * .035, 2), .5)
d = T(20); dr = sum(np.sin(2 * np.pi * f * d + np.sin(2 * np.pi * v * d) * 2) * a for f, v, a in ((55, .11, 1), (58.3, .07, .8), (82.6, .05, .35), (110.7, .13, .2))); save("drone", loopable(room(dr * (.7 + .3 * np.sin(2 * np.pi * .05 * d)), 2, .3)[:len(d)], 2), .5)
# ---- music: a space-age lounge band, a long way away, on tape
mid = lambda m: 440 * 2 ** ((m - 69) / 12)
def vibes(m, s, v=1): t = T(s); f = mid(m); return (np.sin(2 * np.pi * f * t + 1.6 * np.exp(-t * 7) * np.sin(2 * np.pi * f * 4 * t)) * np.exp(-t * 1.5) * (1 + .22 * np.sin(2 * np.pi * 5.2 * t)) + .12 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 3)) * np.minimum(t * 300, 1) * v
def bass(m, s, v=1): t = T(s); f = mid(m); return bp(np.sin(2 * np.pi * f * t) + .5 * np.sin(4 * np.pi * f * t) * np.exp(-t * 5) + .2 * np.sin(6 * np.pi * f * t) * np.exp(-t * 9), None, 700) * np.minimum(t * 150, 1) * np.exp(-t * 1.1) * v
def strings(m, s, v=1, a=1.4): t = T(s); f = mid(m); x = sum(((f * k * t + p) % 1 - .5) for k, p in ((1, 0), (1.0035, .3), (.9968, .7), (1.0011, .5))); return bp(x, None, 1500, 1) * np.minimum(t / a, 1) * np.minimum((s - t) / min(1.2, s * .4), 1) * .3 * v
def theremin(notes, v=1):
	n = sum(x[1] for x in notes); f = np.concatenate([np.full(int(R * d), mid(m) if m else 0.) for m, d in notes]); g = (f > 0).astype(float); i = np.arange(len(f)); f = np.interp(i, i[f > 0], f[f > 0]); k = np.hanning(int(R * .16)); k /= k.sum(); f = np.exp(fftconvolve(np.log(np.pad(f, len(k) // 2, "edge")), k, "same")[len(k) // 2:len(k) // 2 + len(g)]); g = np.convolve(g, np.ones(2500) / 2500, "same")
	t = i / R; ph = 2 * np.pi * np.cumsum(f * (1 + .011 * np.sin(2 * np.pi * 5.6 * t) * np.minimum(t, 1))) / R; return (np.sin(ph) + .28 * np.sin(2 * ph) + .09 * np.sin(3 * ph)) * g * v
def brass(m, s, v=1, a=.05): t = T(s); f = mid(m); fe = np.minimum(t / a, 1) * (.65 + .35 * np.exp(-t * 3)); ph = 2 * np.pi * np.cumsum(f * (1 + .004 * np.sin(2 * np.pi * 5 * t) * np.minimum(t * 2, 1) - .02 * np.exp(-t * 40))) / R; return sum(np.sin(k * ph) * np.exp(-(k - 1) * (.75 - .42 * fe)) for k in range(1, 11)) * fe * np.minimum((s - t) / .12, 1) * v * .4
def tape(x, wow=.0016):
	n = len(x); i = np.arange(n); w = wow * R * (np.sin(2 * np.pi * .55 * i / R) / (2 * np.pi * .55) + .25 * np.sin(2 * np.pi * 6.1 * i / R) / (2 * np.pi * 6.1)); x = np.interp(i + w * 2.2, i, x); x = bp(bp(x, 90, None), None, 6800, 1); return np.tanh(x * 1.2) + bp(rng.standard_normal(n), 2500, 9000) * .0035
def mix(parts, s): o = np.zeros(int(R * s)); [o.__setitem__(slice(int(R * t), min(len(o), int(R * t) + len(x))), o[int(R * t):min(len(o), int(R * t) + len(x))] + x[:max(0, len(o) - int(R * t))]) for t, x in parts]; return o
def wide(x, s=2.6, wet=.35): L = room(x, s, wet)[:len(x)]; r = room(x, s, wet)[:len(x)]; return np.stack([L, r], 1)
if not ONLY or "music" in ONLY[0]:
	q = 60 / 74; bar = q * 4; ch = [(48, (64, 67, 71, 74)), (45, (60, 64, 67, 71)), (50, (60, 65, 69, 76)), (43, (59, 65, 69, 76)), (48, (64, 67, 71, 74)), (53, (57, 64, 67, 72)), (52, (59, 62, 67, 74)), (43, (59, 63, 65, 68))]; P = []
	for r in range(2):
		for i, (b, c) in enumerate(ch):
			t = (r * 8 + i) * bar; P += [(t, bass(b, bar * .6, .8)), (t + q * 2, bass(b + 7, q * 1.6, .55)), (t + q * 3.5, bass(b + (2 if i % 2 else -1), q * .6, .35))]; P += [(t, strings(m, bar + .8, .16)) for m in c[:3]]
			for k, (o, n) in enumerate(((0, 0), (.66, 1), (1.5, 2), (2.16, 3), (3, 1), (3.66, 2))): P.append((t + o * q + rng.uniform(0, .012), vibes(c[n] + (12 if (k + i) % 5 == 4 else 0), 1.9, .20 * rng.uniform(.7, 1))))
			for k in range(8): P.append((t + (k * .5 + (.16 if k % 2 else 0)) * q, bp(N(.12), 4500, 11000) * env(int(R * .12), .01 if k % 2 else .002, .03) * (.05 if k % 2 else .035)))
	mel = [(None, bar)] + [(76, q * 1.5), (79, q * .5), (83, q * 2), (81, q * 3), (None, q), (77, q * 1.5), (81, q * .5), (84, q * 2), (83, q * 2), (80, q * 2), (79, q * 3), (None, q), (76, q * 2), (72, q * 2), (74, q * 3.5), (None, q * .5), (75, q * 2), (71, q * 2)]; P.append((8 * bar, theremin(mel, .15))); x = mix(P, 16 * bar + 2); x = tape(x); x[:int(2 * R)] += x[-int(2 * R):]; save("music_title", wide(x[:-int(2 * R)]), .7, 4)
	S = 46; P = [(0, strings(36, 20, .5, 6)), (3, strings(55, 17, .35, 6)), (6, strings(62, 14, .3, 5)), (9, strings(67, 14, .25, 5)), (16, strings(41, 15, .5, 5)), (16, strings(60, 14, .3, 5)), (18, strings(64, 12, .28, 5)), (20, strings(69, 12, .25, 5)), (28, strings(48, 17, .5, 5)), (28, strings(59, 16, .3, 5)), (30, strings(66, 14, .26, 5)), (32, strings(74, 13, .2, 5))]; P += [(t, vibes(m, 4, .22)) for t, m in ((8, 86), (9.4, 83), (12.5, 91), (18.5, 84), (20.2, 88), (24, 81), (30, 90), (31.6, 86), (35, 93), (38, 83))]; P.append((13, theremin([(79, 3), (78, 1), (74, 4), (None, 2), (81, 3), (79, 1), (76, 5), (None, 3), (83, 3.5), (81, 1), (78, 5.5)], .09))); save("music_awe", wide(tape(mix(P, S), .001), 3.6, .6), .6, 4)
	# the fanfare that never gets its last note
	S = 24; P = [(0, strings(36, 23, .5, 4)), (.5, strings(43, 22, .4, 4)), (9.6, strings(51, 13, .32, 4)), (9.6, strings(58, 13, .26, 4))]; P += [(t, brass(m, d, v)) for t, m, d, v in ((1.2, 60, .5, .8), (1.75, 60, .24, .7), (2.0, 67, 1.5, .9), (3.6, 65, .5, .8), (4.1, 64, .24, .75), (4.35, 72, 2.0, 1), (6.5, 71, .5, .85), (7.05, 74, .5, .9), (7.6, 79, 2.6, 1))]; P += [(t, brass(m, d, v)) for t, m, d, v in ((2.0, 55, 1.5, .5), (4.35, 60, 2, .5), (4.35, 64, 2, .45), (7.6, 62, 2.6, .5), (7.6, 67, 2.6, .5), (7.6, 71, 2.6, .45))]; save("music_ridge", wide(tape(mix(P, S), .0022), 4.2, .7), .75, 4)
print("done")
