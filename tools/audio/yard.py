#!/usr/bin/env python3
"""The sounds of a backyard in the summer, and of something very large going up a long way away. python yard.py GAME_DIR [only,...]"""
import sys, os
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "make.py")).read()
exec(compile(src.split("# boots:")[0], "make.py", "exec"))
i = src.index("def vibes("); i = src.rfind("\nmid", 0, i); exec(compile(src[i:src.index('if not ONLY or "music" in ONLY[0]:')], "make.py", "exec"))
rng = np.random.default_rng(56); TAU = 2 * np.pi
def loop2(s, make, f=3.0): L, Rr = make(s + f), make(s + f); return np.stack([loopable(L, f), loopable(Rr, f)], 1)
# crickets: three or four of them near, a field of them not, and one frog with something on his mind
def cricket(s, f, rate, per, on, gap):
	x = np.zeros(int(R * s)); t = rng.uniform(0, .5); one = np.sin(TAU * f * T(per * .62)) * np.sin(np.pi * T(per * .62) / (per * .62)) ** 1.2
	while t < s - 1:
		for k in range(on + int(rng.integers(-1, 2))):
			j = int((t + k * per) * R)
			if j + len(one) < len(x): x[j:j + len(one)] += one * rng.uniform(.8, 1)
		t += rate + rng.uniform(0, gap)
	return x
def night(s):
	x = np.zeros(int(R * s))
	for f, rate, per, on, gap, v in ((4350, .62, .034, 4, .10, .30), (4720, .74, .031, 5, .16, .20), (3980, 1.05, .040, 7, .5, .14), (5230, .55, .026, 3, .08, .10)): x += cricket(s, f, rate, per, on, gap)[:len(x)] * v * rng.uniform(.5, 1.1)
	t = T(s); field = bp(N(s), 4300, 6100) * (.55 + .45 * np.sin(TAU * 11.7 * t + 2 * np.sin(TAU * .13 * t))) * .055; air = bp(N(s), 60, 380) * .05 + bp(N(s), 900, 2600) * .010; return x * .5 + field + air
save("air_yard", loop2(26, night), .5, 5, True)
for i in range(4): n = N(.26); save("step_grass_%d" % i, pad(bp(n, 900, 5200) * env(len(n), .018, .045) * (1 + .9 * np.abs(bp(N(.26), None, 70)) * 9) * .7, np.sin(TAU * (74 + 5 * i) * T(.2)) * env(int(R * .2), .004, .028) * .45), .55)
save("land_grass", pad(np.sin(TAU * 66 * T(.4)) * env(int(R * .4), .004, .06), bp(N(.5), 700, 4600) * env(int(R * .5), .014, .09) * .7), .7)
for i in range(4): save("step_wood_%d" % i, room(pad(sum(np.sin(TAU * f * T(.3)) * env(int(R * .3), .0015, d) * a for f, d, a in ((112 + 7 * i, .045, 1), (236 + 11 * i, .03, .5), (518, .016, .18))), bp(N(.08), 500, 3200) * env(int(R * .08), .001, .012) * .5), .5, .12), .6)
save("land_wood", room(pad(np.sin(TAU * 92 * T(.5)) * env(int(R * .5), .002, .09), bp(N(.2), 200, 2600) * env(int(R * .2), .002, .03)), .6, .15), .75)
# a very big voice, for the size of him: up, over, and a crack in the middle of it
def mew(s, f0, top, end, crack):
	t = T(s); u = t / s; f = np.where(u < .32, f0 + (top - f0) * np.sin(np.pi / 2 * u / .32), top + (end - top) * ((u - .32) / .68) ** 1.25); f *= 1 + .018 * np.sin(TAU * 7.5 * t) * np.minimum(u * 2, 1); f *= np.where((u > crack) & (u < crack + .07), 1.42, 1.0)
	ph = TAU * np.cumsum(f) / R; src_ = sum(np.sin(k * ph) / k ** .9 for k in range(1, 16)) + bp(N(s), 900, 5200) * .5 * (1 + .6 * np.sin(ph)); o = np.zeros(len(t)); mo = np.sin(np.pi * np.clip(u * 1.05, 0, 1)) ** .7
	for fa, fb, bw, g in ((520, 980, 170, 1.0), (1500, 1900, 260, .75), (2950, 3150, 420, .40)):          # the mouth opens, and shuts
		for lo_, hi_, w in ((fa, fa, 1 - mo), (fb, fb, mo)): o += bp(src_, max(80, lo_ - bw), hi_ + bw) * w * g
	return o * np.minimum(t / .03, 1) * np.minimum((s - t) / .10, 1)
