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
# ---- the press conference and the launch
n = N(14); m = bp(N(14), None, 2.2, 1); m /= np.abs(m).max(); save("rumble", loopable(np.tanh((bp(n, 22, 90) * 3 + bp(n, 90, 420) * .8 + bp(N(14), 420, 2600) * .16) * (.75 + .25 * m) * 1.6), 1.5), .8)
t = T(9); x = bp(N(9), 24, 160) * np.minimum(t / 2.2, 1) ** 2 * 2 + bp(N(9), 160, 3000) * np.minimum(t / 3.0, 1) ** 3 * .5 + sweep(24, 58, 9) * np.minimum(t / 4, 1) * .5; x *= np.minimum((9 - t) / 2.5, 1); save("ignition", np.tanh(x * 1.4), .9)
save("cutoff", room(pad(np.sin(2 * np.pi * np.cumsum(52 + 60 * np.exp(-T(1.6) * 12)) / R) * env(int(R * 1.6), .002, .3), bp(N(.5), 100, 2200) * env(int(R * .5), .002, .09), at(sum(np.sin(2 * np.pi * f * T(1.2)) * env(int(R * 1.2), .001, .14) * .2 for f in (211, 347, 612)), .28)), 2.4, .4, 80, 3000), .9)
# a room full of people trying to be quiet
def mur(s, k):
	o = np.zeros(int(R * s))
	for i in range(k):
		f0 = rng.uniform(95, 210); tt = T(s); syl = np.clip(bp(N(s), 1.2, 6, 1) / .004, 0, None); syl = np.clip(syl / (np.percentile(syl, 97) + 1e-9), 0, 1) ** 1.5; v = np.sign(np.sin(2 * np.pi * np.cumsum(f0 * (1 + .06 * np.sin(2 * np.pi * rng.uniform(.3, .9) * tt + i))) / R)); f1, f2 = rng.uniform(380, 720), rng.uniform(1000, 1900); o += (bp(v, f1 * .8, f1 * 1.25) + .4 * bp(v, f2 * .85, f2 * 1.15)) * syl * rng.uniform(.3, 1)
	return o
