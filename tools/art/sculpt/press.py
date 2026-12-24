"""The press: three people you'll only ever see the outline of. python press.py OUT_DIR GAME_DIR  -> models/press.glb and one 1024 texture"""
import sys, bpy
from sculpt import *
OUT, GAME = sys.argv[1:3]; SK, HAIR, PAPER = "#a87c5e", "#1d1510", "#e8e2d2"
def person(coat, hat, right, left, prop, lean=0.0, sit=False):
	s = Shape(); m = dict(mirror=True); hy = .47 if sit else .92; ch = np.array([0, hy + .40, lean]); 
	if sit: s.limb((.09, hy + .05, 0), (.13, hy + .02, .42), .085, .065, "#2a2622", FABRIC, k=.02, **m); s.limb((.13, hy + .02, .42), (.13, .1, .44), .062, .05, "#2a2622", FABRIC, k=.02, **m); s.ball((.13, .05, .5), (.045, .045, .13), "#120e0c", SHELL, k=.01, **m)
	else: s.limb((.09, hy + .05, 0), (.11, .1, .0), .09, .058, "#2a2622", FABRIC, k=.02, **m); s.ball((.11, .05, .06), (.045, .045, .13), "#120e0c", SHELL, k=.01, **m)
	s.limb((0, hy, 0), ch - [0, .06, 0], .15, .16, coat, FABRIC, k=.03); s.ball(ch + [0, .05, 0], (.2, .13, .12), coat, FABRIC, k=.05)
	if not sit: s.limb((0, hy - .25, 0), (0, hy + .1, 0), .17, .15, coat, FABRIC, k=.03)
	nk = ch + [0, .17, .01]; s.limb(nk, nk + [0, .1, .02], .05, .048, SK, SKIN, k=.02); hd = nk + [0, .2, .03]; s.ball(hd, (.075, .1, .092), SK, SKIN, k=.02); s.ball(hd + [0, -.05, .03], (.05, .055, .055), SK, SKIN, k=.03); s.limb(hd + [0, .01, .085], hd + [0, -.02, .104], .009, .013, SK, SKIN, k=.01)
	s.ball(hd + [0, .025, -.022], (.084, .092, .086), HAIR, FUR, k=.004)
	if hat: s.tube(hd + [0, .055, 0], .15, .006, "#3a3128", FABRIC, k=.004, edge=.004, rot=(6, 0, 0)); s.ball(hd + [0, .105, -.005], (.092, .068, .105), "#3a3128", FABRIC, k=.01); s.ball(hd + [0, .185, 0], (.02, .035, .08), None, FABRIC, op=1, k=.03); s.box(hd + [0, .062, 0], (.2, .012, .2), .003, "#15100c", FABRIC, op=2, soft=.002, k=0)
	for x, (el, ha) in ((1, left), (-1, right)): a = ch + [x * .19, .08, 0]; el, ha = np.array(el, float) + [0, hy, 0], np.array(ha, float) + [0, hy, 0]; s.limb(a, el, .062, .05, coat, FABRIC, k=.03); s.limb(el, ha, .05, .036, coat, FABRIC, k=.015); d = (ha - el) / np.linalg.norm(ha - el); s.ball(ha + d * .05, (.035, .045, .035), SK, SKIN, k=.015)
	prop(s, hy); return s
def notes(s, y): s.box((-.05, y + .27, .36), (.06, .004, .09), .003, PAPER, SHELL, k=0, rot=(-35, 0, 0)); s.limb((.03, y + .30, .34), (.06, y + .40, .30), .004, .004, "#c9a02a", SHELL, k=0)
def camera(s, y): c = np.array([0, y + .73, .24]); s.box(c, (.075, .05, .035), .01, "#17130f", SHELL, k=0); s.tube(c + [0, 0, .06], .032, .035, "#0e0c0a", METAL, k=0, rot=(90, 0, 0)); s.limb(c + [.1, .0, 0], c + [.1, .12, 0], .012, .012, "#a7a29a", METAL, k=0); s.ball(c + [.1, .17, .0], (.055, .055, .022), "#d8d4ca", METAL, k=0); s.ball(c + [.1, .17, .035], .018, "#ffffff", GLASS, k=0)
def ask(s, y): s.limb((-.30, y + 1.02, .20), (-.31, y + 1.22, .21), .004, .004, "#c9a02a", SHELL, k=0); s.box((.13, y + .24, .34), (.06, .004, .09), .003, PAPER, SHELL, k=0, rot=(-35, 0, 0))
F = [("sit", person("#4a4238", True, ((-.24, .22, .12), (-.06, .26, .30)), ((.24, .22, .12), (.03, .29, .30)), notes, .02, True), (-.4, -.02, -.25), (.4, 1.45, .7)),
	("snap", person("#3a4148", True, ((-.27, .36, .16), (-.08, .68, .20)), ((.27, .36, .16), (.09, .68, .20)), camera), (-.45, -.02, -.25), (.45, 2.0, .5)),
	("ask", person("#6a2f28", False, ((-.30, .66, .08), (-.30, .95, .16)), ((.25, .24, .12), (.12, .26, .28)), ask), (-.45, -.02, -.25), (.45, 2.25, .5))]
parts = []
for n, s, lo, hi in F: v, f = s.mesh(lo, hi, .009, 1700); parts.append((n, s, v, f))
R = finish(parts, 1024, "press", OUT, reach=.02, fine=.001); bpy.ops.wm.read_factory_settings(use_empty=True); mt = bpy.data.materials.new("press")
import shutil; [shutil.copy("%s/press_%s.png" % (OUT, k), "%s/models/press_%s.png" % (GAME, k)) for k in ("col", "nor", "orm")]
for n, v, f, uv, nn, _ in R:
	B = lambda p: (p[0], -p[2], p[1]); me = bpy.data.meshes.new(n); me.from_pydata([B(p) for p in v], [], f.tolist()); me.uv_layers.new(name="UVMap"); li = np.zeros(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", li); u = uv[li].copy(); u[:, 1] = 1 - u[:, 1]; me.uv_layers[0].data.foreach_set("uv", u.reshape(-1)); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.normals_split_custom_set_from_vertices([B(q) for q in nn]); me.materials.append(mt); bpy.context.scene.collection.objects.link(bpy.data.objects.new(n, me))
bpy.ops.export_scene.gltf(filepath=GAME + "/models/press.glb", export_format="GLB", export_yup=True, export_tangents=True, export_image_format="NONE", export_animations=False); print("press", [(p[0], len(p[2])) for p in R])
