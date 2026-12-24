"""Deck C of the Providence, built from the same map the game plays on, with its light worked out by a ray tracer.
python deck.py GAME_DIR WORK_DIR [quick]      -> models/deck_c.glb, textures/deck_{lm,pw}_<n>.png
Large surfaces carry their light in a texture (second UVs); small things and props carry it in their vertices."""
import bpy, bmesh, sys, os, json, math, random, glob
import numpy as np
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
GAME, WORK = sys.argv[1:3]; QUICK = "quick" in sys.argv; os.makedirs(WORK, exist_ok=True); random.seed(3)
J = json.load(open(GAME + "/data/deck_c.json")); ROWS = J["rows"]; H, W = len(ROWS), len(ROWS[0]); ch = lambda x, z: ROWS[z][x] if 0 <= x < W and 0 <= z < H else "#"
bpy.ops.wm.read_factory_settings(use_empty=True); SC = bpy.context.scene
def L(h): h = h.lstrip("#"); return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
PAL = [L(c) for c in ("#b7ad97", "#8f8672", "#5d574c", "#3a3631", "#7d2f1d", "#c08a2e", "#2f5f5a", "#d8d0ba", "#8a4a2a", "#23211f", "#6c7a6e", "#a9452a", "#4b443c", "#d5a13c", "#1d1b1a", "#e8e2d2")]
BONE, TAN, GREY, DARK, OXBLOOD, YELLOW, TEAL, PALE, RUST, BLACK, SAGE, RED, IRON, AMBER, SOOT, WHITE = range(16)
MATS = {}
def mat(n):
	if n not in MATS:
		m = MATS[n] = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes.get("Principled BSDF"); b.inputs["Base Color"].default_value = (*{"panel": (.42, .39, .33), "floor": (.17, .16, .15), "ceil": (.2, .19, .17), "plate": (.3, .28, .25)}.get(n, (.35, .33, .3)), 1); b.inputs["Roughness"].default_value = .7
	return MATS[n]
class Part:
	"""A mesh with metres in its first UVs. big: gets a light texture and its paint is in the vertices. small: the reverse."""
	def __init__(s, name, small=False): s.name, s.small = name, small; s.bm = bmesh.new(); s.uv = s.bm.loops.layers.uv.new("UVMap"); s.uv2 = s.bm.loops.layers.uv.new("UV2"); s.col = s.bm.loops.layers.float_color.new("Color"); s.mats = []
	def mi(s, m):
		if m not in s.mats: s.mats.append(m)
		return s.mats.index(m)
	def face(s, pts, m, c, w=.4, n=None):
		vs = [s.bm.verts.new(p) for p in pts]; f = s.bm.faces.new(vs); f.normal_update()
		if n is not None and f.normal.dot(Vector(n)) < 0: f.normal_flip()
		s.dress([f], m, c, w); return f
	def dress(s, fs, m, c, w):
		i = s.mi(m)
		for f in fs:
			f.material_index = i; n = f.normal
			for l in f.loops:
				p = l.vert.co; l[s.uv].uv = (p.y, p.z) if abs(n.x) > max(abs(n.y), abs(n.z)) else ((p.x, p.z) if abs(n.y) > abs(n.z) else (p.x, p.y)); l[s.col] = (*PAL[c], w)
				if s.small: l[s.uv2].uv = ((c + .5) / 16, 0)
	def box(s, at, size, m, c, w=.4, rot=0.0, bev=0.0, skip=()):
		b = bmesh.new(); bmesh.ops.create_cube(b, size=1); bmesh.ops.scale(b, vec=size, verts=b.verts)
		if not bev and min(size) >= .035 and not skip: bev = min(.007, min(size) * .12)
		if bev: bmesh.ops.bevel(b, geom=b.edges[:], offset=bev, segments=1, affect="EDGES")
		M = Matrix.Translation(at) @ (rot if isinstance(rot, Matrix) else Matrix.Rotation(rot, 4, "Z")); bmesh.ops.transform(b, matrix=M, verts=b.verts); b.normal_update()
		for f in list(b.faces):
			if any(f.normal.dot(Vector(k)) > .9 for k in skip): b.faces.remove(f)
		me = bpy.data.meshes.new("t"); b.to_mesh(me); b.free(); k = len(s.bm.faces); s.bm.from_mesh(me); bpy.data.meshes.remove(me); s.bm.faces.ensure_lookup_table(); fs = s.bm.faces[k:]; s.dress(fs, m, c, w); return fs
	def pipe(s, pts, r, m, c, w=.4, seg=8):
		rows = []; seg = max(seg, 14 if r > .04 else (10 if r > .018 else 6))
		for i, p in enumerate(pts):
			p = Vector(p); d = (Vector(pts[min(i + 1, len(pts) - 1)]) - Vector(pts[max(i - 1, 0)])).normalized(); u = Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((1, 0, 0)); u = (u - d * u.dot(d)).normalized(); v = d.cross(u); rows.append([s.bm.verts.new(p + (u * math.cos(math.tau * k / seg) + v * math.sin(math.tau * k / seg)) * r) for k in range(seg)])
		fs = []
		for a, b in zip(rows[:-1], rows[1:]):
			for k in range(seg): f = s.bm.faces.new([a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]]); f.smooth = True; f.normal_update(); fs.append(f)
		for r_, fl in ((rows[0], True), (rows[-1], False)): r_ = [s.bm.verts.new(q.co) for q in r_]; f = s.bm.faces.new(list(reversed(r_)) if fl else r_); f.normal_update(); fs.append(f)
		s.dress(fs, m, c, w)
	def out(s):
		me = bpy.data.meshes.new(s.name); s.bm.normal_update(); s.bm.to_mesh(me); s.bm.free(); o = bpy.data.objects.new(s.name, me); SC.collection.objects.link(o); [me.materials.append(mat(m)) for m in s.mats]; me.color_attributes.active_color_name = "Color"; me.color_attributes.render_color_index = 0; return o