save("murmur", loopable(room(mur(13, 16), 1.6, .8)[:int(13 * R)], 1.5), .5, 4)
def pop(s=.5): return pad(bp(N(.05), 700, 9000) * env(int(R * .05), .0004, .008), at(sweep(2600, 7800, s) * np.sin(np.pi * T(s) / s) ** .5 * .035, .03), np.sin(2 * np.pi * 170 * T(.06)) * env(int(R * .06), .0005, .012) * .5)
for i in range(3): save("flash_%d" % i, room(pad(pop(.5 + .15 * i), at(bp(N(.03), 1200, 6000) * env(int(R * .03), .0004, .005) * .7, .09)), .8, .25), .7)
save("feedback", (np.sin(2 * np.pi * 2350 * T(1.1)) + .4 * np.sin(2 * np.pi * 3126 * T(1.1))) * np.minimum(T(1.1) / .35, 1) ** 2 * np.minimum((1.1 - T(1.1)) / .06, 1), .35)
save("blink", bp(N(.16), 200, 1400) * np.sin(np.pi * T(.16) / .16) ** 2, .3)
# paper, leaves and a door that shouldn't have been asked
for i in range(3): s_ = .32 + .05 * i; save("page_%d" % i, bp(N(s_), 1500, 9000) * np.sin(np.pi * T(s_) / s_) ** 1.5 * (1 + 1.6 * np.abs(bp(N(s_), None, 60)) * 14), .45)
save("burst", room(pad(np.sin(2 * np.pi * np.cumsum(60 + 130 * np.exp(-T(1) * 14)) / R) * env(int(R), .001, .2), bp(N(.3), 200, 5000) * env(int(R * .3), .0008, .05) * 1.2, at(bp(N(2.6), 1400, 8000) * env(int(R * 2.6), .12, .75) * .6, .06), at(sum(np.sin(2 * np.pi * f * T(.9)) * env(int(R * .9), .001, .12) * .2 for f in (260, 431, 877)), .22)), 1.5, .3), .9)
for i in range(3): save("leaves_%d" % i, bp(N(.42), 1800, 9000) * np.sin(np.pi * T(.42) / .42) ** 1.2 * (.5 + 1.5 * (np.abs(bp(N(.42), None, 34)) * 16)), .4)
save("choke", pad(dm(2.6, 88) * np.exp(-T(2.6) * .7) * .5, bp(N(2.6), 300, 2400) * np.exp(-T(2.6) * 1.1) * .4) * (1 + .7 * np.sin(2 * np.pi * np.cumsum(14 * np.exp(-T(2.6) * .8)) / R)), .7)
save("power_down", room(pad(sum(np.sin(2 * np.pi * np.cumsum(f * np.exp(-T(2.4) * 1.5)) / R) * a for f, a in ((220, .6), (331, .3), (110, .8))) * np.minimum((2.4 - T(2.4)) / .8, 1), bp(N(.1), 300, 4000) * env(int(R * .1), .0006, .015)), 1.6, .3), .75)
save("power_up", room(pad(sum(np.sin(2 * np.pi * np.cumsum(f * (1 - .75 * np.exp(-T(2.6) * 2.2))) / R) * a for f, a in ((110, .8), (165, .4), (220, .35))) * np.minimum(T(2.6) * 4, 1) * np.minimum((2.6 - T(2.6)) / 1.4, 1), at(bp(N(1.6), 200, 3000) * np.sin(np.pi * T(1.6) / 1.6) * .5, .6)), 1.6, .3), .75)
save("switch", pad(sum(np.sin(2 * np.pi * f * T(.12)) * env(int(R * .12), .0008, .014) for f in (260, 640, 1480)) * .5, bp(N(.05), 600, 7000) * env(int(R * .05), .0004, .008)), .7)
g = np.zeros(int(R * 2.4))
for i in range(26): h = sweep(rng.uniform(150, 320), rng.uniform(380, 760), .07) * np.sin(np.pi * T(.07) / .07); k = int(R * (.2 + i * .078)); g[k:k + len(h)] += h * rng.uniform(.3, 1)
save("coffee", pad(g, bp(N(2.4), 1500, 6000) * np.minimum(T(2.4), 1) * np.minimum((2.4 - T(2.4)) * 2, 1) * .3), .6)
save("horn", room(sum(bp(np.sign(np.sin(2 * np.pi * f * T(1.1))), 200, 3200) for f in (311, 370)) * np.minimum(T(1.1) * 40, 1) * np.minimum((1.1 - T(1.1)) * 14, 1), 1.0, .3), .8)
save("alarm", loopable(np.concatenate([pad(np.sin(2 * np.pi * 740 * T(.36)) + .4 * np.sin(2 * np.pi * 1480 * T(.36))) * np.minimum(T(.36) * 60, 1) * np.minimum((.36 - T(.36)) * 30, 1), np.zeros(int(R * .28))] * 6 + [np.zeros(int(R * .1))]), .05), .4)
save("flip", pad(bp(N(.05), 900, 6000) * env(int(R * .05), .0005, .006), at(bp(N(.05), 500, 3800) * env(int(R * .05), .0004, .009), .06)), .6)
t = T(9); x = np.tanh((bp(N(9), 30, 200) * 3 + bp(N(9), 200, 4200) * .9) * (.25 + .75 * (t / 9) ** 2) * 1.5) * np.minimum(t * 2, 1); save("entry", x * np.minimum((9 - t) * 20, 1), .85)
save("crash", room(pad(np.sin(2 * np.pi * np.cumsum(28 + 70 * np.exp(-T(3) * 9)) / R) * env(int(R * 3), .001, .6) * 1.4, bp(N(1.8), 60, 5000) * env(int(R * 1.8), .001, .3), *[at(sum(np.sin(2 * np.pi * f * T(1.2)) * env(int(R * 1.2), .001, .15) for f in rng.uniform(150, 1400, 4)) * .22, d) for d in (.35, .7, 1.05, 1.7, 2.3)], at(bp(N(3.5), 500, 6000) * env(int(R * 3.5), .3, 1.1) * .25, .8)), 3, .4, 60, 3500), .95)
save("strain", room(bp(np.sign(np.sin(2 * np.pi * np.cumsum(46 + 9 * np.sin(2 * np.pi * .6 * T(2.2)) + 3 * bp(N(2.2), None, 7, 1) / .01) / R)), 120, 1500) * np.sin(np.pi * T(2.2) / 2.2) ** 1.5 * (.4 + .6 * np.sin(2 * np.pi * 21 * T(2.2)) ** 2), 1.2, .35), .5)
save("purr", loopable(bp(np.sign(np.sin(2 * np.pi * 31 * T(8))) * (.5 + .5 * np.sin(2 * np.pi * .31 * T(8)) ** 2), 60, 500) + bp(N(8), 90, 700) * .3, 1), .3, 3)
if not ONLY or "music" in ONLY[0] or "music2" in ONLY:
	# a newsreel that's very sure of itself
	q = 60 / 118; snare = lambda v=1: pad(bp(N(.16), 1200, 8000) * env(int(R * .16), .0008, .035), np.sin(2 * np.pi * 190 * T(.1)) * env(int(R * .1), .001, .02) * .6) * v; P = []
	for k, (m, d) in enumerate(((67, 1), (67, .5), (67, .5), (72, 2), (76, 1), (74, .5), (72, .5), (79, 3), (None, 1), (77, 1), (76, .5), (74, .5), (76, 1.5), (72, .5), (74, 1), (71, 1), (72, 4))):
		b = sum(x[1] for x in ((67, 1), (67, .5), (67, .5), (72, 2), (76, 1), (74, .5), (72, .5), (79, 3), (None, 1), (77, 1), (76, .5), (74, .5), (76, 1.5), (72, .5), (74, 1), (71, 1), (72, 4))[:k]) * q
		if m: P += [(b, brass(m, d * q * .95, .30)), (b, brass(m - (5 if m in (72, 67) else 4), d * q * .95, .18)), (b, brass(m - 12, d * q * .95, .20))]
	for b in range(20): P += [(b * q, snare(.16)), (b * q + q * .5, snare(.07))] + ([(b * q + q * .75, snare(.08))] if b % 2 else []); P += [(b * q, bass([48, 43][b % 2] if b < 12 else [43, 50][b % 2] if b < 16 else 48, q * .8, .5))]
	save("music_news", wide(tape(mix(P, 11.5), .003), 1.4, .25), .7, 4)
	# weightless: one chord that never has to land
	S = 48; P = [(0, strings(43, 26, .34, 7)), (2, strings(57, 24, .28, 7)), (4, strings(62, 22, .26, 6)), (6, strings(66, 20, .22, 6)), (22, strings(48, 25, .34, 6)), (22, strings(60, 25, .26, 6)), (24, strings(64, 22, .26, 6)), (26, strings(71, 20, .2, 6))]; P += [(t, vibes(m, 5, .2)) for t, m in ((3, 78), (4.6, 81), (6.2, 85), (10, 90), (13, 86), (14.6, 83), (19, 78), (23, 84), (24.8, 88), (26.6, 91), (31, 95), (34, 91), (38, 86), (41, 79))]; P.append((9, theremin([(74, 4), (78, 2), (81, 5), (None, 2), (79, 3), (76, 6), (None, 2), (83, 4), (79, 2), (76, 6)], .075))); save("music_orbit", wide(tape(mix(P, S)), 3.4, .5), .65, 4)
	# hour seven: nobody's there
	S = 40; P = [(0, strings(31, 38, .5, 9)), (3, strings(37, 34, .3, 9)), (9, strings(55, 28, .16, 9)), (14, strings(56, 24, .15, 9)), (20, strings(67, 18, .10, 8))]; P += [(k * 1.0, bp(N(.03), 1800, 6000) * env(int(R * .03), .0004, .004) * .035) for k in range(38)]; P += [(t, vibes(m, 5, .10)) for t, m in ((6, 67), (12, 68), (19, 61), (27, 68), (33, 60))]; save("music_seven", wide(tape(mix(P, S)), 3.6, .55), .55, 4)
