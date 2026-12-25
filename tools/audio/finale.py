#!/usr/bin/env python3
"""The music for the last chapter: a ballpark organ, something for telling the truth by, a launch, a garden, and the fanfare with its last note.
python finale.py GAME_DIR [only,...]"""
import sys, os
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "make.py")).read()
exec(compile(src.split("# boots:")[0], "make.py", "exec"))
i = src.index("def vibes("); i = src.rfind("\nmid", 0, i) if "\nmid" in src[:i] else src.rfind("\ndef mid", 0, i)
exec(compile(src[i:src.index('if not ONLY or "music" in ONLY[0]:')], "make.py", "exec"))
rng = np.random.default_rng(88)
def organ(m, s, v=1, trem=6.3):
	"""Drawbars, a tremulant, and a very large empty stand to hear it in."""
	t = T(s); f = mid(m) * (1 + .0025 * np.sin(2 * np.pi * trem * t)); ph = 2 * np.pi * np.cumsum(f) / R
	x = sum(a * np.sin(k * ph) for k, a in ((.5, .35), (1, 1), (2, .62), (3, .34), (4, .30), (6, .12), (8, .10))); return x * (1 + .16 * np.sin(2 * np.pi * trem * t)) * np.minimum(t / .012, 1) * np.minimum((s - t) / .05, 1) * v * .30
# a waltz for a mascot. It goes round and round, and nobody's in the seats
q = 60 / 104; bar = 3 * q; P = []; CH = [(48, (60, 64, 67)), (43, (59, 62, 67)), (45, (60, 64, 69)), (41, (60, 65, 69)), (48, (60, 64, 67)), (45, (61, 64, 67)), (50, (62, 65, 69)), (43, (59, 65, 67)), (41, (60, 65, 69)), (42, (60, 63, 69)), (48, (60, 64, 67)), (45, (61, 64, 67)), (50, (62, 66, 69)), (43, (59, 62, 65)), (48, (60, 64, 67)), (43, (59, 62, 67))]
MEL = [(76, 2), (79, 1), (74, 2), (71, 1), (72, 1), (74, 1), (76, 1), (77, 3), (79, 2), (76, 1), (73, 2), (76, 1), (74, 1), (72, 1), (69, 1), (71, 3), (77, 2), (81, 1), (78, 2), (75, 1), (76, 1), (79, 1), (84, 1), (81, 3), (78, 1), (81, 1), (78, 1), (77, 2), (74, 1), (72, 3), (71, 1), (74, 1), (79, 1)]
for k, (b, c) in enumerate(CH): P += [(k * bar, organ(b - 12, q * .85, .42))] + [(k * bar + e * q, organ(n, q * .45, .17)) for e in (1, 2) for n in c]
t = 0
for m, d in MEL: P.append((t * q, organ(m, d * q * .93, .40))); t += d
S = 16 * bar; x = mix(P, S + 2.0); y = wide(x, 3.4, .55); n = int(R * S); y = y[:n + int(R * 2.0)]; y[:int(R * 2.0)] += y[n:n + int(R * 2.0)]; save("music_actual", y[:n], .55, 4)
# what's left when the organ stops
S = 74; P = []
for t, m, d, v in ((0, 45, 16, .34), (.3, 52, 16, .26), (.8, 57, 15, .22), (14, 41, 15, .34), (14.3, 48, 15, .26), (14.8, 57, 14, .22), (28, 43, 14, .34), (28.3, 50, 14, .26), (28.8, 59, 13, .22), (41, 40, 13, .34), (41.3, 47, 13, .26), (41.8, 55, 13, .22), (53, 41, 11, .36), (53.3, 48, 11, .28), (53.8, 60, 11, .24), (63, 48, 11, .36), (63.3, 55, 11, .30), (63.8, 64, 10, .26)): P.append((t, strings(m, d, v, 4)))
for t, m in ((3, 76), (4.6, 72), (6.2, 71), (9, 69), (16.6, 72), (18.2, 69), (19.8, 67), (22.4, 65), (30, 74), (31.6, 71), (33.2, 69), (36, 67), (43, 71), (44.6, 67), (46.2, 66), (49, 64), (55, 69), (56.6, 72), (58.2, 76), (60.8, 79), (64.6, 76), (66.2, 72), (68.0, 72)): P.append((t, vibes(m, 5, .20)))
save("music_true", wide(tape(mix(P, S), .0012), 3.4, .45), .6, 4)
# up, with everybody listening. It's very nearly a triumph
S = 44; q = 60 / 100; P = []
for r, (b, c) in enumerate([(36, (55, 60, 64, 67)), (41, (57, 60, 65, 69)), (43, (59, 62, 67, 71)), (36, (55, 60, 64, 72)), (45, (57, 60, 64, 69)), (41, (57, 60, 65, 72)), (43, (59, 62, 67, 74)), (42, (57, 60, 63, 69))]):
	t = r * 8 * q; P += [(t, strings(b, 8 * q + 1, .5, .8)), (t, strings(b + 12, 8 * q + 1, .3, .8))] + [(t, strings(n, 8 * q + .6, .16, 1.0)) for n in c] + [(t + k * q * .5, vibes(c[k % 4] + 12 * (k % 8 > 3), 1.2, .09)) for k in range(16)]
	P += [(t + k * q, bp(N(.16), 40, 190) * env(int(R * .16), .002, .05) * 1.5) for k in range(8)]
