"""The crew quarters of the Providence: a corridor, four rooms somebody sealed, and the ducts over all of them.
python quarters.py GAME_DIR [quick]   -> models/quarters.glb, textures/quarters_*.png, data/quarters.json
x runs along the corridor, z across it, the deck is y = 0. The ducts' floor is y = 3."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit
GAME = sys.argv[1]; start(21); rnd = random.Random(21)
kit.palette(("b7ad97", "8f8672", "5d574c", "3a3631", "7d2f1d", "c08a2e", "2f5f5a", "d8d0ba", "8a4a2a", "23211f", "6c7a6e", "a9452a", "4b443c", "d5a13c", "1d1b1a", "e8e2d2"))
BONE, TAN, GREY, DARK, OXBLOOD, YELLOW, TEAL, PALE, RUST, BLACK, SAGE, RED, IRON, AMBER, SOOT, WHITE = range(16)
SOL = []; H = 2.8; DY = 3.0; DH = .95
def solid(x0, y0, z0, x1, y1, z1): SOL.append([round(v, 3) for v in ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, abs(x1 - x0), abs(y1 - y0), abs(z1 - z0))])
# ---- the ducts: walks over a grid; a wall wherever a walk doesn't go
def walk(*pts):
	o = [pts[0]]
	for a, b in zip(pts[:-1], pts[1:]):
		n = max(abs(b[0] - a[0]), abs(b[1] - a[1])); o += [(a[0] + (b[0] - a[0]) * i // n, a[1] + (b[1] - a[1]) * i // n) for i in range(1, n + 1)]
	return o
WALKS = [walk((2, 12), (2, -4)), walk((6, -6), (6, 1), (12, 1)), walk((12, -1), (12, 3)), walk((12, -1), (16, -1)), walk((12, 1), (16, 1)), walk((12, 3), (16, 3)), walk((16, 3), (16, -4)),
	walk((16, -7), (20, -7), (20, -5)), walk((18, -5), (22, -5)), walk((18, -5), (18, -1)), walk((20, -5), (20, -1)), walk((22, -5), (22, -1)), walk((18, -1), (22, -1)), walk((20, -1), (20, 6), (15, 6))]
EDGE = set(); CELLS = set()
for w in WALKS:
	CELLS |= set(w)
	for a, b in zip(w[:-1], w[1:]): EDGE |= {(a, b), (b, a)}
DROP = {(2, -4): "suits_in", (6, -6): "suits_out", (16, -4): "galley_in", (16, -7): "galley_out", (15, 6): "bunks_in"}; GRILLE = {(2, 1): 0, (11, 1): 1}
WEAK = {(14, -1): "a0", (14, 1): "a1", (14, 3): "a2", (18, -3): "b0", (20, -3): "b1", (22, -3): "b2"}; FAN = (9, 1)
HOLES = set(DROP) | set(GRILLE)
def room(zn, x0, z0, x1, z1, wall, floor, doors=(), band=OXBLOOD, h=H, fm="tread"):
	p, q = P(zn), Q(zn)
	for i in range(math.floor(x0), math.ceil(x1)):
		for j in range(math.floor(z0), math.ceil(z1)):
			a, b, c, d = max(i, x0), min(i + 1, x1), max(j, z0), min(j + 1, z1)
			if b - a < .02 or d - c < .02: continue
			p.face([B(a, 0, c), B(b, 0, c), B(b, 0, d), B(a, 0, d)], fm, floor, .6, (0, 0, 1))
			if (i, j) not in HOLES and (i, j) not in WEAK: solid(a, h, c, b, h + .19, d)
			if (i, j) not in HOLES: p.face([B(a, h, c), B(b, h, c), B(b, h, d), B(a, h, d)], "ceil", GREY, .5, (0, 0, -1))
	for side in "nsew":                                      # n is -z
		L_ = (x1 - x0) if side in "ns" else (z1 - z0); nrm = {"n": (0, -1, 0), "s": (0, 1, 0), "e": (-1, 0, 0), "w": (1, 0, 0)}[side]; gaps = [(o, w, t) for s, o, w, t in doors if s == side]
		def at(t, y, o=0): return {"n": lambda: B(x0 + t, y, z0 + o), "s": lambda: B(x0 + t, y, z1 - o), "w": lambda: B(x0 + o, y, z0 + t), "e": lambda: B(x1 - o, y, z0 + t)}[side]()
		def sz(a, b): return (a, b) if side in "ns" else (b, a)
		cuts = sorted({0, L_} | {g[0] - g[1] / 2 for g in gaps} | {g[0] + g[1] / 2 for g in gaps} | {k * 1.2 for k in range(1, int(L_ / 1.2) + 1) if not any(abs(k * 1.2 - g[0]) < g[1] / 2 + .25 for g in gaps) and L_ - k * 1.2 > .3})
		for a, b in zip(cuts[:-1], cuts[1:]):
			g = next((g for g in gaps if abs((a + b) / 2 - g[0]) < g[1] / 2), None); base = g[2] if g else 0
			for y0, y1, m, c, w in ((0, .32, "plate", IRON, .75), (.32, 1.95, "panel" if rnd.random() < .8 else "rib", wall, .45), (1.95, h, "panel", wall, .5)):
				lo = max(y0, base)
				if y1 - lo > .02: p.face([at(a, lo), at(b, lo), at(b, y1), at(a, y1)], m, c, w, nrm)
			if not g:
				p.face([at(a, 1.02, .004), at(b, 1.02, .004), at(b, 1.14, .004), at(a, 1.14, .004)], "panel", band, .7, nrm); q.box(at((a + b) / 2, .34, .03), (*sz(b - a - .02, .06), .05), "metal", IRON, .6)
				if 0 < a: q.box(at(a, h / 2, .05), (*sz(.12, .1), h - .06), "metal", IRON, .6, bev=.015)
				k = rnd.random()
				if k < .16: q.box(at((a + b) / 2, 1.62, .05), (*sz(.44, .1), .4), "metal", rnd.choice((SAGE, GREY, TAN)), .5, bev=.015); [q.box(at((a + b) / 2, 1.5 + i * .06, .102), (*sz(.34, .02), .02), "metal", BLACK, .5) for i in range(5)]
				elif k < .32: q.pipe([at(a + .3, .4, .06), at(a + .3, h - .25, .06)], .035, "metal", RUST, .7, 7); q.pipe([at(a + .4, .4, .05), at(a + .4, h - .25, .05)], .02, "metal", TAN, .5, 6)
			solid_wall(side, x0, z0, x1, z1, a, b, base, h)
		q.box(at(L_ / 2, h - .24, .1), (*sz(L_ - .1, .2), .04), "metal", DARK, .5)
		for i, (o, r, c) in enumerate(((.05, .024, BLACK), (.10, .03, OXBLOOD), (.16, .02, YELLOW))): q.pipe([at(.05, h - .224 + r, o), at(L_ - .05, h - .224 + r, o)], r, "rubber", c, .4, 6)
	solid(x0 - .2, -.4, z0 - .2, x1 + .2, 0, z1 + .2)
def solid_wall(side, x0, z0, x1, z1, a, b, base, h):
	T = .3
	if side == "n": solid(x0 + a, base, z0 - T, x0 + b, h, z0)
	elif side == "s": solid(x0 + a, base, z1, x0 + b, h, z1 + T)
	elif side == "w": solid(x0 - T, base, z0 + a, x0, h, z0 + b)
	else: solid(x1, base, z0 + a, x1 + T, h, z0 + b)
DOORS = {"suits": ("x", 4.5, -.3), "galley": ("x", 13.0, -.3), "bunks": ("x", 12.0, 2.7), "radio": ("z", 1.2, 24.2), "outer": ("z", 1.2, -.2)}
room("west", 0, 0, 24, 2.4, BONE, IRON, (("n", 4.5, 1.1, 2.1), ("n", 13, 1.1, 2.1), ("s", 12, 1.1, 2.1), ("e", 1.2, 1.1, 2.1), ("w", 1.2, 1.5, 2.2)), YELLOW)
room("west", 1, -6.6, 8, -.6, BONE, GREY, (("s", 3.5, 1.1, 2.1),), OXBLOOD, fm="rubber")
room("galley", 9.5, -7.0, 17, -.6, PALE, GREY, (("s", 3.5, 1.1, 2.1),), TEAL, fm="rubber")
room("bunks", 8, 3.0, 16, 9.0, SAGE, IRON, (("n", 4.0, 1.1, 2.1),), OXBLOOD, fm="rubber")
room("radio", 24.4, -1.3, 29, 3.7, TAN, IRON, (("w", 2.5, 1.1, 2.1),), RED)
def lintel(zn, x0, z0, x1, z1, axis):                        # the thickness of a wall, seen in a doorway
	p = P(zn); c = IRON
	if axis == "x": p.face([B(x0, 0, z0), B(x1, 0, z0), B(x1, 0, z1), B(x0, 0, z1)], "tread", YELLOW, .7, (0, 0, 1)); p.face([B(x0, 2.1, z0), B(x1, 2.1, z0), B(x1, 2.1, z1), B(x0, 2.1, z1)], "plate", c, .6, (0, 0, -1)); [p.face([B(x, 0, z0), B(x, 0, z1), B(x, 2.1, z1), B(x, 2.1, z0)], "plate", c, .6, (s, 0, 0)) for x, s in ((x0, 1), (x1, -1))]
	else: p.face([B(x0, 0, z0), B(x1, 0, z0), B(x1, 0, z1), B(x0, 0, z1)], "tread", YELLOW, .7, (0, 0, 1)); p.face([B(x0, 2.1, z0), B(x1, 2.1, z0), B(x1, 2.1, z1), B(x0, 2.1, z1)], "plate", c, .6, (0, 0, -1)); [p.face([B(x0, 0, z), B(x1, 0, z), B(x1, 2.1, z), B(x0, 2.1, z)], "plate", c, .6, (0, -s, 0)) for z, s in ((z0, 1), (z1, -1))]
lintel("west", 3.95, -.6, 5.05, 0, "x"); lintel("west", 12.45, -.6, 13.55, 0, "x"); lintel("west", 11.45, 2.4, 12.55, 3.0, "x"); lintel("west", 24, .65, 24.4, 1.75, "z")
def frame(zn, c, w, h, axis, z):
	q = Q(zn); A = (lambda a, y, o=0: B(c + a, y, z + o)) if axis == "x" else (lambda a, y, o=0: B(z + o, y, c + a)); s = (lambda a, b: (a, b)) if axis == "x" else (lambda a, b: (b, a))
	for k in (-1, 1): q.box(A(k * (w / 2 + .07), h / 2), (*s(.14, .1), h + .1), "metal", OXBLOOD, .6, bev=.02)
	q.box(A(0, h + .08), (*s(w + .28, .1), .16), "metal", OXBLOOD, .6, bev=.02)
for a in (("west", 4.5, 1.1, 2.1, "x", .03), ("west", 4.5, 1.1, 2.1, "x", -.63), ("west", 13, 1.1, 2.1, "x", .03), ("galley", 13, 1.1, 2.1, "x", -.63), ("west", 12, 1.1, 2.1, "x", 2.37), ("bunks", 12, 1.1, 2.1, "x", 3.03), ("west", 1.2, 1.1, 2.1, "z", 23.97), ("radio", 1.2, 1.1, 2.1, "z", 24.43)): frame(*a)
# doors, and the same doors once Zebra's been at them; the bead of the weld is on whichever side they stood
def door(k, axis, c, z, weld):
	A = (lambda a, y, o=0: B(c + a, y, z + o)) if axis == "x" else (lambda a, y, o=0: B(z + o, y, c + a)); s = (lambda a, b: (a, b)) if axis == "x" else (lambda a, b: (b, a)); q = Q("door_" + k); q.box(A(0, 1.05), (*s(1.09, .10), 2.09), "panel", TAN, .7, bev=.02)
	for o in (-1, 1):
		for y in (.55, 1.55): q.box(A(0, y, o * .055), (*s(.84, .03), .74), "panel", GREY, .7, bev=.015)
		q.box(A(.36, 1.05, o * .09), (*s(.06, .07), .22), "metal", YELLOW, .4, bev=.01)
	pts = [A(-.54, .02, weld * .065), A(-.54, 2.07, weld * .065), A(.54, 2.07, weld * .065), A(.54, .02, weld * .065)]
	for a, b in zip(pts[:-1], pts[1:]): n = int((b - a).length / .07); [q.pipe([a + (b - a) * (i / n), a + (b - a) * ((i + .8) / n)], .013 + rnd.random() * .006, "metal", [IRON, GREY, SOOT][i % 3], .2, 5) for i in range(n)]
door("suits", "x", 4.5, -.33, -1); door("galley", "x", 13, -.33, -1); door("bunks", "x", 12, 2.73, 1); door("radio", "z", 1.2, 24.17, -1)
def cut(k, at, yaw, lean):
	q = Q("cut_" + k); M = Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(lean, 4, "X"); o = Vector(B(*at)); q.box(o + M @ Vector((0, 0, 1.0)), (1.0, .10, 2.0), "panel", TAN, .7, M, .02); [q.box(o + M @ Vector((0, f * .055, y)), (.80, .03, .72), "panel", GREY, .7, M, .015) for y in (.5, 1.5) for f in (-1, 1)]
	e = [(-.5, 0), (-.5, 2.0), (.5, 2.0), (.5, 0)]; [q.pipe([o + M @ Vector((a[0], 0, a[1])), o + M @ Vector((b[0], 0, b[1]))], .045, "metal", SOOT, .9, 6) for a, b in zip(e[:-1], e[1:])]
cut("suits", (6.0, 0, .32), 0, .13); cut("galley", (14.6, 0, .32), 0, .13); cut("bunks", (10.3, 0, 2.08), math.pi, .13); cut("radio", (23.0, 0, 2.08), math.pi, .13)
# ---- the ducts themselves
p, q = P("ducts"), Q("ducts")
for (i, j) in sorted(CELLS):
	x0, x1, z0, z1, y0, y1 = i, i + 1, j, j + 1, DY, DY + DH
	hole = (i, j) in HOLES or (i, j) in WEAK
	if not hole: p.face([B(x0, y0, z0), B(x1, y0, z0), B(x1, y0, z1), B(x0, y0, z1)], "plate", GREY, .7, (0, 0, 1)); solid(x0, y0 - .2, z0, x1, y0, z1)
	p.face([B(x0, y1, z0), B(x1, y1, z0), B(x1, y1, z1), B(x0, y1, z1)], "plate", GREY, .7, (0, 0, -1)); solid(x0, y1, z0, x1, y1 + .2, z1)
	for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
		if ((i, j), (i + dx, j + dz)) in EDGE:
			if dx + dz > 0:                          # the seam where two lengths meet
				for s in (-1, 1): q.box(B(i + .5 + dx * .5 + (0 if dx else s * .485), y0 + DH / 2, j + .5 + dz * .5 + (s * .485 if dx else 0)), ((.05, .03) if dx else (.03, .05)) + (DH,), "metal", IRON, .6)
				q.box(B(i + .5 + dx * .5, y1 - .015, j + .5 + dz * .5), ((.05, 1) if dx else (1, .05)) + (.03,), "metal", IRON, .6); q.box(B(i + .5 + dx * .5, y0 + .006, j + .5 + dz * .5), ((.05, 1) if dx else (1, .05)) + (.012,), "metal", IRON, .6)
			continue
		if (i, j) == (2, 12) and dz == 1: continue             # the gap in the hull
		cx, cz = i + .5 + dx * .5, j + .5 + dz * .5; a, b = (B(cx - abs(dz) * .5, y0, cz - abs(dx) * .5), B(cx + abs(dz) * .5, y0, cz + abs(dx) * .5)); up = Vector((0, 0, DH)); p.face([a, b, b + up, a + up], "rib" if rnd.random() < .3 else "plate", GREY, .7, (-dx, dz, 0)); solid(cx - (.5 if dz else 0) - (0 if dx <= 0 else 0) + (0 if dz else (0 if dx > 0 else -.12)), y0 - .2, cz - (.5 if dx else 0) + (0 if dx else (0 if dz > 0 else -.12)), cx + (.5 if dz else 0) + (0 if dz else (.12 if dx > 0 else 0)), y1, cz + (.5 if dx else 0) + (0 if dx else (.12 if dz > 0 else 0)))
		k = rnd.random(); n = Vector((-dx, dz, 0)); m = (a + b) / 2
		if k < .2: q.box(m + Vector((0, 0, .62)) + n * .012, ((.02, .5) if dx else (.5, .02)) + (.2,), "metal", YELLOW, .6)
		elif k < .45: q.pipe([a + Vector((0, 0, .12)) + n * .03, b + Vector((0, 0, .12)) + n * .03], .02, "rubber", BLACK, .4, 6)
	if (i, j) in HOLES:                                       # down through the ceiling below
		for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)): cx, cz = i + .5 + dx * .5, j + .5 + dz * .5; a, b = B(cx - abs(dz) * .5, H, cz - abs(dx) * .5), B(cx + abs(dz) * .5, H, cz + abs(dx) * .5); up = Vector((0, 0, DY - H)); p.face([a, b, b + up, a + up], "plate", IRON, .7, (-dx, dz, 0))
		if (i, j) in DROP:
			for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)): q.box(B(i + .5 + dx * .48, H - .02, j + .5 + dz * .48), ((.06, 1.04) if dx else (1.04, .06)) + (.06,), "metal", YELLOW, .5)
	if (i, j) in GRILLE:
		for k in range(8): q.box(B(i + (k + .5) / 8, DY - .03, j + .5), (.028, 1, .05), "metal", IRON, .5)
		for k in (.25, .75): q.box(B(i + .5, DY - .05, j + k), (1, .03, .03), "metal", IRON, .5)
		solid(x0, y0 - .12, z0, x1, y0, z1)
for (i, j), k in WEAK.items():
	w = Q("weak_" + k); w.box(B(i + .5, DY - .012, j + .5), (.97, .97, .024), "plate", RUST, .95); [w.disc(B(i + .5 + a * .43, DY, j + .5 + b * .43), (0, 0, 1), .018, .012, "metal", IRON, .5, 6) for a in (-1, 1) for b in (-1, 1)]
	for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)): cx, cz = i + .5 + dx * .5, j + .5 + dz * .5; a, b = B(cx - abs(dz) * .5, H - 1.2, cz - abs(dx) * .5), B(cx + abs(dz) * .5, H - 1.2, cz + abs(dx) * .5); p.face([a, b, b + Vector((0, 0, 1.4)), a + Vector((0, 0, 1.4))], "plate", SOOT, .7, (-dx, dz, 0))
fx, fz = FAN[0] + .5, FAN[1] + .5; q.ring(B(fx, DY + DH / 2, fz), (0, 1, 0), (0, 0, 1), .455, .03, "metal", YELLOW, .5, 28, 8, BLACK); [q.pipe([B(fx + .1, DY + DH / 2, fz), B(fx + .1, DY + DH / 2 + math.sin(a) * .46, fz + math.cos(a) * .46)], .016, "metal", IRON, .5, 6) for a in (.5, 2.6, 4.7)]
f = Q("fan"); f.disc(B(fx - .04, DY + DH / 2, fz), (1, 0, 0), .075, .1, "metal", IRON, .4, 14)
for k in range(5):
	a = math.tau * k / 5; u = Vector((0, math.cos(a), math.sin(a))); R = Matrix((u, Vector((1, 0, 0)).cross(u) * -1, Vector((1, 0, 0)))).transposed().to_4x4() @ Matrix.Rotation(.55, 4, "X"); f.box(B(fx, DY + DH / 2, fz) + u * .25, (.36, .17, .012), "metal", TAN, .7, R, .003)
# ---- suit room: six lockers, six hooks, nobody
q = Q("west"); RACKS = [1.75 + i * 1.12 for i in range(6)]; NAMES = J_ = ["PRUITT", "OKAFOR", "MARSH", "LINDQVIST", "HALE", "DELACROIX"]
for i, x in enumerate(RACKS):
	q.box(B(x, 1.05, -6.34), (1.0, .06, 2.1), "metal", GREY, .6); [q.box(B(x + s * .5, 1.05, -6.05), (.05, .62, 2.1), "metal", BONE, .6, bev=.01) for s in (-1, 1)]; q.box(B(x, 2.08, -6.05), (1.04, .64, .06), "metal", BONE, .6); q.box(B(x, .10, -6.05), (1.0, .62, .2), "metal", BONE, .6); q.box(B(x, 2.02, -5.735), (.7, .02, .14), "metal", YELLOW, .4); q.pipe([B(x, 1.86, -6.3), B(x, 1.86, -6.1), B(x, 1.78, -6.06)], .014, "metal", TAN, .3, 6)
	# its door, hanging the wrong way: something pushed
	a = [2.2, 1.7, 2.45, 1.2, 2.0, 1.55][i]; d = Vector((math.cos(a), math.sin(a) * -1, 0)); h_ = B(x - .48, 1.06, -5.73); M = Matrix((d, Vector((0, 0, 1)).cross(d), Vector((0, 0, 1)))).transposed().to_4x4(); q.box(h_ + d * .47, (.94, .03, 1.66), "panel", TAN, .75, M @ Matrix.Rotation([.05, -.03, .09, .02, -.06, .04][i], 4, "Y"), .008); q.pipe([h_ + d * .86 + Vector((0, 0, -.12)), h_ + d * .95 + Vector((0, 0, .03)), h_ + d * .90 + Vector((0, 0, .1))], .012, "metal", IRON, .5, 6)
	solid(x - .52, 0, -6.6, x + .52, .2, -5.73); solid(x - .52, 2.05, -6.6, x + .52, 2.11, -5.73); solid(x - .53, 0, -6.6, x - .47, 2.1, -5.73)
solid(RACKS[-1] + .47, 0, -6.6, RACKS[-1] + .53, 2.1, -5.73)
q.box(B(3.6, .42, -3.4), (3.0, .46, .07), "metal", SAGE, .5, 0, .02); [q.box(B(3.6 + s * 1.2, .2, -3.4), (.08, .4, .4), "metal", IRON, .5) for s in (-1, 1)]; solid(2.1, 0, -3.63, 5.1, .455, -3.17)
q.box(B(6.7, .45, -4.55), (1.0, .8, .9), "metal", OXBLOOD, .7, 0, .03); q.box(B(6.7, .45, -4.55), (1.03, .06, .93), "metal", IRON, .5); solid(6.2, 0, -4.95, 7.2, .9, -4.15); q.box(B(5.6, .25, -4.4), (.8, .7, .5), "metal", YELLOW, .7, .2, .03); solid(5.2, 0, -4.75, 6.0, .5, -4.05); q.box(B(6.95, 1.15, -4.7), (.6, .6, .5), "metal", TAN, .7, -.15, .03); solid(6.65, .9, -5.0, 7.25, 1.4, -4.4)
q.box(B(7.72, .5, -2.4), (.5, 1.1, 1.0), "metal", SAGE, .6, 0, .02); solid(7.45, 0, -2.95, 7.99, 1.0, -1.85)
# ---- galley: the table's set
q = Q("galley"); tx, tz = 13.0, -3.7; q.box(B(tx, .76, tz), (2.7, 1.15, .05), "metal", TAN, .4, 0, .02); q.box(B(tx, .735, tz), (2.74, 1.19, .03), "metal", IRON, .4); [q.box(B(tx + s * .95, .37, tz), (.1, .5, .74), "metal", IRON, .5) for s in (-1, 1)]; [q.box(B(tx + s * .95, .03, tz), (.14, .8, .06), "metal", IRON, .5) for s in (-1, 1)]; solid(tx - 1.36, .7, tz - .58, tx + 1.36, .79, tz + .58); [solid(tx + s * .95 - .1, 0, tz - .3, tx + s * .95 + .1, .7, tz + .3) for s in (-1, 1)]
STOOLS = [(tx - .9, tz - .92), (tx, tz - .95), (tx + .9, tz - .92), (tx - .9, tz + .92), (tx, tz + .95), (tx + .9, tz + .92)]
for x, z in STOOLS: q.disc(B(x, .40, z), (0, 0, 1), .19, .05, "metal", OXBLOOD, .5, 18); q.pipe([B(x, .02, z), B(x, .4, z)], .035, "metal", GREY, .4, 8); q.disc(B(x, 0, z), (0, 0, 1), .17, .025, "metal", IRON, .5, 16); solid(x - .17, 0, z - .17, x + .17, .455, z + .17)
q.box(B(12.4, .44, -6.68), (5.6, .62, .88), "panel", SAGE, .5, 0, .015); q.box(B(12.4, .90, -6.67), (5.66, .66, .05), "metal", GREY, .4, 0, .012); solid(9.55, 0, -7, 15.23, .925, -6.34); [q.box(B(9.95 + i * .7, .46, -6.355), (.62, .02, .7), "panel", TAN, .5, 0, .008) for i in range(8)]; [q.box(B(10.15 + i * .7, .7, -6.335), (.18, .02, .025), "metal", IRON, .3) for i in range(8)]
q.box(B(11.9, 1.75, -6.8), (4.0, .36, .55), "panel", PALE, .5, 0, .015); solid(9.9, 1.47, -7, 13.9, 2.03, -6.6); [q.box(B(10.3 + i * .8, 1.75, -6.61), (.74, .02, .5), "panel", BONE, .5, 0, .008) for i in range(5)]
q.box(B(16.45, 1.0, -6.6), (.9, .75, 2.0), "metal", BONE, .55, 0, .04); q.box(B(16.45, 1.25, -6.21), (.8, .03, 1.3), "metal", PALE, .5, 0, .02); q.box(B(16.45, .28, -6.21), (.8, .03, .44), "metal", PALE, .5, 0, .02); q.box(B(16.12, 1.2, -6.17), (.04, .05, .5), "metal", IRON, .3); solid(16.0, 0, -6.99, 16.9, 2.0, -6.2)
q.box(B(15.55, .62, -6.55), (.7, .75, 1.24), "metal", YELLOW, .6, .06, .03); solid(15.24, 0, -6.95, 15.95, 1.24, -6.15)
q.box(B(9.62, .5, -2.4), (.4, 1.0, 1.0), "metal", IRON, .6, 0, .02); solid(9.5, 0, -2.9, 9.85, 1.0, -1.9)
q.pipe([B(tx, H, tz), B(tx, 1.95, tz)], .012, "rubber", BLACK, .3, 6); q.pipe([B(tx, 1.97, tz), B(tx, 1.80, tz)], .05, "metal", OXBLOOD, .3, 20, False, .26); q.disc(B(tx, 1.95, tz), (0, 0, 1), .05, .06, "metal", OXBLOOD, .3, 14)
for i, (x, z) in enumerate(STOOLS): s = 1 if z > tz else -1; q.disc(B(x, .787, tz + s * .36), (0, 0, 1), .125, .008, "metal", PALE, .2, 20); q.disc(B(x + .19, .787, tz + s * .30), (0, 0, 1), .036, .085, "metal", [TEAL, YELLOW, RED, SAGE, PALE, TAN][i], .2, 12); q.box(B(x - .17, .79, tz + s * .36), (.02, .17, .004), "metal", GREY, .1)
# ---- bunks: two stacks against the door, one where it belongs
def stack(x, z, yaw, tip=0.0, c=OXBLOOD, zn="bunks"):
	q = Q(zn); M = Matrix.Translation(B(x, 0, z)) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(tip, 4, "X"); rot = M.to_3x3().to_4x4(); A = lambda a, b, y: M @ Vector((a, b, y))
	for sx in (-1, 1):
		for sy in (-1, 1): q.pipe([A(sx * .97, sy * .43, 0), A(sx * .97, sy * .43, 1.72)], .024, "metal", IRON, .5, 8)
		for y in (.5, 1.62): q.pipe([A(sx * .97, -.43, y), A(sx * .97, .43, y)], .02, "metal", IRON, .5, 6)
	for y in (.36, 1.32):
		q.box(A(0, 0, y), (1.94, .84, .05), "metal", GREY, .5, rot); q.box(A(0, 0, y + .09), (1.88, .80, .13), "rubber", PALE, .5, rot, .05); q.box(A(.12, 0, y + .165), (1.5, .83, .045), "cloth", c, .4, rot, .02); q.box(A(-.75, 0, y + .20), (.32, .52, .1), "rubber", WHITE, .3, rot, .04)
	[q.pipe([A(.97, s * .15, .4), A(.97, s * .15, 1.6)], .014, "metal", IRON, .5, 6) for s in (-1, 1)]; [q.pipe([A(.97, -.15, y), A(.97, .15, y)], .012, "metal", IRON, .5, 6) for y in (.6, .85, 1.1)]
stack(11.3, 3.55, 0, 0, OXBLOOD, "bed_a"); stack(12.95, 3.62, .12, 0, TEAL, "bed_b"); stack(9.4, 8.45, 0, 0, YELLOW)
BEDS = {"a": [11.3, 3.55], "b": [12.95, 3.62]}          # two of them get moved again
for x, z in ((9.4, 8.45),): solid(x - 1.0, .3, z - .45, x + 1.0, .56, z + .45); solid(x - 1.0, 1.26, z - .45, x + 1.0, 1.52, z + .45); [solid(x + s * .97 - .03, 0, z - .45, x + s * .97 + .03, 1.7, z + .45) for s in (-1, 1)]
q = Q("bunks"); q.box(B(15.62, .55, 4.2), (.7, 1.3, 1.1), "metal", SAGE, .6, 0, .02); solid(15.27, 0, 3.55, 15.97, 1.1, 4.85)
q.box(B(8.45, .25, 6.7), (.7, .8, .5), "metal", TAN, .7, .1, .03); solid(8.1, 0, 6.3, 8.8, .5, 7.1); q.box(B(8.3, .5, 5.75), (.5, .8, 1.0), "metal", OXBLOOD, .7, 0, .03); solid(8.05, 0, 5.35, 8.55, 1.0, 6.15)
[q.pipe([B(x0, .006, z0), B(x0 + dx, .006, z0 + dz)], .006, "metal", PALE, .3, 4) for x0, z0, dx, dz in ((10.3, 8.0, .5, -3.9), (10.36, 8.0, .52, -3.9), (12.2, 8.1, -.1, -3.9), (12.3, 8.1, -.08, -3.9), (13.9, 8.0, -.35, -3.7), (14.0, 8.0, -.33, -3.7), (12.1, 6.3, .6, -2.0))]
# ---- the radio room: mattresses on the walls, and one light still on
q = Q("radio")
for i, (x, z, yw) in enumerate(((25.2, -1.18, 0), (26.4, -1.16, 0), (27.7, -1.19, 0), (28.88, -.1, 1.57), (28.86, 2.7, 1.57), (25.5, 3.58, 0), (27.2, 3.6, 0))): q.box(B(x, 1.15 + (i % 3) * .08, z), (1.12, .16, 1.95), "rubber", [PALE, BONE, PALE][i % 3], .5, yw + [.02, -.03, .04, 0, .03, -.05, .02][i], .06, (), 2); [q.box(B(x + (0 if yw else 0), y, z), (1.16, .19, .05), "cloth", [OXBLOOD, TEAL, YELLOW][i % 3], .4, yw) for y in (.7, 1.6)]
q.box(B(28.35, .78, 1.2), (.85, 2.2, .06), "metal", SAGE, .4, 0, .02); q.box(B(28.45, .38, 1.2), (.6, 2.0, .74), "metal", GREY, .5); solid(27.92, 0, .1, 28.8, .81, 2.3)
q.box(B(28.6, 1.45, 1.2), (.35, 1.9, 1.1), "metal", IRON, .5, 0, .03)
for i in range(3):
	z = .55 + i * .65; q.box(B(28.41, 1.62, z), (.02, .5, .42), "metal", BLACK, .2); q.box(B(28.41, 1.18, z), (.02, .5, .3), "metal", TAN, .3); [q.disc(B(28.40, 1.18 + (k % 2) * .12 - .06, z - .16 + (k // 2) * .16), (-1, 0, 0), .034, .006, "metal", IRON, .2, 24) for k in range(6)]; [q.disc(B(28.394, 1.18 + (k % 2) * .12 - .06, z - .16 + (k // 2) * .16), (-1, 0, 0), .026, .024, "metal", [YELLOW, RED, PALE][k % 3], .2, 24) for k in range(6)]; [q.box(B(28.369, 1.18 + (k % 2) * .12 - .06 + .012 * math.cos(k * 1.7), z - .16 + (k // 2) * .16 + .012 * math.sin(k * 1.7)), (.004, .005, .022), "metal", BLACK, .1, Matrix.Rotation(-k * 1.7, 4, "X")) for k in range(6)]
q.disc(B(27.1, .40, 1.2), (0, 0, 1), .22, .06, "metal", OXBLOOD, .5, 18); q.pipe([B(27.1, .02, 1.2), B(27.1, .4, 1.2)], .035, "metal", GREY, .4, 8); q.disc(B(27.1, 0, 1.2), (0, 0, 1), .24, .03, "metal", IRON, .5, 16); q.box(B(26.86, .82, 1.2), (.05, .4, .5), "metal", OXBLOOD, .5, 0, .02); [q.pipe([B(27.02, .40, 1.2 + s * .1), B(26.88, .44, 1.2 + s * .1), B(26.835, .52, 1.2 + s * .1), B(26.832, .95, 1.2 + s * .1)], .014, "metal", GREY, .4, 7) for s in (-1, 1)]; solid(26.85, 0, .98, 27.32, .46, 1.42)
for i in range(7):       # out of the back of the desk, down, and away across the floor to wherever they used to go
	x0, z0 = rnd.uniform(25, 27.5), rnd.uniform(-.9, 3.2); zs = .45 + i * .25; c_ = [BLACK, OXBLOOD, YELLOW][i % 3]; q.disc(B(28.15, .52, zs), (-1, 0, 0), .024, .03, "metal", IRON, .3, 14)
	way = [B(28.16, .52, zs), B(28.06, .515, zs), B(27.99, .47, zs), B(27.95, .36, zs), B(27.93, .20, zs), B(27.89, .07, zs), B(27.80, .018, zs)] + [B(27.80 + (x0 - 27.80) * t, .013, zs + (z0 - zs) * t + math.sin(t * 7 + i) * .2 * min(1, t * 4)) for t in np.linspace(.08, 1, 13)]
	q.pipe(way, .011, "rubber", c_, .3, 7); d_ = (way[-1] - way[-2]).normalized(); q.pipe([way[-1], way[-1] + d_ * .05], .017, "metal", GREY, .3, 10); q.pipe([way[-1] + d_ * .05, way[-1] + d_ * .075], .009, "metal", YELLOW, .3, 8)
# corridor: what they left in it
q = Q("west"); q.box(B(20.8, .3, .42), (1.3, .6, .6), "metal", TAN, .7, .05, .03); solid(20.1, 0, .1, 21.5, .6, .75)
q.box(B(8.6, .45, 2.05), (.7, .55, .9), "metal", SAGE, .6, 0, .03); solid(8.25, 0, 1.75, 8.95, .9, 2.35)
# the outer door's three bolts, and the machine they belong to
for i, z in enumerate((.45, 1.2, 1.95)): q.box(B(.10, 2.42, z), (.18, .3, .26), "metal", [OXBLOOD, TEAL, YELLOW][i], .5, 0, .02)
props_ = [("suitcase", (4.4, .0, -1.1), 4, .8), ("toolbox", (3.0, .455, -3.4), 20), ("duck", (6.95, 1.4, -4.75), 200, .55), ("spectacles", (4.3, .46, -3.42), 30), ("tank", (1.35, 0, -1.2), 10), ("drum", (1.5, 0, -2.0), 40),
	("chess", (13.0, .785, -3.7), 12, .62), ("cans", (12.15, .785, -4.0), 30, 1.2), ("cans", (13.95, .785, -3.42), 200, 1.2), ("notepads", (13.0, .925, -6.55), 4, .5), ("notepads", (12.75, .787, -3.25), 8, .32), ("notepads", (13.35, .787, -4.1), 190, .32), ("kettle", (10.4, .925, -6.6), 200, .95), ("pot", (11.3, .925, -6.62), 30, 1.1), ("jug", (14.6, .925, -6.6), 0, .9), ("boombox", (10.9, 2.03, -6.8), 180, .7), ("postcards", (17.185, 1.45, -2.6), 270, .9), ("tool_chest", (9.9, 0, -5.3), 270), ("bin", (16.6, 0, -1.2), 10),
	("ukulele", (15.55, 1.1, 4.45), 100, 1.0), ("photo", (15.6, 1.1, 3.95), 200, .9), ("alarm", (15.55, 1.1, 4.15), 250, 1.0), ("baseball", (14.9, .04, 6.9), 0, 1.0), ("pillow", (14.4, 0, 7.9), 30, .7), ("suitcase", (13.9, 0, 8.6), 184, .8), ("medkit", (8.5, .5, 6.75), 70), ("stool", (15.3, 0, 8.4), 20),
	("radio", (28.15, .81, 1.55), 270, 1.05), ("instrument", (28.25, .81, .55), 270, 1.0), ("boombox", (25.0, 0, -.7), 40, .8), ("notepads", (27.98, .815, 1.0), 80, .3), ("rack", (25.0, 0, 3.2), 180, .85), ("tank", (22.6, 0, .4), 0), ("bin", (7.3, 0, .45), 80), ("cabinet_a", (17.5, 0, .25), 0), ("cabinet_b", (18.6, 0, .25), 0), ("drum", (15.9, 0, 2.0), 0)]
for a in props_: prop(GAME, *a)
solid(17.2, 0, 0, 19.1, 1.12, .5); solid(1.15, 0, -2.4, 1.9, .93, -1.0)
for i in range(14): prop(GAME, "strip_light", (1.4 + i * 1.7, 2.74, 1.2), 90, 1.0, 180) if i % 4 == 1 else None
# ---- light. E: what's still running. 1: the lamps the crew bring.
COLD, AMB, REDC, BLUE, GRN, WARM = (.80, .92, 1), (1, .55, .2), (1, .1, .04), (.28, .5, 1), (.35, 1, .55), (1, .74, .42)
light("E", (4.5, 2.7, -3.4), COLD, 13, (1.2, .12)); light("E", (7.9, 2.1, -3.3), AMB, 2.4, (.1, .1), (-1, -.4, 0)); light("E", (2.0, 2.3, -.8), REDC, 2.2, (.15, .15), (0, -.6, -1))
light("E", (13, 1.79, -3.7), WARM, 34, (.4, .4)); light("E", (9.6, 2.1, -3.2), AMB, 2.4, (.1, .1), (1, -.4, 0)); light("E", (16.4, 2.7, -5.4), COLD, 5, (.3, .3))
light("E", (12, 2.7, 6.2), REDC, 10, (.5, .5)); light("E", (15.5, 1.9, 4.2), WARM, 6, (.2, .2), (-.3, -1, .2)); light("E", (8.1, 2.1, 6.0), AMB, 2.6, (.1, .1), (1, -.4, 0))
light("E", (5.5, 2.7, 1.2), AMB, 3.5, (.3, .1)); light("E", (17.6, 2.7, 1.2), AMB, 1.6, (.3, .1)); light("E", (23.6, 2.5, 1.2), REDC, 5, (.4, .1), (-.4, -1, 0)); light("E", (.4, 2.4, 1.2), BLUE, 1.3, (.1, 1.0), (1, -.6, 0))
light("E", (28.3, 1.62, 1.2), GRN, 5, (.4, 1.6), (-1, -.1, 0)); light("E", (28.0, 1.5, 1.6), AMB, 7, (.15, .15), (-1, -.3, 0))
for (i, j) in HOLES: light("E", (i + .5, 2.78, j + .5), {(2, -4): COLD, (6, -6): COLD, (16, -4): WARM, (16, -7): COLD, (15, 6): REDC, (2, 1): AMB, (11, 1): AMB}[(i, j)], 7 if (i, j) in DROP else 3.5, (.8, .8), (0, 1, 0), False)
light("E", (2.5, 3.5, 12.9), BLUE, 5, (.6, .6), (0, 0, -1), False)
for x, z in ((12.5, 2.0), (16.5, .5), (18.5, -4.4), (22.5, -1.4), (20.5, 3.4), (6.5, -2.4), (2.5, 6.5)): q = Q("ducts"); q.box(B(x, DY + DH - .03, z), (.16, .16, .05), "metal", AMBER, .1, 0, .01); light("E", (x, DY + DH - .07, z), AMB, 1.5, (.1, .1), (0, -1, 0), False)
for x, y, z, w in ((3.2, 2.3, 1.9, 26), (9.5, 2.3, .5, 26), (15.0, 2.3, 1.9, 26), (21.5, 2.3, .6, 22), (6.4, 2.2, -1.3, 34), (15.5, 2.3, -1.4, 34), (9.0, 2.2, 4.2, 34), (25.2, 2.3, 2.9, 14)):
	light("1", (x, y, z), (1, 1, 1), w, (.25, .25), (.15, -1, .1)); q = Q("lamps"); q.pipe([B(x, .02, z), B(x, y - .06, z)], .016, "metal", YELLOW, .3, 7); [q.pipe([B(x, .35, z), B(x + math.cos(a) * .3, .01, z + math.sin(a) * .3)], .012, "metal", IRON, .3, 6) for a in (.4, 2.5, 4.6)]; q.box(B(x, y, z), (.2, .2, .12), "metal", BLACK, .3, 0, .02)
json.dump({"solids": SOL, "beds": BEDS, "drops": {v: list(k) for k, v in DROP.items()}, "grilles": [list(k) for k in GRILLE], "weak": {v: list(k) for k, v in WEAK.items()}, "fan": list(FAN), "doors": {k: list(v) for k, v in DOORS.items()}, "racks": RACKS, "names": NAMES, "stools": STOOLS, "cells": sorted(map(list, CELLS)),
	"latches": {"suits": [7.94, 1.72, -3.3, -90], "galley": [9.56, 1.72, -3.2, 90], "bunks": [8.06, 1.72, 6.0, 90]}}, open(GAME + "/data/quarters.json", "w"))
if "data" in sys.argv: print(len(SOL), "solids"); sys.exit()
bake(GAME, "quarters", {"lm_west": 1024, "lm_galley": 1024, "lm_bunks": 1024, "lm_radio": 512, "lm_ducts": 1024}, "quick" in sys.argv, 72)
