#!/usr/bin/env python3
"""The Basin: what comes out of two fire extinguishers, things going in a bag, a flag, a patch being sewn on, and something to walk about to.
Also the kettle, clock, drip and stomach for Chapter 6, and the tram noises for Chapter 7. python basin.py GAME_DIR [only,...]"""
import sys, os
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "make.py")).read()
exec(compile(src.split("# boots:")[0], "make.py", "exec"))
i = src.index("def vibes("); i = src.rfind("\nmid", 0, i); exec(compile(src[i:src.index('if not ONLY or "music" in ONLY[0]:')], "make.py", "exec"))
rng = np.random.default_rng(77); TAU = 2 * np.pi
def loop2(s, make, f=1.5): L, Rr = make(s + f), make(s + f); return np.stack([loopable(L, f), loopable(Rr, f)], 1)
# the pack: a big soft hiss, a flutter in it, and a rattle where the bracket's loose
def push(s):
	t = T(s); fl = .80 + .12 * np.sin(TAU * 13.0 * t + 2 * np.sin(TAU * .9 * t)) + .08 * np.sin(TAU * 31 * t); x = bp(N(s), 380, 5200) * .75 * fl + bp(N(s), 60, 260) * 1.5 * (.9 + .1 * np.sin(TAU * 7 * t)) + bp(N(s), 5200, 11000) * .22
	for k in range(int(s * 9)): j = int(rng.uniform(0, s - .05) * R); c = bp(N(.03), 1800, 5200) * env(int(R * .03), .0005, .006) * rng.uniform(.1, .5); x[j:j + len(c)] += c
	return x