B = lambda x, y, z: Vector((x, -z, y))              # game to Blender
FLOORY = lambda c: c not in "#"
room_of = lambda x, z: next((r for r in J["rooms"] if r["rect"][0] <= x <= r["rect"][2] and r["rect"][1] <= z <= r["rect"][3]), None)
def height(x, z):
	r = room_of(x, z)
	if r: return r["h"]
	return {(20, 39): 4.0, (21, 39): 4.0, (22, 39): 4.0}.get((x, z), 2.7)
zone = lambda x, z: "west" if (x < 13.5 and z < 17) or (z < 8) else ("stores" if z < 21 else ("lobby" if z >= 39 else "hold"))
big, small = {}, {}
def P(z): return big.setdefault(z, Part("lm_" + z))
def Q(z): return small.setdefault(z, Part("vx_" + z, True))
rnd = random.Random(8); LIGHTS = []          # (group, kind, place, size, colour, watts, direction)
def light(g, at, col, watts, size=(.9, .12), d=(0, -1, 0), kind="AREA"): LIGHTS.append((g, kind, at, size, col, watts, d))
# ---- floors, ceilings, walls
for z in range(H):
	for x in range(W):
		c = ch(x, z)
		if c in "#W": continue
		zn = zone(x, z); p = P(zn); h = height(x, z); r = room_of(x, z); rid = r["id"] if r else "way"
		fm, fc = {"suits": ("rubber", GREY), "comms": ("rubber", GREY), "med": ("panel", PALE), "hold": ("plate", GREY), "stores": ("tread", IRON), "hall": ("tread", IRON), "lobby": ("tread", IRON)}.get(rid, ("tread", IRON))
		if c != "B": p.face([B(x, 0, z), B(x + 1, 0, z), B(x + 1, 0, z + 1), B(x, 0, z + 1)], fm, YELLOW if (rid == "way" or (z == 38 and 19 <= x <= 23)) and (x + z) % 2 else fc, .6, (0, 0, 1))
		p.face([B(x, h, z), B(x + 1, h, z), B(x + 1, h, z + 1), B(x, h, z + 1)], "ceil", DARK if rid == "hold" else GREY, .5, (0, 0, -1))
		for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
			n = ch(x + dx, z + dz); hn = height(x + dx, z + dz) if n not in "#W" else 0
			if n not in "#W" and hn >= h - .01: continue
			y0 = hn if n not in "#W" else 0
			cx, cz = x + .5 + dx * .5, z + .5 + dz * .5; ax = (dz, dx) if dx else (1, 0); a = (cx - .5 * abs(dz), cz - .5 * abs(dx)); b_ = (cx + .5 * abs(dz), cz + .5 * abs(dx)); nrm = (-dx, dz, 0); inn = lambda t, y, o: B(a[0] + (b_[0] - a[0]) * t - dx * o, y, a[1] + (b_[1] - a[1]) * t - dz * o)
			wall = {"med": PALE, "suits": BONE, "comms": SAGE, "hold": TAN, "stores": BONE, "lobby": BONE}.get(rid, BONE); k = rnd.random()
			if n == "W":            # a window: sill, head, and the frame round it
				p.face([inn(0, 0, 0), inn(1, 0, 0), inn(1, .95, 0), inn(0, .95, 0)], "panel", wall, .5, nrm); p.face([inn(0, 2.35, 0), inn(1, 2.35, 0), inn(1, h, 0), inn(0, h, 0)], "panel", wall, .5, nrm); q = Q(zn)
				for y in (.95, 2.35): q.box(inn(.5, y, .02), (.1 if dx else 1, 1 if dx else .1, .1), "metal", IRON, .5)
				continue
			if y0 > 0: p.face([inn(0, y0, 0), inn(1, y0, 0), inn(1, h, 0), inn(0, h, 0)], "panel", wall, .5, nrm); continue
			# three courses: kick plate, panel set back between ribs, and the wall above
			tops = [0, .34, 2.25, h] if h < 4 else [0, .34, 2.6, 5.2, h]
			for i, (q0, q1) in enumerate(zip(tops[:-1], tops[1:])):
				col = [IRON, wall, wall if h < 4 else TAN, GREY][i]; m = "plate" if i == 0 else ("rib" if (i == 2 and h > 4) or (i == 1 and k > .82) else "panel"); p.face([inn(0, q0, 0), inn(1, q0, 0), inn(1, q1, 0), inn(0, q1, 0)], m, col, .75 if i == 0 else .45, nrm)
			if i > 0 and rid in ("hall", "suits", "lobby", "med"): p.face([inn(0, 1.02, .003), inn(1, 1.02, .003), inn(1, 1.16, .003), inn(0, 1.16, .003)], "panel", {"med": TEAL, "suits": OXBLOOD}.get(rid, OXBLOOD), .7, nrm)
			q = Q(zn); q.box(inn(.5, .36, .03), (.06 if dx else 1, 1 if dx else .06, .05), "metal", IRON, .6)
			along = z if dx else x
			if along % 3 == 0: q.box(inn(0, h * .5 if h < 4 else 4, .07), (.16 if dx else .2, .2 if dx else .16, h if h < 4 else 8), "metal", IRON if h > 4 else GREY, .6, bev=.02)
			if h < 4 and rid != "med":
				q.box(inn(.5, h - .28, .12), (.22 if dx else 1, 1 if dx else .22, .05), "metal", DARK, .5)
				for i, (o, rr, cc) in enumerate(((.06, .028, BLACK), (.12, .035, OXBLOOD), (.18, .022, YELLOW))): q.pipe([inn(0, h - .23 + rr, o), inn(1, h - .23 + rr, o)], rr, "rubber", cc, .4, 6)
			if h > 4:
				q.pipe([inn(0, 5.0, .22), inn(1, 5.0, .22)], .11, "metal", [RUST, SAGE][dx != 0], .7, 10); q.pipe([inn(0, 5.35, .16), inn(1, 5.35, .16)], .06, "metal", TAN, .6, 8)
				if along % 4 == 1: q.box(inn(.5, 5.15, .2), (.3 if dx else .08, .08 if dx else .3, .6), "metal", IRON, .7)
			elif k < .10: q.box(inn(.5, 1.75, .05), (.1 if dx else .6, .6 if dx else .1, .42), "metal", GREY, .5, bev=.015); [q.box(inn(.5, 1.6 + i * .06, .105), (.02 if dx else .5, .5 if dx else .02, .022), "metal", BLACK, .5) for i in range(6)]
			elif k < .2: q.pipe([inn(.3, .4, .07), inn(.3, h - .3, .07)], .045, "metal", RUST, .7, 8); q.pipe([inn(.45, .4, .06), inn(.45, h - .3, .06)], .028, "metal", TAN, .5, 6); q.box(inn(.37, 1.5, .07), (.1 if dx else .36, .36 if dx else .1, .05), "metal", IRON, .6)
			elif k < .26: q.box(inn(.5, 1.45, .07), (.14 if dx else .36, .36 if dx else .14, .5), "metal", [SAGE, YELLOW, TAN][int(k * 100) % 3], .6, bev=.02); q.pipe([inn(.5, 1.7, .06), inn(.5, h - .3, .06)], .018, "rubber", BLACK, .3, 6)
