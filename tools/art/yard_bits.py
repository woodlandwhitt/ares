"""Everything in the backyard that isn't the house: a fence, an oak, a washing line, a lion house, the town, and what goes up.
python yard_bits.py GAME_DIR   -> models/yard_bits.glb, data/yard.json. Paint's in the vertices."""
import sys, os
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "hulls.py")).read()
exec(compile(src.split("# ---- the capsule")[0], "hulls.py", "exec"))
import json
G = lambda x, y, z: Vector((x, -z, y))              # the game's way round
WHITE, WOOD, DECKC, BARK, REDP, GREENP, NIGHT, ROOFC, WARMW, IRON, CREAMP = map(L, ("#f1ece0", "#94714c", "#7d5c3b", "#4a3a2c", "#b5402a", "#4f6b4a", "#23262e", "#3a3436", "#ffd48a", "#55575a", "#efe2c0"))
fresh(); J = {}; r = random.Random(8)
# a picket, a rail and a post; the game puts up as many as it needs
m = Mesh("picket"); b = bmesh.new(); pts = [(-.042, 0), (.042, 0), (.042, .93), (0, 1.0), (-.042, .93)]
f = [b.verts.new((x, -.010, y)) for x, y in pts]; k = [b.verts.new((x, .010, y)) for x, y in pts]; b.faces.new(f); b.faces.new(k[::-1]); [b.faces.new([f[(i + 1) % 5], f[i], k[i], k[(i + 1) % 5]]) for i in range(5)]; m.add(b, WHITE, .35); m.out()
m = Mesh("rail"); m.box((0, 0, 0), (1, .035, .075), WHITE, .35, bev=0); m.out()
m = Mesh("post"); m.box((0, 0, .53), (.09, .09, 1.06), WHITE, .35, bev=.008); m.box((0, 0, 1.075), (.12, .12, .03), WHITE, .3, bev=.006); m.lathe([(.001, 1.17), (.03, 1.155), (.043, 1.125), (.03, 1.095), (.02, 1.09)], WHITE, .3, 12); m.out()
# the oak
m = Mesh("oak"); leaves = []; base = Vector((0, 0, 0))
def limb(p, d, l, w, deep, turn=.13):
	n = 7 if deep < 2 else 5; pts = [Vector(p)]; d = Vector(d).normalized()
	for i in range(n): d = (d + Vector((r.uniform(-turn, turn), r.uniform(-turn, turn), .05 if deep else .02))).normalized(); pts.append(pts[-1] + d * l / n)
	for i in range(n):         # each piece a little thinner than the last
		a, q = pts[i], pts[i + 1]; r0, r1 = w * (1 - .55 * i / n), w * (1 - .55 * (i + 1) / n); ax = (q - a).normalized(); u = ax.orthogonal().normalized(); v = ax.cross(u); b = bmesh.new(); sg = 12 if deep == 0 else (8 if deep == 1 else 5)
		e = (pts[min(i + 2, n)] - pts[i]).normalized() if i < n - 1 else ax; s0 = (q - pts[max(i - 1, 0)]).normalized() if i else ax
		R = lambda c, rr, h: [b.verts.new(c + ((u - h * u.dot(h)).normalized() * math.cos(math.tau * k / sg) + h.cross((u - h * u.dot(h)).normalized()) * math.sin(math.tau * k / sg)) * rr * (1 + .10 * math.sin(k * 2.4 + i))) for k in range(sg)]
		A, Q = R(a, r0, s0), R(q, r1, e)
		for k in range(sg): b.faces.new([A[k], A[(k + 1) % sg], Q[(k + 1) % sg], Q[k]]).smooth = True
		m.add(b, BARK, .6)
	if deep < 3:
		for i in range((6, 5, 3)[deep]):
			j = r.randrange(max(2, n // 2), n + 1); a = r.uniform(0, math.tau); up = (.55, .35, .25)[deep]; o = (d * .5 + Vector((math.cos(a), math.sin(a), up))).normalized(); limb(pts[j], o, l * r.uniform(.42, .62), w * (.40, .42, .45)[deep], deep + 1)
	if deep >= 2:
		for q in pts[2:]:
			for _ in range(3 if deep == 3 else 2): c = q + Vector((r.gauss(0, .20), r.gauss(0, .20), r.gauss(.03, .15))); leaves.append([round(c.x, 3), round(c.z, 3), round(-c.y, 3), round(r.uniform(.50, .86), 2), round(r.uniform(0, 6.28), 2), round(r.uniform(-.9, .9), 2)])
limb((0, 0, -.1), (.04, .02, 1), 3.4, .27, 0, .05)
for i in range(6): a = math.tau * i / 6 + .3; m.pipe([Vector((math.cos(a) * .10, math.sin(a) * .10, .42)), Vector((math.cos(a) * .26, math.sin(a) * .26, .12)), Vector((math.cos(a) * .52, math.sin(a) * .52, -.03))], .085, BARK, .6, 7)
# the branch the swing's on: out over the lawn (+x), and level
sw = [Vector((0, 0, 2.35)), Vector((.7, .05, 2.72)), Vector((1.5, -.02, 2.90)), Vector((2.3, .06, 2.96)), Vector((3.1, .0, 2.98))]
for a, q, w in zip(sw[:-1], sw[1:], (.12, .10, .085, .06)): m.pipe([a, (a + q) / 2 + Vector((0, 0, .02)), q], w, BARK, .6, 8)
for q in sw[2:]:
	for _ in range(5): c = q + Vector((r.gauss(0, .3), r.gauss(0, .3), r.gauss(.22, .14))); leaves.append([round(c.x, 3), round(c.z, 3), round(-c.y, 3), round(r.uniform(.45, .7), 2), round(r.uniform(0, 6.28), 2), round(r.uniform(-.9, .9), 2)])
m.out(); J["leaves"] = leaves; J["swing"] = [2.3, 2.94, -.06]
# washing line: two posts like a goalmouth
m = Mesh("line_post"); m.pipe([(0, 0, -.1), (0, 0, 2.05)], .035, WHITE, .5, 8); m.pipe([(0, -.55, 2.0), (0, .55, 2.0)], .026, WHITE, .5, 8); [m.pipe([(0, y, 2.02), (0, y, 2.07)], .010, IRON, .5, 6) for y in (-.45, 0, .45)]; m.out()
# somebody built this with a saw and a lot of love
m = Mesh("lion_house"); W_, D_, H_ = .62, .78, .78
for i in range(7): z = .06 + i * .112; [m.box((s * W_, 0, z), (.022, D_ * 2, .105), REDP, .4, bev=.004) for s in (-1, 1)]; m.box((0, D_, z), (W_ * 2, .022, .105), REDP, .4, bev=.004)
for i in range(7):
	z = .06 + i * .112
	if z < .62: [m.box((s * (W_ + .27) / 2, -D_, z), (W_ - .27, .022, .105), REDP, .4, bev=.004) for s in (-1, 1)]
	else: m.box((0, -D_, z), (W_ * 2, .022, .105), REDP, .4, bev=.004)
for s in (-1, 1):                                    # gables
	b = bmesh.new(); q = [(-W_, H_ + .02), (W_, H_ + .02), (0, H_ + .46)]; a = [b.verts.new((x, s * D_ - .011, y)) for x, y in q]; c = [b.verts.new((x, s * D_ + .011, y)) for x, y in q]; b.faces.new(a); b.faces.new(c[::-1]); [b.faces.new([a[(i + 1) % 3], a[i], c[i], c[(i + 1) % 3]]) for i in range(3)]; m.add(b, REDP, .4)
	for k in range(5): t = (k + .5) / 5; m.box((s * (W_ + .10) * (1 - t), 0, H_ - .03 + .52 * t), (.21, D_ * 2 + .22, .022), ROOFC, .6, (0, s * .62, 0), .004)
	m.box((s * W_, -D_ - .005, H_ / 2), (.05, .05, H_), WHITE, .3, bev=.006)
m.box((0, 0, .02), (W_ * 2, D_ * 2, .03), DECKC, .6); m.pipe([(-.27, -D_ - .014, .02), (-.27, -D_ - .014, .42)] + [(-.27 * math.cos(math.pi * k / 10), -D_ - .014, .42 + .27 * math.sin(math.pi * k / 10)) for k in range(1, 10)] + [(.27, -D_ - .014, .42), (.27, -D_ - .014, .02)], .018, WHITE, .3, 6); m.box((0, -D_ - .02, .86), (.62, .02, .17), CREAMP, .3, bev=.004); m.box((0, D_ - .25, .10), (.9, .5, .10), L("#5a6f86"), .2, bev=.04); m.out()
J["sign"] = [0, .86, D_ + .034]
# what goes up: nobody's written anything on it
def rocket(name, k, C1, C2):
	m = Mesh(name); m.M = Matrix.Scale(k, 4); pr = [(.001, 14.0), (.10, 13.6), (.34, 12.4), (.58, 11.0), (.76, 9.4), (.86, 7.6), (.88, 6.0), (.84, 4.2), (.72, 2.6), (.56, 1.3), (.50, .9)]
	for (a, z0), (b_, z1) in zip(pr[:-1], pr[1:]): m.lathe([(b_, z1), (a, z0)], C2 if z0 > 12 or 6.0 <= z1 < 7.6 else C1, .2, 24)
	m.lathe([(.50, .9), (.42, .5), (.50, .0)], IRON, .4, 20, thick=.03)
	for i in range(4):
		a = math.tau * i / 4 + .4; R_ = Matrix.Rotation(a, 4, "Z"); b = bmesh.new(); q = [(.74, 3.6), (1.62, 1.1), (1.62, .15), (1.30, .35), (.55, 1.1)]; f0 = [b.verts.new((x, -.035, y)) for x, y in q]; f1 = [b.verts.new((x, .035, y)) for x, y in q]; b.faces.new(f0); b.faces.new(f1[::-1]); [b.faces.new([f0[(j + 1) % 5], f0[j], f1[j], f1[(j + 1) % 5]]) for j in range(5)]; m.add(b, C2 if i % 2 else C1, .2, R_)
	return m.out()
rocket("rocket", 1.0, WHITE, L("#1f2024")); rocket("toy", .022, WHITE, REDP)
# the town, and the place where nothing's happening
m = Mesh("far")
def house(x, z, w, d, h, yaw, lit):
	R_ = Matrix.Translation(G(x, -.3, z)) @ Matrix.Rotation(yaw, 4, "Z"); old = m.M; m.M = R_; c = [v * r.uniform(.5, .9) for v in r.choice((L("#8a8478"), L("#7a8088"), L("#8a7264")))]; m.box((0, 0, h / 2), (w, d, h), c, .3, bev=0)
	b = bmesh.new(); q = [(-w / 2 - .4, h), (w / 2 + .4, h), (0, h + w * .32)]; a = [b.verts.new((x_, -d / 2 - .4, y_)) for x_, y_ in q]; e = [b.verts.new((x_, d / 2 + .4, y_)) for x_, y_ in q]; b.faces.new(a); b.faces.new(e[::-1]); [b.faces.new([a[(i + 1) % 3], a[i], e[i], e[(i + 1) % 3]]) for i in range(3)]; m.add(b, ROOFC, .4)
	m.box((w * .25, d * .2, h + w * .30), (.7, .7, 1.5), L("#5a3a30"), .4, bev=0)
	for i in range(lit): J.setdefault("windows", []).append([round(v, 2) for v in (lambda p: (p.x, p.z, -p.y))(R_ @ Vector(((-.28 + .56 * i) * w, d / 2 + .06 if math.cos(yaw) < 0 else -d / 2 - .06, h * .52)))] + [round(yaw, 3)])
	m.M = old
for x, z, w, d, h, yaw, lit in ((-24, -13, 9, 8, 3.2, .10, 2), (-39, -17, 10, 8, 3.2, -.1, 1), (22, -15, 9, 9, 3.3, -.08, 1), (37, -19, 11, 8, 3.2, .05, 2), (-32, -46, 9, 8, 3.2, .2, 1), (-52, -52, 10, 9, 5.4, .0, 2), (34, -50, 10, 9, 3.2, -.2, 1), (55, -56, 9, 9, 5.2, .1, 2), (-15, -62, 9, 8, 3.2, .1, 1), (19, -66, 9, 8, 3.2, 0, 1), (22, 4, 9, 10, 3.3, 1.57, 0), (-22, 6, 9, 10, 3.3, 1.57, 0)): house(x, z, w, d, h, yaw, lit)
near = []
def tree(x, z, s):
	m.pipe([G(x, -.4, z), G(x, s * .5, z)], .10 * s, BARK, .5, 6)
	for i in range(9): a = r.uniform(0, 6.28); b = bmesh.new(); bmesh.ops.create_icosphere(b, subdivisions=3, radius=s * r.uniform(.17, .29)); [setattr(v, "co", v.co * (1 + .34 * noise.noise(v.co * 5.0 / s + Vector((i, x, z))) + .20 * noise.noise(v.co * 14.0 / s + Vector((i, x, z))))) for v in b.verts]; fs = m.add(b, [c * r.uniform(.4, .7) for c in L("#3f5236")], .4, Matrix.Translation(G(x + math.cos(a) * s * .27 * (1.2 - i * .08), s * (.52 + .075 * i), z + math.sin(a) * s * .27 * (1.2 - i * .08)))); [setattr(f_, "smooth", True) for f_ in fs]; near.append((x, z, s, i, a))
for x, z, s in ((-17, -12, 6), (-30, -10, 7), (15, -13, 5), (29, -12, 7), (45, -22, 8), (-46, -24, 8), (-23, -38, 7), (27, -42, 7), (-41, -60, 9), (44, -44, 8), (-9, -70, 7), (12, -74, 6), (62, -40, 9), (-64, -44, 9), (-13, 2, 6), (14, 3, 6.5), (-72, -80, 9), (74, -84, 9)): tree(x, z, s)
J["hedge"] = []                          # leaves on the nearer ones, so they've got an edge to them
for x, z, s, i, a in near:
	if math.hypot(x, z) > 34: continue
	c = Vector((x + math.cos(a) * s * .27 * (1.2 - i * .08), s * (.52 + .075 * i), z + math.sin(a) * s * .27 * (1.2 - i * .08)))
	for k in range(int(9.0 * s)):
		d = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized(); q = c + d * s * r.uniform(.20, .27); J["hedge"].append([round(q.x, 2), round(q.y, 2), round(q.z, 2), round(s * r.uniform(.11, .19), 2), round(r.uniform(0, 6.28), 2), round(r.uniform(-1.2, 1.2), 2)])
def ground(x, z): d = math.hypot(x, z); return -.3 - max(0, d - 14) * .012 + (.6 * noise.noise(Vector((x * .013, z * .013, 1.0))) * min(1, max(0, d - 20) / 60) * 3.0) + max(0, (d - 380)) * .055 * (.6 + .8 * noise.noise(Vector((math.atan2(x, -z) * 2.2, 3.0, 0)))) * (0 if abs(math.atan2(x - 60, -z)) < .12 and d < 760 else 1)
b = bmesh.new(); rr = [10, 16, 24, 36, 54, 80, 120, 180, 260, 360, 480, 640, 820, 1100]; N = 72; rows = [[b.verts.new(G(math.sin(math.tau * i / N) * R, ground(math.sin(math.tau * i / N) * R, -math.cos(math.tau * i / N) * R), -math.cos(math.tau * i / N) * R)) for i in range(N)] for R in rr]
for a, q in zip(rows[:-1], rows[1:]):
	for i in range(N): b.faces.new([a[(i + 1) % N], a[i], q[i], q[(i + 1) % N]]).smooth = True
bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); [f_.normal_flip() for f_ in b.faces if f_.normal.z < 0]; m.add(b, [c * .55 for c in L("#4b5a3a")], .5)
# a water tower, wires, and a good way off, a gantry with a red light on it
x, z = -78, -128; [m.pipe([G(x + sx * 5, -2, z + sz * 5), G(x + sx * 3.2, 20, z + sz * 3.2)], .30, IRON, .5, 6) for sx in (-1, 1) for sz in (-1, 1)]; [m.pipe([G(x - 4.4 + h * .08, h, z), G(x + 4.4 - h * .08, h, z)], .14, IRON, .5, 5) for h in (6, 13)]; m.lathe([(.01, 33), (2.6, 32), (5.2, 29.4), (5.4, 28), (5.4, 23), (4.2, 20.6), (.01, 19.4)], [c * .7 for c in WHITE], .4, 22, M=Matrix.Translation(G(x, 0, z))); m.pipe([G(x, -2, z), G(x, 20, z)], .55, IRON, .5, 8)
P_ = [(-71 + i * 21, -31 - 3 * math.sin(i)) for i in range(8)]
for i, (x, z) in enumerate(P_):
	y = ground(x, z); m.pipe([G(x, y - 1, z), G(x, y + 7.6, z)], .13, BARK, .6, 7); m.box(G(x, y + 7.1, z), (2.0, .12, .14), BARK, .6, bev=0)
	if i:
		x0, z0 = P_[i - 1]; y0 = ground(x0, z0)
		for o in (-.85, 0, .85): m.pipe([G(x0 + (x - x0) * t + o * .2, y0 + (y - y0) * t + 7.25 - 1.0 * 4 * t * (1 - t), z0 + (z - z0) * t + o) for t in [k / 10 for k in range(11)]], .022, NIGHT, .3, 3)
X, Z = 60, -700; gy = ground(X, Z); J["pad"] = [X, round(gy, 2), Z]
for sx in (-1, 1):
	for sz in (-1, 1): m.pipe([G(X + 9 + sx * 2, gy - 1, Z + sz * 2), G(X + 9 + sx * 1.4, gy + 48, Z + sz * 1.4)], .35, IRON, .4, 4)
for k in range(12): h = 2 + k * 4; m.pipe([G(X + 7, gy + h, Z + 2), G(X + 11, gy + h + 4, Z + 2)], .2, IRON, .4, 4); m.box(G(X + 9, gy + h, Z), (4.2, 4.2, .4), IRON, .4, bev=0)
m.box(G(X, gy + 1, Z), (22, 16, 3), L("#8a8780"), .4, bev=0); [m.box(G(X + 60 * s + 20, gy + 3, Z + 20), (26, 14, 7), L("#77746c"), .4, bev=0) for s in (-1, 1)]; J["beacon"] = [X + 9, round(gy + 50, 2), Z]
m.out(); json.dump(J, open(GAME + "/data/yard.json", "w")); print("leaves", len(leaves), "windows", len(J["windows"])); save("yard_bits")
