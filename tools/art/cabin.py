"""The cabin of the Ares: seven seats, a front window, a porthole, a closet, a vent, six breakers.
python cabin.py GAME_DIR [quick]      -> models/cabin.glb, textures/cabin_*.png. Forward is -z; the floor is y = 0.
python cabin.py GAME_DIR night [quick] -> models/den.glb: the same place two days later, with the seats taken out, a lamp on a crate, and the closet made into an airlock."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
GAME = sys.argv[1]; NIGHT = "night" in sys.argv; start(5); rnd = random.Random(5); p, q = P(), Q()
SEC = [(-1.5, 0), (1.5, 0), (2.15, .75), (2.15, 1.75), (1.55, 2.45), (-1.55, 2.45), (-2.15, 1.75), (-2.15, .75)]; Z0, Z1 = -2.5, 2.6
ribs = [Z0, -1.65, -.75, .35, 1.2, 1.95, Z1]; VENT = (0, .55, .92, .62); PORT = (1.25, -.2, .42)
def inward(a, b): m = Vector(((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2)); return (Vector((0, 0, 1.2)) - m).normalized()
for za, zb in zip(ribs[:-1], ribs[1:]):
	for i in range(8):
		a, b = SEC[i], SEC[(i + 1) % 8]; n = inward(a, b); side = ["floor", "low", "wall", "high", "ceil", "high", "wall", "low"][i]
		m, c, w = {"floor": ("tread", DARK, .5), "low": ("rubber", GREY, .4), "wall": ("pad", CREAM, .3), "high": ("panel", CREAM, .3), "ceil": ("panel", BONE, .3)}[side]
		A = lambda t, z, o=.0: B(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, z) + n * o
		if side == "wall" and a[0] < 0 and za < PORT[1] < zb:                      # the porthole
			p.holed(B(-2.15, .75, za), B(0, 0, 1), B(0, 1, 0), zb - za, 1.0, PORT[1] - za, PORT[0] - .75, PORT[2], "panel", CREAM, .3, n); continue
		if side == "wall" and i == 6 and za == 1.2: m, c = "panel", BONE
		if side == "ceil" and za < VENT[1] < zb:
			z2, z3, h = VENT[1] - VENT[3] / 2, VENT[1] + VENT[3] / 2, VENT[2] / 2
			for x0, x1, y0, y1 in ((-1.55, -h, za, zb), (h, 1.55, za, zb), (-h, h, za, z2), (-h, h, z3, zb)): p.face([B(x0, 2.45, y0), B(x1, 2.45, y0), B(x1, 2.45, y1), B(x0, 2.45, y1)], m, c, w, n)
			for x0, x1, y0, y1 in ((-h, h, z2, z2), (-h, h, z3, z3), (-h, -h, z2, z3), (h, h, z2, z3)): p.face([B(x0, 2.45, y0), B(x1, 2.45, y1), B(x1, 2.75, y1), B(x0, 2.75, y0)], "plate", DARK, .4, B(-(x0 + x1), 0, (VENT[1] * 2 - y0 - y1)))
			p.face([B(-h, 2.75, z2), B(h, 2.75, z2), B(h, 2.75, z3), B(-h, 2.75, z3)], "plate", BLACK, .4, n); continue
		p.face([A(0, za), A(1, za), A(1, zb), A(0, zb)], m, c, w, n)
		if side == "wall":                                                        # a coloured belt line and quilting buttons
			q.box(A(.5, (za + zb) / 2, .012), (.03, zb - za - .1, .10), "metal", ORANGE, .2); [q.disc(A(t, za + (zb - za) * u, .0), n, .016, .012, "metal", BRASS, .2, 8) for t in (.16, .84) for u in (.2, .5, .8)]
	# the rib: a hoop of formed metal with holes punched in it
for z in ribs[1:-1]:
	for i in range(8):
		a, b = SEC[i], SEC[(i + 1) % 8]; n = inward(a, b); d = Vector((b[0] - a[0], 0, b[1] - a[1])); l = d.length; d.normalize(); m = B((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z) + n * (.045 if i else .008); R = Matrix((d, Vector((0, 1, 0)), n)).transposed().to_4x4()
		if i == 4 and False: continue
		q.box(m, (l + .02, .11, .09 if i else .02), "metal", STEEL if i else YELLOW, .3, R, .012 if i else 0)
		if i: [q.disc(m + d * (l * (k + .5) / 5 - l / 2) + n * .046, n, .022, .003, "metal", BLACK, .2, 10) for k in range(5)]
# strips along the ceiling, handrails, conduits
for s in (-1, 1):
	q.box(B(s * .95, 2.42, 0), (.2, 4.4, .05), "metal", WHITE, .0, bev=.02); q.box(B(s * .95, 2.435, 0), (.28, 4.6, .03), "metal", STEEL, .2)
	q.pipe([B(s * 1.72, 2.05, -2.2), B(s * 1.72, 2.05, 2.3)], .018, "metal", YELLOW, .4, 10); [q.pipe([B(s * 1.72, 2.05, z), B(s * 1.86, 2.13, z)], .014, "metal", STEEL, .3, 6) for z in (-2.1, -1.2, -.2, .8, 1.6, 2.2)]
	for k, (y, r, c) in enumerate(((.66, .022, BLACK), (.61, .030, TEAL), (.55, .018, BRASS))): q.pipe([B(s * (2.09 - k * .035), y, -2.4), B(s * (2.09 - k * .035), y, 2.55)], r, "rubber", c, .3, 7)
	for z in (-1.2, .0, .8, 1.6): q.box(B(s * 1.98, .605, z), (.10, .05, .19), "metal", STEEL, .3)
# front: a bulkhead with one long window in two panes
WIN = [(-1.28, 1.06), (1.28, 1.06), (1.02, 1.98), (-1.02, 1.98)]; fr = (0, 1, 0)
F = lambda x, y, z=Z0: B(x, y, z)
for pts in ([(-1.5, 0), (1.5, 0), (2.15, .75), (1.28, 1.06), (-1.28, 1.06), (-2.15, .75)], [(-2.15, .75), (-1.28, 1.06), (-1.02, 1.98), (-1.55, 2.45), (-2.15, 1.75)], [(2.15, .75), (2.15, 1.75), (1.55, 2.45), (1.02, 1.98), (1.28, 1.06)], [(-1.02, 1.98), (1.02, 1.98), (1.55, 2.45), (-1.55, 2.45)]): p.face([F(*x) for x in pts], "panel", BONE, .3, B(0, 0, 1))
for a, b in zip(WIN, WIN[1:] + WIN[:1]):
	p.face([F(*a), F(*b), F(b[0] * 1.05, 1.52 + (b[1] - 1.52) * 1.08, Z0 - .22), F(a[0] * 1.05, 1.52 + (a[1] - 1.52) * 1.08, Z0 - .22)], "metal", DARK, .3, B(-(a[0] + b[0]), 3.04 - a[1] - b[1], 0)); q.pipe([F(*a, Z0 + .02), F(*b, Z0 + .02)], .035, "rubber", BLACK, .2, 8)
	for k in range(9): t = (k + .5) / 9; q.disc(F(a[0] + (b[0] - a[0]) * t, 1.52 + (a[1] + (b[1] - a[1]) * t - 1.52) * 1.14, Z0), B(0, 0, 1), .013, .012, "metal", BRASS, .2, 8)
q.box(F(0, 1.52, Z0 - .06), (.07, .14, .95), "metal", STEEL, .3, 0, .01)
q.box(F(0, 2.21, Z0 + .05), (.78, .12, .27), "metal", ORANGE, .25, 0, .03); q.box(F(0, 2.21, Z0 + .112), (.68, .012, .19), "metal", BLACK, .2)            # the mission clock's case
# the console: a sloped desk the width of the ship, all of it switches
S0, S1 = (.98, -2.44), (.72, -1.86)
def desk(x, t, o=0): n = Vector((0, S0[0] - S1[0], 0)); y, z = S0[0] + (S1[0] - S0[0]) * t, S0[1] + (S1[1] - S0[1]) * t; nn = B(0, .58, .26).normalized(); return B(x, y, z) + nn * o
nn = B(0, .58, .26).normalized(); du = Vector((1, 0, 0)); dv = nn.cross(du); RD = Matrix((du, dv, nn)).transposed().to_4x4()
p.face([desk(-1.42, 0), desk(1.42, 0), desk(1.42, 1), desk(-1.42, 1)], "panel", GREY, .3, nn); p.face([desk(-1.42, 1), desk(1.42, 1), B(1.42, .3, -1.98), B(-1.42, .3, -1.98)], "panel", CREAM, .3, B(0, 0, 1)); q.pipe([desk(-1.44, 1), desk(1.44, 1)], .028, "rubber", ORANGE, .2, 8)
for s in (-1, 1): p.face([desk(s * 1.42, 0), desk(s * 1.42, 1), B(s * 1.42, .3, -1.98), B(s * 1.42, .3, -2.44)], "panel", CREAM, .3, (s, 0, 0))
p.face([B(-1.42, .3, -1.98), B(1.42, .3, -1.98), B(1.42, .3, -2.44), B(-1.42, .3, -2.44)], "metal", DARK, .4, (0, 0, -1)); [q.box(B(x, .155, -2.24), (.16, .44, .33), "metal", STEEL, .4, 0, .02) for x in (-1.30, 0, 1.30)]; q.box(B(0, .15, -2.44), (2.7, .06, .32), "metal", DARK, .4)
for x, z, w, d_, y in ((.9, -2.16, .26, .20, .98), (-1.18, -2.2, .26, .20, .93), (1.24, -2.2, .26, .20, .93), (.17, -2.27, .11, .11, .92)): q.box(B(x, y - .08, z), (w, d_, .162), "metal", DARK, .3, 0, .012)
for i in range(26):
	for j in range(7):
		x, t = -1.32 + i * .1056, .1 + j * .135; r = rnd.random()
		if abs(abs(x) - .56) < .3 and j < 4 or abs(x) < .16: continue
		at = desk(x, t); c = rnd.choice((RED, YELLOW, TEAL, WHITE, WHITE, BLACK, ORANGE))
		if r < .4: q.box(at + nn * .008, (.03, .03, .018), "metal", c, .1, RD, .003)
		elif r < .62: q.disc(at, nn, .015, .02, "metal", c, .1, 8)
		elif r < .85: q.disc(at, nn, .009, .006, "metal", STEEL, .1, 6); q.pipe([at, at + nn * .03 + dv * rnd.choice((-.014, .014))], .0045, "metal", WHITE, .1, 5)
for x in (-.56, .56):                                                       # each pilot: three dials and a scope
	for k, (dx, t, r) in enumerate(((-.17, .22, .065), (.0, .2, .085), (.18, .22, .065), (-.1, .46, .04), (.1, .46, .04))): at = desk(x + dx, t); q.disc(at, nn, r, .02, "metal", BLACK, .1, 20); q.ring(at + nn * .02, du, dv, r, .008, "metal", BRASS, .1, 20, 6); q.disc(at + nn * .002, nn, r * .88, .02, "metal", CREAM, .1, 18); q.box(at + nn * .025, (.004, r * 1.1, .003), "metal", RED, .1, RD @ Matrix.Rotation(rnd.uniform(-2, 2), 4, "Z"))
	q.pipe([B(x, .74, -1.92), B(x, .84, -1.72), B(x, .86, -1.66)], .02, "metal", STEEL, .2, 8); q.pipe([B(x - .16, .97, -1.66), B(x - .15, .86, -1.66), B(x + .15, .86, -1.66), B(x + .16, .97, -1.66)], .02, "rubber", BLACK, .2, 8)            # a yoke
q.box(desk(0, .5, .02), (.24, .5, .05), "metal", ORANGE, .2, RD, .01); q.box(desk(0, .5, .048), (.05, .4, .012), "metal", BLACK, .1, RD)       # the slot the big lever runs in
# seats
def seat(x, z, s=1.0, c=ORANGE, head=True, low=0.0, shell=STEEL):
	y = .40 * s - low; q.box(B(x, y / 2, z), (.16, .2, y), "metal", STEEL, .3, 0, .02); q.box(B(x, .03, z), (.4 * s, .46 * s, .06), "metal", DARK, .3, 0, .015); q.box(B(x, y + .03, z - .05), (.50 * s, .60 * s, .07), "metal", shell, .2, 0, .025); q.box(B(x, y + .09, z - .05), (.44 * s, .56 * s, .08), "pad", c, .2, 0, .035, (), 2)
	T = Matrix.Rotation(math.radians(-9), 4, "X"); h = .72 * s; k = B(x, y + .055 + h / 2, z + .272 * s); [q.box(B(x + e * .17 * s, y + .06, z + .25 * s), (.05, .10, .16), "metal", DARK, .3, 0, .01) for e in (-1, 1)]; q.box(k + T @ Vector((0, -.05, 0)), (.50 * s, .05, h + .06), "metal", shell, .2, T, .03); q.box(k, (.42 * s, .08, h), "pad", c, .2, T, .035, (), 2)
	for e in (-1, 1): q.box(k + T @ Vector((e * .215 * s, .03, 0)), (.05, .1, h * .9), "pad", DARK, .2, T, .02); q.box(B(x + e * .27 * s, y + .24, z + .02), (.05, .34 * s, .035), "rubber", DARK, .2, 0, .012); q.pipe([B(x + e * .27 * s, y + .05, z + .1), B(x + e * .27 * s, y + .23, z + .1)], .014, "metal", STEEL, .2, 6)
	if head: q.box(k + T @ Vector((0, .02, h / 2 + .10)), (.27 * s, .10, .16 * s), "pad", c, .2, T, .035, (), 2); [q.pipe([k + T @ Vector((e * .07, -.02, h / 2 - .03)), k + T @ Vector((e * .07, .0, h / 2 + .06))], .01, "metal", STEEL, .2, 6) for e in (-1, 1)]
SEATS = {"gary": (-.56, -1.12, .95), "ares": (.56, -1.12, 1.05), "zebra": (-1.22, .02, 1.0), "nibs": (0, .02, .8), "kepler": (1.22, .02, 1.08), "reg": (-.45, 1.22, .92), "buttons": (.55, 1.22, .85)}
for i, (k, v) in enumerate(SEATS.items() if not NIGHT else ()): seat(*v, c=ORANGE if k != "kepler" else TEAL, head=k != "kepler")
# back: a closet that shouldn't be asked to hold that much, and lockers
D = (.42, 1.30, .10, 1.98); bk = B(0, 0, -1)
for x0, x1, y0, y1 in ((-1.5, D[0], 0, 2.45), (D[1], 1.5, 0, 2.45), (D[0], D[1], 0, D[2]), (D[0], D[1], D[3], 2.45)): p.face([B(x0, y0, Z1), B(x1, y0, Z1), B(x1, y1, Z1), B(x0, y1, Z1)], "panel", BONE, .3, bk)
for s in (-1, 1): p.face([B(s * 1.5, 0, Z1), B(s * 2.15, .75, Z1), B(s * 2.15, 1.75, Z1), B(s * 1.5, 2.45, Z1)], "panel", BONE, .3, bk)
z2 = Z1 + .85
for pts, n in (([(D[0], D[2], Z1), (D[0], D[3], Z1), (D[0], D[3], z2), (D[0], D[2], z2)], (1, 0, 0)), ([(D[1], D[2], Z1), (D[1], D[3], Z1), (D[1], D[3], z2), (D[1], D[2], z2)], (-1, 0, 0)), ([(D[0], D[2], z2), (D[1], D[2], z2), (D[1], D[3], z2), (D[0], D[3], z2)], (0, 1, 0)), ([(D[0], D[2], Z1), (D[1], D[2], Z1), (D[1], D[2], z2), (D[0], D[2], z2)], (0, 0, 1)), ([(D[0], D[3], Z1), (D[1], D[3], Z1), (D[1], D[3], z2), (D[0], D[3], z2)], (0, 0, -1))): p.face([B(*x) for x in pts], "plate", GREY, .4, n)
for a, b in (((D[0], D[2]), (D[0], D[3])), ((D[0], D[3]), (D[1], D[3])), ((D[1], D[3]), (D[1], D[2])), ((D[1], D[2]), (D[0], D[2]))): q.pipe([B(*a, Z1 - .02), B(*b, Z1 - .02)], .035, "metal", YELLOW, .3, 6)
for i in range(3):
	for j in range(3):
		x, y = -1.15 + i * .5, .42 + j * .62; q.box(B(x, y, Z1 - .05), (.46, .1, .56), "panel", [CREAM, CREAM, TEAL][(i + j) % 3], .25, 0, .02); q.box(B(x + .15, y, Z1 - .11), (.05, .03, .12), "metal", BRASS, .2, 0, .008); q.box(B(x - .05, y + .16, Z1 - .102), (.2, .004, .06), "metal", WHITE, .1)
cx, cy = (D[0] + D[1]) / 2, (D[2] + D[3]) / 2
def closet():
	door = Q("door"); door.box(B(cx, cy, Z1 - .02), (D[1] - D[0] - .06, .05, D[3] - D[2] - .06), "panel", CREAM, .3, 0, .02)
	for y in (.6, 1.45): door.box(B(cx, y, Z1 - .05), (D[1] - D[0] - .22, .02, .6), "panel", BONE, .3, 0, .015)
	door.ring(B(cx, 1.04, Z1 - .11), (1, 0, 0), (0, 0, 1), .11, .014, "metal", RED, .3, 20); [door.pipe([B(cx, 1.04, Z1 - .11), B(cx + math.cos(a) * .11, 1.04 + math.sin(a) * .11, Z1 - .11)], .009, "metal", RED, .2, 6) for a in (0, 2.09, 4.19)]; door.disc(B(cx, 1.04, Z1 - .04), B(0, 0, -1), .03, .08, "metal", BRASS, .2, 12)
	for y in (.35, 1.75): door.pipe([B(D[1] - .02, y - .07, Z1 - .06), B(D[1] - .02, y + .07, Z1 - .06)], .025, "metal", STEEL, .3, 8, True)
GLASS, SNIFF = (cx, 1.50, .205), (cx, .56, .46, .22)                              # the window in it, and the grille Buttons can reach
def airlock():
	"""Zebra and Gary's work: a window from the galley of something, a grille, four dogs, and a lot of tape."""
	door = Q("door"); w, h = D[1] - D[0] - .06, D[3] - D[2] - .06; x0, y0 = cx - w / 2, cy - h / 2; f, b_ = Z1 - .05, Z1 + .01; gx, gy, gw, gh = SNIFF
	lo = 1.12                                                                      # above this, the panel with the hole; below, four strips round the grille
	for z, n in ((f, -1), (b_, 1)):
		door.holed(B(x0, lo, z), B(1, 0, 0), B(0, 1, 0), w, y0 + h - lo, GLASS[0] - x0, GLASS[1] - lo, GLASS[2], "panel", CREAM, .4, B(0, 0, n))
		for xa, xb, ya, yb in ((x0, x0 + w, y0, gy - gh / 2), (x0, x0 + w, gy + gh / 2, lo), (x0, gx - gw / 2, gy - gh / 2, gy + gh / 2), (gx + gw / 2, x0 + w, gy - gh / 2, gy + gh / 2)): door.face([B(xa, ya, z), B(xb, ya, z), B(xb, yb, z), B(xa, yb, z)], "panel", CREAM, .4, B(0, 0, n))
	for xa, ya, xb, yb in ((x0, y0, x0, y0 + h), (x0 + w, y0, x0 + w, y0 + h), (x0, y0, x0 + w, y0), (x0, y0 + h, x0 + w, y0 + h)): door.face([B(xa, ya, f), B(xb, yb, f), B(xb, yb, b_), B(xa, ya, b_)], "metal", STEEL, .4)
	door.ring(B(GLASS[0], GLASS[1], f - .01), (1, 0, 0), (0, 0, 1), GLASS[2] + .012, .026, "metal", BRASS, .3, 32, 8); door.ring(B(GLASS[0], GLASS[1], f), (1, 0, 0), (0, 0, 1), GLASS[2] + .06, .013, "rubber", BLACK, .3, 32, 6); [door.disc(B(GLASS[0] + math.cos(a) * .275, GLASS[1] + math.sin(a) * .275, f), B(0, 0, -1), .011, .012, "metal", STEEL, .2, 6) for a in np.arange(.2, math.tau, math.tau / 12)]
	for k in range(9): door.box(B(gx, gy - gh / 2 + (k + .5) * gh / 9, (f + b_) / 2), (gw, .035, .012), "metal", STEEL, .4, Matrix.Rotation(.6, 4, "X"))
	for xa, ya, sx, sy in ((gx, gy - gh / 2, gw + .06, .03), (gx, gy + gh / 2, gw + .06, .03), (gx - gw / 2, gy, .03, gh + .06), (gx + gw / 2, gy, .03, gh + .06)): door.box(B(xa, ya, f - .01), (sx, .03, sy), "metal", ORANGE, .4, 0, .006)
	door.box(B(cx - .02, .93, f - .03), (.05, .06, .30), "metal", STEEL, .3, 0, .01); door.box(B(cx - .02, .93, f - .075), (.34, .035, .045), "metal", RED, .35, Matrix.Rotation(-.12, 4, "Y"), .012); door.disc(B(cx - .02, .93, f - .05), B(0, 0, -1), .034, .05, "metal", BRASS, .2, 14)            # the handle: one red lever
	for x, y in ((x0 + .05, .32), (x0 + .05, 1.80), (x0 + w - .05, .32), (x0 + w - .05, 1.80)): door.box(B(x, y, f - .02), (.12, .04, .05), "metal", STEEL, .4, 0, .01)
	for i, (x, y, a, l) in enumerate(((x0 + .12, 1.23, .5, .3), (x0 + w - .13, 1.86, -.6, .26), (x0 + .15, .78, .1, .24), (gx + .22, .42, 1.2, .2), (x0 + w - .16, 1.18, -.35, .32))): door.box(B(x, y, f - .003), (l, .004, .055), "cloth", [WHITE, BONE][i % 2], .5, Matrix.Rotation(a, 4, "Y"))      # tape
	for y in (.35, 1.75): door.pipe([B(D[1] - .02, y - .07, Z1 - .06), B(D[1] - .02, y + .07, Z1 - .06)], .025, "metal", STEEL, .3, 8, True)
	for a, b in (((D[0], D[2]), (D[0], D[3])), ((D[0], D[3]), (D[1], D[3])), ((D[1], D[3]), (D[1], D[2]))): q.pipe([B(*a, Z1 + .02), B(*b, Z1 + .02)], .028, "rubber", BLACK, .4, 6)
	# the hatch on the far side of the lock
	q.box(B(cx, 1.05, z2 - .03), (.74, .05, 1.62), "metal", STEEL, .5, 0, .03); q.ring(B(cx, 1.0, z2 - .10), (1, 0, 0), (0, 0, 1), .13, .014, "metal", RED, .4, 20); q.disc(B(cx, 1.0, z2 - .05), B(0, 0, -1), .03, .07, "metal", BRASS, .2, 12); [q.pipe([B(cx, 1.0, z2 - .10), B(cx + math.cos(a) * .13, 1.0 + math.sin(a) * .13, z2 - .10)], .009, "metal", RED, .4, 6) for a in (0, 2.09, 4.19)]
	for y in (.45, 1.65): q.box(B(cx, y, z2 - .06), (.66, .03, .06), "metal", YELLOW, .5, 0, .01)
