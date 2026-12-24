"""The first crew, as the dust remembers them: eight poses, no faces. python figures.py GAME_DIR   -> models/figures.glb (+z is forward)"""
import sys, bpy
from sculpt import *
GAME = sys.argv[1]; V = lambda *a: np.array(a, float)
def person(hip, chest, head, hands, elbows, knees, feet, look=(0, 0, 1), girl=False):
	"""Lists are left then right; left is +x."""
	s = Shape(); hip, chest, head = map(lambda p: V(*p), (hip, chest, head)); C = "#808080"; up = chest - hip; up /= np.linalg.norm(up); side = np.cross(up, V(*look)); side /= np.linalg.norm(side); fw = np.cross(side, up)
	s.limb(hip, chest, .135, .145, C, FABRIC, k=.03); s.limb(chest - side * .10, chest + side * .10, .115, .115, C, FABRIC, k=.04); s.limb(hip - side * .07, hip + side * .07, .115, .115, C, FABRIC, k=.03); nk = chest + up * .16; s.limb(nk, head - up * .06, .052, .05, C, SKIN, k=.03)
	f = V(*look) / np.linalg.norm(look); s.ball(head, (.078, .1, .09), C, SKIN, k=.015); s.ball(head + f * .035 - V(0, .05, 0), (.05, .05, .05), C, SKIN, k=.03); s.limb(head + f * .085, head + f * .1 - V(0, .02, 0), .01, .013, C, SKIN, k=.012); s.ball(head - f * .02 + V(0, .025, 0), (.084, .092, .088), C, FUR, k=.006)
	if girl: s.ball(head - f * .09 - V(0, .03, 0), (.05, .06, .05), C, FUR, k=.02)
	for i, q in enumerate((1, -1)):
		sh = chest + side * .175 * q + up * .06; el, ha, kn, ft = V(*elbows[i]), V(*hands[i]), V(*knees[i]), V(*feet[i]); s.limb(sh, el, .058, .047, C, FABRIC, k=.03); s.limb(el, ha, .047, .034, C, FABRIC, k=.012); d = (ha - el) / np.linalg.norm(ha - el); s.limb(ha, ha + d * .085, .032, .024, C, SKIN, k=.012); s.ball(ha + d * .11, (.032, .032, .032), C, SKIN, k=.015)
		h = hip + side * .085 * q; s.limb(h, kn, .085, .062, C, FABRIC, k=.03); s.limb(kn, ft + V(0, .07, 0), .062, .046, C, FABRIC, k=.015); s.ball(ft + V(0, .045, .06), (.045, .045, .125), C, RUBBER, k=.02)
	return s
P = {
	"push": person((0, .86, -.18), (0, 1.26, .10), (0, 1.52, .16), ((.22, 1.40, .62), (-.22, 1.34, .62)), ((.27, 1.22, .36), (-.27, 1.16, .36)), ((.12, .46, .02), (-.12, .50, -.34)), ((.12, 0, -.12), (-.12, 0, -.72)), (0, -.3, 1)),
	"low": person((0, .42, .02), (.06, .86, .20), (.10, 1.10, .14), ((.26, .70, .52), (-.30, .50, .30)), ((.30, .82, .28), (-.28, .72, .08)), ((.20, .50, .38), (-.24, .24, .30)), ((.22, 0, .10), (-.26, 0, -.12)), (.4, .1, -.4), True),
	"listen": person((0, .94, .14), (0, 1.40, .24), (.02, 1.64, .36), ((.20, 1.60, .56), (-.18, 1.30, .56)), ((.30, 1.42, .42), (-.28, 1.18, .38)), ((.10, .50, .16), (-.10, .50, .06)), ((.10, 0, .04), (-.12, 0, -.14)), (1, 0, .15), True),
	"cover": person((0, .13, 0), (0, .56, .14), (0, .74, .34), ((.11, .78, .32), (-.11, .78, .32)), ((.30, .58, .40), (-.30, .58, .40)), ((.13, .52, .46), (-.13, .52, .46)), ((.12, 0, .42), (-.12, 0, .42)), (0, -.9, .6)),
	"hold": person((0, .52, 0), (0, .98, .06), (0, 1.24, .12), ((.46, .82, .28), (-.46, .82, .28)), ((.32, .82, .06), (-.32, .82, .06)), ((.11, .50, .42), (-.11, .50, .42)), ((.11, 0, .38), (-.11, 0, .38)), (0, -.55, 1)),
	"hang": person((0, .95, 0), (0, 1.42, .04), (0, 1.68, .08), ((.17, 1.80, .42), (-.17, 1.80, .42)), ((.27, 1.60, .22), (-.27, 1.60, .22)), ((.10, .50, .03), (-.10, .50, .03)), ((.11, 0, -.02), (-.11, 0, -.04)), (0, .25, 1)),
	"weld": person((0, .40, 0), (0, .82, .14), (0, 1.06, .22), ((.10, .80, .58), (-.12, .72, .52)), ((.28, .68, .32), (-.30, .62, .26)), ((.16, .48, .36), (-.14, .08, .18)), ((.16, 0, .30), (-.14, .0, -.34)), (0, -.1, 1)),
	"stand": person((0, .95, 0), (0, 1.41, -.02), (0, 1.66, .02), ((.115, 1.67, .04), (-.115, 1.67, .04)), ((.33, 1.50, .14), (-.33, 1.50, .14)), ((.09, .50, .03), (-.09, .50, .02)), ((.10, 0, -.02), (-.10, 0, .02)), (0, -.35, 1), True)}
bpy.ops.wm.read_factory_settings(use_empty=True)
for n, s in P.items():
	v, f = s.mesh((-.75, -.02, -.95), (.75, 2.05, .95), .011, 2600); nn = normals(v, f); B = lambda p: (p[0], -p[2], p[1]); me = bpy.data.meshes.new(n); me.from_pydata([B(p) for p in v], [], f.tolist()); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.normals_split_custom_set_from_vertices([B(q) for q in nn]); bpy.context.scene.collection.objects.link(bpy.data.objects.new(n, me)); print(n, len(f), flush=True)
bpy.ops.export_scene.gltf(filepath=GAME + "/models/figures.glb", export_format="GLB", export_yup=True, export_materials="NONE", export_animations=False)