b = 1 * q
for m, d in ((60, 1), (64, 1), (67, 4), (69, 1), (71, 1), (72, 5), (74, 1), (76, 1), (79, 5), (77, 1), (76, 1), (74, 4), (72, 1), (76, 1), (79, 4), (81, 1), (83, 1), (84, 6), (83, 1), (81, 1), (79, 6), (81, 5)): P += [(b, brass(m, d * q * .95, .24)), (b, brass(m - 12, d * q * .95, .13))]; b += d * q
save("music_go", wide(tape(mix(P, S), .002) * np.minimum((S - T(S)) / 6, 1), 2.8, .4), .65, 4)
# a garden, and nobody to impress
S = 118; q = 60 / 66; P = []; CH = [(41, (57, 60, 64, 67)), (48, (55, 60, 64, 71)), (45, (57, 60, 64, 67)), (43, (55, 59, 62, 69)), (41, (57, 60, 65, 69)), (40, (55, 59, 64, 67)), (38, (57, 60, 65, 72)), (43, (55, 59, 65, 69))]
for r in range(4):
	for k, (b, c) in enumerate(CH):
		t = (r * 8 + k) * 4 * q
		if t > S - 10: break
		P += [(t, bass(b, 3.4, .42)), (t + 2.5 * q, bass(b + 7, 1.4, .20))] + [(t + e * q * .5 + rng.uniform(0, .012), vibes(c[[0, 2, 1, 3, 2, 1, 3, 2][e]], 2.6, .13 * rng.uniform(.75, 1))) for e in range(8)]
		if r: P += [(t, strings(n, 4 * q + 1.0, .085, 1.6)) for n in c[:3]]
mel = [(None, 32 * q)] + [(72, q * 3), (71, q), (67, q * 4), (69, q * 3), (72, q), (74, q * 4), (76, q * 3), (74, q), (71, q * 4), (69, q * 6), (None, q * 2)] * 3
P.append((0, theremin(mel, .075))); x = mix(P, S); save("music_garden", wide(tape(x, .0014) * np.minimum((S - T(S)) / 8, 1), 2.8, .42), .6, 4)
# the fanfare for survivors, and this time somebody plays the last note
q = 60 / 92; P = [(0, strings(48, 15, .3, 2)), (0, strings(55, 15, .26, 2)), (0, strings(64, 15, .22, 2)), (7, strings(53, 9, .26, 2)), (7, strings(69, 9, .16, 2))]; b = 1.2; S = 78
for m, d in ((60, .5), (64, .5), (67, 2), (67, .5), (69, .5), (72, 2), (71, .5), (72, .5), (74, 1.5), (76, .5), (77, 3)): P += [(b, brass(m, d * q * .96, .30)), (b, brass(m - 5, d * q * .96, .17)), (b, brass(m - 12, d * q * .96, .17))]; b += d * q
b += .45
for m, v in ((79, .34), (76, .20), (72, .22), (67, .20), (60, .22), (48, .24)): P.append((b, brass(m, 5.2, v, .07) * np.minimum((5.2 - T(5.2)) / 2.4, 1)))
P += [(b, strings(m, 9, .26, .5)) for m in (36, 48, 55, 64, 72)] + [(b, bp(N(1.4), 60, 260) * env(int(R * 1.4), .004, .35) * .9)]; t0 = b + 5.5
CH = [(48, (64, 67, 71, 74)), (45, (60, 64, 67, 71)), (50, (60, 65, 69, 76)), (43, (59, 65, 69, 74)), (48, (64, 67, 71, 76)), (53, (57, 64, 67, 72)), (50, (57, 60, 65, 69)), (43, (59, 62, 65, 69))]; q = 60 / 74
for r in range(3):
	for k, (bb, c) in enumerate(CH):
		t = t0 + (r * 8 + k) * 2.6
		if t > S - 9: break
		P += [(t, bass(bb, 2.4, .36))] + [(t + e * .325 + rng.uniform(0, .01), vibes(c[[0, 1, 2, 3, 2, 1, 2, 3][e]], 2.0, .13)) for e in range(8)] + [(t, strings(n, 3.4, .09, 1.0)) for n in c]
P.append((t0, theremin([(None, 2.6 * 8)] + [(76, 1.95), (79, .65), (83, 2.6), (81, 3.9), (None, 1.3), (77, 1.95), (81, .65), (84, 2.6), (83, 2.6), (79, 5.2), (None, 1.3), (76, 2.6), (74, 2.6), (72, 6.5)], .10)))
P += [(S - 9.0, strings(m, 9, .30, 2.0)) for m in (48, 55, 64, 67, 72)] + [(S - 8.6, vibes(m, 6, .16)) for m in (72, 76, 79, 84)]
save("music_last", wide(tape(mix(P, S), .002) * np.minimum((S - T(S)) / 2.5, 1), 2.8, .42), .68, 4)
print("done")