# ---- inside the Providence
for i in range(4): x = sum(np.sin(2 * np.pi * f * T(.7)) * env(int(R * .7), .0015, d) * a for f, d, a in ((94 + i * 7, .11, 1), (211 - i * 6, .08, .45), (468 + i * 21, .05, .16), (1130, .02, .05))); save("step_duct_%d" % i, room(pad(x, bp(N(.1), 300, 2200) * env(int(R * .1), .001, .012) * .5), 1.1, .5, 120, 1800), .6)
save("land_duct", room(pad(np.sin(2 * np.pi * 61 * T(.9)) * env(int(R * .9), .003, .16), sum(np.sin(2 * np.pi * f * T(1)) * env(int(R), .002, .14) * .2 for f in (137, 262, 419))), 1.4, .5, 80, 1800), .8)
n = N(7); w = .55 + .45 * np.sin(2 * np.pi * 11.5 * T(7)); save("fan", loopable(bp(n, 60, 700) * w + bp(np.sign(np.sin(2 * np.pi * 57.5 * T(7))), 50, 400) * .25 * w + bp(n, 700, 2600) * .12 * w, 1), .5)
save("fan_jam", room(pad(*[at(bp(N(.07), 300, 4000) * env(int(R * .07), .0006, .012), k * .043 * (1 + k * .06)) * (1 - k / 22) for k in range(20)], at(dm(1.1, 74) * np.exp(-T(1.1) * 2.6) * .7, .1), at(np.sin(2 * np.pi * 64 * T(.6)) * env(int(R * .6), .002, .1), 1.45)), 1.2, .35), .8)
save("shred", room(pad(*[at(bp(N(.06), 900, 8000) * env(int(R * .06), .0004, .01) * rng.uniform(.4, 1), .03 + k * .037) for k in range(22)]), .9, .3), .7)
save("chute", pad(bp(N(.9), 120, 2600) * np.minimum(T(.9) / .06, 1) * np.exp(-np.maximum(T(.9) - .06, 0) * 5) * 1.2, at(bp(N(1.6), 300, 1800) * (.4 + .6 * np.abs(np.sin(2 * np.pi * 5.5 * T(1.6)))) * np.exp(-T(1.6) * 1.4) * .5, .1)), .7)
for i in range(3): save("cloth_%d" % i, bp(N(.4), 250, 3200) * np.sin(np.pi * T(.4) / .4) ** 1.3 * (.4 + 1.3 * np.abs(bp(N(.4), None, 22)) * 18), .5)
save("latch", room(pad(sum(np.sin(2 * np.pi * f * T(1)) * env(int(R), .0015, d) * a for f, d, a in ((71, .16, 1), (188, .1, .5), (503, .05, .25), (1290, .02, .12))), at(dm(.9, 63) * .35, .06), at(np.sin(2 * np.pi * 49 * T(1.2)) * env(int(R * 1.2), .002, .2) * 1.2, .92), at(bp(N(.14), 200, 3600) * env(int(R * .14), .0008, .02), .92)), 2, .4), .9)
save("grille", room(pad(bp(np.sign(np.sin(2 * np.pi * np.cumsum(210 + 160 * T(.7)) / R)), 300, 2400) * np.sin(np.pi * T(.7) / .7) ** 2 * .3, at(sum(np.sin(2 * np.pi * f * T(.6)) * env(int(R * .6), .001, .07) for f in (173, 388, 702)) * .4, .62)), 1.2, .4), .6)
n = N(6); save("torch", loopable(bp(n, 1500, 9500) * (.7 + .3 * np.abs(bp(N(6), None, 30)) * 14) + bp((rng.random(len(n)) > .9985) * rng.standard_normal(len(n)), 600, 9000) * 7, .6), .45)
t = T(4.2); save("rounds", wide(pad(sum(np.sin(2 * np.pi * f * (1 + .003 * np.sin(2 * np.pi * .4 * t + k)) * t) * (t / 4.2) ** 1.6 * a for k, (f, a) in enumerate(((196, .5), (233, .4), (293.7, .35), (392, .2)))) * np.minimum((4.2 - t) / .25, 1), bp(N(4.2), 1500, 7000) * (t / 4.2) ** 2.4 * .35 * np.minimum((4.2 - t) / .2, 1)), 2.6, .5) if "wide" in globals() else np.zeros(100), .6)
t = T(2.6); save("dust_fall", bp(N(2.6), 800, 7500) * np.exp(-t * 1.9) * np.minimum(t / .03, 1), .4)
save("vital", np.sin(2 * np.pi * 880 * T(.09)) * env(int(R * .09), .003, .025), .3); save("count", pad(np.sin(2 * np.pi * 587 * T(.3)) * env(int(R * .3), .003, .07), at(np.sin(2 * np.pi * 880 * T(.3)) * env(int(R * .3), .003, .06) * .5, .05)), .35)
if not ONLY or "music" in ONLY[0]:
	S = 64; P = [(0, strings(33, 34, .4, 9)), (10, strings(40, 28, .22, 9)), (30, strings(32, 33, .4, 9)), (38, strings(39, 25, .22, 9)), (20, strings(64, 22, .08, 8)), (44, strings(63, 19, .08, 8))]; P += [(t, vibes(m, 5, v)) for t, m, v in ((5, 76, .10), (6.4, 71, .08), (15, 77, .10), (16.4, 71, .08), (27, 64, .10), (36, 75, .10), (37.4, 70, .08), (47, 76, .08), (56, 63, .10))]; x = tape(mix(P, S), .0024); x[:int(3 * R)] += x[-int(3 * R):] * np.linspace(1, 0, int(3 * R)); save("music_quarters", wide(x[:-int(3 * R)], 3.6, .55), .5, 4)
	# after the letter: the title's tune, with most of it missing
	S = 72; P = [(0, strings(38, 30, .34, 9)), (6, strings(45, 26, .2, 9)), (26, strings(34, 26, .32, 9)), (32, strings(41, 24, .2, 9)), (50, strings(33, 21, .32, 8)), (54, strings(40, 17, .2, 8)), (12, strings(65, 18, .09, 8)), (38, strings(62, 16, .09, 8))]; P += [(t, vibes(m, 6, v)) for t, m, v in ((4, 76, .13), (7, 79, .10), (11, 83, .12), (30, 76, .12), (33, 79, .10), (52, 76, .10))]; P.append((15, theremin([(81, 5), (None, 9), (77, 3), (81, 5), (None, 8), (76, 4), (72, 5), (None, 4), (74, 7)], .05))); x = tape(mix(P, S), .0024); x[:int(3 * R)] += x[-int(3 * R):] * np.linspace(1, 0, int(3 * R)); save("music_apart", wide(x[:-int(3 * R)], 4.0, .6), .5, 4)
	# up the mesa: open, unhurried, always one step from settling
	S = 92; P = [(t, strings(m, d, v, 7)) for t, m, d, v in ((0, 38, 26, .34), (2, 57, 24, .2), (4, 64, 22, .16), (23, 43, 25, .32), (24, 59, 23, .2), (26, 66, 21, .15), (46, 40, 25, .32), (47, 59, 23, .2), (49, 67, 21, .15), (69, 45, 22, .32), (70, 57, 21, .2), (72, 64, 19, .16))]; tune = (74, 78, 81, 85, 83, 78, 76, 81); P += [(3 + i * 5.6 + (i % 3) * .7, vibes(tune[i % 8] + (12 if i % 5 == 4 else 0), 7, .15 - .03 * (i % 3))) for i in range(15)]; P += [(3.35 + i * 5.6 + (i % 3) * .7, vibes(tune[(i + 2) % 8] - 12, 7, .08)) for i in range(15)]; P.append((30, theremin([(81, 5), (78, 3), (85, 7), (None, 6), (83, 4), (81, 3), (76, 7)], .05))); x = tape(mix(P, S), .0022); n = int(4 * R); x[:n] += x[-n:] * np.linspace(1, 0, n); save("music_climb", wide(x[:-n], 4.5, .6), .5, 4)
	# and then you look left
	S = 58; P = [(t, strings(m, d, v, 5)) for t, m, d, v in ((0, 38, 20, .5), (.6, 45, 19, .4), (1.4, 57, 18, .34), (2.4, 62, 17, .3), (3.6, 66, 16, .26), (5, 69, 15, .22), (17, 43, 20, .5), (17.4, 50, 19, .4), (18, 59, 19, .32), (18.8, 62, 18, .28), (20, 66, 17, .26), (22, 71, 14, .2), (35, 38, 20, .5), (35.5, 45, 19, .4), (36, 57, 19, .3), (37, 64, 17, .26), (38, 66, 17, .22), (40, 73, 13, .16))]; P += [(t, vibes(m, 7, v)) for t, m, v in ((5.5, 81, .2), (7, 85, .18), (8.8, 86, .2), (22.5, 83, .18), (24, 86, .18), (26, 90, .16), (41, 85, .16), (43, 81, .14), (46, 78, .12))]; P.append((9, theremin([(78, 3), (81, 5), (None, 1), (83, 2.5), (86, 7), (None, 3), (85, 3), (81, 8)], .08))); save("music_left", wide(tape(mix(P, S), .0022), 5.0, .65), .62, 5)
	# seven lamps
	S = 34; P = [(t, strings(m, d, v, 4)) for t, m, d, v in ((0, 41, 14, .42), (.2, 53, 14, .3), (.5, 57, 13, .28), (.8, 60, 13, .26), (12, 46, 14, .4), (12.2, 53, 14, .3), (12.5, 58, 13, .28), (12.8, 62, 13, .24), (23, 41, 11, .4), (23.2, 53, 11, .3), (23.5, 60, 10, .26), (23.8, 65, 10, .24))]; P += [(t, vibes(m, 5, v)) for t, m, v in ((1.5, 72, .2), (2.4, 76, .18), (3.4, 77, .2), (5.6, 81, .18), (13, 74, .18), (14.2, 77, .18), (15.6, 82, .18), (24, 77, .16), (25.6, 81, .14))]; save("music_home", wide(tape(mix(P, S), .0022), 3.2, .5), .58, 5)
	# a fanfare for survivors. It stops one note short
	q = 60 / 92; P = [(0, strings(48, 15, .3, 2)), (0, strings(55, 15, .26, 2)), (0, strings(64, 15, .22, 2)), (7, strings(53, 9, .26, 2)), (7, strings(69, 9, .16, 2))]; b = 1.2
	for m, d in ((60, .5), (64, .5), (67, 2), (67, .5), (69, .5), (72, 2), (71, .5), (72, .5), (74, 1.5), (76, .5), (77, 3)): P += [(b, brass(m, d * q * .96, .30)), (b, brass(m - 5, d * q * .96, .17)), (b, brass(m - 12, d * q * .96, .17))]; b += d * q
	save("music_survivors", wide(tape(mix(P, 16), .003), 2.6, .4), .65, 4)