# ceiling beams
for r in J["rooms"]:
	x0, z0, x1, z1 = r["rect"]; q = Q(zone(x0, z0) if r["id"] != "hall" else "west"); h = r["h"]
	for x in range(x0, x1 + 2, 3 if h < 4 else 4): q.box(B(x, h - (.09 if h < 4 else .3), (z0 + z1 + 1) / 2), (.16 if h < 4 else .34, z1 - z0 + 1, .18 if h < 4 else .6), "metal", DARK if h < 4 else IRON, .6)
	if h > 4:
		for z in (z0 + 3, z0 + 9, z0 + 15): q.box(B((x0 + x1 + 1) / 2, h - .75, z), (x1 - x0 + 1, .2, .3), "metal", IRON, .7)
		for z in (z0 + 6.2, z0 + 12.4): q.pipe([B(x0, h - 1.0, z), B(x1 + 1, h - 1.0, z)], .2, "metal", SAGE, .6, 12)
# cargo: tall containers, low ones, shelving bays, the booth
def runs(c):
	seen = set()
	for z in range(H):
		for x in range(W):
			if ch(x, z) != c or (x, z) in seen: continue
			x2 = x
			while ch(x2 + 1, z) == c: x2 += 1
			z2 = z
			while all(ch(i, z2 + 1) == c for i in range(x, x2 + 1)): z2 += 1
			seen |= {(i, j) for i in range(x, x2 + 1) for j in range(z, z2 + 1)}; yield x, z, x2 + 1, z2 + 1
