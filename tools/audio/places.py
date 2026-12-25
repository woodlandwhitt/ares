#!/usr/bin/env python3
"""What each place sounds like when nobody's talking, what each floor sounds like under a boot, and your own heart.
python places.py GAME_DIR [only,...]"""
import sys, os
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "make.py")).read().split("# boots:")[0]
exec(compile(src, "make.py", "exec"))
rng = np.random.default_rng(40)
TAU = 2 * np.pi

def slow(s, f, lo=0.0, hi=1.0):
	"""Something that wanders about between lo and hi, no faster than f times a second, and joins up with itself."""
	n = int(R * s); k = max(2, int(s * f)); p = rng.random(k); p = np.concatenate([p, p[:1]])
	x = np.linspace(0, k, n, endpoint=False); i = x.astype(int); u = x - i; u = u * u * (3 - 2 * u)
	return lo + (hi - lo) * (p[i] * (1 - u) + p[i + 1] * u)

def loop2(s, make):
	"""Two ears' worth of the same place, s seconds long, joined end to end."""
	a = [loopable(make(s + 2), 2) for _ in range(2)]
	m = 0.35 * (a[0] + a[1])
	return np.stack([a[0] + m, a[1] + m], 1)

def put(o, x, t, g=(1, 1)):
	"""Drop a sound into a loop. What runs off the end comes in at the beginning."""
	i = int(t * R); n = len(o); k = (np.arange(len(x)) + i) % n
	for c in (0, 1): np.add.at(o[:, c], k, x * g[c])

def air(name, x):
	"""A phone's speaker can't do anything under about 250 a second, so everywhere gets a bit more up where it can."""
	h = np.stack([bp(x[:, c], 260, None, 1) for c in (0, 1)], 1); save(name, x * .8 + h * 1.9, .5, 4, True)

def pan(): p = rng.uniform(0.25, 0.95); return (p, 1.2 - p)
def ting(f, d=.4, s=1.6): t = T(s); return sum(np.sin(TAU * f * m * t + i) * np.exp(-t / (d / (1 + i * .6))) * a for i, (m, a) in enumerate(((1, 1), (2.41, .5), (3.93, .3), (5.7, .12)))) * np.minimum(t / .0012, 1)
def groan(f, s): t = T(s); w = bp(N(s), None, 3, 1); w = w / (np.abs(w).max() + 1e-9); q = np.sign(np.sin(TAU * np.cumsum(f * (1 + .16 * w)) / R)); return bp(q, 90, 900) * np.sin(np.pi * t / s) ** 2
def drip(): t = T(.5); f = 900 + 900 * np.exp(-t * 60); return np.sin(TAU * np.cumsum(f) / R) * np.exp(-t * 26) * np.minimum(t / .001, 1)
def grains(s, n): x = np.zeros(int(R * s)); i = (rng.random(n) ** 1.5 * (len(x) - 900)).astype(int); g = bp(N(.02), 1800, 9000) * np.exp(-T(.02) * 260); [x.__setitem__(slice(k, k + len(g)), x[k:k + len(g)] + g * rng.uniform(.2, 1)) for k in i]; return x

# ---- floors ----------------------------------------------------------------------------------------------------------
def thump(f, d, s=.4): return np.sin(TAU * f * T(s)) * env(int(R * s), .003, d)
def crunch(s, lo, hi, d, grit=9, a=.008): n = N(s); return bp(n, lo, hi) * env(len(n), a, d) * (.6 + np.abs(bp(N(s), None, 90)) * grit)
for i in range(4):
	r = rng.uniform
	save("step_rock_%d" % i, pad(thump(88 + i * 7, .030) * .8, bp(N(.05), 900, 5200) * env(int(R * .05), .0006, .008) * .9, at(crunch(.16, 1500, 7200, .035, 16) * .5, .012), at(crunch(.12, 1200, 5200, .03, 14) * .3, r(.07, .11))), .62)
	save("step_sand_%d" % i, pad(thump(50 + i * 3, .06) * .7, crunch(.42, 300, 2300, .11, 7, .03) * .9, at(crunch(.3, 900, 4200, .10, 7, .06) * .35, .12)), .62)
	save("step_grate_%d" % i, room(pad(thump(104 + i * 5, .05) * .6, sum(np.sin(TAU * f * (1 + i * .013) * T(.6) + f) * env(int(R * .6), .0009, d) * a for f, d, a in ((276, .07, .5), (611, .085, .42), (1187, .07, .30), (1963, .05, .20), (3120, .03, .1))), at(bp(N(.05), 1500, 7000) * env(int(R * .05), .0006, .006) * .5, r(.02, .035))), .7, .22, 300, 3500), .6)
	save("step_hull_%d" % i, room(pad(thump(58 + i * 4, .10, .8), sum(np.sin(TAU * f * T(1.1)) * env(int(R * 1.1), .002, d) * a for f, d, a in ((113 + i * 3, .20, .6), (187 - i * 4, .14, .35), (402 + i * 11, .06, .16))), bp(N(.08), 300, 2400) * env(int(R * .08), .001, .012) * .4), 2.4, .42, 60, 1500), .62)
	save("step_soft_%d" % i, pad(thump(72 + i * 5, .045) * .9, bp(N(.22), 180, 1300) * env(int(R * .22), .012, .045) * .7, at(bp(N(.2), 1500, 5200) * env(int(R * .2), .03, .05) * .12, .05)), .5)
