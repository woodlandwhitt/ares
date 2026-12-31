#!/usr/bin/env python3
"""The music for Chapters 9 to 20: a morning, a road, a shopping street with nobody in it, a detective, a nap, a big dish, a hotel, a telephone exchange,
a flying saucer, an ocean, somebody else's ship, and one for running away to. python walkabout.py GAME_DIR [only,...]"""
import sys, os
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "make.py")).read()
exec(compile(src.split("# boots:")[0], "make.py", "exec"))
i = src.index("def vibes("); i = src.rfind("\nmid", 0, i) if "\nmid" in src[:i] else src.rfind("\ndef mid", 0, i)
exec(compile(src[i:src.index('if not ONLY or "music" in ONLY[0]:')], "make.py", "exec"))
rng = np.random.default_rng(920); TAU = 2 * np.pi
want = lambda n: not ONLY or any(n.startswith(o) for o in ONLY)
def pluck(m, s, v=1, bright=1.0, body=1.0):
	"""A string and somebody's thumb."""
	t = T(s); f = mid(m); d = 1.5 * (220 / f) ** .35 * body
	return sum(np.sin(TAU * f * k * (1 + .0002 * k * k) * t + k) * np.exp(-t * k ** .8 / d * 1.9) * a * bright ** (k - 1) for k, a in ((1, 1), (2, .55), (3, .36), (4, .20), (5, .13), (6, .08), (7, .05))) * np.minimum(t / .003, 1) * v * .5
def harp(m, s, v=1): return pluck(m, s, v, .72, 2.4)
def whistle(m, s, v=1, up=0.0):
	"""Two lips and a bit of air."""
	t = T(s); f = mid(m) * (1 - .035 * np.exp(-t * 26)) * 2 ** (up / 12 * np.clip((t / s - .55) / .45, 0, 1) ** 2); vb = 1 + .007 * np.sin(TAU * 5.4 * t) * np.minimum(t * 1.6, 1)
	x = np.sin(TAU * np.cumsum(f * vb) / R); return (x + .05 * np.sin(2 * TAU * np.cumsum(f * vb) / R) + bp(N(s), mid(m) * .8, mid(m) * 1.6) * .10) * np.minimum(t / .05, 1) * np.minimum((s - t) / .07, 1) * v * .5
def celesta(m, s, v=1): t = T(s); f = mid(m); return (np.sin(TAU * f * t) * np.exp(-t * 2.2) + .30 * np.sin(TAU * f * 3.0 * t) * np.exp(-t * 5) + .16 * np.sin(TAU * f * 5.41 * t) * np.exp(-t * 11)) * np.minimum(t / .002, 1) * v * .6
def brush(v=1, s=.22): return bp(N(s), 1800, 9000) * env(int(R * s), .018, .055) * v * .55
def sweep_(v=1, s=.5): t = T(s); return bp(N(s), 1400, 6500) * np.sin(np.pi * t / s) ** 1.6 * v * .22
def hat(v=1): return bp(N(.07), 6500, 15000) * env(int(R * .07), .001, .014) * v * .5
def kick(v=1): t = T(.32); return np.sin(TAU * np.cumsum(46 + 90 * np.exp(-t * 34)) / R) * np.exp(-t * 11) * v
def snare(v=1): return (bp(N(.2), 900, 7000) * env(int(R * .2), .001, .05) * .7 + np.sin(TAU * 190 * T(.2)) * env(int(R * .2), .001, .035) * .5) * v
def timp(m, v=1): t = T(1.6); f = mid(m); return (np.sin(TAU * np.cumsum(f * (1 + .06 * np.exp(-t * 22))) / R) * np.exp(-t * 3.2) + .4 * np.sin(TAU * f * 1.5 * t) * np.exp(-t * 6) + bp(N(1.6), 60, 400) * np.exp(-t * 26) * .5) * v
def mute(m, s, v=1): return bp(brass(m, s, 1, .03), 700, 2900) * v * 2.2                  # a trumpet with a hat over it
def stac(m, v=1, s=.17): return strings(m, s, v, .012) * np.exp(-T(s) * 7)
def organ(m, s, v=1, trem=6.3): t = T(s); f = mid(m) * (1 + .0025 * np.sin(TAU * trem * t)); ph = TAU * np.cumsum(f) / R; return sum(a * np.sin(k * ph) for k, a in ((.5, .35), (1, 1), (2, .5), (3, .22), (4, .16))) * (1 + .16 * np.sin(TAU * trem * t)) * np.minimum(t / .02, 1) * np.minimum((s - t) / .05, 1) * v * .4
def rnd(a=.012): return rng.uniform(0, a)
def loop(name, P, S, rev=2.8, wet=.38, wow=.0008, peak=.62, q=4, tail=3.0, shape=None):
	"""It goes round: what's still ringing at the end is there again at the start."""
	x = mix(P, S + tail); x = tape(x, wow) if wow else x
	if shape: x = shape(x)
	y = wide(x, rev, wet); n = int(R * S); k = min(len(y) - n, int(R * tail)); y[:k] += y[n:n + k]; save(name, y[:n], peak, q)
