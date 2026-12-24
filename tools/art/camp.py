"""The camp on day two: a parachute pitched as a shelter (hung for real, by a cloth simulation), the recycler's valves and gauge, and the box.
python camp.py GAME_DIR      (needs Blender as a module: pip install bpy; and cairocffi for the dial)"""
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix
GAME = sys.argv[1]; random.seed(4)
B = lambda x, y, z: Vector((x, -z, y))
bpy.ops.wm.read_factory_settings(use_empty=True); SC = bpy.context.scene
def srgb(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)) + (1,)
M = {}
def mat(n, c, rough=.6, metal=0.0):
	m = M[n] = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = srgb(c); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
mat("navy", "3a4766", .55); mat("steel", "9a9a96", .38, .9); mat("dark", "1d1c1b", .7); mat("orange", "c9551f", .6); mat("red", "a8301c", .5); mat("white", "d8d2c2", .5); mat("yellow", "c9922a", .5); mat("cream", "d9cfb6", .7); mat("foam", "2a2725", .95)
def new(n, bm, mats, smooth=True):
	me = bpy.data.meshes.new(n); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(n, me); SC.collection.objects.link(o)
	for k in mats: me.materials.append(M[k])
	for p in me.polygons: p.use_smooth = smooth
	return o
def finish(o, w=.012, seg=2):
	b = o.modifiers.new("b", "BEVEL"); b.width = w; b.segments = seg; b.limit_method = "ANGLE"; b.angle_limit = .7; b.harden_normals = True
	bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="b"); return o
def box(bm, c, s, m=0, rot=None):
	r = bmesh.ops.create_cube(bm, size=1.0); T = Matrix.Translation(B(*c)) @ (rot or Matrix()) @ Matrix.Diagonal((s[0], s[2], s[1], 1)); bmesh.ops.transform(bm, matrix=T, verts=r["verts"])
	for f in {f for v in r["verts"] for f in v.link_faces}: f.material_index = m
def rod(bm, a, b, r, m=0, n=12, r2=None):
	a, b = B(*a), B(*b); d = b - a; q = d.to_track_quat("Z", "Y").to_matrix().to_4x4(); k = bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=d.length)
	bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ q, verts=k["verts"])
	for f in {f for v in k["verts"] for f in v.link_faces}: f.material_index = m
# ---- the shelter: a round canopy with six of its lines tied to something -------------------------------------------------
PINS = [(-1.3, 3.3, -.75), (1.3, 3.3, -.75), (6.9, 2.5, -3.2), (5.3, 3.15, -9.6), (-5.3, 2.95, -9.6), (-6.7, 2.35, -3.2)]; PEAK = 4.35
C = Vector((0, 0, -5.1)); ang = lambda p: math.atan2(p[0], -(p[2] - C.z)); pins = sorted((ang(p), p) for p in PINS); G, R = 84, 20
def rim(a):
	"""How far out the edge is, and how high, at an angle: tied points stick out, the hem between them scoops in."""
	for i in range(len(pins)):
		(a0, p0), (a1, p1) = pins[i], pins[(i + 1) % len(pins)]
		if a1 <= a0: a1 += math.tau
		b = a if a >= a0 - 1e-6 else a + math.tau
		if a0 - 1e-6 <= b <= a1 + 1e-6:
			t = (b - a0) / (a1 - a0); s = math.sin(math.pi * t); q = Vector(p0).lerp(Vector(p1), t); c = Vector((C.x, q.y, C.z)); return q.lerp(c, .16 * s)
bm = bmesh.new(); angs = [-math.pi + math.tau * i / G for i in range(G)]
for a0, _ in pins: angs[min(range(G), key=lambda i: abs(angs[i] - a0))] = a0
top = Vector((0, PEAK, -5.1)); mid = bm.verts.new(B(*top)); rings = []
for j in range(1, R + 1):
	t = j / R; rings.append([bm.verts.new(B(*(top.lerp(rim(a), t)))) for a in angs])
uv = bm.loops.layers.uv.new("uv")
for i in range(G):
	k = (i + 1) % G; f = bm.faces.new((mid, rings[0][i], rings[0][k]))
	for l, u in zip(f.loops, ((i + .5, 0), (i, 1 / R), (i + 1, 1 / R))): l[uv].uv = (u[0] / G, u[1])
	for j in range(R - 1):
		f = bm.faces.new((rings[j][i], rings[j + 1][i], rings[j + 1][k], rings[j][k]))
		for l, u in zip(f.loops, ((i, j + 1), (i, j + 2), (i + 1, j + 2), (i + 1, j + 1))): l[uv].uv = (u[0] / G, u[1] / R)