(airlock if NIGHT else closet)()
# the porthole's frame, the vent's grille, the breaker box
q.ring(B(-2.15, PORT[0], PORT[1]), (0, 1, 0), (0, 0, 1), PORT[2] + .02, .045, "metal", BRASS, .2, 36, 10); q.ring(B(-2.13, PORT[0], PORT[1]), (0, 1, 0), (0, 0, 1), PORT[2] + .11, .02, "rubber", BLACK, .2, 36, 6)
[q.disc(B(-2.15, PORT[0] + math.sin(a) * .5, PORT[1] + math.cos(a) * .5), (1, 0, 0), .017, .02, "metal", STEEL, .2, 6) for a in np.arange(0, math.tau, math.tau / 14)]
for a in np.arange(0, math.tau, math.tau / 32): b_ = a + math.tau / 32; r = PORT[2]; p.face([B(-2.15, PORT[0] + math.sin(a) * r, PORT[1] + math.cos(a) * r), B(-2.15, PORT[0] + math.sin(b_) * r, PORT[1] + math.cos(b_) * r), B(-2.34, PORT[0] + math.sin(b_) * r * 1.08, PORT[1] + math.cos(b_) * r * 1.08), B(-2.34, PORT[0] + math.sin(a) * r * 1.08, PORT[1] + math.cos(a) * r * 1.08)], "metal", DARK, .2, B(0, -math.sin(a + .1), -math.cos(a + .1)))
for k in range(9): q.box(B(-VENT[2] / 2 + (k + .5) * VENT[2] / 9, 2.445, VENT[1]), (.012, VENT[3], .035), "metal", STEEL, .3, Matrix.Rotation(.5, 4, "Y"))
for s in (-1, 1): q.box(B(0, 2.44, VENT[1] + s * VENT[3] / 2), (VENT[2] + .1, .05, .04), "metal", ORANGE, .3, 0, .01); q.box(B(s * VENT[2] / 2, 2.44, VENT[1]), (.05, VENT[3] + .1, .04), "metal", ORANGE, .3, 0, .01)
q.box(B(-2.10, 1.28, 1.58), (.12, .62, .74), "metal", STEEL, .3, 0, .02); q.box(B(-2.035, 1.28, 1.58), (.012, .54, .66), "metal", CREAM, .15)
q.pipe([B(-2.08, 1.65, 1.4), B(-2.05, 1.78, 1.4), B(-1.6, 2.36, 1.4)], .02, "rubber", BLACK, .2, 7); q.pipe([B(-2.08, 1.65, 1.5), B(-2.05, 1.78, 1.5), B(-1.6, 2.36, 1.5)], .014, "rubber", ORANGE, .2, 7)
# every flat bit of wall that isn't a window has something bolted to it
def module(s, z, y=1.42, w=.5, h=.4, c=BONE):
	at = B(s * 2.13, y, z); n = Vector((-s, 0, 0)); q.box(at, (.12, w, h), "panel", c, .25, 0, .02); f = at + n * .061; q.box(f + Vector((0, w * .2, h * .12)), (.008, w * .38, h * .42), "metal", BLACK, .1); q.box(f + Vector((0, w * .2, h * .12)) + n * .004, (.004, w * .34, h * .34), "metal", GREEN, .0)
	for i in range(4):
		for j in range(3): k = rnd.random(); o = f + Vector((0, -w * .42 + i * w * .105, h * .3 - j * h * .22)); q.disc(o, n, .012, .012, "metal", rnd.choice((RED, YELLOW, WHITE, TEAL, BLACK)), .1, 8) if k < .55 else q.box(o + n * .008, (.018, .022, .022), "metal", rnd.choice((WHITE, ORANGE, STEEL)), .1, 0, .003)
	for i in range(3): q.disc(f + Vector((0, w * (.02 + .16 * i), -h * .3)), n, .026, .01, "metal", BRASS, .1, 12)
	q.pipe([at + Vector((0, -w * .3, h / 2)), at + Vector((0, -w * .3, h / 2 + .12)), at + Vector((-s * .1, -w * .3, h / 2 + .3))], .014, "rubber", BLACK, .2, 6); q.pipe([at + Vector((0, w * .1, -h / 2)), at + Vector((0, w * .1, -h / 2 - .3))], .018, "rubber", ORANGE, .2, 6)