for i, (x0, z0, x1, z1) in enumerate(runs("T")):
	c = [OXBLOOD, SAGE, YELLOW, TEAL, TAN, RUST][i % 6]; p, q = P("hold"), Q("hold"); m = B((x0 + x1) / 2, 1.2, (z0 + z1) / 2); w, d = x1 - x0 - .08, z1 - z0 - .08; p.box(m, (w, d, 2.34), "rib", c, .62, bev=.03, skip=((0, 0, -1),))
	for sx in (-1, 1):
		for sz in (-1, 1): q.box(m + Vector((sx * w / 2, sz * d / 2, 0)), (.12, .12, 2.4), "metal", IRON, .7)
	for y in (-1.13, 1.13):
		for sz in (-1, 1): q.box(m + Vector((0, sz * d / 2, y)), (w, .1, .12), "metal", IRON, .7)
		for sx in (-1, 1): q.box(m + Vector((sx * w / 2, 0, y)), (.1, d, .12), "metal", IRON, .7)
	for s in (-.22, .22): q.pipe([m + Vector((s, -d / 2 - .05, -1.0)), m + Vector((s, -d / 2 - .05, 1.0))], .022, "metal", TAN, .5, 6); q.box(m + Vector((s + .06, -d / 2 - .07, -.1)), (.2, .03, .05), "metal", TAN, .5)
for i, (x0, z0, x1, z1) in enumerate(runs("l")):
	p, q = P("hold"), Q("hold"); m = B((x0 + x1) / 2, .55, (z0 + z1) / 2); w, d = x1 - x0 - .1, z1 - z0 - .1; p.box(m, (w, d, 1.06), "panel", [TAN, BONE, SAGE][i % 3], .65, bev=.03, skip=((0, 0, -1),))
	for y in (-.32, .0, .32): q.box(m + Vector((0, 0, y)), (w + .03, d + .03, .05), "metal", [YELLOW, OXBLOOD, IRON][i % 3], .6)
def shelf(x0, z0, x1, z1):
	q = Q("stores"); cx = (x0 + x1) / 2
	for z in np.arange(z0, z1 + .01, (z1 - z0) / 3):
		for sx in (-.4, .4): q.box(B(cx + sx, 1.22, min(max(z, z0 + .05), z1 - .05)), (.06, .06, 2.44), "metal", IRON, .6)
	for y in (.12, .72, 1.32, 1.92, 2.42): q.box(B(cx, y, (z0 + z1) / 2), (.86, z1 - z0 - .04, .035), "metal", TAN, .55)
	for y in (.14, .74, 1.34, 1.94):
		z = z0 + .3
		while z < z1 - .3:
			s = rnd.uniform(.26, .55); hh = rnd.uniform(.16, .44)
			if rnd.random() < .86: q.box(B(cx + rnd.uniform(-.1, .1), y + hh / 2, z + s / 2 - .1), (rnd.uniform(.4, .7), s, hh), rnd.choice(("metal", "rubber", "metal")), rnd.choice((TAN, SAGE, OXBLOOD, YELLOW, GREY, PALE, TEAL, BONE)), .5, rnd.uniform(-.1, .1), .012)
			z += s + rnd.uniform(.04, .2)
for r in runs("S"): shelf(*r)
x0, z0, x1, z1 = next(runs("B")); p, q = P("hold"), Q("hold"); bx, bz = (x0 + x1) / 2, (z0 + z1) / 2
p.box(B(bx, 1.5, bz), (x1 - x0, z1 - z0, 3.0), "rib", IRON, .6, skip=((0, 0, -1),))
for y, hh in ((3.35, .7), (5.75, .5)):
	p.face([B(x0, y - hh / 2, z1), B(x1, y - hh / 2, z1), B(x1, y + hh / 2, z1), B(x0, y + hh / 2, z1)], "panel", BONE, .5, (0, -1, 0)); p.face([B(x1, y - hh / 2, z0), B(x1, y - hh / 2, z1), B(x1, y + hh / 2, z1), B(x1, y + hh / 2, z0)], "panel", BONE, .5, (1, 0, 0))