for i, a in enumerate(((.62, 430, 760, 380, .52), (.80, 390, 690, 330, .40), (.50, 480, 850, 460, .60))): save("mew_%d" % i, room(mew(*a), .7, .10, 300, 5000), .62)
# the noise, when it's finished walking: a push, then tearing canvas a mile wide, and it goes on
s = 34; t = T(s); lvl = np.minimum(t / .10, 1) * (np.exp(-t * .085) * .92 + .08) * np.minimum((s - t) / 8, 1); L = []
cr = np.abs(bp(N(s), 5, 28, 1)); cr = (cr / np.percentile(cr, 99)) ** 2.2
for ch in range(2):
	lo = bp(N(s), 18, 58) * 2.6 + bp(N(s), 45, 130) * 1.5; mid_ = bp(N(s), 120, 620) * (.35 + .85 * cr) * .95; hi = bp(N(s), 620, 2400) * (.10 + .9 * cr) * .30 * np.exp(-t * .10); hit = np.sin(TAU * np.cumsum(24 + 30 * np.exp(-t * 7)) / R) * np.exp(-t * 2.4) * 5.0; L.append(np.tanh((lo + mid_ + hi) * lvl * .55 + hit * .5 * (t < 4)))
save("roar_far", np.stack(L, 1), .92, 5, True)
# panes in their frames, and a dog three doors down
x = np.zeros(int(R * 5.5))
for k in range(150): j = int((rng.random() ** 1.5) * 4.6 * R); f = rng.choice([1850, 2240, 2760, 3310]) * rng.uniform(.98, 1.02); q = np.sin(TAU * f * T(.05)) * env(int(R * .05), .0006, .010) + bp(N(.05), 1500, 6000) * env(int(R * .05), .0004, .004) * .5; x[j:j + len(q)] += q * rng.uniform(.3, 1) * np.exp(-j / R * .5)
save("rattle", room(x, .6, .15), .5)
def bark(f): s = .20; t = T(s); ph = TAU * np.cumsum(f * (1 + .55 * np.sin(np.pi * np.minimum(t / .16, 1)))) / R; q = sum(np.sin(k * ph) / k ** .7 for k in range(1, 14)) + bp(N(s), 600, 3000) * 1.0; return bp(q, 420, 2300) * np.minimum(t / .008, 1) * np.exp(-t * 13)
save("dog", room(pad(*[at(bark(rng.uniform(300, 345)) * v, a) for a, v in ((0, 1), (.31, .8), (1.02, .9), (1.30, .7), (1.62, .8), (2.7, .5))]), 1.8, .5, 200, 2600), .55)
# the waltz from the ballpark, long before it was his: a music box, and somebody humming under it
q = 60 / 84; bar = 3 * q; P = []; CH = [(48, (60, 64, 67)), (43, (59, 62, 67)), (45, (60, 64, 69)), (41, (60, 65, 69)), (48, (60, 64, 67)), (45, (61, 64, 67)), (50, (62, 65, 69)), (43, (59, 65, 67)), (48, (60, 64, 67)), (43, (59, 62, 67)), (45, (60, 64, 69)), (41, (60, 65, 69))]
MEL = [(76, 2), (79, 1), (74, 2), (71, 1), (72, 1), (74, 1), (76, 1), (77, 3), (79, 2), (76, 1), (73, 2), (76, 1), (74, 1), (72, 1), (69, 1), (71, 3), (76, 2), (79, 1), (74, 2), (71, 1), (72, 1), (74, 1), (76, 1), (72, 6)]
def box(m, s, v): t = T(s); f = mid(m); return (np.sin(TAU * f * t) * np.exp(-t * 2.4) + .42 * np.sin(TAU * f * 2.004 * t) * np.exp(-t * 3.6) + .26 * np.sin(TAU * f * 5.41 * t) * np.exp(-t * 9) + .10 * np.sin(TAU * f * 8.9 * t) * np.exp(-t * 16)) * np.minimum(t * 600, 1) * v
S = 12 * bar + 5
for k, (b, c) in enumerate(CH):
	P += [(k * bar, strings(b, bar + 1.2, .20, 1.0)), (k * bar, strings(c[1], bar + 1.0, .085, 1.2)), (k * bar, strings(c[2], bar + 1.0, .070, 1.2))] + [(k * bar + e * q + rng.uniform(0, .015), box(n + 12, 1.6, .055)) for e in (1, 2) for n in c]
t0 = 0
for m, d in MEL: P.append((t0 * q + rng.uniform(0, .02), box(m + 12, 2.8, .30))); P.append((t0 * q, vibes(m, 2.2, .07))); t0 += d
save("music_yard", wide(tape(mix(P, S), .0022) * np.minimum((S - T(S)) / 4, 1), 2.6, .42), .6, 5)
print("yard: done")
