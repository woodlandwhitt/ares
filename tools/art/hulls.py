"""The animals' capsule and the wreck of the Providence, built from plates. python hulls.py GAME_DIR
Colours go in the vertices (rgb = paint, alpha = wear); the hull shader adds plate seams, rivets, soot and dust."""
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix, noise
GAME = sys.argv[1]; random.seed(12)
def L(h): h = h.lstrip("#"); return [(int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)]
CREAM, ORANGE, TEAL, BRASS, DARK, BONE, SOOT, STEEL = map(L, ("#e9dcc0", "#dc5f22", "#2f7f7a", "#a97c38", "#2a2622", "#bdb39d", "#2c2826", "#6c6a66"))
class Mesh:
	def __init__(s, name): s.bm = bmesh.new(); s.col = s.bm.loops.layers.float_color.new("Color"); s.uv = s.bm.loops.layers.uv.new("UVMap"); s.name = name; s.M = Matrix.Identity(4)
	def paint(s, faces, c, w=.3, uv=None):
		for f in faces:
			for l in f.loops:
				l[s.col] = (*c, w); p = l.vert.co; n = f.normal
				l[s.uv].uv = uv(p) if uv else ((p.y, p.z) if abs(n.x) > max(abs(n.y), abs(n.z)) else ((p.x, p.z) if abs(n.y) > abs(n.z) else (p.x, p.y)))
	def add(s, bm2, c, w=.3, M=None):
		me = bpy.data.meshes.new("t"); bm2.to_mesh(me); bm2.free(); me.transform(s.M @ (M or Matrix.Identity(4))); n = len(s.bm.faces); s.bm.from_mesh(me); s.bm.faces.ensure_lookup_table(); fs = s.bm.faces[n:]; [f.normal_update() for f in fs]; s.paint(fs, c, w); bpy.data.meshes.remove(me); return fs
	def box(s, at, size, c, w=.3, rot=(0, 0, 0), bev=.02):
		b = bmesh.new(); bmesh.ops.create_cube(b, size=1); bmesh.ops.scale(b, vec=size, verts=b.verts)
		if bev: bmesh.ops.bevel(b, geom=b.edges[:], offset=min(bev, min(size) * .4), segments=1, affect="EDGES")
		return s.add(b, c, w, Matrix.Translation(at) @ (Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")))
	def lathe(s, prof, c, w=.3, seg=40, a0=0, a1=math.tau, M=None, smooth=True, gap=None, thick=0):
		"""prof = [(radius, height)]; gap = function(angle, height) -> True to leave a hole."""
		b = bmesh.new(); full = abs(a1 - a0 - math.tau) < 1e-4; n = seg if full else seg + 1; rows = [[b.verts.new((r * math.cos(a0 + (a1 - a0) * i / seg), r * math.sin(a0 + (a1 - a0) * i / seg), h)) for i in range(n)] for r, h in prof]
		for j in range(len(rows) - 1):
			for i in range(seg):
				k = (i + 1) % n; a = a0 + (a1 - a0) * (i + .5) / seg
				if gap and gap(a, (prof[j][1] + prof[j + 1][1]) / 2): continue
				q = [rows[j][i], rows[j][k], rows[j + 1][k], rows[j + 1][i]]
				if prof[j][0] < 1e-4: q = [q[0], q[2], q[3]]
				elif prof[j + 1][0] < 1e-4: q = q[:3]
				try: f = b.faces.new(q); f.smooth = smooth
				except ValueError: pass
		if thick: bmesh.ops.solidify(b, geom=b.faces[:], thickness=thick)
		bmesh.ops.recalc_face_normals(b, faces=b.faces[:]) if thick else None
		fs = s.add(b, c, w, M)
		for f in fs: f.smooth = smooth
		return fs
	def pipe(s, pts, r, c, w=.3, seg=8):
		b = bmesh.new(); rows = []
		for i, p in enumerate(pts):
			p = Vector(p); d = (Vector(pts[min(i + 1, len(pts) - 1)]) - Vector(pts[max(i - 1, 0)])).normalized(); u = d.orthogonal().normalized(); v = d.cross(u); rows.append([b.verts.new(p + (u * math.cos(math.tau * k / seg) + v * math.sin(math.tau * k / seg)) * r) for k in range(seg)])
		for a, q in zip(rows[:-1], rows[1:]):
			for k in range(seg): f = b.faces.new([a[k], a[(k + 1) % seg], q[(k + 1) % seg], q[k]]); f.smooth = True
		return s.add(b, c, w)
	def out(s):
		me = bpy.data.meshes.new(s.name); s.bm.to_mesh(me); s.bm.free(); o = bpy.data.objects.new(s.name, me); bpy.context.scene.collection.objects.link(o); m = bpy.data.materials.get("hull") or bpy.data.materials.new("hull"); me.materials.append(m)
		me.color_attributes.active_color_name = "Color"; me.color_attributes.render_color_index = 0; return o
def save(name):
	bpy.ops.export_scene.gltf(filepath=GAME + "/models/%s.glb" % name, export_format="GLB", export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_tangents=True, export_apply=True)
	print(name, sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons), "triangles")
def fresh(): bpy.ops.wm.read_factory_settings(use_empty=True)
# ---- the capsule: a bell four metres across, nose up, its hatch facing +Y (north, once it's in the game: -z)
def capsule():
	fresh(); m = Mesh("capsule"); R0, R1, H = 2.15, .82, 3.05; door = math.pi / 2; r = lambda h: R0 + (R1 - R0) * (h / H) ** 1.08
	gap = lambda a, h: abs((a - door + math.pi) % math.tau - math.pi) < .30 and .38 < h < 2.02
	hs = [0, .18, .38, .7, 1.05, 1.4, 1.75, 2.02, 2.3, 2.6, 2.85, H]; stripe = lambda h: ORANGE if 1.05 <= h < 1.4 else (TEAL if 2.6 <= h < 2.85 else CREAM)
	for a, b in zip(hs[:-1], hs[1:]): m.lathe([(r(a), a), (r(b), b)], stripe((a + b) / 2), .45, 63, gap=gap)
	for h in (.18, 1.05, 2.3, 2.85): m.lathe([(r(h) + .002, h - .03), (r(h) + .035, h - .018), (r(h) + .035, h + .018), (r(h) + .002, h + .03)], BRASS if h in (1.05, 2.85) else STEEL, .4, 63, gap=gap)
	for i in range(18):
		a = math.tau * i / 18 + .17
		if abs((a - door + math.pi) % math.tau - math.pi) < .4: continue
		m.pipe([(math.cos(a) * (r(h) + .012), math.sin(a) * (r(h) + .012), h) for h in (.2, .9, 1.6, 2.28)], .016, STEEL, .5, 5)
	# the heat shield, cracked and black, and the belly it hit with
	m.lathe([(R0, 0), (R0 + .07, -.05), (R0 + .02, -.2), (R0 * .86, -.38), (R0 * .55, -.52), (0.0001, -.58)], SOOT, .95, 63)
	# nose: docking ring, folded antenna
	m.lathe([(R1, H), (R1 * .8, H + .1), (R1 * .55, H + .12), (R1 * .55, H + .34), (R1 * .44, H + .36), (R1 * .44, H + .15), (.0001, H + .15)], STEEL, .4, 40); m.lathe([(.34, H + .34), (.4, H + .36), (.4, H + .42), (.34, H + .44)], BRASS, .3, 40)
	# inside: a floor, an inner skin, ribs, light
	m.lathe([(.0001, .34), (r(.34) - .12, .34)], STEEL, .5, 40)
	inner = [(r(h) - .13, h) for h in (.34, .7, 1.4, 2.02, 2.6, 2.95)]; b = m.lathe(inner, L("#c9bb9a"), .35, 63, gap=gap)
	for f in b: f.normal_flip()
	fr = [(a, h) for a, h in ((-.31, .36), (-.31, 2.04), (.31, 2.04), (.31, .36), (-.31, .36))]; q = lambda a, h, o: (math.cos(door + a) * (r(h) + o), math.sin(door + a) * (r(h) + o), h)
	for (a, h), (a2, h2) in zip(fr[:-1], fr[1:]):
		pts = [q(a + (a2 - a) * t / 6, h + (h2 - h) * t / 6, -.05) for t in range(7)]; m.pipe(pts, .06, ORANGE, .4, 8)
	for i in range(10):
		a = math.tau * i / 10 + .35
		if abs((a - door + math.pi) % math.tau - math.pi) < .5: continue
		m.pipe([(math.cos(a) * (r(h) - .15), math.sin(a) * (r(h) - .15), h) for h in (.36, 1, 1.7, 2.4, 2.9)], .028, L("#8d7f63"), .4, 6)
	for a, w_ in ((-1.2, .5), (-.55, .55), (-1.85, .5), (2.7, .45), (.45, .45)):
		c = Vector((math.cos(a), math.sin(a), 0)); m.box(c * 1.42 + Vector((0, 0, 1.25)), (.24, w_, .5), L("#b9ad8d"), .3, (0, -.18, a), .03)
		for k in range(4): m.box(c * 1.28 + Vector((-math.sin(a), math.cos(a), 0)) * (-.16 + k * .105) + Vector((0, 0, 1.18 + .16 * (k % 2))), (.03, .06, .06), [ORANGE, BRASS, TEAL, CREAM][k], .1, (0, -.18, a), .008)
	for a in (-1.2, -2.2, -.2): c = Vector((math.cos(a), math.sin(a), 0)) * .72; m.box(c + Vector((0, 0, .41)), (.30, .30, .16), L("#5a5148"), .5, (0, 0, a), .02); m.box(c * 1.27 + Vector((0, 0, .60)), (.07, .30, .20), L("#5a5148"), .5, (0, -.25, a), .015); m.box(c + Vector((0, 0, .52)), (.5, .48, .12), L("#7a3a1c"), .4, (0, 0, a), .05); m.box(c * 1.32 + Vector((0, 0, .86)), (.12, .46, .62), L("#7a3a1c"), .4, (0, -.25, a), .05)
	o = m.out()
	# the hatch on its own hinge, thrown open
	m = Mesh("hatch"); d = [(r(h), h) for h in (.38, .8, 1.2, 1.6, 2.02)]
	for a, b in zip(d[:-1], d[1:]): m.lathe([a, b], ORANGE if 1.05 < (a[1] + b[1]) / 2 < 1.4 else CREAM, .5, 8, door - .29, door + .29, thick=-.09)
	m.lathe([(.0001, 0), (.17, 0), (.17, .05), (.12, .07), (.0001, .07)], BRASS, .3, 24, M=Matrix.Translation((0, r(1.25) + .0, 1.25)) @ Matrix.Rotation(-math.pi / 2 + .42, 4, "X")); h = m.out(); piv = Vector((math.cos(door + .3) * r(1.2), math.sin(door + .3) * r(1.2), 0)); h.data.transform(Matrix.Translation(-piv)); h.location = piv
	save("capsule")
# ---- the Providence: a hundred and ten metres of somebody else's ship, nose in the ground, broken at the waist
def providence():
	fresh()
	def hull(m, x0, x1, R, n, holes, seg=36, taper=None):
		xs = [x0 + (x1 - x0) * i / n for i in range(n + 1)]; rr = lambda x: R * (taper(x) if taper else 1)
		for i in range(n):
			for k in range(seg):
				a, b = math.tau * k / seg, math.tau * (k + 1) / seg; mid = (xs[i] + xs[i + 1]) / 2
				if holes(mid, (a + b) / 2): continue
				j = noise.noise(Vector((mid * .15, k * .9, 3))) * .12; c = [BONE, BONE, L("#a79d87"), L("#c9c0aa")][int(abs(noise.noise(Vector((i * 3.1, k * 1.7, 0)))) * 9) % 4]; w = .55 + .4 * max(0, noise.noise(Vector((mid * .06, math.sin(a) * 1.5, math.cos(a) * 1.5))))
				if 8 < (k % seg) < 11 and x0 > -20: c = L("#7d2f1d")
				b_ = bmesh.new(); p = [(xs[i] + .04, a + .006), (xs[i + 1] - .04, a + .006), (xs[i + 1] - .04, b - .006), (xs[i] + .04, b - .006)]; vs = [b_.verts.new((x, math.cos(t) * (rr(x) + j), math.sin(t) * (rr(x) + j))) for x, t in p]; f = b_.faces.new(vs); f.normal_update()
				if f.normal.dot(Vector((0, math.cos(a), math.sin(a)))) < 0: f.normal_flip()
				m.add(b_, c, w)
		for i, x in enumerate(xs):                     # ribs, bare where the plates have gone
			arc = [t for t in range(seg + 1)]; pts = [(x, math.cos(math.tau * t / seg) * (rr(x) - .22), math.sin(math.tau * t / seg) * (rr(x) - .22)) for t in arc]; m.pipe(pts, .2 if i % 3 else .3, L("#4b443c"), .8, 5)
		for k in range(0, seg, 6): t = math.tau * k / seg; m.pipe([(x, math.cos(t) * (rr(x) - .35), math.sin(t) * (rr(x) - .35)) for x in xs], .14, L("#4b443c"), .8, 4)
	def bite(cx, ca, rx, ra, s): return lambda x, a: ((x - cx) / rx) ** 2 + (((a - ca + math.pi) % math.tau - math.pi) / ra) ** 2 < 1 + noise.noise(Vector((x * .5, a * 3, s))) * .8
	m = Mesh("fore"); b1, b2, b3 = bite(-4, 1.9, 9, .8, 1), bite(-34, .7, 7, .55, 2), bite(4, 4.0, 5, 1.6, 6); hull(m, -46, 4, 7.4, 20, lambda x, a: b1(x, a) or b2(x, a) or b3(x, a), taper=lambda x: 1 if x > -30 else 1 - ((-30 - x) / 16) ** 2 * .55)
	m.lathe([(7.4 * .45, 0), (7.4 * .40, 1.6), (7.4 * .22, 3.4), (.001, 4.0)], BONE, .8, 28, M=Matrix.Translation((-46, 0, 0)) @ Matrix.Rotation(-math.pi / 2, 4, "Y"))
	for i in range(5): m.box((-40 + i * 1.7, 0, 6.35 - i * -.14), (1.1, 3.4, .5), L("#15181a"), .2, (0, -.12, 0), .1)             # bridge windows
	for x, y, s in ((-22, 5.6, 1), (-10, -5.9, 1), (-28, -4.4, 1)): m.box((x, y * .98, 5.0), (7, 1.5, 1.7), L("#8f8672"), .7, (-.75 * (1 if y > 0 else -1), 0, 0), .2)
	m.lathe([(.001, 0), (.5, .02), (2.2, .5), (3.6, 1.5), (3.7, 1.52), (2.2, .62), (.5, .16), (.001, .14)], L("#aaa08a"), .7, 32, M=Matrix.Translation((-15, 0, 9.6)) @ Matrix.Rotation(.7, 4, "Y") @ Matrix.Rotation(.3, 4, "X")); m.pipe([(-15, 0, 7), (-15, 0, 9.6)], .28, STEEL, .8, 8); m.pipe([(-15, 0, 9.8), (-13.6, -.4, 11.2)], .06, STEEL, .5, 5)
	for i in range(3): m.pipe([(-6 + i * 2.2, -1 + i, 7.2), (-6.4 + i * 2.6, -1.2 + i, 13 + i * 2.5)], .07, L("#3b3733"), .7, 5)
	m.out()
	m = Mesh("aft"); c1, c2 = bite(12, 1.2, 6, 1.4, 4), bite(34, 2.4, 6, .5, 5); hull(m, 9, 47, 7.4, 15, lambda x, a: c1(x, a) or c2(x, a))
	for k in range(4):
		a = math.tau * k / 4 + .6; c = (47.5, math.cos(a) * 4.0, math.sin(a) * 4.0); M = Matrix.Translation(c) @ Matrix.Rotation(math.pi / 2, 4, "Y"); m.lathe([(1.2, -1), (1.15, .6), (1.5, 1.8), (2.4, 3.6), (3.15, 5.6), (3.05, 5.62), (2.3, 3.6), (1.35, 1.8), (.9, .6), (.001, .5)], L("#4a4039"), .9, 32, M=M)
		for h, r in ((1.0, 1.32), (2.6, 2.0), (4.4, 2.8)): m.lathe([(r, h - .09), (r + .12, h), (r, h + .09)], L("#6b5a48"), .8, 32, M=M)
	m.lathe([(7.4, 0), (6.6, .7), (.001, .9)], L("#7d7362"), .8, 36, M=Matrix.Translation((46.6, 0, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
	for sgn in (1, -1): m.box((30, sgn * 12.5, 1.2), (12, 11, .5), L("#a59b85"), .8, (sgn * -.12, .05, sgn * .14), .15)
	m.out()
	m = Mesh("bits"); rnd = random.Random(5)
	for i in range(46):
		x, y = rnd.uniform(-52, 56), rnd.choice((-1, 1)) * rnd.uniform(7, 24); s = rnd.uniform(.6, 3.4); m.box((x, y, rnd.uniform(-.2, .5)), (s, s * rnd.uniform(.3, 1), .12), rnd.choice((BONE, L("#7d7362"), L("#4b443c"))), .9, (rnd.uniform(-.5, .5), rnd.uniform(-.6, .6), rnd.uniform(0, 6)), .03)
	for i in range(9): x = rnd.uniform(2, 11); m.pipe([(x, rnd.uniform(-5, 5), rnd.uniform(-1, 5)), (x + rnd.uniform(-2, 2), rnd.uniform(-7, 7), -1)], .16, L("#4b443c"), .9, 6)
	m.out(); save("providence")
def mast():
	"""A pole, a collar, and three legs you can move: the game stretches each one to wherever the ground is."""
	fresh(); m = Mesh("mast"); H = 5.2; GREY_ = L("#8f8672")
	m.pipe([(0, 0, .22), (0, 0, 2.4)], .06, CREAM, .3, 16); m.pipe([(0, 0, 2.3), (0, 0, 4.0)], .042, STEEL, .2, 14); m.pipe([(0, 0, 3.9), (0, 0, H)], .025, BRASS, .2, 12)
	m.lathe([(.001, .20), (.075, .20), (.085, .23), (.085, .30), (.062, .34)], DARK, .4, 20)                                              # the foot of the pole, a hand off the ground
	m.lathe([(.062, 1.56), (.115, 1.58), (.13, 1.62), (.13, 1.70), (.115, 1.74), (.062, 1.77)], BRASS, .25, 24)                              # the collar the legs hang from
	m.lathe([(.062, .80), (.095, .815), (.095, .865), (.062, .88)], STEEL, .3, 20)                                                         # and the ring the braces meet at
	for h_, r_ in ((2.32, .072), (3.92, .055)): m.lathe([(.03, h_ - .05), (r_, h_ - .04), (r_, h_ + .04), (.03, h_ + .05)], BRASS, .25, 18)
	for k in range(3):
		a = math.tau * k / 3; c = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-c.y, c.x, 0))
		for s_ in (-1, 1): m.box(c * .155 + t * s_ * .042 + Vector((0, 0, 1.655)), (.10, .014, .085), BRASS, .3, (0, 0, a), .008)              # a fork, with a pin through it
		m.pipe([c * .175 + t * .062 + Vector((0, 0, 1.65)), c * .175 - t * .062 + Vector((0, 0, 1.65))], .013, STEEL, .3, 8)
		for s_ in (-1, 1): m.box(c * .11 + t * s_ * .026 + Vector((0, 0, .84)), (.06, .010, .05), STEEL, .3, (0, 0, a), .004)
	for i, h in enumerate((3.0, 3.5, 4.0, 4.5, 4.9)):
		w = .75 - i * .11; m.pipe([(-w, 0, h), (w, 0, h)], .012, BRASS, .1, 8); m.box((0, 0, h), (.07, .07, .06), DARK, .3, (0, 0, 0), .012)
		for s_ in (-1, 1): m.lathe([(.001, -.012), (.018, -.012), (.018, .012), (.001, .012)], ORANGE, .1, 10, M=Matrix.Translation((s_ * w, 0, h)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
	# the set itself, strapped to the pole
	m.box((0, -.225, 1.15), (.5, .27, .42), CREAM, .35, (0, 0, 0), .04); m.box((0, -.365, 1.17), (.4, .02, .3), DARK, .2, (0, 0, 0), .01); m.box((-.12, -.38, 1.22), (.12, .015, .12), L("#1d3a30"), .0, (0, 0, 0), .005)
	for z in (1.03, 1.27): m.box((0, -.03, z), (.17, .17, .05), STEEL, .4, (0, 0, 0), .012); m.box((0, -.225, z + .0), (.512, .282, .028), DARK, .4, (0, 0, 0), .006)
	for i in range(3): m.lathe([(.001, 0), (.028, 0), (.026, .03), (.001, .03)], [ORANGE, BRASS, CREAM][i], .1, 18, M=Matrix.Translation((.04 + i * .065, -.375, 1.12)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
	for i in range(6): m.box((-.17 + i * .012, -.379, 1.075), (.005, .012, .06), BRASS, .2)
	m.pipe([(.19, -.2, .96), (.21, -.16, .80), (.12, -.08, .62), (.068, -.03, .50), (.066, 0, .30)], .014, DARK, .2, 8)                    # the lead, clipped down the pole
	m.pipe([(-.15, -.2, 1.35), (-.17, -.12, 1.50), (-.07, -.055, 1.85), (-.055, -.04, 2.6), (-.04, -.03, 3.0)], .010, L("#7a2e1c"), .2, 7)
	m.out()
	# one leg, a metre long, hanging from its pin toward -z in Blender: the game turns it and stretches it
	g = Mesh("leg"); g.pipe([(0, 0, 0), (0, 0, -.55)], .030, STEEL, .3, 12); g.pipe([(0, 0, -.48), (0, 0, -1.0)], .022, L("#9a958c"), .25, 12); g.lathe([(.022, -.50), (.040, -.51), (.040, -.56), (.022, -.57)], ORANGE, .3, 14); g.lathe([(.001, .022), (.026, .02), (.034, 0), (.03, -.04)], BRASS, .3, 14); g.out()
	f = Mesh("foot"); f.lathe([(.001, .075), (.022, .075), (.036, .05), (.036, .03), (.125, .018), (.135, .0), (.13, -.03), (.001, -.03)], ORANGE, .45, 26); f.pipe([(0, 0, .02), (0, 0, .10)], .016, STEEL, .2, 10); f.out()
	save("mast")
def cylinder():
	fresh(); m = Mesh("cylinder"); m.lathe([(.001, 0), (.1, .0), (.125, .03), (.125, .5), (.11, .57), (.05, .62), (.05, .66), (.001, .66)], TEAL, .35, 24); m.lathe([(.127, .1), (.132, .11), (.132, .15), (.127, .16)], CREAM, .3, 24); m.lathe([(.127, .36), (.132, .37), (.132, .44), (.127, .45)], ORANGE, .3, 24)
	m.lathe([(.055, .66), (.06, .67), (.06, .7), (.03, .72), (.001, .72)], BRASS, .2, 16); m.pipe([(-.09, 0, .6), (-.1, 0, .76), (-.03, 0, .8), (.03, 0, .8), (.1, 0, .76), (.09, 0, .6)], .012, STEEL, .3, 6); m.out(); save("cylinder")
def ascent():
	"""The little ship for leaving in: a round cabin on a ring of tanks on four long legs. Thirty years, and it's still standing up."""
	fresh(); m = Mesh("ascent"); W_ = L("#d8cfb8"); G_ = L("#b98a34"); R_ = random.Random(5)
	# descent half: an eight-sided box wrapped in gold foil, four tanks, a bell
	for k in range(8):
		a0, a1 = math.tau * (k - .5) / 8, math.tau * (k + .5) / 8; r = 1.75; c = Vector((math.cos((a0 + a1) / 2), math.sin((a0 + a1) / 2), 0)); m.box(c * 1.56 + Vector((0, 0, 2.35)), (.22, 1.36, 1.05), G_ if k % 2 else W_, .35, (0, 0, (a0 + a1) / 2), .03)
		m.pipe([Vector((math.cos(a0) * r, math.sin(a0) * r, 1.82)), Vector((math.cos(a0) * r, math.sin(a0) * r, 2.90))], .035, STEEL, .3, 8)
	m.lathe([(.001, 1.80), (1.70, 1.80), (1.72, 1.86), (.001, 1.88)], DARK, .5, 32); m.lathe([(.001, 2.92), (1.74, 2.92), (1.78, 2.88), (1.74, 2.84), (.001, 2.84)], CREAM, .4, 32)
	m.lathe([(.16, 1.86), (.20, 1.66), (.40, 1.30), (.62, .92), (.66, .90), (.44, 1.28), (.26, 1.62), (.22, 1.86)], DARK, .5, 32)
	for k in range(4):                                       # legs
		a = math.tau * (k + .5) / 4; c = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-c.y, c.x, 0)); foot = c * 3.5 + Vector((0, 0, .12)); m.pipe([c * 1.70 + Vector((0, 0, 2.7)), foot + Vector((0, 0, .10))], .085, W_, .4, 14); m.pipe([c * 2.55 + Vector((0, 0, 1.49)), foot + Vector((0, 0, .10))], .055, STEEL, .3, 12)
		for s_ in (-1, 1): m.pipe([c * 1.62 + t * s_ * .62 + Vector((0, 0, 1.9)), c * 2.75 + Vector((0, 0, 1.18))], .035, STEEL, .3, 8)
		m.lathe([(.001, .02), (.42, .02), (.46, .07), (.40, .12), (.10, .20), (.001, .22)], ORANGE, .5, 28, M=Matrix.Translation(c * 3.5))
	# the cabin
	m.lathe([(1.10, 2.92), (1.32, 3.05), (1.46, 3.45), (1.48, 3.95), (1.36, 4.45), (1.05, 4.88), (.62, 5.14), (.42, 5.18), (.40, 5.42), (.50, 5.44), (.50, 5.52), (.001, 5.54)], CREAM, .35, 44)
	m.lathe([(1.485, 3.62), (1.50, 3.64), (1.50, 3.80), (1.485, 3.82)], ORANGE, .3, 44); m.lathe([(1.45, 3.40), (1.475, 3.42), (1.475, 3.47), (1.45, 3.49)], TEAL, .3, 44)
	for a in (-.42, .42): c = Vector((math.sin(a), math.cos(a), 0)); m.box(c * 1.34 + Vector((0, 0, 4.34)), (.52, .10, .40), DARK, .2, (.42, 0, -a), .04); m.box(c * 1.37 + Vector((0, 0, 4.36)), (.42, .08, .30), L("#1a2430"), .05, (.42, 0, -a), .04)
	# the door frame, and the door itself, which comes away
	m.box((0, 1.44, 3.42), (.92, .16, 1.16), W_, .3, (0, 0, 0), .05); d_ = Mesh("door"); d_.box((0, 1.50, 3.42), (.78, .10, 1.02), CREAM, .35, (0, 0, 0), .05); d_.lathe([(.001, 0), (.10, 0), (.10, .03), (.001, .03)], BRASS, .3, 20, M=Matrix.Translation((.24, 1.55, 3.42)) @ Matrix.Rotation(-math.pi / 2, 4, "X")); d_.box((0, 1.56, 3.80), (.60, .03, .10), ORANGE, .3, (0, 0, 0), .01); d_.box((0, 1.56, 3.04), (.60, .03, .10), ORANGE, .3, (0, 0, 0), .01); d_.out()
	m.box((0, 1.86, 2.80), (1.0, .72, .06), STEEL, .5, (0, 0, 0), .01)                                                  # a step outside the door, and the way up to it
	for s_ in (-1, 1): m.pipe([(s_ * .26, 2.18, 2.86), (s_ * .26, 2.92, .10)], .03, BRASS, .4, 8); m.pipe([(s_ * .48, 2.2, 2.82), (s_ * .48, 2.2, 3.7), (s_ * .48, 1.55, 3.9)], .022, BRASS, .4, 8)
	for i in range(9): t = (i + .5) / 9; m.pipe([(-.26, 2.18 + .74 * t, 2.86 - 2.76 * t), (.26, 2.18 + .74 * t, 2.86 - 2.76 * t)], .02, BRASS, .4, 7)
	for k in range(4):                                       # what steers it
		a = math.tau * (k + .5) / 4; c = Vector((math.cos(a), math.sin(a), 0)); m.box(c * 1.52 + Vector((0, 0, 3.20)), (.24, .24, .24), STEEL, .4, (0, 0, a), .03)
		for d in ((0, 0, 1), (0, 0, -1), (-c.y, c.x, 0), (c.y, -c.x, 0)): d = Vector(d); m.lathe([(.03, .10), (.07, .24), (.078, .24), (.045, .10)], DARK, .4, 14, M=Matrix.Translation(c * 1.56 + Vector((0, 0, 3.20))) @ d.to_track_quat("Z", "X").to_matrix().to_4x4())
	m.pipe([(.5, -.3, 5.1), (.5, -.3, 6.5)], .018, BRASS, .3, 7); m.lathe([(.001, 0), (.10, .02), (.28, .10), (.34, .16), (.33, .17), (.26, .11), (.001, .03)], W_, .4, 28, M=Matrix.Translation((-.45, -.2, 5.55)) @ Matrix.Rotation(-.7, 4, "X")); m.pipe([(-.45, -.2, 5.1), (-.45, -.2, 5.55)], .025, STEEL, .3, 8)
	m.out(); save("ascent")
def board():
	"""The power board in the hall: a steel cabinet on two legs, five knife switches on slate, and one honest dial. Its face is toward -y. And a lever, on its own."""
	fresh(); m = Mesh("body"); G_ = L("#6d7264"); S_ = L("#2b2c2e"); W_ = L("#d8cfb8"); Y_ = L("#c89030"); C_ = L("#b4632c")
	m.box((0, 0, 1.42), (2.06, .28, 1.24), G_, .45, (0, 0, 0), .03); m.box((0, -.02, 2.08), (2.16, .40, .07), G_, .5, (0, 0, 0), .02); m.box((0, -.145, 1.18), (1.92, .02, .62), S_, .15, (0, 0, 0), .006); m.box((0, -.143, .84), (1.92, .016, .10), DARK, .2, (0, 0, 0), .004)
	for s_ in (-1, 1):
		m.box((s_ * .88, 0, .40), (.10, .16, .84), G_, .5, (0, 0, 0), .015); m.box((s_ * .88, 0, .03), (.30, .46, .06), DARK, .6, (0, 0, 0), .015)
		for z in (.88, 1.96): m.lathe([(.001, 0), (.022, 0), (.022, .012), (.001, .014)], BRASS, .3, 10, M=Matrix.Translation((s_ * .98, -.14, z)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
	m.box((0, -.146, 1.80), (.62, .02, .50), W_, .35, (0, 0, 0), .02); R_ = Matrix.Rotation(math.pi / 2, 4, "X")
	m.lathe([(.001, 0), (.215, 0), (.225, .008), (.225, .040), (.205, .046), (.196, .030), (.196, .012), (.001, .010)], BRASS, .3, 48, M=Matrix.Translation((0, -.150, 1.80)) @ R_); m.lathe([(.001, .011), (.195, .011)], L("#e9dfc6"), .1, 48, M=Matrix.Translation((0, -.150, 1.80)) @ R_); m.lathe([(.001, 0), (.018, 0), (.016, .03), (.001, .034)], BRASS, .2, 16, M=Matrix.Translation((0, -.155, 1.80)) @ R_)
	for i in range(5):
		x = -.72 + .36 * i
		for dx in (-.045, .045):
			m.box((x + dx, -.168, 1.16), (.026, .05, .06), C_, .25, (0, 0, 0), .004); m.box((x + dx, -.172, 1.335), (.022, .055, .05), C_, .25, (0, 0, 0), .004); m.box((x + dx, -.172, 1.00), (.022, .035, .05), C_, .25, (0, 0, 0), .004)
		m.pipe([(x, -.10, .82), (x, -.10, .30), (x * .5, -.02, .06)], .018, DARK, .5, 8)
	for x in (.55, .72): m.pipe([(x, .02, 2.10), (x, .02, 2.36), (x, .06, 2.43), (x, .13, 2.46), (x, .20, 2.43), (x, .24, 2.36), (x, .24, .02)], .032, STEEL, .5, 10)
	m.pipe([(-.86, -.05, .85), (-.95, -.25, .30), (-1.15, -.55, .03), (-1.6, -.8, .025)], .016, L("#c8541f"), .3, 8)
	m.out(); k = Mesh("lever")
	for dx in (-.045, .045): k.box((dx, -.004, .10), (.010, .020, .22), C_, .2, (0, 0, 0), .002)
	k.box((0, -.006, .205), (.12, .022, .022), DARK, .3, (0, 0, 0), .004); k.lathe([(.001, 0), (.012, 0), (.016, .02), (.019, .07), (.016, .11), (.001, .12)], L("#a8441d"), .25, 16, M=Matrix.Translation((0, -.006, .205))); k.pipe([(-.07, 0, 0), (.07, 0, 0)], .010, BRASS, .3, 10); k.out(); save("board")
def phone():
	"""A field telephone: a box in a strap, a crank, and a handset lying across the top. Its face is toward -y."""
	fresh(); m = Mesh("phone"); C_ = L("#59604a"); K_ = L("#1d1b1a"); T_ = L("#7a4e2c")
	m.box((0, 0, .075), (.27, .16, .15), C_, .45, (0, 0, 0), .012); m.box((0, 0, .153), (.275, .165, .014), T_, .4, (0, 0, 0), .005); m.box((-.05, -.083, .085), (.11, .006, .07), L("#cfc3a6"), .3, (0, 0, 0), .002)
	for s_ in (-1, 1): m.box((s_ * .075, 0, .175), (.022, .07, .035), STEEL, .4, (0, 0, 0), .004)
	m.pipe([(-.115, 0, .205), (-.05, 0, .214), (.05, 0, .214), (.115, 0, .205)], .017, K_, .2, 14); M_ = lambda x: Matrix.Translation((x, 0, .205)) @ Matrix.Rotation(math.pi, 4, "X")
	for x in (-.115, .115): m.lathe([(.001, -.022), (.030, -.018), (.036, .0), (.036, .022), (.030, .028), (.001, .026)], K_, .2, 22, M=M_(x))
	m.pipe([(.135, 0, .09), (.165, 0, .09)], .008, STEEL, .3, 10); m.pipe([(.165, 0, .09), (.165, -.055, .09)], .006, STEEL, .3, 8); m.pipe([(.165, -.055, .09), (.20, -.055, .09)], .011, K_, .3, 12)
	for x in (.05, .09): m.lathe([(.001, 0), (.009, 0), (.009, .012), (.006, .016), (.001, .017)], BRASS, .3, 12, M=Matrix.Translation((x, -.08, .11)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
	m.pipe([(-.115, .01, .18), (-.17, .02, .14), (-.18, .03, .06), (-.13, .04, .012), (-.05, .09, .01)], .006, K_, .2, 8); m.out(); save("phone")
def chest():
	"""A cargo box the size of a seat: planks, a steel band round each end, and rope to lift it by."""
	fresh(); m = Mesh("chest"); r = random.Random(4); K_ = L("#8a6238")
	for i in range(4):
		z = .062 + i * .110; c = [v * r.uniform(.85, 1.12) for v in K_]
		for s_ in (-1, 1): m.box((0, s_ * .205, z), (.66, .022, .104), c, .4, (0, 0, 0), .004); m.box((s_ * .325, 0, z), (.022, .39, .104), [v * .95 for v in c], .4, (0, 0, 0), .004)
	for i in range(4): m.box((0, -.158 + i * .105, .458), (.68, .100, .022), [v * r.uniform(.9, 1.15) for v in K_], .45, (0, 0, 0), .004)
	m.box((0, 0, .03), (.62, .39, .03), DARK, .5, (0, 0, 0), .004)
	for x in (-.25, .25):
		for s_ in (-1, 1): m.box((x, s_ * .219, .235), (.045, .007, .47), STEEL, .5, (0, 0, 0), .001)
		m.box((x, 0, .472), (.045, .445, .006), STEEL, .5, (0, 0, 0), .001)
		for y in (-.18, -.06, .06, .18): m.lathe([(.001, 0), (.008, 0), (.007, .004), (.001, .005)], BRASS, .3, 10, M=Matrix.Translation((x, y, .475)))
	for s_ in (-1, 1): m.pipe([(s_ * .338, -.09, .33), (s_ * .352, -.07, .27), (s_ * .356, 0, .245), (s_ * .352, .07, .27), (s_ * .338, .09, .33)], .011, L("#c9b48a"), .3, 9)
	m.out(); save("chest")
def sapling():
	"""Something that grows: a thin trunk, a few forks, and long leaves that hang. For somebody who'd eat it."""
	for n_, seed, h in (("sapling_a", 3, 2.7), ("sapling_b", 8, 1.7)):
		fresh() if n_ == "sapling_a" else None; m = Mesh(n_); r = random.Random(seed); K_ = L("#8d7a62"); G_ = [L(c) for c in ("#5f7d55", "#6f8f63", "#4f6b4c", "#86a07a")]
		def limb(p, d, l, w, deep):
			pts = [p]; k = 7
			for i in range(k): d = (d + Vector((r.uniform(-.16, .16), r.uniform(-.16, .16), .05 if deep < 2 else -.05))).normalized(); pts.append(pts[-1] + d * l / k)
			for i in range(k): m.pipe([pts[i], pts[i + 1]], w * (1 - .11 * i), K_, .2, 7 if deep else 9)
			if deep < 2:
				for i in range(2 if deep else 5): j = r.randrange(3, k); a = r.uniform(0, math.tau); limb(pts[j], (d * .55 + Vector((math.cos(a), math.sin(a), .35))).normalized(), l * r.uniform(.34, .5), w * .5, deep + 1)
			if deep:
				for i in range(16 if deep > 1 else 9):
					b = pts[r.randrange(2, k + 1)]; a = r.uniform(0, math.tau); o = Vector((math.cos(a), math.sin(a), 0)); L_ = r.uniform(.11, .19); W_ = L_ * .20; t = Vector((-o.y, o.x, 0)); q = [b, b + o * L_ * .30 + t * W_ - Vector((0, 0, L_ * .22)), b + o * L_ * .52 - Vector((0, 0, L_ * .95)), b + o * L_ * .30 - t * W_ - Vector((0, 0, L_ * .22))]; c = r.choice(G_)
					for f_ in (q, q[::-1]): bm = bmesh.new(); bm.faces.new([bm.verts.new(v) for v in f_]); m.add(bm, c, .1)
		limb(Vector((0, 0, 0)), Vector((0, 0, 1)), h * .62, .030 * h / 2.7, 0); m.out()
	save("sapling")
for f in (capsule, providence, mast, cylinder, ascent, board, phone, sapling, chest):
	if len(sys.argv) < 3 or f.__name__ in sys.argv[2:]: f()