def tune(P, f, notes, q, t0, v, **kw):
	t = t0
	for m, d in notes:
		if m is not None: P.append((t + rnd(.008), f(m, d * q * .96, v, **kw)))
		t += d * q
	return t

if want("music_morning"):      # seven bunks, and a kettle
	q = 60 / 94; P = []; CH = [(48, (64, 67, 72)), (45, (60, 64, 69)), (41, (60, 65, 69)), (43, (59, 62, 67)), (48, (64, 67, 72)), (52, (59, 64, 67)), (41, (60, 65, 69)), (43, (59, 65, 67))]; S = 32 * 4 * q / 2
	for r in range(2):
		for k, (b, c) in enumerate(CH):
			t = (r * 8 + k) * 4 * q
			P += [(t, bass(b, q * 1.6, .5)), (t + 2 * q, bass(b + 7 if b < 47 else b - 5, q * 1.4, .38))]
			P += [(t + e * q * .5 + (.05 * q if e % 2 else 0) + rnd(), pluck(c[[0, 2, 1, 2, 0, 2, 1, 2][e]] + (12 if e == 5 and k % 2 else 0), .9, .30 * rng.uniform(.8, 1.1), .8)) for e in range(8)]
			P += [(t + q, brush(.16)), (t + 3 * q, brush(.2))]
	mel = [(None, 4), (79, 1.5), (76, .5), (72, 1), (74, 1), (76, 3), (None, 1), (77, 1.5), (76, .5), (74, 1), (72, 1), (74, 3), (None, 1), (76, 1), (79, 1), (84, 1.5), (83, .5), (79, 2), (76, 1), (74, 1), (72, 1), (74, 1), (76, 1), (69, 1), (71, 1), (72, 2), (None, 0)]
	tune(P, whistle, mel, q, 8 * 4 * q, .20); loop("music_morning", P, S, 1.8, .26)

if want("music_road"):         # it's a thousand miles
	q = 60 / 116; P = []; CH = [(43, (59, 62, 67, 71)), (43, (59, 62, 65, 67)), (48, (60, 64, 67, 71)), (48, (60, 63, 67, 70)), (43, (59, 62, 67, 71)), (40, (59, 62, 64, 68)), (45, (60, 64, 67, 69)), (50, (60, 62, 66, 69))]; S = 32 * 4 * q
	for r in range(4):
		for k, (b, c) in enumerate(CH):
			t = (r * 8 + k) * 4 * q; nxt = CH[(k + 1) % 8][0]; walk = [b, b + 4 if k % 4 != 3 else b + 3, b + 7, nxt - 1 if nxt > b else nxt + 1]
			P += [(t + e * q + rnd(.006), bass(walk[e], q * .92, .55)) for e in range(4)]
			P += [(t + (e + .66) * q * 1.0 + rnd(.006), pluck(n, .22, .20, .85, .4)) for e in (0, 2) for n in c[:3]] + [(t + (e + 0) * q + rnd(.006), pluck(n, .20, .13, .85, .4)) for e in (1, 3) for n in c[1:]]
			P += [(t + e * q, brush(.22 if e % 2 else .11)) for e in range(4)] + [(t + (e + .66) * q, brush(.09)) for e in range(4)] + [(t, kick(.26)), (t + 2 * q, kick(.20))]
	A = [(74, 1.66), (71, .34), (67, 1), (71, 1), (74, 1.66), (76, .34), (74, 2), (76, 1.66), (74, .34), (72, 1), (67, 1), (70, 1.66), (72, .34), (70, 1), (67, 1), (71, 1), (74, 1), (79, 2), (80, .66), (79, .34), (76, 1), (74, 1), (71, 1), (72, 1.66), (76, .34), (79, 1), (81, 1), (78, 3), (None, 1)]
	tune(P, whistle, A, q, 8 * 4 * q, .19); t = 16 * 4 * q
	P.append((t, theremin([(m, d * q) for m, d in A], .10))); tune(P, vibes, A, q, 24 * 4 * q, .24); loop("music_road", P, S, 1.6, .24, .0007)