for s, z, c in ((-1, -2.06, BONE), (1, -2.06, BONE), (1, -1.2, CREAM), (1, -.2, BONE), (-1, -1.2, CREAM), (1, .78, CREAM), (-1, .78, BONE)):
	if not (NIGHT and s > 0 and z == -.2): module(s, z, c=c)
q.box(B(0, 2.40, -1.75), (.95, 1.0, .09), "panel", BONE, .25, 0, .03)                                                              # overhead switches
for i in range(12):
	for j in range(9): q.box(B(-.40 + i * .073, 2.345, -2.12 + j * .092), (.022, .022, .035), "metal", rnd.choice((WHITE, WHITE, YELLOW, RED, TEAL, STEEL)), .1, 0, .004)
for s in (-1, 1):                                                                                                                      # nets, and what's in them
	for z in (1.45,):
		if s > 0: [q.pipe([B(s * 2.0, .85 + i * .13, z - .35), B(s * 1.86, .83 + i * .13, z), B(s * 2.0, .85 + i * .13, z + .35)], .006, "rubber", YELLOW, .2, 4) for i in range(7)]; [q.pipe([B(s * (2.0 - .14 * math.cos((i / 6 - .5) * math.pi)), .83, z - .35 + i * .117), B(s * (2.0 - .14 * math.cos((i / 6 - .5) * math.pi)), 1.64, z - .35 + i * .117)], .006, "rubber", YELLOW, .2, 4) for i in range(7)]
