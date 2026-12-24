"""The cargo hall of the Providence: sixty metres of it, nineteen high, thirty years shut, and full of air.
python hall.py GAME_DIR [quick]   -> models/hall.glb, textures/hall_*.png, data/hall.json
z runs from the little lock (0) to the big door (62). x is across. The deck is y = 0."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit
GAME = sys.argv[1]; start(33); rnd = random.Random(33)
kit.palette(("c2b79c", "8f8672", "5f5a50", "3a3631", "a8441d", "c89030", "2c5e5a", "dcd3bc", "8a4a2a", "201e1c", "6c7a6e", "a9452a", "4b443c", "d5a13c", "28364a", "eee7d6"))
BONE, TAN, GREY, DARK, ORANGE, YELLOW, TEAL, PALE, RUST, BLACK, SAGE, RED, IRON, AMBER, NAVY, WHITE = range(16)
SOL = []; TILT = []; W, LEN = 13.0, 62.0
def solid(x0, y0, z0, x1, y1, z1): SOL.append([round(v, 3) for v in ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, abs(x1 - x0), abs(y1 - y0), abs(z1 - z0))])
PROF = [(-W, 0), (-W, 11), (-9.4, 16.2), (-3.6, 18.8), (3.6, 18.8), (9.4, 16.2), (W, 11), (W, 0)]
SKY = [(10.5, 3.2), (30.5, 3.2), (50.5, 3.2)]                 # three holes in the roof with frost grown over them: where, how wide
HATCH = (0, 55.0, 1.35)                                        # a hole in the floor, and how far it is from the middle to the edge
# ---- the shell, in plates two metres long
def zone(z): return "a" if z < 31 else "b"
for (ax, ay), (bx, by) in zip(PROF[:-1], PROF[1:]):
	l = math.hypot(bx - ax, by - ay); n = max(1, round(l / 2.2)); nx, ny = -(by - ay) / l, (bx - ax) / l
	if nx * (0 - (ax + bx) / 2) + ny * (8 - (ay + by) / 2) < 0: nx, ny = -nx, -ny
	for i in range(n):
		(x0, y0), (x1, y1) = [(ax + (bx - ax) * t, ay + (by - ay) * t) for t in (i / n, (i + 1) / n)]; my = (y0 + y1) / 2
		for k in range(31):
			z0, z1 = k * 2.0, k * 2.0 + 2.0
			if my > 18 and any(abs((z0 + z1) / 2 - s) < 1.7 and abs((x0 + x1) / 2) < h for s, h in SKY): continue
			c = TEAL if 4.3 < my < 6.4 and abs(x0) > 12 else (PALE if my > 6.4 else BONE); m = "plate" if my < 2 or rnd.random() < .22 else ("rib" if rnd.random() < .18 else "panel")
			P("shell_" + zone(z0)).face([B(x0, y0, z0), B(x1, y1, z0), B(x1, y1, z1), B(x0, y0, z1)], m, IRON if my < 2 else c, .75 if my < 2 else .5, B(nx, ny, 0))
	a = math.degrees(math.atan2(by - ay, bx - ax)); TILT.append([round(v, 3) for v in ((ax + bx) / 2 - nx * .25, (ay + by) / 2 - ny * .25, LEN / 2, l + .5, .5, LEN + 1, a)])
for z, nz in ((0, 1), (LEN, -1)):
	for i in range(13):
		x0 = -W + i * 2.0
		for j in range(10):
			y0, y1 = j * 1.9, min(18.9, j * 1.9 + 1.9); top = lambda x: next(ay + (by - ay) * (x - ax) / (bx - ax) for (ax, ay), (bx, by) in zip(PROF[1:-1], PROF[2:-1]) if ax - .01 <= x <= bx + .01)
			q = [(x0, y0), (x0 + 2, y0), (x0 + 2, y1), (x0, y1)]
			if z == 0 and abs(x0 + 1) < 1.5 and j < 2: continue
			if z > 0 and (x0 + 1) ** 2 + (y0 + .95 - 12.35) ** 2 < 7.5: continue
			q = [(max(-W, min(W, x)), min(y, top(max(-W, min(W, x))))) for x, y in q]
			if q[2][1] - q[1][1] < .02 and q[3][1] - q[0][1] < .02: continue
			P("shell_" + zone(z - .1 if z else 0)).face([B(x, y, z) for x, y in q], "panel" if rnd.random() < .7 else "plate", [BONE, BONE, BONE, PALE, TAN][rnd.randrange(5)] if y0 > 6 else BONE, .6, B(0, 0, nz))
solid(-W - .5, 0, -.5, W + .5, 19, 0) if False else None
solid(-W, 0, -.4, -.62, 19, 0); solid(.62, 0, -.4, W, 19, 0); solid(-.62, 2.25, -.4, .62, 19, 0); solid(-W, 0, LEN, W, 19, LEN + .4)
# the lock's end, round the little door
p = P("shell_a"); q = Q("trim")
for x0, x1, y0, y1 in ((-1, -.62, 0, 3.8), (.62, 1, 0, 3.8), (-.62, .62, 2.25, 3.8)): p.face([B(x0, y0, 0), B(x1, y0, 0), B(x1, y1, 0), B(x0, y1, 0)], "plate", IRON, .7, B(0, 0, 1))
for s in (-1, 1): q.box(B(s * .74, 1.15, .06), (.20, .16, 2.3), "metal", YELLOW, .6, 0, .02)
q.box(B(0, 2.38, .06), (1.7, .16, .22), "metal", YELLOW, .6, 0, .02)
# floor: tread plate, with a yellow lane down the middle
for i in range(13):
	for k in range(31):
		x0, z0 = -W + i * 2, k * 2
		if abs(x0 + 1 - HATCH[0]) < 1.5 and abs(z0 + 1 - HATCH[1]) < 1.5: continue
		P("floor").face([B(x0, 0, z0), B(x0 + 2, 0, z0), B(x0 + 2, 0, z0 + 2), B(x0, 0, z0 + 2)], "tread" if (i + k) % 3 else "plate", [IRON, GREY, DARK][rnd.randrange(3)], .7, (0, 0, 1))
hx, hz, hr = HATCH; pf = P("floor")
for x0, z0, x1, z1 in ((-1, hz - 1, 1, hz - hr) if hr < 1 else (0, 0, 0, 0),):
	if x1 > x0: pf.face([B(x0, 0, z0), B(x1, 0, z0), B(x1, 0, z1), B(x0, 0, z1)], "tread", IRON, .7, (0, 0, 1))
for x0, z0, x1, z1 in ((-3, 52, 3, hz - hr), (-3, hz + hr, 3, 58), (-3, hz - hr, -hr, hz + hr), (hr, hz - hr, 3, hz + hr)): pf.face([B(x0, .012, z0), B(x1, .012, z0), B(x1, .012, z1), B(x0, .012, z1)], "tread", GREY, .6, (0, 0, 1))
for s in (-1, 1): pf.face([B(s * 4.45, .008, 1), B(s * 4.6, .008, 1), B(s * 4.6, .008, 51), B(s * 4.45, .008, 51)], "plate", YELLOW, .8, (0, 0, 1))
solid(-W, -.4, 0, W, 0, hz - hr); solid(-W, -.4, hz + hr, W, 0, LEN); solid(-W, -.4, hz - hr, -hr, 0, hz + hr); solid(hr, -.4, hz - hr, W, 0, hz + hr)
# the hatch: four walls going down, a lip, a ladder, and a landing
for s, (nx, nz) in enumerate(((1, 0), (-1, 0), (0, 1), (0, -1))):
	a, b = ((-nx * hr, hz - hr), (-nx * hr, hz + hr)) if nx else ((-hr, hz - nz * hr), (hr, hz - nz * hr)); P("floor").face([B(a[0], 0, a[1]), B(b[0], 0, b[1]), B(b[0], -4.2, b[1]), B(a[0], -4.2, a[1])], "plate", IRON, .8, B(nx, 0, nz))
q = Q("trim")
for x, z, sx, sz in ((0, hz - hr - .06, 2 * hr + .24, .12), (0, hz + hr + .06, 2 * hr + .24, .12), (-hr - .06, hz, .12, 2 * hr), (hr + .06, hz, .12, 2 * hr)): q.box(B(x, .06, z), (sx, sz, .14), "metal", YELLOW, .7, 0, .02)
for s in (-1, 1): q.pipe([B(s * .25, .9, hz + hr - .10), B(s * .25, -4.2, hz + hr - .10)], .025, "metal", GREY, .4, 8)
for i in range(16): q.pipe([B(-.25, .75 - i * .31, hz + hr - .10), B(.25, .75 - i * .31, hz + hr - .10)], .016, "metal", GREY, .5, 7)
solid(-hr, -4.6, hz - hr, hr, -4.2, hz + hr); [solid(*v) for v in ((-hr - .3, -4.2, hz - hr, -hr, -.4, hz + hr), (hr, -4.2, hz - hr, hr + .3, -.4, hz + hr), (-hr, -4.2, hz - hr - .3, hr, -.4, hz - hr), (-hr, -4.2, hz + hr, hr, -.4, hz + hr + .3))]
# ribs: a ring of them every seven and three-quarter metres
for k in range(1, 8):
	z = k * 7.75; q = Q("ribs")
	for (ax, ay), (bx, by) in zip(PROF[:-1], PROF[1:]):
		l = math.hypot(bx - ax, by - ay); nx, ny = -(by - ay) / l, (bx - ax) / l; mx, my = (ax + bx) / 2, (ay + by) / 2
		if nx * -mx + ny * (8 - my) < 0: nx, ny = -nx, -ny
		a = math.atan2(by - ay, bx - ax); R_ = Matrix.Rotation(-a, 4, "Y"); q.box(B(mx + nx * .30, my + ny * .30, z), (l + .30, .16, .60), "metal", IRON, .6, R_); [q.box(B(mx + nx * h_, my + ny * h_, z), (l + .3, .46, .07), "metal", IRON, .5, R_) for h_ in (.05, .60)]
		for j in range(int(l / .8)): t = (j + .5) / int(l / .8); [q.box(B(ax + (bx - ax) * t + nx * .635, ay + (by - ay) * t + ny * .635, z + e * .15), (.05, .05, .03), "metal", GREY, .4, R_) for e in (-1, 1)] if j % 3 == 0 else None
		TILT.append([round(v, 3) for v in (mx + nx * .3, my + ny * .3, z, l + .2, .66, .46, math.degrees(a))])
	q.box(B(-W + .5, .18, z), (.9, .6, .36), "metal", DARK, .6, 0, .02); q.box(B(W - .5, .18, z), (.9, .6, .36), "metal", DARK, .6, 0, .02)
for x, y in ((-12.4, 9.6), (-12.4, 9.9), (12.4, 9.6), (-8.9, 15.9), (8.9, 15.9), (8.5, 16.1)): Q("ribs").pipe([B(x, y, .2), B(x, y, LEN - .2)], .10 if y < 10 else .07, "rubber", [RED, YELLOW, TEAL][int(y * 10) % 3], .5, 12)
# containers
CW, CH, CL = 2.4, 2.6, 6.0; BOX = []
def box_(x, y, z, yaw=0.0, c=None, roll=0.0):
	c = rnd.choice((ORANGE, TEAL, NAVY, TAN, SAGE, RUST, YELLOW, ORANGE, PALE)) if c is None else c; M = Matrix.Translation(B(x, y + CH / 2, z)) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(roll, 4, "X"); R3 = M.to_3x3().to_4x4(); A = lambda a, b, h: M @ Vector((a, b, h)); p, q = P("cargo"), Q("cargo")
	hw, hl, hh = CW / 2, CL / 2, CH / 2
	for pts, n in ((((hw, -hl, -hh), (hw, hl, -hh), (hw, hl, hh), (hw, -hl, hh)), (1, 0, 0)), (((-hw, -hl, -hh), (-hw, hl, -hh), (-hw, hl, hh), (-hw, -hl, hh)), (-1, 0, 0)), (((-hw, -hl, hh), (hw, -hl, hh), (hw, hl, hh), (-hw, hl, hh)), (0, 0, 1)), (((-hw, -hl, -hh), (hw, -hl, -hh), (hw, hl, -hh), (-hw, hl, -hh)), (0, 0, -1)), (((-hw, -hl, -hh), (hw, -hl, -hh), (hw, -hl, hh), (-hw, -hl, hh)), (0, -1, 0)), (((-hw, hl, -hh), (hw, hl, -hh), (hw, hl, hh), (-hw, hl, hh)), (0, 1, 0))): p.face([A(*v) for v in pts], "rib" if n[2] == 0 and n[1] == 0 else "panel", c, .7, R3 @ Vector(n))
	for sx in (-1, 1):
		for sy in (-1, 1): q.box(A(sx * hw, sy * hl, 0), (.16, .16, CH + .06), "metal", c, .6, R3)
		for sz in (-1, 1): q.box(A(sx * hw, 0, sz * hh), (.13, CL - .1, .13), "metal", c, .6, R3)
	for sy in (-1, 1):
		for sz in (-1, 1): q.box(A(0, sy * hl, sz * hh), (CW - .1, .13, .13), "metal", c, .6, R3)
		for sx in (-.55, -.2, .2, .55): q.pipe([A(sx, sy * (hl + .05), -hh + .12), A(sx, sy * (hl + .05), hh - .12)], .022, "metal", GREY, .5, 7)
	BOX.append([x, y, z, yaw, roll])
	if not roll: a, b = (hw, hl) if abs(math.sin(yaw)) < .2 else (hl, hw); solid(x - a, y, z - b, x + a, y + CH, z + b)
STACK = {(-9.9, 5.2): 3, (-9.9, 12.3): 4, (-9.9, 19.0): 2, (-9.9, 28.0): 3, (-9.9, 34.6): 1, (-9.9, 43.0): 4, (-9.9, 50.2): 2, (9.9, 4.6): 2, (9.9, 11.4): 1, (9.9, 20.0): 4, (9.9, 27.0): 3, (9.9, 35.6): 2, (9.9, 42.4): 3, (9.9, 51.0): 1,
	(-6.9, 8.6): 1, (-6.9, 21.8): 2, (-6.9, 40.0): 1, (6.9, 15.0): 2, (6.9, 31.4): 1, (6.9, 47.0): 2}
for (x, z), n in STACK.items():
	for i in range(n): box_(x + rnd.uniform(-.12, .12), i * CH, z + rnd.uniform(-.15, .15))
# one that came down across the way, thirty years ago, and stayed there
LEAN = .4795; box_(-3.9, 0, 26.4, 0, SAGE); box_(.239, 2.537 - CH / 2, 26.4, math.pi / 2, YELLOW, LEAN); TILT.append([.239, 2.537, 26.4, CL, CH, CW, -round(math.degrees(LEAN), 2)])      # one end on the deck, the other on the box it hit
# walkways, along both sides and once across
q = Q("walks")
def walkway(x0, z0, x1, z1, y, rails=(1, 1)):
	along = abs(z1 - z0) > abs(x1 - x0); n = int((abs(z1 - z0) if along else abs(x1 - x0)) / 1.5); w = 1.3; p = P("cargo")
	for i in range(n):
		a, b = i / n, (i + 1) / n; f = lambda t: (x0 + (x1 - x0) * t, z0 + (z1 - z0) * t); (ax, az), (bx, bz) = f(a), f(b); dx, dz = (w / 2, 0) if along else (0, w / 2)
		for up in (1, -1): p.face([B(ax - dx, y - (.0 if up > 0 else .06), az - dz), B(ax + dx, y - (.0 if up > 0 else .06), az + dz), B(bx + dx, y - (.0 if up > 0 else .06), bz + dz), B(bx - dx, y - (.0 if up > 0 else .06), bz - dz)], "tread", IRON, .6, (0, 0, up))
		for s, on in zip((-1, 1), rails):
			if on: q.pipe([B(ax + dx * s, y, az + dz * s), B(ax + dx * s, y + 1.05, az + dz * s)], .025, "metal", YELLOW, .6, 7)
	for s, on in zip((-1, 1), rails):
		dx, dz = (w / 2 * s, 0) if along else (0, w / 2 * s); q.box(B((x0 + x1) / 2 + dx, y - .08, (z0 + z1) / 2 + dz), (.08, abs(z1 - z0), .2) if along else (abs(x1 - x0), .08, .2), "metal", IRON, .5)
		if on: [q.pipe([B(x0 + dx, y + h_, z0 + dz), B(x1 + dx, y + h_, z1 + dz)], .022, "metal", YELLOW, .6, 7) for h_ in (.55, 1.05)]
	solid(min(x0, x1) - (w / 2 if along else 0), y - .16, min(z0, z1) - (0 if along else w / 2), max(x0, x1) + (w / 2 if along else 0), y, max(z0, z1) + (0 if along else w / 2))
walkway(-12.2, 2, -12.2, 60, 11.2, (0, 1)); walkway(12.2, 2, 12.2, 60, 11.2, (1, 0)); walkway(-11.6, 46.5, 11.6, 46.5, 11.2)
for s in (-1, 1): [q.pipe([B(s * 12.9, 10.2, z), B(s * 11.7, 11.1, z)], .05, "metal", IRON, .5, 8) for z in range(4, 60, 5)]
# the crane, still holding what it was holding
q = Q("crane")
for dz in (-.7, .7): q.box(B(0, 15.0, 36.5 + dz), (18.6, .34, .7), "metal", YELLOW, .7, 0, .03)
for x in (-9.2, 9.2): q.box(B(x, 15.0, 36.5), (.5, 2.4, .8), "metal", IRON, .6, 0, .03); q.box(B(x, 15.45, 36.5), (.9, 1.6, .3), "metal", IRON, .5)
for s in (-1, 1): q.box(B(s * 9.45, 15.75, LEN / 2), (.34, LEN - 1, .22), "metal", IRON, .6)
q.box(B(1.8, 15.6, 36.5), (1.5, 1.9, .7), "metal", RED, .7, 0, .04); [q.pipe([B(1.8 + a, 15.3, 36.5 + b), B(1.8 + a * .5, 11.9, 36.5 + b * .5)], .016, "metal", BLACK, .3, 6) for a in (-.25, .25) for b in (-.25, .25)]; q.box(B(1.8, 11.7, 36.5), (.55, .5, .5), "metal", YELLOW, .7, 0, .05); q.pipe([B(1.8, 11.5, 36.5), B(1.8, 11.2, 36.5), B(1.98, 11.02, 36.5), B(1.8, 10.86, 36.5), B(1.62, 11.0, 36.5)], .05, "metal", GREY, .5, 10)
solid(-9.3, 14.65, 35.6, 9.3, 15.35, 37.4); solid(1.05, 15.3, 35.6, 2.55, 15.95, 37.4); solid(1.52, 11.45, 36.25, 2.08, 11.95, 36.75)
for x, z, y0 in ((-4.5, 17, 9.5), (3.9, 22, 11), (-3.2, 44, 8.6), (5.2, 41, 12), (4.6, 8.5, 10.4)):
	n = int((18.2 - y0) / .22); q.pipe([B(x + .02 * math.sin(i), 18.7 - i * .22, z + .02 * math.cos(i)) for i in range(n)], .022, "metal", BLACK, .5, 6); q.pipe([B(x, y0 + .4, z), B(x, y0 + .15, z), B(x + .14, y0, z), B(x, y0 - .13, z), B(x - .12, y0 - .02, z)], .035, "metal", RUST, .6, 8)
# the bird's cage, hung from the hook
cx, cy, cz = 1.8, 10.05, 36.5; q = Q("cage"); [q.ring(B(cx, cy + h_, cz), (1, 0, 0), (0, 1, 0), r_, .008, "metal", AMBER, .3, 28, 6) for h_, r_ in ((0, .26), (.38, .26), (.55, .20), (.66, .10))]; q.disc(B(cx, cy - .01, cz), (0, 0, 1), .27, .02, "metal", AMBER, .3, 28)
for k in range(18): a = math.tau * k / 18; q.pipe([B(cx + math.cos(a) * r_, cy + h_, cz + math.sin(a) * r_) for h_, r_ in ((0, .26), (.38, .26), (.55, .20), (.66, .10), (.72, .02))], .005, "metal", AMBER, .3, 6)
q.pipe([B(cx, cy + .72, cz), B(cx, 10.88, cz)], .008, "metal", AMBER, .3, 6); q.pipe([B(cx - .2, cy + .22, cz), B(cx + .2, cy + .22, cz)], .009, "metal", TAN, .3, 6)
# cloth: a cargo parachute somebody unpacked and hung up, for something to look at
def drape(x0, x1, z0, z1, y, sag, c, c2, seed):
	r = random.Random(seed); ph = [r.uniform(0, 6) for _ in range(4)]
	for i in range(6):
		u0, u1 = i / 6, (i + 1) / 6
		def fn(u, v, u0=u0, u1=u1): uu = u0 + (u1 - u0) * u; return B(x0 + (x1 - x0) * uu, y - sag * (4 * uu * (1 - uu)) - .5 * math.sin(v * math.pi) + .16 * math.sin(uu * 21 + ph[0]) * (.3 + v) + .1 * math.sin(v * 17 + ph[1]), z0 + (z1 - z0) * v + .15 * math.sin(uu * 13 + ph[2]))
		Q("cloth").sheet(fn, 7, 22, "cloth", c if i % 2 else c2, .35); Q("cloth").sheet(lambda u, v, fn=fn: fn(1 - u, v) - Vector((0, 0, .03)), 7, 22, "cloth", c if i % 2 else c2, .35)
drape(-8.6, 8.6, 16.6, 22.4, 16.0, 2.6, ORANGE, WHITE, 1); drape(-8.2, 8.2, 55, 60.5, 16.3, 2.0, WHITE, ORANGE, 2)
# the big window at the far end: a ring, eight bars
q = Q("trim"); wy = 12.35; q.ring(B(0, wy, LEN - .1), (1, 0, 0), (0, 0, 1), 3.0, .24, "metal", IRON, .5, 48, 10); q.ring(B(0, wy, LEN - .14), (1, 0, 0), (0, 0, 1), 1.1, .08, "metal", IRON, .5, 36, 8)
for k in range(8): a = math.tau * k / 8 + .2; q.pipe([B(math.cos(a) * 1.1, wy + math.sin(a) * 1.1, LEN - .14), B(math.cos(a) * 2.95, wy + math.sin(a) * 2.95, LEN - .14)], .06, "metal", IRON, .5, 8)
p = P("shell_b")
for i in range(40):                                       # and the plate it's set in
	a0, a1 = math.tau * i / 40, math.tau * (i + 1) / 40; e = lambda a, r: B(max(-4, min(4, math.cos(a) * r)), wy + max(-4, min(4.2, math.sin(a) * r)), LEN - .02); p.face([e(a0, 2.95), e(a1, 2.95), e(a1, 6), e(a0, 6)], "plate", TAN, .6, B(0, 0, -1))
# round the skylights
for z, h in SKY:
	q = Q("trim"); [q.box(B(s * 3.55, 18.72, z), (.2, 4.4, .3), "metal", IRON, .5) for s in (-1, 1)]; [q.box(B(0, 18.72, z + s * 2.0), (7.2, .2, .3), "metal", IRON, .5) for s in (-1, 1)]; [q.box(B(x, 18.72, z), (.1, 4.0, .16), "metal", IRON, .5) for x in (-1.8, 0, 1.8)]
# grilles the old heat still comes up through
for x, z in ((-2.6, 14.0), (2.4, 41.5)):
	q = Q("trim"); [q.box(B(x - 1.0 + i * .2, .03, z), (.06, 2.2, .06), "metal", BLACK, .5) for i in range(11)]; [q.box(B(x, .03, z + s * 1.1), (2.3, .1, .08), "metal", YELLOW, .7) for s in (-1, 1)]; [q.box(B(x + s * 1.1, .03, z), (.1, 2.3, .08), "metal", YELLOW, .7) for s in (-1, 1)]
# things on the floor
solid(-4.4, 0, 57.5, -2.2, 1.3, 60); q = Q("trim")
for a in (("drum", (3.4, 0, 3.4), 10), ("drum", (4.0, 0, 3.9), 80), ("cart", (-3.6, 0, 4.6), 20, .9), ("compressor", (-3.3, 0, 58.7), 90), ("cabinet_a", (-5.2, 0, .5), 0), ("cabinet_b", (4.6, 0, .5), 0), ("tool_chest", (6.0, 0, .55), 0), ("crate", (3.3, 0, 12.0), 20, .9), ("crate", (3.4, .27, 12.1), 34, .8), ("tank", (-4.8, 0, 17.0), 0), ("tank", (-5.3, 0, 17.2), 60), ("bin", (4.4, 0, 24.4), 60), ("crate", (-3.9, 0, 32.0), 80, .9), ("extinguisher", (1.35, 0, .35), 180), ("suitcase", (-2.9, 0, 45.2), 110, .8), ("stool", (3.6, 0, 52.5), 20), ("toolbox", (2.7, 0, 52.2), 70), ("rack", (-7.4, 0, .6), 0), ("drum", (-2.4, 0, 49.7), 30)): prop(GAME, *a)
# where the bones are: eleven rocks, and one that isn't
def top(x, z): return max([s[1] + s[4] / 2 for s in SOL if abs(s[0] - x) < s[3] / 2 and abs(s[2] - z) < s[5] / 2 and s[1] < 17] or [0])
BONES = [[x, round(top(x, z), 3), z] for x, z in ((-9.8, 13.2), (9.9, 19.0), (-9.8, 43.6), (6.9, 46.2), (-6.9, 22.6), (9.8, 42.0), (0.4, 46.6), (-6.5, 36.6), (12.2, 8.0), (-12.2, 57.0), (9.9, 27.6))] + [[1.8, 10.10, 36.5]]
print("bones", BONES)
json.dump({"solids": SOL, "tilted": TILT, "bones": BONES, "sky": SKY, "hatch": HATCH, "window": [0, wy, LEN, 3.0], "heat": [[-2.6, 14.0], [2.4, 41.5]], "size": [W, 19, LEN]}, open(GAME + "/data/hall.json", "w"))
if "data" in sys.argv: print(len(SOL), len(TILT)); sys.exit()
# ---- light: the sun through frost, mostly
SUN, SKYB, AMB, REDC = (1, .74, .50), (.55, .66, .9), (1, .55, .2), (1, .12, .05)
for z, h in SKY: light("E", (0, 18.4, z), SUN, 1500, (6.4, 3.6), (.12, -1, .10)); light("E", (0, 18.2, z), SKYB, 260, (6.0, 3.4), (0, -1, 0), False)
light("E", (0, 12.35, LEN - .5), SUN, 900, (4.6, 4.6), (.05, -.25, -1)); light("E", (0, 12.35, LEN - .6), SKYB, 150, (4.6, 4.6), (0, 0, -1), False)
for z in (6, 22, 38, 54):
	for s in (-1, 1): q = Q("trim"); q.box(B(s * 12.86, 3.2, z), (.12, .36, .2), "metal", AMBER, .3, 0, .02); light("E", (s * 12.7, 3.2, z), AMB, 26, (.2, .35), (-s, -.25, 0))
light("E", (0, 2.7, .3), REDC, 9, (.6, .1), (0, -.7, 1)); light("E", (hx, -3.6, hz), AMB, 46, (1.0, 1.0), (0, 1, 0))
for z in (15, 41): light("E", (0, .4, z), AMB, 30, (2, 2), (0, 1, 0), False)
bake(GAME, "hall", {"lm_shell_a": 1024, "lm_shell_b": 1024, "lm_floor": 512, "lm_cargo": 1024}, "quick" in sys.argv, 72)