save("pack", loop2(4, push), .55, 5, True)
t = T(.9); gate = (np.sin(TAU * (16 - 11 * t) * t) > np.linspace(-.9, .8, len(t))).astype(float); gate = np.convolve(gate, np.ones(200) / 200, "same"); save("pack_out", bp(N(.9), 300, 4200) * gate * np.exp(-t * 2.2) + bp(N(.9), 60, 200) * gate * np.exp(-t * 3) * 1.4, .7)
save("pocket", pad(bp(N(.10), 500, 3600) * env(int(R * .10), .012, .03), at(bp(N(.08), 1200, 6000) * env(int(R * .08), .004, .02) * .5, .07), at(np.sin(TAU * 620 * T(.12)) * env(int(R * .12), .002, .03) * .14, .05)), .6)
save("crate", pad(bp(N(.05), 900, 5000) * env(int(R * .05), .0005, .012), at(bp(N(.4), 140, 900) * env(int(R * .4), .001, .05), .05), at(bp(np.sign(np.sin(TAU * sweep(1, 1, .01).size * 0 + TAU * 210 * T(.35) + 6 * np.sin(TAU * 23 * T(.35)))) * .2, 300, 2600) * env(int(R * .35), .06, .12), .06), at(bp(N(.3), 90, 420) * env(int(R * .3), .001, .06) * 1.4, .42)), .8)
save("paper", pad(*[at(bp(N(.12), 1500, 9000) * env(int(R * .12), .01, .03) * rng.uniform(.4, 1), .05 * k + rng.uniform(0, .03)) for k in range(5)]), .5)
save("flag", pad(*[at(bp(N(.10), 180, 2600) * env(int(R * .10), .006, .028) * v, q) for q, v in ((0, .6), (.13, .8), (.24, 1), (.42, .8), (.62, .6), (.90, .45), (1.25, .3))]), .7)
save("chute_pop", pad(bp(N(.5), 60, 700) * env(int(R * .5), .002, .07) * 1.6, bp(N(.25), 700, 5000) * env(int(R * .25), .001, .03), at(bp(N(.5), 300, 3000) * env(int(R * .5), .05, .10) * .3, .08)), .85)
save("ping", room(pad(*[at(np.sin(TAU * f * T(.9)) * env(int(R * .9), .003, .22) * v, q) for q, f, v in ((0, 880, .6), (.09, 1318.5, .5), (.09, 659.2, .25))]), 1.4, .4), .6)
# a patch: four notes on a toy glockenspiel and a needle going through cloth
save("patch", room(pad(*[at(vibes(m, 1.6, .55), q) for q, m in ((0, 79), (.11, 84), (.22, 88), (.40, 91))], *[at(bp(N(.03), 2500, 9000) * env(int(R * .03), .002, .007) * .35, .02 + k * .085) for k in range(7)]), 1.2, .25), .6)
# somebody at the bottom of a hole says hello back, and gets the tune nearly right
v = lambda f0, f1, s, a: bp((((np.cumsum(f0 + (f1 - f0) * T(s) / s) / R) % 1) - .5), a[0], a[1], 2) * env(int(R * s), .05, s * .55); save("hello_back", room(pad(v(150, 175, .28, (420, 900)), at(v(172, 118, .62, (380, 1400)), .26)), 3.4, .85, 90, 1800), .8)
save("crowd", (lambda s: (bp(N(s), 350, 1500) * (1 + .3 * np.sin(TAU * 1.7 * T(s))) + bp(N(s), 1500, 3800) * .4) * np.minimum(T(s) / .5, 1) * np.exp(-np.maximum(T(s) - 1.4, 0) * 1.1))(4.2), .6)
# ---- chapter 6
def kettle(s): t = T(s); f = 1900 + 260 * np.minimum(t / 2.4, 1); return (np.sin(TAU * np.cumsum(f + 24 * np.sin(TAU * 5.6 * t)) / R) * .5 + np.sin(TAU * np.cumsum(f * 1.503) / R) * .22 + bp(N(s), 1600, 5200) * .35) * np.minimum(t / 2.2, 1) ** 1.6
k_ = kettle(6.5); save("kettle_start", k_[:int(R * 2.5)], .5); save("kettle", loopable(k_[int(R * 2.5):], .6), .5)
one = np.sin(TAU * 2350 * T(.045)) * env(int(R * .045), .001, .018) + bp(N(.045), 3000, 8000) * env(int(R * .045), .0005, .006) * .3; ring_ = np.zeros(int(R * 1.0)); [ring_.__setitem__(slice(int(R * q), int(R * q) + len(one)), one) for q in np.arange(0, .62, .052)]; save("clock_ring", ring_, .6)
save("drip", room(pad(sweep(900, 2100, .05) * env(int(R * .05), .002, .015), at(sweep(1500, 700, .06) * env(int(R * .06), .002, .012) * .4, .05)), .7, .35), .6)
save("tummy", bp(np.sin(TAU * np.cumsum(70 + 38 * np.sin(TAU * 1.9 * T(1.9)) + 22 * np.sin(TAU * 5.3 * T(1.9))) / R) * (.6 + .4 * np.sin(TAU * 17 * T(1.9))) + bp(N(1.9), 60, 260) * .4, 50, 700) * np.sin(np.pi * T(1.9) / 1.9) ** .7, .75)
hum_ = lambda s: sum(at((np.sin(TAU * (f + 2.2 * np.sin(TAU * 5.2 * T(d))) * T(d) / 1) * .6 + np.sin(TAU * 2 * f * T(d)) * .25 + np.sin(TAU * 3 * f * T(d)) * .12) * np.minimum(T(d) / .06, 1) * np.minimum((d - T(d)) / .10, 1), q)[:int(R * s)].copy().__array__() if False else pad(np.zeros(int(R * s)), at((np.sin(TAU * f * T(d) + .35 * np.sin(TAU * 5.2 * T(d))) * .6 + np.sin(TAU * 2 * f * T(d)) * .25) * np.minimum(T(d) / .06, 1) * np.minimum((d - T(d)) / .10, 1), q))[:int(R * s)] for q, f, d in ((0, 146.8, .5), (.55, 185, .24), (.82, 220, .24), (1.1, 220, .5), (1.65, 246.9, .5), (2.2, 220, .5), (2.75, 185, .5), (3.3, 146.8, .8), (4.4, 164.8, .5), (4.95, 185, .24), (5.22, 196, .24), (5.5, 185, .5), (6.05, 164.8, 1.0)))
save("humming", hum_(7.6), .45)
# ---- chapter 7: being carried
save("grab", pad(bp(N(.14), 200, 1800) * env(int(R * .14), .004, .035), at(bp(N(.2), 90, 420) * env(int(R * .2), .003, .06), .04)), .7)
save("lever", pad(bp(N(.04), 700, 4000) * env(int(R * .04), .0005, .010), at(bp(N(.3), 160, 1100) * env(int(R * .3), .002, .07), .10), at(bp(N(.05), 900, 5200) * env(int(R * .05), .0005, .014) * .9, .30)), .85)
save("winch", loopable(sum(at(bp(N(.05), 500, 3200) * env(int(R * .05), .0008, .012) * rng.uniform(.6, 1), k * .14)[:int(R * 3.4)] if False else pad(np.zeros(int(R * 3.4)), at(bp(N(.05), 500, 3200) * env(int(R * .05), .0008, .012) * rng.uniform(.6, 1), k * .14))[:int(R * 3.4)] for k in range(23)) + bp(N(3.4), 70, 260) * .18, .3), .6)
# ---- something to walk about to: slow, wide, a bit homesick, and it stops one note short like everything else does
if not ONLY or "music_basin" in ONLY[0]:
	S = 64; P = []
	for q, ch in ((0, (45, 52, 57)), (8, (43, 50, 59)), (16, (41, 48, 57)), (24, (40, 47, 56)), (32, (45, 52, 60)), (40, (43, 50, 62)), (48, (41, 53, 57)), (56, (40, 52, 59))): P += [(q, strings(m, 9.5, .20, 3)) for m in ch]
	for q, m in ((2, 76), (3, 81), (5, 79), (10, 74), (11, 78), (13, 76), (18, 72), (19.5, 76), (21, 69), (26, 71), (27, 76), (29, 74), (34, 76), (35, 81), (37, 84), (38.5, 83), (42, 79), (43, 83), (45, 81), (50, 77), (51.5, 81), (53, 76), (58, 74), (59, 71), (61, 68)): P.append((q, vibes(m, 5, .20)))
	P.append((33, theremin([(69, 5), (76, 3), (74, 4), (None, 1), (72, 3), (71, 5), (69, 4), (68, 3)], .05)))
	for q in range(0, 64, 4): P.append((q, bass({0: 33, 1: 31, 2: 29, 3: 28}[(q // 8) % 4], 3.6, .30)))
	x = wide(tape(mix(P, S + 3)), 3.2, .45); save("music_basin", np.stack([loopable(x[:, 0], 3), loopable(x[:, 1], 3)], 1), .6, 5, True)
print("sounded")
# ---- chapter 5: an instant camera. Clunk, whirr, and a square of paper with somebody's afternoon on it
save("snap", pad(bp(N(.03), 1200, 8000) * env(int(R * .03), .0004, .006), at(bp(N(.06), 300, 2600) * env(int(R * .06), .0006, .012), .055)), .8)
t = T(1.15); save("eject", (bp(np.sign(np.sin(TAU * np.cumsum(155 + 40 * np.minimum(t / .1, 1)) / R)), 300, 4200) * .35 + bp(N(1.15), 1500, 6000) * .14 * (1 + np.sign(np.sin(TAU * 38 * t)))) * np.minimum(t / .03, 1) * np.minimum((1.15 - t) / .05, 1), .5)
# ---- chapter 7: warm air, and a hammock taking your weight
save("thermal", loop2(5, lambda s: bp(N(s), 90, 700) * (.7 + .3 * np.sin(TAU * .4 * T(s))) + bp(N(s), 900, 2400) * .12), .5, 5, True)
save("creak", room(pad(*[at(bp(np.sign(np.sin(TAU * np.cumsum(f + 30 * np.sin(TAU * 9 * T(.35))) / R)) * .3 + N(.35) * .2, 300, 2200) * np.sin(np.pi * T(.35) / .35) ** 2, q) for q, f in ((0, 210), (.5, 170), (1.1, 240))]), .8, .3), .5)