bm.verts.index_update(); mid_i = mid.index; near = [v.index for v in rings[0]]; hold = [rings[-1][min(range(G), key=lambda i: abs(angs[i] - a0))].index for a0, _ in pins]
o = new("canopy", bm, ["cream"]); vg = o.vertex_groups.new(name="pin"); vg.add(hold + [mid_i] + near, 1.0, "REPLACE")
SC.gravity = (0, 0, -3.7); cl = o.modifiers.new("cloth", "CLOTH"); s = cl.settings; s.vertex_group_mass = "pin"; s.quality = 8; s.mass = .12; s.tension_stiffness = 60; s.compression_stiffness = 4; s.shear_stiffness = 6; s.bending_stiffness = .12; s.air_damping = 2; s.shrink_min = .015
SC.frame_end = 90; cl.point_cache.frame_end = 90
for f in range(1, 91): SC.frame_set(f)
dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data = me
zs = [v.co.z for v in me.vertices]; print("canopy hangs from %.2f to %.2f" % (min(zs), max(zs)))
# ---- what holds it up ------------------------------------------------------------------------------------------------------
bm = bmesh.new()
for x, y, z in ((5.3, 3.15, -9.6), (-5.3, 2.95, -9.6), (6.9, 2.5, -3.2), (-6.7, 2.35, -3.2), (0, PEAK, -5.1)):
	rod(bm, (x, -.6, z), (x, y + .10, z), .035 if x else .045, 0); rod(bm, (x, y - .07, z), (x, y + .02, z), .055, 1); rod(bm, (x, 1.1, z), (x, 1.24, z), .042 if x else .052, 1)
	if x: ex, ez = x * 1.42, z + (-2.0 if z < -5 else .9); rod(bm, (x, y, z), (ex, .02, ez), .008, 2, 5); rod(bm, (ex, -.2, ez), (ex * .99, .22, ez), .02, 0, 8)
new("poles", bm, ["steel", "orange", "cream"])
# ---- the recycler's front --------------------------------------------------------------------------------------------------
bm = bmesh.new()
for x in (-.62, .62): box(bm, (x, .72, 0), (.06, 1.5, .06), 1)
box(bm, (0, 1.22, .0), (1.36, .66, .05), 0); box(bm, (0, 1.22, .028), (1.28, .58, .012), 2)
rod(bm, (-.55, 1.02, .07), (.55, 1.02, .07), .026, 1); rod(bm, (0, 1.02, .07), (0, 1.36, .07), .02, 1)
for x in (-.4, 0, .4): rod(bm, (x, .55, .07), (x, 1.02, .07), .02, 1); rod(bm, (x, 1.0, .07), (x, 1.04, .07), .042, 1); rod(bm, (x, 1.02, .07), (x, 1.02, .17), .014, 1)
rod(bm, (0, 1.40, .02), (0, 1.40, .085), .155, 1, 32); rod(bm, (0, 1.40, .084), (0, 1.40, .088), .136, 2, 32)
for x in (-.6, .6):
	for y in (.96, 1.48): rod(bm, (x, y, .02), (x, y, .042), .014, 1, 6)
finish(new("panel", bm, ["navy", "steel", "cream"]), .006, 2)
for k, c in (("red", "red"), ("white", "white"), ("yellow", "yellow")):
	bm = bmesh.new(); N, n, r0, r1 = 28, 8, .098, .016
	vs = [[bm.verts.new(B(math.cos(a) * (r0 + r1 * math.cos(b)), math.sin(a) * (r0 + r1 * math.cos(b)), r1 * math.sin(b))) for b in [math.tau * q / n for q in range(n)]] for a in [math.tau * p / N for p in range(N)]]
	for p in range(N):
		for q in range(n): bm.faces.new((vs[p][q], vs[(p + 1) % N][q], vs[(p + 1) % N][(q + 1) % n], vs[p][(q + 1) % n]))
	for i in range(4): a = math.pi / 4 + i * math.pi / 2; rod(bm, (0, 0, -.006), (math.cos(a) * r0, math.sin(a) * r0, 0), .009, 0, 8)
	rod(bm, (0, 0, -.02), (0, 0, .022), .026, 1, 14); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); new("valve_" + k, bm, [c, "steel"])