save("land_rock", pad(thump(60, .10, .7), crunch(.5, 500, 5200, .09, 12) * .9, at(grains(1.0, 60) * .9, .08)), .8)
save("land_sand", pad(thump(41, .13, .7), crunch(.9, 220, 2300, .2, 6, .02) * .9), .8)
save("land_grate", room(pad(thump(76, .10, .7), sum(np.sin(TAU * f * T(1.0) + f) * env(int(R), .001, d) * a for f, d, a in ((276, .15, .5), (611, .16, .42), (1187, .12, .3), (1963, .08, .18))), at(bp(N(.1), 1500, 7000) * env(int(R * .1), .0006, .012) * .5, .03)), 1.2, .3, 200, 3500), .8)
save("land_hull", room(pad(thump(43, .22, 1.2), sum(np.sin(TAU * f * T(1.6)) * env(int(R * 1.6), .002, d) * a for f, d, a in ((101, .4, .6), (163, .3, .4), (377, .12, .2)))), 3.4, .55, 50, 1300), .85)
save("land_soft", pad(thump(58, .09, .5), bp(N(.4), 150, 1300) * env(int(R * .4), .01, .09) * .7), .7)

# ---- being afraid ----------------------------------------------------------------------------------------------------
def lub(f, d): t = T(.34); return np.sin(TAU * np.cumsum(f * (1 + .8 * np.exp(-t * 40))) / R) * np.exp(-t / d) * np.minimum(t / .006, 1)
save("heart", np.tanh(2.6 * pad(lub(46, .055), at(lub(58, .040) * .66, .21), at(bp(N(.03), 60, 300) * .2, 0))), .8)
def dread(s): t = T(s); b = 1 + .012 * np.sin(TAU * t * 3 / s); return sum(np.sin(TAU * f * t + p) * a for f, p, a in ((36.5, 0, 1), (38.0, 1, .9), (54.5, 2, .35), (73.0, .4, .22))) * slow(s, .5, .6, 1.0) + bp(N(s), 30, 130) * .9 * slow(s, .4, .3, 1.0)
x = loop2(16, dread); x = x / np.abs(x).max(); x = np.tanh(3.2 * x + .35) - np.tanh(.35); save("dread", x, .7, 4)