p.face([B(x0, 6, z0), B(x1, 6, z0), B(x1, 6, z1), B(x0, 6, z1)], "ceil", GREY, .5, (0, 0, 1)); p.face([B(x0, 5.95, z0), B(x1, 5.95, z0), B(x1, 5.95, z1), B(x0, 5.95, z1)], "ceil", PALE, .3, (0, 0, -1)); p.face([B(x0, 3.0, z0), B(x1, 3.0, z0), B(x1, 3.0, z1), B(x0, 3.0, z1)], "rubber", GREY, .3, (0, 0, 1))
for x in (x0, x0 + 1.66, x0 + 3.33, x1): q.box(B(x, 4.6, z1), (.12, .12, 2.0), "metal", OXBLOOD, .5)
for z in (z0, z0 + 2): q.box(B(x1, 4.6, z), (.12, .12, 2.0), "metal", OXBLOOD, .5)
q.box(B(bx, 3.55, z1 - .5), (4.2, .7, .9), "metal", SAGE, .4, 0, .03)
for i in range(16): q.box(B(x0 + .6 + i * .27, 4.03, z1 - .5 + (i % 3) * .12 - .12), (.07, .07, .05), "metal", [RED, YELLOW, PALE, TEAL][i % 4], .2)
for x in np.arange(x0 + .2, x1, .5): q.pipe([B(x, 3.0, z1 + .1), B(x, 3.0 - .9, z1 + .1)], .03, "metal", YELLOW, .5, 6)
# frames round the doorways, the shutter's rails, the hatches
def frame(x, z, w, h, along, c, zn):
	q = Q(zn); A = lambda a, y, o=0: B(x + (a if along == "x" else o), y, z + (o if along == "x" else a)); sz = lambda a, b: (a, b) if along == "x" else (b, a)
	for s in (-1, 1): q.box(A(s * (w / 2 + .02), h / 2), (*sz(.16, 1.16), h), "metal", c, .6, bev=.02); [q.box(A(s * (w / 2 + .02), .25 + k * .5, 0), (*sz(.17, 1.2), .12), "metal", BLACK, .4) for k in range(5) if c == YELLOW]
	q.box(A(0, h + .05), (*sz(w + .3, 1.16), .2), "metal", c, .6, bev=.02)
frame(4.5, 7.5, 1, 2.6, "x", OXBLOOD, "west"); frame(13.5, 8.5, 1, 2.6, "z", YELLOW, "west"); frame(9.5, 10.5, 1, 2.6, "x", TEAL, "west"); frame(18.5, 10.5, 1, 2.6, "x", OXBLOOD, "stores"); frame(17.5, 19.5, 1, 2.6, "x", YELLOW, "stores"); frame(21.5, 39.5, 3, 3.9, "x", YELLOW, "hold")
for s, x in (("l", 19.0), ("r", 24.0)):
	q = Q("lobby"); d = 1 if s == "l" else -1
	for k in range(24): a = math.tau * k / 24; a2 = math.tau * (k + 1) / 24; q.pipe([B(x + d * .06, 1.35 + math.cos(a) * 1.08, 42.8 + math.sin(a) * .82), B(x + d * .06, 1.35 + math.cos(a2) * 1.08, 42.8 + math.sin(a2) * .82)], .09, "metal", YELLOW if k % 2 else BLACK, .4, 8)