bm = bmesh.new(); box(bm, (0, .045, 0), (.012, .115, .004), 0); box(bm, (0, -.012, 0), (.018, .03, .004), 0); rod(bm, (0, 0, -.004), (0, 0, .008), .014, 1, 12); new("needle", bm, ["red", "dark"])
# ---- the box ---------------------------------------------------------------------------------------------------------------
W, H, D = 1.0, .34, .62
def shell(bm, h, up):
	"""An open tray: four walls and a floor, so there's an inside."""
	t = .022; y = h / 2 if up else -h / 2; box(bm, (0, t / 2 if up else -t / 2, 0), (W, t, D), 0)
	for x in (-1, 1): box(bm, (x * (W - t) / 2, y, 0), (t, h, D), 0)
	for z in (-1, 1): box(bm, (0, y, z * (D - t) / 2), (W - 2 * t, h, t), 0)
bm = bmesh.new(); shell(bm, H, True); box(bm, (0, .10, 0), (W - .06, .16, D - .06), 2)
for x in (-.32, .32): box(bm, (x, H / 2, D / 2 + .006), (.05, H - .02, .02), 0); box(bm, (x, H / 2, -D / 2 - .006), (.05, H - .02, .02), 0)
for x in (-1, 1):
	for z in (-1, 1): box(bm, (x * (W / 2 - .03), .035, z * (D / 2 - .03)), (.085, .08, .085), 1); box(bm, (x * (W / 2 - .03), H - .02, z * (D / 2 - .03)), (.08, .045, .08), 1)
	rod(bm, (x * (W / 2 + .05), .22, -.11), (x * (W / 2 + .05), .22, .11), .013, 1)
	for z in (-.11, .11): rod(bm, (x * W / 2, .22, z), (x * (W / 2 + .05), .22, z), .011, 1)
for x in (-.2, .2): box(bm, (x, H - .05, D / 2 + .012), (.07, .07, .025), 1)
finish(new("case", bm, ["navy", "steel", "foam"]), .007, 2)
bm = bmesh.new(); h = .10; shell(bm, h, False)
for v in bm.verts: v.co += B(0, h, D / 2)                                # the hinge is at the back edge
for x in (-.32, .32): box(bm, (x, h + .004, D / 2), (.05, .014, D - .02), 0)
for x in (-1, 1):
	for z in (0, D): box(bm, (x * (W / 2 - .03), h - .03, z + (.03 if z == 0 else -.03)), (.085, .08, .085), 1)
for x in (-.2, .2): box(bm, (x, .02, D + .012), (.07, .06, .022), 1)
finish(new("lid", bm, ["navy", "steel"]), .007, 2)
bm = bmesh.new(); box(bm, (0, H + .045, D / 2 + .032), (.11, .25, .008), 0); box(bm, (0, H + .106, .22), (.11, .008, .2), 0); rod(bm, (0, H + .02, D / 2 + .034), (0, H + .02, D / 2 + .046), .042, 1, 20); new("seal", bm, ["orange", "red"])
for o in bpy.data.objects: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=GAME + "/models/camp.glb", export_format="GLB", export_yup=True, export_apply=True, export_animations=False)
print("camp", {o.name: len(o.data.polygons) for o in bpy.data.objects})
import cairocffi as cairo
# ---- the dial ----------------------------------------------------------------------------------------------------------------
S = 512; sf = cairo.ImageSurface(cairo.FORMAT_RGB24, S, S); c = cairo.Context(sf); c.set_source_rgb(.93, .90, .80); c.paint(); c.translate(S / 2, S / 2)
c.select_font_face("DejaVu Sans Condensed", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
for v in range(0, 101):
	a = math.radians(-225 + v * 2.7); big = v % 10 == 0; five = v % 5 == 0; c.set_source_rgb(.10, .09, .08); c.set_line_width(7 if big else (4 if five else 2)); r = 178 if big else (192 if five else 203)
	c.move_to(math.cos(a) * r, math.sin(a) * r); c.line_to(math.cos(a) * 218, math.sin(a) * 218); c.stroke()
	if big: t = str(v); c.set_font_size(42); x = c.text_extents(t); c.move_to(math.cos(a) * 140 - x[2] / 2 - x[0], math.sin(a) * 140 - x[3] / 2 - x[1]); c.show_text(t)
c.set_font_size(26); t = "AIR"; x = c.text_extents(t); c.move_to(-x[2] / 2 - x[0], 96); c.show_text(t); c.arc(0, 0, 232, 0, 7); c.set_line_width(6); c.stroke()
import numpy as np, cv2; im = np.frombuffer(sf.get_data(), np.uint8).reshape(S, S, 4)[..., :3]; y, x = np.mgrid[:S, :S] - S / 2 + .5; r = np.hypot(x, y); cv2.imwrite(GAME + "/textures/gauge.png", np.dstack([im, (np.clip(238 - r, 0, 1) * 255).astype(np.uint8)]))
