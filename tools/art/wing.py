"""One of Reg's wings, the right one: three parts that fold, and a feather for every feather. python wing.py GAME_DIR
x runs out along the wing, y is up, -z is ahead. UV: across and along each feather. Colour: r = kind of feather, g = how far out it is, b = its own number, a = how free its tip is."""
import bpy, sys, math, random, numpy as np
from mathutils import Vector, Matrix
GAME = sys.argv[1]; random.seed(7); bpy.ops.wm.read_factory_settings(use_empty=True); B = lambda x, y, z: Vector((x, -z, y))
class Part:
	def __init__(s): s.v, s.f, s.uv, s.c = [], [], [], []
	def feather(s, root, along, length, wide, kind, out, droop=.05, camber=.10, free=1.0, back=0.0, n=9, m=4):
		"""A strip that starts narrow, stays wide, and ends round; the front edge is narrower than the back one."""
		root = np.array(root, float); d = np.array(along, float); d /= np.linalg.norm(d); up = np.array([0, 1.0, 0]); side = np.cross(up, d); side /= np.linalg.norm(side); up = np.cross(d, side); num = random.random(); b0 = len(s.v)
		for i in range(n + 1):
			t = i / n; w = wide * (.34 + .66 * min(1, t * 3.2) ** .8) * (1 if t < .80 else math.sqrt(max(0, 1 - ((t - .80) / .205) ** 2)))
			for j in range(m + 1):
				u = j / m * 2 - 1; q = u * (.38 if u < 0 else .62) * 2; p = root + d * length * t + side * (q * w * .5 + back * t * t * length) + up * (-camber * w * q * q * .8 - droop * length * t * t); s.v.append(p); s.uv.append((j / m, t)); s.c.append((kind, out, num, free * t))
		for i in range(n):
			for j in range(m): a = b0 + i * (m + 1) + j; s.f.append((a, a + 1, a + m + 2, a + m + 1))
	def bone(s, a, b, r0, r1, flat=.62, kind=.95, n=18, m=26):
		a, b = np.array(a, float), np.array(b, float); d = b - a; L_ = np.linalg.norm(d); d /= L_; up = np.array([0, 1.0, 0]); side = np.cross(up, d); side /= np.linalg.norm(side); up = np.cross(d, side); b0 = len(s.v)
		for i in range(n + 1):
			t = i / n; r = (r0 + (r1 - r0) * t) * (1 + .12 * math.sin(t * math.pi)) * min(1, .35 + 5 * t, .35 + 5 * (1 - t))
			for j in range(m): x = math.tau * j / m; s.v.append(a + d * L_ * t + side * math.cos(x) * r + up * math.sin(x) * r * flat); s.uv.append((j / m, t)); s.c.append((kind, t, .5, 0))
		for i in range(n):
			for j in range(m): s.f.append((b0 + i * m + j, b0 + i * m + (j + 1) % m, b0 + (i + 1) * m + (j + 1) % m, b0 + (i + 1) * m + j))
	def out(s, name, parent, at):
		me = bpy.data.meshes.new(name); me.from_pydata([B(*p) for p in s.v], [], s.f); li = np.zeros(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", li); uv = me.uv_layers.new(name="UVMap"); uv.data.foreach_set("uv", np.array(s.uv, np.float32)[li].reshape(-1)); c = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); c.data.foreach_set("color", np.array(s.c, np.float32).reshape(-1)); me.color_attributes.active_color_name = "Color"; me.color_attributes.render_color_index = 0
		me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.materials.append(bpy.data.materials.get("feather") or bpy.data.materials.new("feather")); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.parent = parent; o.location = B(*at); print(name, len(me.polygons)); return o
A, F, H = .52, .60, .40                                    # upper arm, forearm, hand
arm, fore, hand = Part(), Part(), Part(); J = lambda k: random.uniform(-k, k)
# upper arm: tertials, and the shoulder's soft feathers
arm.bone((-.06, 0, 0), (A + .02, 0, 0), .085, .062)
for i in range(6): x = .06 + i * .085; arm.feather((x, -.012, .02), (.10 + J(.03), -.05, 1), .50 + i * .015, .125, .15, x / 1.5, .06, free=.35)
for r_, (L_, w, y, z0) in enumerate(((.26, .10, .010, .0), (.15, .085, .034, -.03))):
	for i in range(9): x = -.02 + i * .066 + J(.01); arm.feather((x, y, z0), (.12 + J(.08), -.06, 1), L_ * random.uniform(.9, 1.1), w, .45 + .2 * r_, x / 1.5, .12, free=.10, n=5, m=3)
# forearm: fourteen secondaries, and three rows over them
fore.bone((-.02, 0, 0), (F + .02, 0, 0), .062, .046)
for i in range(13): x = .01 + i * .047; fore.feather((x, -.010 - .0009 * i, .015), (.16 + i * .012 + J(.02), -.03, 1), .56 + .004 * i, .104, .10, (A + x) / 1.5, .06, free=.5)
for r_, (L_, w, y, z0) in enumerate(((.31, .086, .006, .0), (.20, .075, .022, -.02), (.12, .066, .038, -.035))):
	for i in range(13): x = -.02 + i * .052 + J(.008); fore.feather((x, y, z0), (.18 + J(.07), -.05, 1), L_ * random.uniform(.92, 1.08), w, .40 + .14 * r_, (A + x) / 1.5, .12, free=.10, n=5, m=3)
# hand: ten primaries like open fingers, and what covers their roots
hand.bone((-.02, 0, 0), (H, 0, -.02), .046, .016, .7)
for i in range(10):
	t = i / 9; a = math.radians(80 - 74 * t ** .92); hand.feather((.02 + t * (H - .03), -.008 - .0016 * i, .012 - .03 * t), (math.cos(a), .02 + .10 * t, math.sin(a)), .60 + .17 * math.sin(t * math.pi * .72), .098 - .026 * t, .0, .75 + .25 * t, -.10 * t, free=1.0, back=.05, n=12)
for r_, (L_, w, y) in enumerate(((.27, .075, .010), (.16, .064, .026))):
	for i in range(9): t = i / 8; a = math.radians(82 - 66 * t); hand.feather((t * (H - .04), y, -.004 - .02 * t), (math.cos(a), -.02, math.sin(a)), L_ * random.uniform(.92, 1.08), w, .36 + .16 * r_, .7 + .2 * t, .08, free=.2, n=5, m=3)
hand.feather((.03, .02, -.03), (.9, .02, -.42), .20, .05, .2, .72, 0, free=.2, n=6)          # the thumb: a little feather that stops you falling out of the sky
root = bpy.data.objects.new("wing", None); bpy.context.scene.collection.objects.link(root)
o1 = arm.out("arm", root, (0, 0, 0)); o2 = fore.out("fore", o1, (A, 0, 0)); o3 = hand.out("hand", o2, (F, 0, 0))
bpy.ops.export_scene.gltf(filepath=GAME + "/models/wing.glb", export_format="GLB", export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_image_format="NONE")