# suit bay: six racks, six hooks, nobody
for i in range(6): x = 1.7 + i * 1.12; q = Q("west"); q.box(B(x, 1.1, 1.22), (.9, .3, 2.2), "metal", BONE, .5, 0, .03, ()); q.box(B(x, 1.15, 1.42), (.7, .12, 1.8), "metal", BLACK, .5); q.box(B(x, 2.28, 1.36), (.5, .02, .14), "metal", YELLOW, .3); q.pipe([B(x, 2.0, 1.36), B(x, 2.0, 1.56), B(x, 1.92, 1.6)], .014, "metal", TAN, .3, 6)
q = Q("west"); q.box(B(4.6, .45, 5.6), (3.2, .5, .08), "metal", SAGE, .5, 0, .02); [q.box(B(4.6 + s * 1.3, .22, 5.6), (.08, .4, .44), "metal", IRON, .5) for s in (-1, 1)]
# comms: a desk along the far wall and dead screens
q.box(B(16.55, .8, 4), (.8, 5.0, .1), "metal", SAGE, .4, 0, .02); q.box(B(16.7, .4, 4), (.5, 4.8, .8), "metal", GREY, .5)
for i, z in enumerate((2.0, 3.1, 4.2, 5.3)): q.box(B(16.6, 1.25, z), (.5, .85, .72), "metal", [TAN, SAGE][i % 2], .4, 0, .04)
# med bay beds
for x in (7.75, 12.2): q.box(B(x, .55, 14.3), (.85, 2.0, .16), "rubber", PALE, .3, 0, .05); q.box(B(x, .24, 14.3), (.6, 1.6, .48), "metal", GREY, .4); q.box(B(x, .7, 15.1), (.6, .34, .1), "rubber", WHITE, .2, 0, .04)
# speakers: horns with wire mouths
for k, (x, z) in J["speakers"].items(): q = Q(zone(int(x), int(min(z, 43)))); q.box(B(x, 2.52, z), (.3, .3, .3), "metal", TAN, .5, .4, .04); q.box(B(x, 2.52, z), (.34, .34, .2), "metal", BLACK, .4, .4, .02); q.pipe([B(x, 2.66, z), B(x, 3.6, z)], .022, "metal", IRON, .4, 7)
# ---- props from scans
props = []
def prop(n, x, y, z, yaw=0, s=1.0, tilt=0):
	bpy.ops.object.select_all(action="DESELECT"); before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath="%s/props/%s.glb" % (GAME, n)); new = [o for o in bpy.data.objects if o not in before]
	for o in new:
		if o.type != "MESH": continue
		o.matrix_world = Matrix.Translation(B(x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Rotation(math.radians(tilt), 4, "X") @ Matrix.Scale(s, 4) @ o.matrix_world; o.name = "pr_%s_%d" % (n, len(props)); o.data.name = o.name; props.append((o, n))
for a in (("instrument", 16.5, .86, 2.55, -90, 1.4), ("radio", 16.45, .86, 4.75, -90, 1.2), ("cabinet_a", 12.4, 0, 1.25, 180), ("cabinet_b", 14.2, 0, 1.25, 180), ("tool_chest", 7.6, 0, 6.5, 180), ("toolbox", 3.8, .49, 5.6, 20), ("cart", 21.3, 0, 8.55, 90, .8), ("drum", 1.5, 0, 9.5, 10), ("tank", 2.2, 0, 9.55, 40), ("breaker", 5.5, 1.1, 9.93, 0, 1.3), ("cart", 11.2, 0, 11.6, 0, .8), ("medkit", 7.7, .64, 13.8, 90),
	("rack", 14.5, 0, 17.4, 90), ("bin", 18.8, 0, 11.5, 30), ("bin", 19.2, 0, 12.3, -10), ("crate", 15.0, .0, 11.45, 0, .72), ("breaker", 18.6, 1.15, 18.93, 0, 1.3), ("drum", 14.5, 0, 15.6, 0), ("breaker", 29.93, 1.15, 25.5, 90, 1.6), ("breaker", 4.07, 1.15, 34.5, -90, 1.6), ("cabinet_b", 29.7, 0, 27.3, 90), ("cabinet_a", 29.7, 0, 23.9, 90), ("cabinet_b", 4.3, 0, 32.9, -90),
	("drum", 9.6, 0, 22.0, 0), ("drum", 10.3, 0, 22.2, 60), ("drum", 9.9, 0, 22.8, 120), ("tank", 10.6, 0, 21.6, 0), ("compressor", 28.9, 0, 32.6, 10, 1.0), ("crate", 12.5, 1.1, 36.5, 90, .7), ("crate", 21.0, 1.1, 22.5, 4, .7), ("bin", 18.5, 1.1, 36.6, 20), ("bin", 18.5, 1.1, 37.5, -15), ("tool_chest", 28.8, 0, 37.6, 200), ("crane", 16.5, 6.95, 29.8, 90, .62), ("crate", 27.0, 0, 22.6, 80, .8), ("cart", 6.0, 0, 26.0, 30, .85), ("rack", 19.6, 0, 43.5, 0, .9), ("tank", 23.4, 0, 40.5, 0), ("cage_light", 4.5, 2.72, 8.02, 180, .7), ("cage_light", 13.02, 2.75, 9.4, 90, .7), ("cage_light", 17.5, 2.85, 21.05, 180, .8)): prop(*a)
for g, x, y, z, yaw, s in (("", 4.5, 3.14, 3.5, 0, 1.5), ("", 9.5, 3.14, 13, 0, 1.5), ("", 3.2, 2.93, 9, 0, 1.3), ("", 9.5, 2.93, 9, 0, 1.3), ("", 17.2, 2.93, 9, 0, 1.3), ("", 15.2, 3.33, 13.5, 90, 1.3), ("", 18.5, 3.33, 16.5, 0, 1.3), ("", 21.5, 2.93, 41.5, 0, 1.3)): prop("strip_light", x - .45 * s, y, z, yaw, s, 180)
# ---- light. E: what's always on. 1 and 2: what the breakers bring back.
COLD, AMB, REDC, BLUE, GRN, WARM = (.82, .92, 1), (1, .55, .2), (1, .1, .04), (.28, .5, 1), (.35, 1, .55), (1, .78, .5)
light("E", (4.5, 3.05, 3.5), COLD, 22); light("E", (16.2, 1.3, 3.6), GRN, 9, (.3, 3.6), (-1, 0, 0)); light("E", (10.4, 2.6, 5.4), REDC, 4, (.2, .2)); light("E", (3.2, 2.86, 9), AMB, 13); light("E", (9.5, 2.86, 9), AMB, 6); light("E", (9.5, 3.05, 13), COLD, 42); light("E", (17.2, 2.86, 9), AMB, 13); light("E", (15.2, 3.25, 13.5), COLD, 17, (.12, .9)); light("E", (18.5, 3.25, 16.5), COLD, 9); light("E", (21.5, 2.7, 11.3), REDC, 7, (.2, .2))
light("E", (6.5, 5.8, 23), WARM, 60, (2.5, 1.5)); light("E", (17.5, 2.6, 21.3), AMB, 9, (.3, .3), (0, -.7, 1)); light("E", (21.5, 4.6, 38.7), REDC, 30, (.4, .3), (0, -.6, -1)); light("E", (21.5, 2.85, 41.5), AMB, 22); light("E", (19.25, 2.4, 41.6), COLD, 5, (.2, .2), (.5, -1, .3)); light("E", (23.75, 2.4, 41.6), COLD, 5, (.2, .2), (-.5, -1, .3)); light("E", (29.6, 2.4, 25.5), AMB, 7, (.2, .2), (-1, -.6, 0)); light("E", (4.4, 2.4, 34.5), AMB, 7, (.2, .2), (1, -.6, 0))
PORTS = [(8.5, 38.9), (13.5, 38.9), (27.0, 38.9)]
for x, z in PORTS: light("E", (x, 6.4, z - .1), BLUE, 150, (1.0, 1.0), (.1, -.75, -1))
HI = [("1", 11, 26), ("1", 17, 24.5), ("1", 25, 27), ("2", 9, 33), ("2", 17, 34.5), ("2", 25, 34)]
for g, x, z in HI: light(g, (x, 6.7, z), WARM, 130, (.6, .6)); q = Q("hold"); q.box(B(x, 6.95, z), (.72, .72, .34), "metal", IRON, .5, 0, .08); q.pipe([B(x, 7.1, z), B(x, 8, z)], .03, "metal", BLACK, .3, 6)
for x, z in PORTS:
	for k in range(20): a, a2 = math.tau * k / 20, math.tau * (k + 1) / 20; Q("hold").pipe([B(x + math.cos(a) * .62, 6.4 + math.sin(a) * .62, z - .02), B(x + math.cos(a2) * .62, 6.4 + math.sin(a2) * .62, z - .02)], .1, "metal", OXBLOOD, .5, 6)
objs_b = [p.out() for p in big.values()]; objs_s = [p.out() for p in small.values()]
print("built", {o.name: len(o.data.polygons) for o in objs_b + objs_s}, "props", len(props), sum(len(o.data.vertices) for o, _ in props), flush=True)
# ---- working out the light
SC.render.engine = "CYCLES"; SC.cycles.device = "CPU"; SC.cycles.max_bounces = 5; SC.cycles.diffuse_bounces = 4; SC.cycles.glossy_bounces = 0; SC.cycles.transmission_bounces = 0; SC.cycles.use_adaptive_sampling = False; SC.cycles.sample_clamp_indirect = 4; SC.render.threads_mode = "AUTO"
wd = bpy.data.worlds.new("w"); SC.world = wd; wd.use_nodes = True; wd.node_tree.nodes["Background"].inputs[0].default_value = (0, 0, 0, 1)
lamps = {"E": [], "1": [], "2": []}
for g, kind, at_, size, col, watts, d in LIGHTS:
	l = bpy.data.lights.new("l", "AREA"); l.shape = "RECTANGLE"; l.size, l.size_y = size; l.energy = watts; l.color = col; o = bpy.data.objects.new("l", l); SC.collection.objects.link(o); o.location = B(*at_); o.rotation_euler = B(*d).to_track_quat("-Z", "Y").to_euler(); lamps[g].append(o)
for o in objs_b:
	bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; o.data.uv_layers.active = o.data.uv_layers["UV2"]; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=.0005); bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=.0015, area_weight=0, correct_aspect=True, scale_to_bounds=False); bpy.ops.uv.pack_islands(margin=.0012, rotate=False); bpy.ops.object.mode_set(mode="OBJECT")
