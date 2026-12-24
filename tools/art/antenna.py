"""What the first crew left on the ridge: an antenna, and markers with a button that talks. python antenna.py GAME_DIR   (needs Blender as a module: pip install bpy)"""
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix
GAME = sys.argv[1]; random.seed(5); B = lambda x, y, z: Vector((x, -z, y))
bpy.ops.wm.read_factory_settings(use_empty=True); SC = bpy.context.scene
def srgb(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)) + (1,)
M = {}
def mat(n, c, rough=.6, metal=0.0, glow=0.0):
	m = M[n] = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = srgb(c); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
	if glow: b.inputs["Emission Color"].default_value = srgb(c); b.inputs["Emission Strength"].default_value = glow
mat("white", "c9c1b2", .6); mat("steel", "8d8c88", .42, .85); mat("dark", "24211f", .7); mat("orange", "c4541f", .6); mat("red", "a8301c", .45); mat("cream", "d9cfb6", .7); mat("lamp", "ffb066", .5, 0, 3.0); mat("spoon", "b9b9b4", .22, 1.0); mat("mesh", "77746e", .55, .7)
def new(n, bm, mats, bevel=0.0):
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new(n); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(n, me); SC.collection.objects.link(o)
	for k in mats: me.materials.append(M[k])
	for p in me.polygons: p.use_smooth = True
	b = o.modifiers.new("b", "BEVEL"); b.width = max(bevel, .0005); b.segments = 1 if not bevel else 2; b.limit_method = "ANGLE"; b.angle_limit = .7; b.harden_normals = True; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="b"); return o
def paint(vs, m):
	for f in {f for v in vs for f in v.link_faces}: f.material_index = m
def box(bm, c, s, m=0, rot=None): r = bmesh.ops.create_cube(bm, size=1.0); bmesh.ops.transform(bm, matrix=Matrix.Translation(B(*c)) @ (rot or Matrix()) @ Matrix.Diagonal((s[0], s[2], s[1], 1)), verts=r["verts"]); paint(r["verts"], m)
def rod(bm, a, b, r, m=0, n=8, r2=None):
	a, b = B(*a), B(*b); d = b - a; k = bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=d.length); bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(), verts=k["verts"]); paint(k["verts"], m)
# ---- the tower: three legs, laced -------------------------------------------------------------------------------------------
bm = bmesh.new(); H = 5.2; leg = lambda i, t: (math.cos(math.tau * i / 3 + .5) * (1.55 - 1.12 * t), t * H, math.sin(math.tau * i / 3 + .5) * (1.55 - 1.12 * t))
for i in range(3):
	rod(bm, leg(i, -.08), leg(i, 1), .055, 0, 10); p = leg(i, 0); box(bm, (p[0], .02, p[2]), (.5, .14, .5), 1)
	for k in range(6): t, u = k / 6, (k + 1) / 6; rod(bm, leg(i, t), leg((i + 1) % 3, u), .02, 0, 6); rod(bm, leg((i + 1) % 3, t), leg(i, u), .02, 0, 6); rod(bm, leg(i, u), leg((i + 1) % 3, u), .024, 0, 6)
rod(bm, (0, H - .05, 0), (0, H + .12, 0), .62, 1, 24); rod(bm, (0, H + .12, 0), (0, H + .3, 0), .42, 0, 24)
for k in range(14): rod(bm, (leg(0, 0)[0] * .9 + (leg(0, 1)[0] - leg(0, 0)[0] * .9) * k / 14, .3 + k * .35, leg(0, 0)[2] + (leg(0, 1)[2] - leg(0, 0)[2]) * k / 14 - .2), (leg(0, 0)[0] * .9 + (leg(0, 1)[0] - leg(0, 0)[0] * .9) * k / 14, .3 + k * .35, leg(0, 0)[2] + (leg(0, 1)[2] - leg(0, 0)[2]) * k / 14 + .2), .014, 0, 6)
rod(bm, (.2, .1, 1.1), (.3, 4.9, .35), .03, 2, 6); rod(bm, (.1, .1, 1.15), (.22, 4.9, .4), .02, 2, 6); new("tower", bm, ["steel", "white", "dark"])
# ---- the head: turns, and the dish tips in it (its hinge is the origin of each) ----------------------------------------------
bm = bmesh.new(); box(bm, (0, .12, 0), (.9, .22, .7), 0)
for x in (-1, 1): box(bm, (x * .52, .72, 0), (.13, 1.25, .42), 0); rod(bm, (x * .44, 1.15, 0), (x * .66, 1.15, 0), .19, 1, 20)
box(bm, (0, .3, .62), (.5, .42, .6), 1); new("yoke", bm, ["white", "steel"], .012)
bm = bmesh.new(); RD, N, K = 2.75, 48, 9; prof = lambda r: .115 * r * r
front = [[bm.verts.new(B(math.cos(math.tau * i / N) * RD * j / K, math.sin(math.tau * i / N) * RD * j / K, -.35 - prof(RD * j / K))) for i in range(N)] for j in range(1, K + 1)]; mid = bm.verts.new(B(0, 0, -.35))
back = [[bm.verts.new(B(math.cos(math.tau * i / N) * RD * j / K, math.sin(math.tau * i / N) * RD * j / K, -.29 - prof(RD * j / K))) for i in range(N)] for j in (2, 5, K)]
for i in range(N):
	k = (i + 1) % N; bm.faces.new((mid, front[0][i], front[0][k]))
	for j in range(K - 1): bm.faces.new((front[j][i], front[j + 1][i], front[j + 1][k], front[j][k]))
	for j in range(2): bm.faces.new((back[j][k], back[j + 1][k], back[j + 1][i], back[j][i])).material_index = 1
	bm.faces.new((front[-1][i], back[-1][i], back[-1][k], front[-1][k])).material_index = 2
