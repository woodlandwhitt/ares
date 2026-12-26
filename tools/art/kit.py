"""What the cabin and the press room are built with: boxes, pipes, sheets and scans, and a ray tracer to work out their light.
Large surfaces (lm_*) carry light in a texture on their second UVs; small things (vx_*) and scans (pr_*) carry it in their vertices.
Lights belong to a group: E is always on, 1 is whatever the main switch controls."""
import bpy, bmesh, os, json, math, random, time
import numpy as np, cv2
from mathutils import Vector, Matrix
def L(h): h = h.lstrip("#"); return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
TINS = ("e6dac0", "cfc3a6", "8a8578", "3d3a36", "d9622a", "2f7f7a", "b88a3e", "1c1a19", "b5301c", "d8a234", "28324a", "6a1f22", "8a5a34", "efe9dc", "4f6b4a", "6f7378")
PAL = [L(c) for c in TINS]
CREAM, BONE, GREY, DARK, ORANGE, TEAL, BRASS, BLACK, RED, YELLOW, NAVY, WINE, WOOD, WHITE, GREEN, STEEL = range(16)
def palette(tins): PAL[:] = [L(c) for c in tins]
SKY = [0.0, 0.0, 0.0]                  # what comes in from outside, if there is an outside
MATS = {}; LIGHTS = []; props = []; SC = None; big, small = {}, {}; READY = []       # READY: large things that come with their own second UVs
def start(seed=3):
	global SC
	bpy.ops.wm.read_factory_settings(use_empty=True); SC = bpy.context.scene; random.seed(seed)
def mat(n, c=(.45, .42, .37)):
	if n not in MATS:
		m = MATS[n] = bpy.data.materials.new(n); m.use_nodes = True; nt = m.node_tree; b = nt.nodes.get("Principled BSDF"); b.inputs["Roughness"].default_value = .7; a = nt.nodes.new("ShaderNodeAttribute"); a.attribute_name = "bounce"; nt.links.new(a.outputs[0], b.inputs["Base Color"])
	return MATS[n]