SIZE = {"lm_hold": 2048, "lm_west": 1024, "lm_stores": 1024, "lm_lobby": 512}
def only(g):
	for k, ls in lamps.items():
		for o in ls: o.hide_render = k != g
def tex_bake(o, size, spp):
	im = bpy.data.images.new("b", size, size, float_buffer=True); im.colorspace_settings.name = "Non-Color"
	for s in o.material_slots:
		nt = s.material.node_tree; n = nt.nodes.get("bk") or nt.nodes.new("ShaderNodeTexImage"); n.name = "bk"; n.image = im; nt.nodes.active = n
	bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; SC.cycles.samples = spp; bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=6, margin_type="EXTEND", target="IMAGE_TEXTURES", use_clear=True); a = np.array(im.pixels[:], np.float32).reshape(size, size, 4)[..., :3]; bpy.data.images.remove(im); return a
def clean(a):
	import cv2; x = np.log1p(np.maximum(a, 0) * 40).astype(np.float32); x = cv2.medianBlur(x, 3); x = cv2.bilateralFilter(x, 7, .35, 2.2); x = cv2.GaussianBlur(x, (0, 0), .8); return np.expm1(x) / 40
import cv2, time
t0 = time.time(); q_ = .25 if QUICK else 1
for o in objs_b:
	n = SIZE[o.name] // (2 if QUICK else 1); o.data.uv_layers.active = o.data.uv_layers["UV2"]; only("E"); a = clean(tex_bake(o, n, max(4, int(44 * q_)))); np.save("%s/%s_E.npy" % (WORK, o.name), a); cv2.imwrite("%s/textures/deck_%s.png" % (GAME, o.name), (np.clip(np.sqrt(a[::-1, :, ::-1] / 6), 0, 1) * 255 + .5).astype(np.uint8)); print(o.name, n, "E", round(time.time() - t0), "s  mean", a.mean().round(4), "max", a.max().round(2), flush=True)
	if o.name == "lm_hold":
		r = []
		for g in "12": only(g); r.append(clean(tex_bake(o, n // 2, max(4, int(36 * q_)))).mean(-1)); print("  group", g, round(time.time() - t0), "s", flush=True)
		cv2.imwrite("%s/textures/deck_power.png" % GAME, (np.clip(np.sqrt(np.dstack([r[0] * 0, r[1], r[0]])[::-1] / 6), 0, 1) * 255 + .5).astype(np.uint8))
	o.data.uv_layers.active = o.data.uv_layers["UVMap"]
allv = objs_s + [o for o, _ in props]
for o in allv:
	me = o.data
	for c in list(me.color_attributes): me.color_attributes.remove(c)
	for k in ("Color", "g1", "g2"): me.color_attributes.new(k, "FLOAT_COLOR", "POINT" if o.name.startswith("pr_") else "CORNER")
def vbake(name, spp):
	bpy.ops.object.select_all(action="DESELECT")
	for o in allv: o.select_set(True); o.data.color_attributes.active_color_name = name; bpy.context.view_layer.objects.active = o
	SC.cycles.samples = spp; bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target="VERTEX_COLORS", use_clear=True)
for g, k in (("E", "Color"), ("1", "g1"), ("2", "g2")): only(g); vbake(k, max(4, int(48 * q_))); print("vertices", g, round(time.time() - t0), "s", flush=True)
for o in objs_b: o.data.color_attributes.active_color_name = "Color"; o.data.color_attributes.render_color_index = 0
for o in allv:
	me = o.data; n = len(me.color_attributes["Color"].data); A = {}
	for k in ("Color", "g1", "g2"): v = np.zeros(n * 4, np.float32); me.color_attributes[k].data.foreach_get("color", v); A[k] = v.reshape(-1, 4)[:, :3]
	c = np.concatenate([np.sqrt(np.clip(A["Color"] / 6, 0, 1)), np.sqrt(np.clip((A["g1"] + A["g2"]).mean(1, keepdims=True) / 2 / 6, 0, 1))], 1).astype(np.float32); me.color_attributes["Color"].data.foreach_set("color", c.reshape(-1)); me.color_attributes.remove(me.color_attributes["g1"]); me.color_attributes.remove(me.color_attributes["g2"]); me.color_attributes.active_color_name = "Color"; me.color_attributes.render_color_index = 0
for ls in lamps.values():
	for o in ls: bpy.data.objects.remove(o)
for m in bpy.data.materials:
	if m.use_nodes and m.node_tree.nodes.get("bk"): m.node_tree.nodes.remove(m.node_tree.nodes["bk"])
for o in [o for o in bpy.data.objects if o.type != "MESH"]: bpy.data.objects.remove(o)
for o, n in props:                      # their pictures are already in the game
	for s in o.material_slots: s.material = bpy.data.materials.get("p_%s_%s" % (n, s.material.name.split(".")[0])) or bpy.data.materials.new("p_%s_%s" % (n, s.material.name.split(".")[0]))
bpy.ops.export_scene.gltf(filepath=GAME + "/models/deck_c.glb", export_format="GLB", export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_tangents=True, export_image_format="NONE", export_apply=True)
json.dump({"lights": [[g, *at_, *col, w] for g, _, at_, _, col, w, _ in LIGHTS], "ports": PORTS, "high": HI}, open(GAME + "/data/deck_lights.json", "w")); print("done", round(time.time() - t0), "s", os.path.getsize(GAME + "/models/deck_c.glb") // 1024, "KB")