# bits of a week's packing
for k, (x, y, z, sx, sy, sz, c) in enumerate(((2.0, 1.25, 1.55, .22, .5, .4, TEAL), (2.0, 1.25, 1.0, .2, .4, .3, CREAM), (-1.85, .3, -1.6, .3, .5, .3, ORANGE), (1.85, .3, -1.6, .3, .5, .34, CREAM), (1.8, .28, 1.2, .34, .6, .3, BONE), (-1.8, .28, .85, .3, .5, .28, YELLOW))): q.box(B(x, y, z), (sx, sy, sz), "metal", c, .3, 0, .03); q.box(B(x, y, z), (sx + .012, .04, sz + .012), "rubber", DARK, .2); q.box(B(x, y, z + sy * .3), (sx + .012, .03, sz + .012), "rubber", DARK, .2)
for a in (("extinguisher", (1.62, .22, 2.35), 200, .85), ("radio", (.9, .98, -2.16), 0, .62), ("instrument", (-1.18, .93, -2.2), 10, .72), ("instrument", (1.24, .93, -2.2), -12, .72), ("medkit", (-1.68, .44, 1.62), 80, .9), ("thermos", (.17, .92, -2.27), 40, .7), *((("pillow", (.95, .58, 1.18), 80, .55),) if not NIGHT else ())): prop(GAME, *a)
TABLE = (.0, .1)
RING = {"ares": (1.16, -.72, 1.05, 125, ORANGE), "gary": (.02, -1.32, .95, 180, ORANGE), "kepler": (-1.10, -.92, 1.08, -12, TEAL), "zebra": (-1.16, .80, 1.0, -59, ORANGE), "reg": (1.16, .62, .92, 66, ORANGE)}         # the seats, unbolted: where, how big, which way
if NIGHT:
	for k, (x, z, s_, deg, c) in RING.items():
		q.bm.verts.ensure_lookup_table(); n0 = len(q.bm.verts); seat(0, 0, s_, c, k != "kepler", .15); q.bm.verts.ensure_lookup_table(); bmesh.ops.transform(q.bm, matrix=Matrix.Translation(B(x, 0, z)) @ Matrix.Rotation(math.radians(deg), 4, "Z"), verts=q.bm.verts[n0:])
	x, z = TABLE; q.box(B(x, .19, z), (.44, .38, .36), "wood", WOOD, .5, .12, .01); [q.box(B(x + dx, .19, z), (.05, .395, .375), "wood", WOOD, .7, .12, .006) for dx in (-.17, .17)]; q.box(B(x, .385, z), (.60, .50, .03), "wood", WOOD, .5, .12, .008)      # a locker door on a crate
	for i, (dx, dz, c) in enumerate(((-.22, -.13, STEEL), (-.21, .11, STEEL), (.22, -.14, STEEL), (.23, .08, STEEL), (-.06, .18, STEEL), (.04, -.18, STEEL), (.11, .18, STEEL))): q.disc(B(x + dx, .40, z + dz), B(0, 1, 0), .056, .012, "metal", c, .3, 18); q.disc(B(x + dx, .412, z + dz), B(0, 1, 0), .045, .006, "rubber", GREY, .5, 14)          # seven plates of something grey
	q.box(B(-.08, .14, 1.26), (.36, .30, .26), "panel", YELLOW, .5, .25, .015); q.box(B(-.08, .278, 1.26), (.38, .32, .02), "metal", STEEL, .4, .25, .006)                                                          # what Nibs sits on
	q.box(B(-1.50, .33, 1.46), (.34, .42, .60), "panel", TEAL, .4, 0, .02); q.box(B(-1.50, .64, 1.46), (.36, .44, .02), "metal", STEEL, .4, 0, .006)                                                                    # Zebra's desk, with the clock on it
	q.box(B(-1.46, .20, -.16), (.36, .44, .36), "wood", WOOD, .6, .06, .012); [q.box(B(-1.46, .20, -.16 + d), (.375, .045, .375), "wood", WOOD, .7, .06, .006) for d in (-.14, .14)]                                  # under the porthole, for the short
	def rug(x, z, w, d, yaw, c, c2, seed):
		r = random.Random(seed); ph = [r.uniform(0, 6) for _ in range(4)]; R = Matrix.Rotation(yaw, 4, "Z")
		def fn(u, v): a, b = (u - .5) * w, (v - .5) * d; h = .012 + .012 * (1 + math.sin(a * 9 + ph[0] + b * 4)) + .010 * (1 + math.sin(b * 13 + ph[1] - a * 3)); return B(x, 0, z) + R @ Vector((a + .03 * math.sin(b * 7 + ph[2]), b + .03 * math.sin(a * 8 + ph[3]), h))
		q.sheet(fn, 16, 14, "cloth", c, .3); q.sheet(lambda u, v: fn(u * .12 + .06, v) + Vector((0, 0, .004)), 2, 14, "cloth", c2, .3); q.sheet(lambda u, v: fn(.82 + u * .12, v) + Vector((0, 0, .004)), 2, 14, "cloth", c2, .3)
	rug(-1.02, 1.86, 1.05, .95, .2, TEAL, CREAM, 1); rug(.1, .15, 1.9, 1.5, -.12, WINE, CREAM, 2)
	# the comfort loop, at a height nobody important would have to look at
	lx, lz, ly = 2.10, .02, 1.02; q.box(B(lx, ly, lz), (.10, .52, .42), "panel", BONE, .25, 0, .02); f = lx - .052
	for i in range(9): q.box(B(f, ly - .03 + i * .017, lz - .13), (.008, .17, .007), "metal", BLACK, .2)
	q.box(B(f, ly - .13, lz - .13), (.012, .2, .05), "metal", BRASS, .2, 0, .004); q.box(B(f + .004, ly - .02, lz + .11), (.012, .20, .30), "metal", BLACK, .2)
	lid = Q("lid"); lid.box(B(f - .008, ly - .02, lz + .11), (.014, .22, .32), "panel", CREAM, .25, 0, .006); [lid.disc(B(f - .015, ly - .02 + dy, lz + .11 + dz), (-1, 0, 0), .009, .006, "metal", BRASS, .2, 8) for dy in (-.14, .14) for dz in (-.09, .09)]
	q.box(F(.76, 2.21, Z0 + .05), (.56, .10, .20), "metal", DARK, .25, 0, .02)                                                                                                                                       # ON AIR
	hx, hz = 1.96, -1.42; q.pipe([B(2.12, 1.62, hz), B(hx, 1.62, hz), B(hx - .03, 1.66, hz)], .012, "metal", BRASS, .2, 7)                                                                                            # the hook for the hand
	for a in (("suitcase", (-.45, .02, 2.32), 5, .9), ("ukulele", (1.40, .06, -1.68), 100, .9), ("toolbox", (1.36, .02, 1.5), 80, .85), ("kettle", (.18, .40, .06), 40, .5), ("cans", (-1.2, .02, -1.74), 20, .9), ("pillow", (-1.25, .06, 2.1), 20, .8), ("postcards", (1.918, 1.35, -1.55), 90, 1.0)): prop(GAME, *a)