if want("music_street"):       # for shoppers. The tape's been going round for thirty years
	q = 60 / 74; P = []; CH = [(51, (62, 65, 67, 70)), (48, (60, 63, 67, 70)), (53, (60, 63, 68, 72)), (46, (60, 62, 65, 68)), (55, (58, 62, 65, 70)), (48, (58, 64, 67, 70)), (53, (60, 63, 68, 72)), (46, (59, 62, 65, 68))]; S = 16 * 4 * q
	for r in range(2):
		for k, (b, c) in enumerate(CH):
			t = (r * 8 + k) * 4 * q; P += [(t, bass(b - 12, q * 1.5, .5)), (t + 1.5 * q, bass(b - 5, q * .5, .26)), (t + 2 * q, bass(b - 12, q * 1.5, .4))] + [(t, organ(n, 4 * q * .98, .10)) for n in c]
			P += [(t + e * q * .5 + rnd(), vibes(c[[0, 1, 2, 3, 3, 2, 1, 2][e]] + 12, 1.6, .10 * rng.uniform(.7, 1.1))) for e in (0, 1, 2, 3, 5, 6)] + [(t + e * q, hat(.10)) for e in range(4)]
	M = [(74, 3), (72, .5), (70, .5), (67, 4), (72, 2), (68, 1), (72, 1), (74, 2), (70, 2), (77, 3), (75, .5), (74, .5), (70, 4), (72, 1), (75, 1), (80, 2), (79, 2), (74, 2)]
	tune(P, organ, M, q, 0, .24); P.append((8 * 4 * q, theremin([(m, d * q) for m, d in M], .10)))
	loop("music_street", P, S, 3.4, .62, .0052, .55, 3, shape=lambda x: bp(x, 230, 3100) * 1.4 + bp(N(len(x) / R + .01), 900, 4000)[:len(x)] * .004)

if want("music_bird"):         # a vulture on a case
	q = 60 / 82; P = []; CH = [(38, (60, 65, 69)), (38, (59, 65, 68)), (43, (58, 62, 65)), (43, (57, 62, 65)), (46, (57, 62, 65)), (45, (55, 61, 67)), (38, (57, 60, 65)), (45, (55, 58, 61))]; S = 16 * 4 * q
	for r in range(2):
		for k, (b, c) in enumerate(CH):
			t = (r * 8 + k) * 4 * q; nxt = CH[(k + 1) % 8][0]; w = [b, b + 3, b + 7, nxt + (1 if nxt <= b else -1)]
			P += [(t + e * q + rnd(.014), bass(w[e], q * .95, .56)) for e in range(4)] + [(t + e * q, sweep_(.9, q * .9)) for e in (0, 2)] + [(t + e * q, brush(.20)) for e in (1, 3)] + [(t + (e + .67) * q, brush(.07)) for e in (1, 3)]
			if k % 2 == 1: P += [(t + 1.66 * q + rnd(), vibes(n, 2.2, .13)) for n in c]
	M = [(None, 2), (74, .66), (77, .34), (81, 1), (80, 3), (None, 1), (79, .66), (77, .34), (74, 1), (70, 2), (69, 4), (None, 2), (70, .66), (74, .34), (77, 1), (76, 3), (None, 1), (74, .66), (72, .34), (69, 1), (74, 2), (73, 4)]
	tune(P, mute, M, q, 0, .13)
	for t in (6.0, 14.0): tune(P, whistle, [(81, .5), (81, .5), (84, 1.6)], q, (t * 4 + 2) * q, .11)        # two chirps and a hello
	tune(P, whistle, [(81, .5), (81, .5), (84, 1.6)], q, (10 * 4 + 1) * q, .07); loop("music_bird", P, S, 2.4, .36, .0009)