# ---- chapter 5: spoons, a printer, a dune and a storm
n = N(18); m = bp(N(18), None, .7, 1); m /= np.abs(m).max(); g = bp(N(18), None, 3.5, 1); g /= np.abs(g).max(); save("storm", loopable(np.tanh((bp(n, 34, 150) * 2.6 + bp(n, 150, 620) * (.9 + .5 * m) + bp(N(18), 620, 2400) * (.22 + .22 * g) + bp(N(18), 2400, 7500) * (.10 + .12 * np.abs(g))) * (.8 + .35 * m) * 1.5), 2.5), .8)
x = np.zeros(int(R * 16)); q = np.random.default_rng(12)
for t in np.concatenate([c + np.cumsum(q.exponential(.16, 7)) for c in (.4, 3.1, 4.6, 7.9, 10.2, 12.8)]):
	f = q.choice([1870, 2140, 2390, 2810, 3180, 3560]) * q.uniform(.995, 1.005); a = q.uniform(.15, 1); y = sum(np.sin(2 * np.pi * f * k * T(1.5)) * np.exp(-T(1.5) * d) * w for k, d, w in ((1, 5, 1), (2.73, 9, .5), (5.2, 16, .25))) * a; i = int(t * R); y = y[:max(0, len(x) - i)]; x[i:i + len(y)] += y