# light
WARM, COLD, REDC, EARTH, GRN, AMB = (1, .86, .68), (.8, .9, 1), (1, .09, .03), (.42, .66, 1), (.45, 1, .62), (1, .6, .25)
if not NIGHT:
	for s in (-1, 1): light("1", (s * .95, 2.38, -1.0), WARM, 17, (.18, 1.9)); light("1", (s * .95, 2.38, 1.1), WARM, 17, (.18, 1.9))
	light("1", (0, 1.98, -2.3), WARM, 3, (1.2, .05), (0, -1, .2), False)
	light("E", (-2.05, 1.25, -.2), EARTH, 9, (.6, .6), (1, -.2, 0)); light("E", (0, 1.52, -2.42), COLD, 7, (2.0, .8), (0, -.15, 1)); light("E", (0, 1.08, -2.15), GRN, 1.6, (2.4, .1), (0, .3, 1), False)
	for s in (-1, 1): light("E", (s * 1.42, .06, .2), REDC, 2.6, (.04, 4.4), (-s, .35, 0)); light("E", (s * 1.4, 2.36, 2.3), REDC, 2.2, (.1, .1), (0, -1, -.4))
	light("E", (-1.98, 1.72, 1.58), AMB, 1.6, (.3, .05), (.25, -1, 0), False); light("E", (.86, 1.6, 3.2), AMB, .5, (.3, .3), (0, -.3, -1), False)