for i in range(12):
	a = math.tau * i / 12; pts = [(math.cos(a) * r, math.sin(a) * r, -.24 - prof(r)) for r in (.3, .9, 1.6, 2.2, 2.7)]
	for p, q in zip(pts[:-1], pts[1:]): rod(bm, p, q, .03, 1, 6)
for r in (1.2, 2.1):
	for i in range(24): a, b = math.tau * i / 24, math.tau * (i + 1) / 24; rod(bm, (math.cos(a) * r, math.sin(a) * r, -.25 - prof(r)), (math.cos(b) * r, math.sin(b) * r, -.25 - prof(r)), .022, 1, 5)
for i in range(3): a = math.tau * i / 3 + .5; rod(bm, (math.cos(a) * 2.2, math.sin(a) * 2.2, -.36 - prof(2.2)), (0, 0, -2.55), .022, 1, 6)
rod(bm, (0, 0, -2.3), (0, 0, -2.75), .15, 2, 14, .1); rod(bm, (0, 0, -.33), (0, 0, .16), .3, 0, 20); rod(bm, (-.46, 0, 0), (.46, 0, 0), .09, 1, 14); new("dish", bm, ["white", "steel", "orange"])
# ---- its desk, at a height for people ------------------------------------------------------------------------------------------
bm = bmesh.new()
for x in (-.55, .55): box(bm, (x, .45, 0), (.07, .9, .4), 1)
box(bm, (0, .92, -.02), (1.36, .1, .62), 0); box(bm, (0, 1.16, -.20), (1.36, .42, .26), 0); box(bm, (0, 1.17, -.062), (1.24, .33, .012), 2)
box(bm, (.42, 1.02, .12), (.34, .12, .3), 1); box(bm, (.42, 1.085, .06), (.27, .012, .05), 2)
rod(bm, (-.42, .97, .12), (-.42, 1.05, .12), .05, 1, 16); rod(bm, (-.42, 1.05, .12), (-.42, 1.12, .12), .03, 3, 12); new("desk", bm, ["white", "steel", "dark", "red"], .01)
# ---- a marker ------------------------------------------------------------------------------------------------------------------
bm = bmesh.new(); rod(bm, (0, -.5, 0), (0, 2.55, 0), .035, 0, 10); rod(bm, (0, 2.0, 0), (0, 2.16, 0), .038, 1, 10); rod(bm, (0, 2.3, 0), (0, 2.46, 0), .038, 1, 10); box(bm, (0, 1.42, .07), (.26, .36, .13), 1); box(bm, (0, 1.49, .138), (.18, .14, .008), 2)
for k in range(5): box(bm, (0, 1.445 + k * .022, .143), (.16, .006, .006), 0)
rod(bm, (0, 1.32, .13), (0, 1.32, .15), .034, 0, 14); rod(bm, (0, 2.55, 0), (0, 2.6, 0), .07, 0, 14); rod(bm, (-.36, 2.2, 0), (.36, 2.2, 0), .012, 0, 6); new("marker", bm, ["steel", "orange", "dark"], .004)
bm = bmesh.new(); rod(bm, (0, 1.32, .145), (0, 1.32, .165), .026, 0, 14); new("button", bm, ["red"])
bm = bmesh.new(); rod(bm, (0, 2.6, 0), (0, 2.76, 0), .055, 0, 14, .03); new("lamp", bm, ["lamp"])
for n, x in enumerate((-.32, -.19, -.05, .09, .22, .33)):
	bm = bmesh.new(); l = .10 + random.random() * .12; rod(bm, (0, 0, 0), (0, -l, 0), .0025, 1, 4); y = -l; rod(bm, (0, y, 0), (0, y - .13, 0), .005, 0, 6, .0035); r = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=1); bmesh.ops.transform(bm, matrix=Matrix.Translation(B(0, y - .155, 0)) @ Matrix.Rotation(random.random() * 3, 4, "Z") @ Matrix.Diagonal((.021, .007, .032, 1)), verts=r["verts"]); new("spoon_%d" % n, bm, ["spoon", "dark"]).location = B(x, 2.2, 0)
# ---- frost: needles, standing in clumps ----------------------------------------------------------------------------------------
mat("frost", "cfe6f5", .12); bm = bmesh.new()
for i in range(70): a, r = random.random() * math.tau, random.random() ** .6 * .3; h = .03 + random.random() ** 2 * .15 * (1.2 - r * 2.4); p = (math.cos(a) * r, -.01, math.sin(a) * r); rod(bm, p, (p[0] * (1.15 + random.random() * .3), h, p[2] * (1.15 + random.random() * .3)), .0075, 0, 4, .0005)
new("frost", bm, ["frost"])
for o in bpy.data.objects: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=GAME + "/models/antenna.glb", export_format="GLB", export_yup=True, export_apply=True, export_animations=False); print("antenna", {o.name: len(o.data.polygons) for o in bpy.data.objects})