save("spoons", loopable(x, .8), .5)
n = N(6); save("slide", loopable(np.tanh((bp(n, 60, 260) * 1.6 + bp(n, 500, 5200) * .8 * (1 + .35 * bp(N(6), None, 14, 1) / .03 * .03) + bp((rng.random(len(n)) > .997) * rng.standard_normal(len(n)), 600, 5000) * 6) * 1.3), .6), .7)
x = np.zeros(int(R * 2.6))
for r in range(3):
	for k in range(22):
		if (r, k) > (2, 9): break
		i = int(R * (.1 + r * .78 + k * .027)); y = (bp(N(.02), 1400, 7000) + .4 * np.sin(2 * np.pi * 320 * T(.02))) * env(int(R * .02), .001, .004); x[i:i + len(y)] += y * (.6 + .4 * ((k * 7 + r) % 3 > 0))
	y = np.sin(2 * np.pi * 95 * T(.12) + 3 * np.sin(2 * np.pi * 48 * T(.12))) * env(int(R * .12), .01, .05) * .5; i = int(R * (.1 + r * .78 + .63)); x[i:i + len(y)] += y[:max(0, len(x) - i)]
save("printer", room(pad(x, at(bp(N(.5), 700, 3500) * env(int(R * .5), .05, .12) * .5, 2.05)), .5, .15), .7)
# ---- chapter 6: sand, a palm on a window, dinner, and a list
x = np.zeros(int(R * 9)); q = np.random.default_rng(31)
for w in range(4):                                                   # four of them, none of them in step
	t0, beat = q.uniform(0, 1), q.uniform(.92, 1.22)
	for k in range(9):
		i = int(R * (t0 + k * beat + q.uniform(-.05, .05))); y = pad(bp(N(.55), 260, 2100) * np.sin(np.pi * T(.55) / .55) ** 1.4 * (.6 + .5 * np.abs(bp(N(.55), None, 40)) * 9), at(np.sin(2 * np.pi * 52 * T(.3)) * env(int(R * .3), .02, .06) * .8, .10)) * q.uniform(.4, 1) * (.5 + .16 * w); y = y[:max(0, len(x) - i)]; x[i:i + len(y)] += y