else:
	tx, tz = TABLE; LAMP = (1, .66, .34); lh = .60                            # the lamp on the crate, which throws light every way at once
	for a in range(6): light("1", (tx + math.cos(a * math.tau / 6) * .07, lh, tz + math.sin(a * math.tau / 6) * .07), LAMP, 3.4, (.07, .13), (math.cos(a * math.tau / 6), .12, math.sin(a * math.tau / 6)), a == 0)
	light("1", (tx, lh + .09, tz), LAMP, 3.0, (.09, .09), (0, 1, 0), False)
	NIGHTLY = (.42, .50, .66)
	light("E", (-2.05, 1.25, -.2), NIGHTLY, 2.4, (.6, .6), (1, -.25, .1)); light("E", (0, 1.52, -2.42), NIGHTLY, 3.4, (2.0, .8), (0, -.25, 1)); light("E", (0, 1.08, -2.15), GRN, .5, (2.4, .1), (0, .3, 1), False)
	light("E", (cx, 1.9, 3.1), AMB, 1.5, (.3, .3), (0, -1, -.2), False); light("E", (-1.98, 1.72, 1.58), AMB, .5, (.3, .05), (.25, -1, 0), False)
	for s in (-1, 1): light("E", (s * 1.42, .06, .2), REDC, .35, (.04, 4.4), (-s, .35, 0), False)
	LIGHTS[:] = [(*l[:4], l[4] * 7, *l[5:]) for l in LIGHTS]                   # brighter than it is, so the dark corners keep their colours when it's saved; the game turns it back down
json.dump({"seats": SEATS, "door": D, "vent": VENT, "port": PORT, "box": [-2.03, 1.28, 1.58], "section": SEC, "z": [Z0, Z1]}, open(GAME + "/data/cabin.json", "w")) if not NIGHT else json.dump({"ring": {k: v[:4] for k, v in RING.items()}, "table": TABLE, "glass": GLASS, "sniff": SNIFF, "loop": [lx, ly, lz], "hook": [hx, 1.6, hz]}, open(GAME + "/data/den.json", "w"))
bake(GAME, "den" if NIGHT else "cabin", {"lm_main": 1024}, "quick" in sys.argv, 96)