if want("music_dream"):        # five more minutes, going round
	q = 60 / 100; bar = 3 * q; P = []; CH = [(42, (57, 61, 66)), (47, (59, 62, 66)), (45, (57, 61, 64)), (44, (56, 59, 65)), (42, (57, 61, 66)), (38, (57, 62, 66)), (47, (59, 62, 66)), (49, (56, 59, 65))]; S = 24 * bar
	for r in range(3):
		for k, (b, c) in enumerate(CH):
			t = (r * 8 + k) * bar; P += [(t, harp(b, 2.4, .42))] + [(t + e * q + rnd(.02), celesta(c[e % 3] + 12, 1.6, .16)) for e in (1, 2)] + [(t, strings(c[k % 3] + 0, bar + .9, .09, 1.1))]
	M = [(85, 2), (81, 1), (78, 3), (83, 1), (81, 1), (78, 1), (76, 3), (80, 2), (77, 1), (73, 3), (81, 1), (85, 1), (86, 1), (85, 3)]
	tune(P, celesta, M, q, 0, .24); tune(P, whistle, [(m - 12, d) for m, d in M], q, 8 * bar, .10); y = mix([(0, np.zeros(10))], .1)
	back = [(16 * bar + (24 - 0) * 0, celesta(m, 2.6, .20)[::-1]) for m in ()]; t = 16 * bar
	for m, d in M[::-1]: P.append((t, celesta(m, max(d * q, .9), .24)[::-1])); t += d * q
	loop("music_dream", P, S, 4.2, .62, .0030)

if want("music_dish"):         # a large ear, on a clear night
	S = 96; P = []; q = .75; CH = [(33, (57, 60, 64, 71)), (29, (57, 60, 65, 72)), (36, (55, 60, 64, 71)), (31, (55, 59, 62, 69)), (33, (57, 60, 64, 71)), (38, (57, 62, 65, 72)), (29, (57, 60, 65, 69)), (28, (56, 59, 64, 71))]
	for k, (b, c) in enumerate(CH):
		t = k * 12.0; P += [(t, strings(b + 12, 13.6, .20, 3.0)), (t, strings(b, 13.6, .24, 3.0))] + [(t + .3 * j, strings(n, 13.0, .10, 3.4)) for j, n in enumerate(c)]
		P += [(t + e * q + rnd(.01), pluck(c[[0, 2, 1, 3][e % 4]] + 12, .8, .10 * (1 if e % 4 == 0 else .6), .6)) for e in range(16) if (e + k) % 5 != 3]
		P += [(t + 6.0 + j * .5, celesta(c[3 - j] + 12, 3.0, .08)) for j in range(3)]
	P.append((0, theremin([(None, 24), (76, 5), (72, 3), (71, 4), (None, 14), (79, 4), (77, 4), (72, 4), (None, 34)], .05))); loop("music_dish", P, S, 5.0, .6, .0012)

if want("music_hotel"):        # the lobby. There's always a lobby
	q = 60 / 112; P = []; CH = [(48, (63, 67, 70, 74)), (48, (63, 67, 70, 74)), (53, (60, 63, 67, 68)), (53, (60, 63, 68, 74)), (50, (60, 65, 68, 72)), (43, (59, 65, 68, 71)), (48, (63, 67, 70, 74)), (43, (59, 63, 68, 71))]; S = 24 * 4 * q
	for r in range(3):
		for k, (b, c) in enumerate(CH):
			t = (r * 8 + k) * 4 * q; P += [(t + e * q, bass(b - 12 + u, q * l, v)) for e, u, l, v in ((0, 0, 1.4, .54), (1.5, 7, .5, .34), (2, 7, 1.4, .46), (3.5, 0, .5, .34))]
			P += [(t + e * q * .5 + rnd(.004), hat(.12 if e % 2 else .2)) for e in range(8)] + [(t + e * q * .5, brush(.17)) for e in (0, 3, 6) ] + [(t + e * q * .5, brush(.17)) for e in (2, 5) if k % 2]
			P += [(t + e * q * .5 + rnd(.004), organ(n, q * .42, .11)) for e in ((1, 4, 7) if k % 2 else (0, 3, 6)) for n in c]
	M = [(None, .5), (79, 1), (77, .5), (75, .5), (74, 1.5), (72, 2.5), (70, .5), (72, 1), (75, 1.5), (74, .5), (72, .5), (68, 5), (None, .5), (77, 1), (75, .5), (74, .5), (72, 1.5), (71, 2.5), (74, .5), (77, 1), (75, 3), (72, 1), (74, 4)]
	tune(P, vibes, M, q, 0, .30); tune(P, lambda m, s, v: mute(m, s, v * .5), M, q, 8 * 4 * q, .20); tune(P, organ, [(m and m + 0, d) for m, d in M], q, 16 * 4 * q, .20); loop("music_hotel", P, S, 1.9, .34, .0014)