B = lambda x, y, z: Vector((x, -z, y))              # game to Blender
class Part:
	"""A mesh with metres in its first UVs. big: gets a light texture and its paint is in the vertices. small: the reverse."""
	def __init__(s, name, small=False): s.name, s.small = name, small; s.bm = bmesh.new(); s.uv = s.bm.loops.layers.uv.new("UVMap"); s.uv2 = s.bm.loops.layers.uv.new("UV2"); s.col = s.bm.loops.layers.float_color.new("Color"); s.bc = s.bm.loops.layers.float_color.new("bounce"); s.mats = []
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
				p = l.vert.co; l[s.uv].uv = (p.y, p.z) if abs(n.x) > max(abs(n.y), abs(n.z)) else ((p.x, p.z) if abs(n.y) > abs(n.z) else (p.x, p.y)); l[s.col] = (*PAL[c], w); l[s.bc] = (*PAL[c], 1)
				if s.small: l[s.uv2].uv = ((c + .5) / 16, 0)
	def box(s, at, size, m, c, w=.4, rot=0.0, bev=0.0, skip=(), seg=1):
		b = bmesh.new(); bmesh.ops.create_cube(b, size=1); bmesh.ops.scale(b, vec=size, verts=b.verts)
		if not bev and min(size) >= .035 and not skip: bev = min(.007, min(size) * .12)         # nothing made in a factory has a perfect edge
		if bev: bmesh.ops.bevel(b, geom=b.edges[:], offset=min(bev, min(size) * .45), segments=seg, affect="EDGES")
		M = Matrix.Translation(at) @ (rot if isinstance(rot, Matrix) else Matrix.Rotation(rot, 4, "Z")); bmesh.ops.transform(b, matrix=M, verts=b.verts); b.normal_update()
		for f in list(b.faces):
			if any(f.normal.dot(Vector(k)) > .9 for k in skip): b.faces.remove(f)
			elif seg > 1: f.smooth = True
		me = bpy.data.meshes.new("t"); b.to_mesh(me); b.free(); k = len(s.bm.faces); s.bm.from_mesh(me); bpy.data.meshes.remove(me); s.bm.faces.ensure_lookup_table(); fs = s.bm.faces[k:]; s.dress(fs, m, c, w); return fs
	def pipe(s, pts, r, m, c, w=.4, seg=8, caps=True, r1=None):
		rows = []; keep = None; seg = max(seg, 14 if r > .04 else (10 if r > .018 else 6))
		for i, p in enumerate(pts):
			p = Vector(p); d = (Vector(pts[min(i + 1, len(pts) - 1)]) - Vector(pts[max(i - 1, 0)])).normalized(); u = keep if keep is not None else (Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((1, 0, 0))); u = u - d * u.dot(d)
			if u.length < .1: u = Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((1, 0, 0)); u = u - d * u.dot(d)
			u.normalize(); keep = u.copy(); v = d.cross(u); q = r if r1 is None else r + (r1 - r) * i / (len(pts) - 1); rows.append([s.bm.verts.new(p + (u * math.cos(math.tau * k / seg) + v * math.sin(math.tau * k / seg)) * q) for k in range(seg)])
		fs = []
		for a, b in zip(rows[:-1], rows[1:]):
			for k in range(seg): f = s.bm.faces.new([a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]]); f.smooth = True; f.normal_update(); fs.append(f)
		if caps:
			for r_, fl in ((rows[0], True), (rows[-1], False)): r_ = [s.bm.verts.new(q.co) for q in r_]; f = s.bm.faces.new(list(reversed(r_)) if fl else r_); f.normal_update(); fs.append(f)
		s.dress(fs, m, c, w); return fs
	def disc(s, at, n, r, h, m, c, w=.3, seg=16):
		"""A round thing with a turned edge: side, bevel and face each keep their own shading."""
		n = Vector(n).normalized(); at = Vector(at); seg = max(seg, 28 if r > .05 else (22 if r > .02 else 12)); e = min(h * .35, r * .16); u = (Vector((0, 0, 1)) if abs(n.z) < .9 else Vector((1, 0, 0))); u = (u - n * u.dot(n)).normalized(); v = n.cross(u); fs = []
		R = lambda q, y: [s.bm.verts.new(at + n * y + (u * math.cos(math.tau * k / seg) + v * math.sin(math.tau * k / seg)) * q) for k in range(seg)]
		for (q0, y0), (q1, y1) in (((r, 0), (r, h - e)), ((r, h - e), (r - e, h))):
			a, b = R(q0, y0), R(q1, y1)
			for k in range(seg): f = s.bm.faces.new([a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]]); f.smooth = True; f.normal_update(); fs.append(f)
		for q, y, fl in ((r - e, h, False), (r, 0, True)): z = R(q, y); f = s.bm.faces.new(list(reversed(z)) if fl else z); f.normal_update(); fs.append(f)
		s.dress(fs, m, c, w); return fs
	def ring(s, at, u, v, R, r, m, c, w=.4, n=36, seg=8, stripe=None):
		at, u, v = Vector(at), Vector(u), Vector(v); q = [at + (u * math.cos(math.tau * k / n) + v * math.sin(math.tau * k / n)) * R for k in range(n + 1)]
		if stripe is None: s.pipe(q, r, m, c, w, seg)
		else: [s.pipe(q[k:k + 2], r, m, c if k % 2 else stripe, w, seg) for k in range(n)]
	def sheet(s, fn, nu, nv, m, c, w=.3, both=False):
		if both: s.sheet(lambda u, v: fn(1 - u, v), nu, nv, m, c, w)
		g = [[s.bm.verts.new(fn(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]; fs = []
		for j in range(nv):
			for i in range(nu): f = s.bm.faces.new([g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]); f.smooth = True; f.normal_update(); fs.append(f)
		s.dress(fs, m, c, w); return fs
	def holed(s, o, u, v, w_, h, cx, cy, r, m, c, w=.4, n=None, seg=32):
		"""A flat panel, w_ along u and h along v from o, with a round hole in it."""
		o, u, v = Vector(o), Vector(u), Vector(v); an = sorted([math.tau * k / seg for k in range(seg)] + [math.atan2(y - cy, x - cx) % math.tau for x in (0, w_) for y in (0, h)]); an.append(an[0] + math.tau)
		def edge(a): dx, dy = math.cos(a), math.sin(a); t = min((((w_ - cx) if dx > 0 else -cx) / dx) if abs(dx) > 1e-6 else 9e9, (((h - cy) if dy > 0 else -cy) / dy) if abs(dy) > 1e-6 else 9e9); return o + u * (cx + dx * t) + v * (cy + dy * t)
		inn = lambda a: o + u * (cx + math.cos(a) * r) + v * (cy + math.sin(a) * r)
		for a, b in zip(an[:-1], an[1:]):
			if b - a > 1e-5: s.face([inn(a), edge(a), edge(b), inn(b)], m, c, w, n)
	def out(s):
		bmesh.ops.triangulate(s.bm, faces=[f for f in s.bm.faces if len(f.verts) > 4]); me = bpy.data.meshes.new(s.name); s.bm.normal_update(); s.bm.to_mesh(me); s.bm.free(); o = bpy.data.objects.new(s.name, me); SC.collection.objects.link(o); [me.materials.append(mat(m)) for m in s.mats]; me.color_attributes.active_color_name = "Color"; me.color_attributes.render_color_index = 0; return o
def P(z="main"): return big.setdefault(z, Part("lm_" + z))
def Q(z="main"): return small.setdefault(z, Part("vx_" + z, True))
def light(g, at, col, watts, size=(.9, .12), d=(0, -1, 0), live=True): LIGHTS.append((g, at, size, col, watts, d, live))
def prop(game, n, at, yaw=0, s=1.0, tilt=0, roll=0):
	before = set(bpy.data.objects); bpy.ops.object.select_all(action="DESELECT"); bpy.ops.import_scene.gltf(filepath="%s/props/%s.glb" % (game, n)); new = [o for o in bpy.data.objects if o not in before]
	for o in new:
		if o.type != "MESH": continue
		o.matrix_world = Matrix.Translation(B(*at)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Rotation(math.radians(tilt), 4, "X") @ Matrix.Rotation(math.radians(roll), 4, "Y") @ Matrix.Scale(s, 4) @ o.matrix_world; o.name = "pr_%s_%d" % (n, len(props)); o.data.name = o.name; props.append((o, n))
def bake(game, name, sizes, quick=False, spp=64):
	"""Works out the light and writes models/<name>.glb, textures/<name>_{part,pw_part}.png and data/<name>_lights.json. Run finelight.py afterwards."""
	t0 = time.time(); objs_b = [p.out() for p in big.values()] + list(READY); objs_s = [p.out() for p in small.values()]; print("built", {o.name: len(o.data.polygons) for o in objs_b + objs_s}, "scans", len(props), sum(len(o.data.polygons) for o, _ in props), flush=True)
	SC.render.engine = "CYCLES"; SC.cycles.device = "CPU"; SC.cycles.max_bounces = 6; SC.cycles.diffuse_bounces = 5; SC.cycles.glossy_bounces = 0; SC.cycles.transmission_bounces = 0; SC.cycles.use_adaptive_sampling = False; SC.cycles.sample_clamp_indirect = 4; SC.render.threads_mode = "AUTO"
	wd = bpy.data.worlds.new("w"); SC.world = wd; wd.use_nodes = True; wd.node_tree.nodes["Background"].inputs[0].default_value = (*SKY, 1); lamps = {"E": [], "1": []}
	for g, at_, size, col, watts, d, _ in LIGHTS:
		l = bpy.data.lights.new("l", "AREA"); l.shape = "RECTANGLE"; l.size, l.size_y = size; l.energy = watts; l.color = col if g == "E" else (1, 1, 1); o = bpy.data.objects.new("l", l); SC.collection.objects.link(o); o.location = B(*at_); o.rotation_euler = B(*d).to_track_quat("-Z", "Y").to_euler(); lamps[g].append(o)
	for o in objs_b:
		if o in READY: continue
		bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; o.data.uv_layers.active = o.data.uv_layers["UV2"]; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=.0005); bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=.0015, area_weight=0, correct_aspect=True, scale_to_bounds=False); bpy.ops.uv.pack_islands(margin=.002, rotate=False); bpy.ops.object.mode_set(mode="OBJECT")
	def only(g):
		for k, ls in lamps.items():
			for o in ls: o.hide_render = k != g
	def tex(o, size, n):
		im = bpy.data.images.new("b", size, size, float_buffer=True); im.colorspace_settings.name = "Non-Color"
		for s in o.material_slots: nt = s.material.node_tree; nd = nt.nodes.get("bk") or nt.nodes.new("ShaderNodeTexImage"); nd.name = "bk"; nd.image = im; nt.nodes.active = nd
		bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; SC.cycles.samples = n; bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=6, margin_type="EXTEND", target="IMAGE_TEXTURES", use_clear=True); a = np.array(im.pixels[:], np.float32).reshape(size, size, 4)[..., :3]; bpy.data.images.remove(im); return a
	def clean(a): x = np.log1p(np.maximum(a, 0) * 40).astype(np.float32); x = cv2.medianBlur(x, 3); x = cv2.bilateralFilter(x, 7, .35, 2.2); d = cv2.bilateralFilter(cv2.bilateralFilter(x, 13, .55, 5), 13, .4, 5); k = np.clip(1.25 - x.mean(-1, keepdims=True) / .55, 0, 1); x = cv2.GaussianBlur(x + (d - x) * k, (0, 0), .8); return np.expm1(x) / 40      # the darkest corners are the noisiest
	enc = lambda a: (np.clip(np.sqrt(a / 6), 0, 1) * 255 + .5).astype(np.uint8); q = .2 if quick else 1; N = lambda k: max(4, int(k * q)); has1 = bool(lamps["1"])
	for o in objs_b:
		n = sizes[o.name] // (2 if quick else 1); o.data.uv_layers.active = o.data.uv_layers["UV2"]; only("E"); a = clean(tex(o, n, N(spp))); cv2.imwrite("%s/textures/%s_%s.png" % (game, name, o.name), enc(a[::-1, :, ::-1])); print(o.name, n, "E", round(time.time() - t0), "s mean", a.mean().round(3), "max", a.max().round(2), flush=True)
		if has1: only("1"); b = clean(tex(o, n, N(spp))).mean(-1); cv2.imwrite("%s/textures/%s_pw_%s.png" % (game, name, o.name), enc(b[::-1])); print("  1", round(time.time() - t0), "s mean", b.mean().round(3), "max", b.max().round(2), flush=True)
		o.data.uv_layers.active = o.data.uv_layers["UVMap"]
	# corners often sit inside something else, so small things are lit a little way in from each corner
	twin = {}
	for o in objs_s:
		me = o.data; nl = len(me.loops); co = np.zeros(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); vi = np.zeros(nl, np.int32); me.loops.foreach_get("vertex_index", vi); co = co.reshape(-1, 3)[vi]
		nn = np.zeros(nl * 3, np.float32); me.corner_normals.foreach_get("vector", nn); cnt = np.zeros(len(me.polygons), np.int32); me.polygons.foreach_get("loop_total", cnt); st = np.concatenate([[0], np.cumsum(cnt)[:-1]]); ce = np.add.reduceat(co, st, 0) / cnt[:, None]; co = co + (np.repeat(ce, cnt, 0) - co) * .11
		m2 = bpy.data.meshes.new(o.name + "_twin"); m2.from_pydata(co.tolist(), [], [list(range(a, a + c)) for a, c in zip(st, cnt)]); m2.polygons.foreach_set("use_smooth", [True] * len(cnt)); mi = np.zeros(len(cnt), np.int32); me.polygons.foreach_get("material_index", mi); m2.polygons.foreach_set("material_index", mi); m2.normals_split_custom_set(nn.reshape(-1, 3).tolist())
		for mt in me.materials: m2.materials.append(mt)
		b = m2.color_attributes.new("bounce", "FLOAT_COLOR", "CORNER"); v = np.zeros(nl * 4, np.float32); me.color_attributes["bounce"].data.foreach_get("color", v); b.data.foreach_set("color", v); t = bpy.data.objects.new(o.name + "_twin", m2); SC.collection.objects.link(t); twin[o.name] = t; o.hide_render = True
	real = objs_s + [o for o, _ in props]; allv = [twin.get(o.name, o) for o in real]
	for o in allv:
		me = o.data
		for c in [c.name for c in me.color_attributes if c.name != "bounce"]: me.color_attributes.remove(me.color_attributes[c])
		for k in ("Color", "g1"): me.color_attributes.new(k, "FLOAT_COLOR", "POINT" if o.name.startswith("pr_") else "CORNER")
	def verts(k, n):
		bpy.ops.object.select_all(action="DESELECT")
		for o in allv: o.select_set(True); o.data.color_attributes.active_color_name = k; bpy.context.view_layer.objects.active = o
		SC.cycles.samples = n; bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target="VERTEX_COLORS", use_clear=True)
	for g, k in (("E", "Color"), ("1", "g1")):
		if g == "E" or has1: only(g); verts(k, N(spp)); print("vertices", g, round(time.time() - t0), "s", flush=True)
	for o in objs_b: o.data.color_attributes.active_color_name = "Color"; o.data.color_attributes.render_color_index = 0
	for o, r in zip(allv, real):
		me = o.data; n = len(me.color_attributes["Color"].data); A = {}
		for k in ("Color", "g1"): v = np.zeros(n * 4, np.float32); me.color_attributes[k].data.foreach_get("color", v); A[k] = v.reshape(-1, 4)[:, :3]
		if r is not o:
			me = r.data
			for k in [k.name for k in me.color_attributes if k.name != "bounce"]: me.color_attributes.remove(me.color_attributes[k])
			me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER"); bpy.data.objects.remove(o); r.hide_render = False
		c = np.sqrt(np.clip(np.concatenate([A["Color"], A["g1"].mean(1, keepdims=True) if has1 else A["g1"][:, :1] * 0], 1) / 6, 0, 1)).astype(np.float32); me.color_attributes["Color"].data.foreach_set("color", c.reshape(-1)); 
		if "g1" in me.color_attributes: me.color_attributes.remove(me.color_attributes["g1"])
	for o in objs_b + real:
		me = o.data
		if "bounce" in me.color_attributes: me.color_attributes.remove(me.color_attributes["bounce"])
		me.color_attributes.active_color_name = "Color"; me.color_attributes.render_color_index = 0
	for ls in lamps.values():
		for o in ls: bpy.data.objects.remove(o)
	for m in bpy.data.materials:
		if m.use_nodes and m.node_tree.nodes.get("bk"): m.node_tree.nodes.remove(m.node_tree.nodes["bk"])
	for o in [o for o in bpy.data.objects if o.type != "MESH"]: bpy.data.objects.remove(o)
	for o, n in props:                      # their pictures are already in the game
		for s in o.material_slots: k = "p_%s_%s" % (n, s.material.name.split(".")[0]); s.material = bpy.data.materials.get(k) or bpy.data.materials.new(k)
	bpy.ops.export_scene.gltf(filepath="%s/models/%s.glb" % (game, name), export_format="GLB", export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_tangents=True, export_image_format="NONE", export_apply=True)
	json.dump([[g, *at_, *col, w] for g, at_, _, col, w, _, live in LIGHTS if live], open("%s/data/%s_lights.json" % (game, name), "w")); print("done", round(time.time() - t0), "s", os.path.getsize("%s/models/%s.glb" % (game, name)) // 1024, "KB", flush=True)