save("sandwalk", loopable(x, .8), .6)
save("palm", room(pad(np.sin(2 * np.pi * np.cumsum(118 * np.exp(-T(.5) * 3) + 52) / R) * env(int(R * .5), .003, .07), bp(N(.2), 300, 2600) * env(int(R * .2), .002, .025) * .5, at(bp(np.sin(2 * np.pi * np.cumsum(860 + 90 * np.sin(2 * np.pi * 7 * T(1.1)) - 260 * T(1.1)) / R + 2 * np.sin(2 * np.pi * 61 * T(1.1))), 500, 3400) * np.sin(np.pi * T(1.1) / 1.1) ** 2 * .06, .75)), .7, .3, 90, 3000), .85)
if not ONLY or "music" in ONLY[0]:
	# dinner: a trio in the next room that nobody's told to stop
	S = 96; q = 60 / 76; P = []; ch = ((53, 57, 60, 64), (50, 57, 60, 65), (55, 58, 62, 65), (48, 58, 62, 64), (53, 57, 60, 64), (57, 61, 64, 67), (58, 62, 65, 69), (48, 58, 60, 64)); tune = ((2, 77), (2.67, 76), (4, 72), (10, 74), (10.67, 72), (12, 69), (17, 70), (18, 74), (18.67, 77), (20, 76), (26, 74), (26.67, 72), (28, 67), (33, 69), (34, 72), (34.67, 76), (36, 77), (42, 79), (42.67, 77), (44, 76), (50, 74), (50.67, 77), (52, 81), (57, 79), (58, 76), (60, 72))
	for r in range(2):
		for k, c in enumerate(ch):
			t = (r * 32 + k * 4) * q * 1.0; P += [(t, strings(c[0] - 12 + 12, 4.6 * q, .10, 1.2)), (t, bass(c[0] - 12, 1.8 * q, .42)), (t + 2 * q, bass(c[0] - 12 + (7 if k % 2 else 12), 1.5 * q, .34))]; P += [(t + (1 + .02 * j) * q, vibes(n_, 2.4, .10)) for j, n_ in enumerate(c[1:])] + [(t + (2.67 + .02 * j) * q, vibes(n_, 2.0, .07)) for j, n_ in enumerate(c[1:])]
			P += [(t + b * q, bp(N(.16), 2600, 9000) * env(int(R * .16), .02, .04) * v) for b, v in ((0, .05), (1, .09), (1.67, .04), (2, .05), (3, .09), (3.67, .04))]
	P += [(b * q, vibes(m, 3.4, .22)) for b, m in tune] + [((32 + b) * q + .02, vibes(m + (12 if b > 40 else 0), 3.4, .13)) for b, m in tune if b < 30]; save("music_den", wide(tape(mix(P, 55), .003), 1.8, .35), .5, 4)
	# somebody very small, being very brave: one finger, and the chord turns up late
	S = 88; q = 1.35; P = []; tune = (76, 74, 72, 67, 69, 72, 76, 74, 72, 71, 67, 64, 65, 69, 72, 76, 79, 77, 76, 72, 74, 71, 67, 72, 76, 74, 72, 67, 69, 72, 74, 76, 77, 76, 72, 69, 67, 71, 74, 72, 72, 72)
	P += [(1 + i * q + (.18 if i % 4 == 3 else 0), vibes(m, 6, .20 - .05 * (i % 2))) for i, m in enumerate(tune)]
	P += [(t, strings(m, d, v, 5)) for t, m, d, v in ((7, 48, 14, .22), (9, 55, 13, .15), (19, 45, 13, .22), (21, 57, 12, .14), (31, 41, 13, .24), (32, 57, 13, .15), (33, 60, 12, .12), (43, 43, 13, .24), (44, 59, 12, .15), (45, 62, 12, .12), (54, 48, 20, .30), (55, 55, 19, .22), (56, 64, 18, .18), (58, 67, 16, .14), (70, 41, 16, .22), (72, 60, 14, .14))]; save("music_list", wide(tape(mix(P, S), .003), 3.0, .5), .5, 4)