if want("music_exchange"):     # everybody's line is busy
	q = 60 / 132; P = []; S = 32 * 4 * q; CH = [(40, (64, 67, 71, 74)), (40, (64, 67, 71, 76)), (36, (64, 67, 71, 72)), (36, (62, 67, 71, 72)), (45, (64, 67, 69, 72)), (45, (62, 66, 69, 72)), (47, (62, 66, 69, 71)), (47, (63, 66, 69, 71))]
	for k in range(32):
		b, c = CH[(k // 2) % 8]; t = k * 4 * q; P += [(t + e * q * .5 + rnd(.004), pluck(c[[0, 2, 1, 3, 0, 1][e % 6]], .30, .17 * (1.25 if e % 3 == 0 else .8), .7, .4)) for e in range(8)]
		if k >= 8: P += [(t + e * q * .5 + q * .25 + rnd(.004), pluck(c[[3, 1, 2, 0, 2][(e + k * 3) % 5]] + 12, .24, .09, .8, .4)) for e in range(8)]
		P += [(t, bass(b, q * 1.2, .5)), (t + 1.5 * q, bass(b, q * .5, .34)), (t + 3 * q, bass(b + 7, q * .8, .34))] + [(t + e * q, hat(.13)) for e in range(4)]
		if k % 8 == 6: P += [(t + j * .062, celesta(88 + 4 * (j % 2), .3, .06)) for j in range(16)]                # somebody's telephone
		if k % 2 == 0 and k >= 16: P += [(t, strings(n, 8 * q + .8, .07, 1.2)) for n in c[1:]]
	loop("music_exchange", P, S, 1.7, .28, .0005)

if want("music_fly"):          # it's got seven seats
	q = 60 / 126; P = []; CH = [(38, (62, 66, 69, 74)), (38, (62, 66, 69, 74)), (43, (62, 67, 71, 74)), (45, (61, 64, 69, 73)), (47, (62, 66, 71, 74)), (43, (62, 67, 71, 74)), (40, (59, 64, 67, 71)), (45, (61, 64, 69, 73))]; S = 40 * 4 * q
	for k in range(40):
		b, c = CH[k % 8]; t = k * 4 * q; big = 16 <= k < 32
		P += [(t + e * q * .5 + rnd(.004), stac(c[[0, 1, 2, 1, 3, 1, 2, 1][e]], .46 if e % 4 == 0 else .30)) for e in range(8)] + [(t, bass(b, q * 1.8, .5)), (t + 2 * q, bass(b, q * 1.8, .42)), (t, strings(b, 4 * q + .5, .22, .5))]
		if k >= 8: P += [(t, timp(b, .34))] + ([(t + 3 * q, timp(b, .16)), (t + 3.5 * q, timp(b + 7 - 12 * (b > 42), .20))] if k % 2 else []) + [(t + e * q, hat(.09)) for e in range(4)]
		if big: P += [(t, strings(n, 4 * q + .5, .11, .4)) for n in c]
	A = [(74, 3), (69, 1), (78, 3), (76, 1), (74, 2), (71, 2), (73, 1), (74, 1), (76, 2), (78, 3), (74, 1), (79, 3), (78, 1), (76, 2), (79, 1), (78, 1), (76, 4)]
	tune(P, lambda m, s, v: brass(m, s, v, .05), A, q, 8 * 4 * q, .15); tune(P, lambda m, s, v: brass(m, s, v, .05), A, q, 16 * 4 * q, .20); tune(P, lambda m, s, v: brass(m - 12, s, v, .05), A, q, 16 * 4 * q, .14)
	P.append((24 * 4 * q, theremin([(m, d * q) for m, d in A], .11))); tune(P, lambda m, s, v: brass(m, s, v, .05), A, q, 24 * 4 * q, .14); tune(P, vibes, A, q, 32 * 4 * q, .20); loop("music_fly", P, S, 2.4, .34, .0005, .64)

if want("music_ocean"):        # there isn't supposed to be one
	q = 60 / 66; P = []; CH = [(49, (61, 65, 68, 72)), (51, (61, 65, 67, 70)), (46, (61, 65, 68, 73)), (42, (61, 65, 66, 70)), (49, (60, 65, 68, 72)), (44, (60, 63, 68, 72)), (42, (61, 66, 70, 73)), (44, (61, 63, 68, 70))]; S = 24 * 4 * q
	for k in range(24):
		b, c = CH[k % 8]; t = k * 4 * q; P += [(t, bass(b - 12, 3.4, .30))] + [(t + .1 * j, strings(n, 4 * q + 2.2, .075, 1.9)) for j, n in enumerate(c)]
		P += [(t + e * q * .25 * 1.5 + rnd(.02), harp((c + tuple(n + 12 for n in c))[[0, 2, 1, 3, 4, 6, 5, 7, 5, 3][e]], 3.2, .15 * rng.uniform(.7, 1.1))) for e in range(10)]
		if k % 4 == 3: P += [(t + 2 * q + j * .16, celesta(c[j % 4] + 24, 2.4, .05)) for j in range(6)]
	P.append((8 * 4 * q, theremin([(80, 6 * q), (77, 2 * q), (75, 6 * q), (None, 2 * q), (73, 3 * q), (77, 3 * q), (80, 2 * q), (82, 6 * q), (None, 2 * q)], .075)))
	tune(P, whistle, [(72, 3), (73, 1), (75, 4), (77, 3), (75, 1), (72, 4), (73, 3), (70, 1), (68, 4), (70, 4), (68, 4)], q, 16 * 4 * q, .08); loop("music_ocean", P, S, 5.0, .58, .0010)

if want("music_twin"):         # breakfast for seven, and nobody home
	S = 80; P = []
	for t, b, c in ((0, 37, (56, 61, 64)), (16, 36, (56, 60, 63)), (32, 34, (53, 58, 61)), (48, 35, (54, 59, 63)), (64, 32, (55, 59, 62))):
		P += [(t, strings(b, 17.6, .30, 4)), (t, strings(b + 12.18, 17.6, .16, 4))] + [(t + j, strings(n + .12 * (j - 1), 16.4, .10, 4.5)) for j, n in enumerate(c)]
		for j, d in enumerate((2, 5.5, 6.2, 11)): P.append((t + d, celesta(c[j % 3] + 24, 3, .10))); P.append((t + d + 1.9, celesta(c[j % 3] + 24 - .35, 3, .07)[::-1]))       # and again, not quite
	loop("music_twin", P, S, 5.5, .66, .0034)

if want("music_chase"):        # don't look
	q = 60 / 154; P = []; S = 24 * 4 * q; CH = [(38, 0), (38, 0), (41, 3), (36, -2), (38, 0), (38, 0), (34, -4), (33, -5)]
	for k in range(24):
		b, u = CH[k % 8]; t = k * 4 * q
		P += [(t + e * q * .5 + rnd(.003), stac(b + [12, 12, 15, 12, 18, 12, 17, 13][e], (.78 if e in (0, 3, 6) else .46), .15)) for e in range(8)] + [(t, bass(b, q * 1.2, .6)), (t + 1.5 * q, bass(b, q * .5, .4)), (t + 3 * q, bass(b, q * .7, .45))]
		P += [(t + e * q, kick(.55)) for e in (0, 1.5, 2)] + [(t + e * q, snare(.30)) for e in (1, 3)] + [(t + e * q * .5, hat(.15)) for e in range(8)]
		if k >= 8 and k % 2 == 0: P += [(t, brass(b + 24, q * .8, .16, .02)), (t + 1.5 * q, brass(b + 30, q * .4, .13, .02)), (t + 2.5 * q, brass(b + 27, q * .9, .15, .02))]
		if k >= 16: P += [(t + e * q * .5, stac(b + 36 + [0, 1, 3, 6, 7, 6, 3, 1][e], .20)) for e in range(8)]
		if k % 8 == 7: P += [(t + 2 * q + j * q * .25, snare(.12 + .04 * j)) for j in range(8)]
	loop("music_chase", P, S, 1.3, .22, .0004, .66)
print("walkabout done")