# ---- places ----------------------------------------------------------------------------------------------------------
# Deck C: old air through old pipes, sixty years of it. Something's still pumping.
def deck(s): t = T(s); return bp(N(s), 45, 210) * slow(s, .3, .7, 1.0) + bp(N(s), 240, 900) * .16 * slow(s, .25, .4, 1.0) + sum(np.sin(TAU * f * t + p) * a for f, p, a in ((50, 0, .05), (100.4, 1, .035), (149.7, 2, .012))) + bp(N(s), 2400, 6000) * .012
x = loop2(26, deck)
for k in range(9): put(x, room(ting(rng.uniform(700, 2100), .10, .7), 2.0, .8, 300, 3000)[:R * 2] * rng.uniform(.02, .05), rng.uniform(0, 26), pan())
for k in range(5): put(x, room(drip(), 1.8, .9, 400, 5000) * .05, rng.uniform(0, 26), pan())
for k in range(2): put(x, room(groan(rng.uniform(46, 70), 3.2), 3.2, .9, 60, 900) * .07, 6 + k * 12, pan())
air("air_deck", x)
# The hall: the biggest room there is, with a hole in it
def hall(s): return bp(N(s), 24, 90) * 1.3 * slow(s, .16, .6, 1.0) + bp(N(s), 110, 420) * .28 * slow(s, .2, .2, 1.0) ** 2 + bp(bp(N(s), 250, 520), 300, 420, 1) * .10 * slow(s, .3, 0, 1.0) ** 2
x = loop2(30, hall)
for k in range(4): put(x, room(groan(rng.uniform(28, 44), rng.uniform(3, 5)), 6.0, 1.6, 40, 700) * .10, 2 + k * 7.4 + rng.uniform(0, 2), pan())
for k in range(5): put(x, room(ting(rng.uniform(180, 520), .5, 2.4), 6.0, 1.5, 80, 1600) * .035, rng.uniform(0, 30), pan())
air("air_hall", x)
# The tunnel: stone that nobody's asked. It breathes, a bit, because it's open at the far end
def tube(s): return bp(N(s), 32, 130) * slow(s, .22, .35, 1.0) + bp(N(s), 150, 330) * .22 * slow(s, .22, 0, 1.0) ** 2
x = loop2(28, tube)
for k in range(11): put(x, room(grains(rng.uniform(.4, 1.6), int(rng.integers(6, 34))), 2.6, .8, 300, 5000) * .10, rng.uniform(0, 28), pan())
for k in range(3): put(x, room(bp(N(.05), 700, 3400) * env(int(R * .05), .0005, .006), 3.6, 1.8, 200, 2600) * .16, rng.uniform(0, 28), pan())
air("air_tube", x)
# The Providence at night: empty rooms, cooling down
def ship(s): t = T(s); return bp(N(s), 40, 170) * slow(s, .2, .5, 1.0) + bp(N(s), 200, 700) * .10 * slow(s, .3, .2, 1.0) + np.sin(TAU * 60 * t) * .02
x = loop2(26, ship)
for k in range(12): put(x, room(ting(rng.uniform(900, 2600), .05, .5), 1.4, .7, 300, 4000)[:R] * rng.uniform(.015, .05), rng.uniform(0, 26), pan())
for k in range(3): put(x, room(groan(rng.uniform(52, 88), rng.uniform(1.6, 3)), 2.6, .8, 60, 1000) * .075, 3 + k * 8.5, pan())
air("air_ship", x)
# The capsule: fans, a pump, and something that ticks
def capsule(s): t = T(s); return bp(N(s), 90, 520) * .8 * slow(s, .3, .85, 1.0) + bp(N(s), 900, 3600) * .10 + sum(np.sin(TAU * f * t) * a for f, a in ((118, .06), (236, .03), (353.5, .014))) + bp(N(s), 50, 140) * .7 * (.7 + .3 * np.sin(TAU * t * round(s * 1.1) / s))
x = loop2(16, capsule)
for k in range(16): put(x, bp(N(.03), 1600, 5200) * np.exp(-T(.03) * 420) * .05, k + (.02 if k % 2 else 0), (.5, .9))
air("air_capsule", x)
# Camp, in the morning: cloth, a guy rope, a recycler that could do with a kick
def camp(s): f = np.abs(bp(N(s), 5, 13, 1)); f = f / f.max(); return bp(N(s), 160, 1100) * f ** 1.6 * 1.7 * slow(s, .7, 0, 1.0) ** 2 + bp(N(s), 60, 260) * .4 * slow(s, .2, .4, 1.0) + bp(N(s), 700, 2600) * .05
x = loop2(22, camp)
for k in range(10): put(x, ting(rng.uniform(1500, 1750), .06, .3) * .035, rng.uniform(0, 22), pan())
air("air_camp", x)
# The den: seven people under one lid, trying not to
def den(s): t = T(s); b = np.sin(TAU * t * round(s * .23) / s); c = np.sin(TAU * t * round(s * .29) / s + 1.3); return bp(N(s), 300, 1500) * (np.maximum(b, 0) ** 2 * .22 + np.maximum(-b, 0) ** 3 * .14) + bp(N(s), 220, 1000) * np.maximum(c, 0) ** 2 * .18 + bp(N(s), 60, 260) * .6 * slow(s, .2, .6, 1.0) + bp(N(s), 1500, 5000) * .012
x = loop2(24, den)
for k in range(7): put(x, bp(N(.5), 500, 3400) * np.sin(np.pi * T(.5) / .5) ** 2 * .06, rng.uniform(0, 24), pan())
for k in range(4): put(x, ting(rng.uniform(520, 900), .09, .5) * .025, rng.uniform(0, 24), pan())
air("air_den", x)
# Mars at night: nearly nothing, a long way off, going past
def night(s): w = slow(s, .18, 0, 1.0) ** 2; return bp(N(s), 50, 240) * (.35 + .65 * w) + bp(bp(N(s), 420, 760), 480, 640, 1) * .16 * w * slow(s, .5, .2, 1.0)
x = loop2(28, night)
for k in range(8): put(x, grains(rng.uniform(.8, 2.0), int(rng.integers(20, 70))) * .035, rng.uniform(0, 28), pan())
air("air_night", x)
# Mars by day: thin wind, and sand looking for somewhere to be
def day(s): w = slow(s, .22, 0, 1.0); return bp(N(s), 70, 420) * (.4 + .6 * w) + bp(N(s), 420, 1100) * .10 * w + bp(N(s), 2600, 8000) * .035 * w ** 3 * slow(s, 2.0, 0, 1.0)
air("air_mars", loop2(26, day))
# Up the mesa: more of it, and nothing in the way
def high(s): w = slow(s, .3, 0, 1.0); return bp(N(s), 60, 380) * (.45 + .55 * w) + bp(bp(N(s), 500, 1300), 700, 1000, 1) * .20 * w ** 2 + bp(N(s), 2600, 8000) * .04 * w ** 2
air("air_high", loop2(26, high))
# Inside a duct: your own breath coming back at you, and the metal minding
def duct(s): t = T(s); return bp(N(s), 70, 190) * 1.1 * slow(s, .3, .6, 1.0) + bp(N(s), 190, 620) * .20 * slow(s, .5, .3, 1.0)
x = loop2(18, duct)
for k in range(9): put(x, room(ting(rng.uniform(300, 980), .07, .6), 1.0, 1.0, 120, 2000)[:R] * rng.uniform(.03, .08), rng.uniform(0, 18), pan())
air("air_duct", x)