# ---- chapter 7: wings, and a wire
for i in range(3):
	s_ = .62; t = T(s_); d = np.sin(np.pi * np.clip((t - .10) / .38, 0, 1)) ** 1.6; u = np.sin(np.pi * np.clip(t / .22, 0, 1)) ** 2 * .3
	x = bp(N(s_), 45, 210 + 25 * i) * d * 3.2 + bp(N(s_), 210, 900) * d * .8 + bp(N(s_), 1400, 6500) * (d * .16 + u * .20) * (1 + 1.2 * np.abs(bp(N(s_), None, 70)) * 14); save("flap_%d" % i, x, .8)
save("feathers", bp(N(.9), 1300, 8000) * np.sin(np.pi * T(.9) / .9) ** 1.3 * (.35 + 1.6 * np.abs(bp(N(.9), None, 26)) * 18) + bp(N(.9), 200, 900) * np.sin(np.pi * T(.9) / .9) ** 2 * .4, .5)
if not ONLY or "music7" in ONLY:
	# what it's like to have the room. In three, because wings are
	q = 60 / 138; bar = q * 3; ch = [(38, (62, 66, 69, 74)), (43, (62, 67, 71, 74)), (45, (61, 64, 69, 76)), (38, (62, 66, 69, 78)), (47, (62, 66, 71, 74)), (43, (59, 62, 67, 74)), (40, (59, 64, 67, 71)), (45, (61, 64, 67, 73))]; P = []; form = [("i", 1), ("a", 1), ("b", 1), ("a2", 1), ("c", 1), ("a3", 1), ("e", 1)]; tn = 0
	def arp(c, t, v, up=0): return [(t + k * q * .5 + rng.uniform(0, .008), vibes(c[[0, 1, 2, 3, 2, 1][k]] + up, 1.5, v * (1.15 if k == 0 else rng.uniform(.75, 1)))) for k in range(6)]
	tune = [[(74, 3), (78, 2), (76, 1)], [(74, 4), (71, 2)], [(73, 3), (76, 2), (81, 1)], [(78, 6)], [(83, 3), (81, 2), (78, 1)], [(79, 4), (74, 2)], [(76, 3), (79, 2), (78, 1)], [(76, 6)]]
	horn_ = [[(62, 3), (66, 3)], [(67, 4), (66, 1), (64, 1)], [(64, 3), (69, 3)], [(66, 6)], [(71, 3), (69, 3)], [(67, 4), (62, 2)], [(64, 3), (67, 3)], [(69, 6)]]
	for name, _ in form:
		for i, (b, c) in enumerate(ch):
			for h in range(2):
				t = tn + (i * 2 + h) * bar
				if name != "e": P += arp(c, t, {"i": .10 + .010 * i, "c": .20}.get(name, .17), 12 if h and i % 2 else 0)
				if name not in ("i", "c"): P += [(t, bass(b, bar * .8, .75)), (t + q * 2, bass(b + 7, q * .9, .32))]
				if name in ("a2", "a3", "b"): P += [(t + q * k, bp(N(.10), 5000, 12000) * env(int(R * .10), .003, .022) * (.055 if k == 0 else .03)) for k in range(3)]
			t = tn + i * 2 * bar; P += [(t, strings(m, 2 * bar + .9, {"i": .05 + .02 * i, "c": .22, "e": .22}.get(name, .19), .5)) for m in c[:3]]; P.append((t, strings(b + 12, 2 * bar + .9, .26, .4)))
			if name in ("a", "a2", "a3"):
				k = 0
				for m, d in tune[i]: P.append((t + k * q, strings(m, d * q + .5, .46 if name != "a" else .36, .16))); P += [(t + k * q, strings(m + 12, d * q + .5, .20, .2))] if name == "a3" else []; k += d
			if name in ("b", "a3"):
				k = 0
				for m, d in horn_[i]: P.append((t + k * q, brass(m, d * q * .97, .62 if name == "b" else .5))); k += d
		if name == "c": mel = [(None, bar)] + [(m + 12, d * bar / 3) for m, d in ((66, 6), (69, 3), (67, 3), (66, 6), (64, 6), (62, 6), (66, 3), (69, 3), (71, 6), (69, 9))]; P.append((tn, theremin(mel, .13)))
		if name == "e": P += [(tn + 14 * bar, strings(m, 9, .26, 1.5)) for m in (50, 57, 62, 66, 69, 74)] + [(tn + 14 * bar + k * .22, vibes(m, 5, .20)) for k, m in enumerate((62, 66, 69, 74, 78, 81, 86))]
		tn += 16 * bar
	x = mix(P, tn + 8); x[-int(R * 4):] *= np.linspace(1, 0, int(R * 4)) ** 1.5; save("music_flight", wide(x, 3.2, .42), .72, 4, True)
	# four minutes, at Gary speed. One foot, and in its own time the other
	S = 262; P = []; st = 60 / 40; ch = [(33, (57, 60, 64)), (33, (57, 60, 64)), (29, (57, 60, 65)), (29, (57, 62, 65)), (36, (55, 60, 64)), (31, (55, 59, 62)), (33, (57, 60, 64)), (28, (56, 59, 64))]; n = int(S / (st * 4))
	for b in range(n):
		t = b * st * 4; r, c = ch[b % 8]; k = b * st * 4 / S; ring_ = np.exp(-((t - 122) / 16) ** 2); end = np.clip((t - 190) / 60, 0, 1)
		if end > .25: r, c = [(36, (60, 64, 67)), (41, (60, 65, 69)), (43, (59, 62, 67)), (36, (60, 64, 72))][b % 4]
		P += [(t, bass(r, 2.6, .85 * (1 - ring_ * .8))), (t + st * 2, bass(r + (7 if b % 2 else 0), 2.2, .5 * (1 - ring_ * .8)))]
		P += [(t + st * (1 + 2 * j) + rng.uniform(0, .02), pad(np.sin(2 * np.pi * 62 * T(.2)) * env(int(R * .2), .003, .04) * .5, bp(N(.12), 300, 1500) * env(int(R * .12), .004, .03) * .12) * (1 - ring_)) for j in range(2)]
		if b > 3 and ring_ < .6: P.append((t + st * [0, 1.5, .5, 2.5][b % 4], vibes(c[b % 3] + 12, 4.5, .15 + .06 * end)))
		if b % 2 == 0 and b > 5: P += [(t, strings(m, st * 8 + 1.5, (.10 + .10 * k + .16 * end) * (1 - .6 * ring_), 3.0)) for m in c]
		if end > .3 and b % 2 == 0: P += [(t, strings(c[(b // 2) % 3] + 12, st * 8 + 1, .30 * end, 2.0)), (t, brass(c[0], st * 7, .22 * end, .6))]
	P.append((40, theremin([(69, st * 3), (None, st), (72, st * 2), (71, st * 2), (69, st * 6), (None, st * 2)], .05))); P.append((156, theremin([(69, st * 2), (72, st * 2), (76, st * 4), (74, st * 2), (72, st * 6)], .06)))
	x = mix(P, S); x[-int(R * 6):] *= np.linspace(1, 0, int(R * 6)); save("music_walk", wide(tape(x), 3.0, .40), .62, 4, True)
