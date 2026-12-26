"""Ares's hands as Ares sees them (x right, y up, -z ahead, the eye at the origin). python hands.py OUT_DIR GAME_DIR
radio: the right hand holding the handset. gauge: the left forearm and its needle. thumb: the thumbs-up. hold: a hand for carrying things."""
import sys, bpy, numpy as np
from sculpt import *
OUT, GAME = sys.argv[1:3]; ONLY = sys.argv[3].split(",") if len(sys.argv) > 3 else None
CLOTH, GLOVE, TIP, ORANGE, BRASS, CLAW, DARK = "#e6dac0", "#cabd9f", "#c98b34", "#dc5f22", "#b88a3e", "#efe4cc", "#2a2622"
V = lambda *a: np.array(a, float)
def sleeve(s, e, w, r0=.078, r1=.058, band=None):
	e, w = np.array(e, float), np.array(w, float); d = (w - e) / np.linalg.norm(w - e); s.limb(e, w - d * .03, r0, r1, CLOTH, FABRIC, k=.01)
	t = np.array([0, 0, 1.0]); x = np.cross(d, t); x /= np.linalg.norm(x); R = np.stack([x, d, np.cross(x, d)], 1)
	for i in range(3): s.add(3, w - d * (.05 + .028 * i), [r1 + .004 + i * .001, .0125, 1], CLOTH, FABRIC, k=.012, R=R)
	s.add(3, w - d * .022, [r1 - .002, .0105, 1], BRASS, METAL, k=.003, R=R); s.add(4, w - d * .15, [r1 * 2, .01, .002], band or ORANGE, FABRIC, op=2, soft=.003, k=0, R=R); return d, R
def finger(s, pts, r=.0145, claw=True, tip=None):
	pts = [np.array(p, float) for p in pts]
	for i, (a, b) in enumerate(zip(pts[:-1], pts[1:])): s.limb(a, b, r * (1.06 - .06 * i), r * (1.0 - .06 * i), (tip or TIP) if i == len(pts) - 2 else GLOVE, RUBBER, k=.006 if i else .012)
	for p in pts[1:-1]: s.ball(p, r * 1.08, GLOVE, RUBBER, k=.005)
	if claw: d = pts[-1] - pts[-2]; d /= np.linalg.norm(d); c = pts[-1] + d * r * .6; s.limb(c, c + d * .02 + V(0, -.006, 0), .0065, .0012, CLAW, SKIN, k=.0015)
def radio():
	s = Shape(); C = V(.175, -.155, -.45); w = C + V(.045, -.105, -.028); sleeve(s, (.36, -.56, -.08), w)
	s.limb(w + V(0, -.01, 0), C + V(.034, -.03, -.036), .046, .036, GLOVE, RUBBER, k=.02); s.box(C + V(.018, -.005, -.042), (.036, .05, .017), .015, GLOVE, RUBBER, k=.02)
	for i in range(4): y = .038 - i * .0265; finger(s, [C + V(.022, y, -.048), C + V(-.038, y, -.046), C + V(-.056, y - .002, -.016), C + V(-.043, y - .004, .012)])
	# the handset: a brick of cream enamel with one job
	h = Shape(); h.base = np.eye(4); h.base[:3, 3] = C; h.base[:3, :3] = euler((-8, 10, -4))
	h.box((0, .01, 0), (.039, .098, .021), .011, "#e9dcc0", SHELL, k=0); h.box((0, .01, .002), (.041, .012, .023), .004, ORANGE, SHELL, op=2, soft=.0015, k=0)
	h.box((0, .078, .021), (.028, .017, .004), .003, DARK, SHELL, k=.001); h.box((0, .078, .0245), (.024, .013, .002), .002, "#16382c", GLASS, k=.0005)
	for i in range(6): h.box((0, -.03 - i * .0085, .022), (.026, .0021, .003), .001, "#1b1714", RUBBER, op=1, k=.0006)
	h.tube((.0, .035, .023), .0165, .006, BRASS, METAL, k=.001, rot=(90, 0, 0)); h.tube((.0, .035, .029), .011, .004, "#2f2a26", RUBBER, k=.001, rot=(90, 0, 0)); h.box((.004, .042, .034), (.0012, .005, .0012), .0004, "#f2e6cc", SHELL, k=0)
	h.box((.041, .03, 0), (.005, .026, .011), .004, ORANGE, RUBBER, k=.001); h.tube((-.024, .112, -.004), .0085, .012, DARK, RUBBER, k=.001); h.limb((-.024, .118, -.004), (-.024, .245, -.004), .0055, .004, "#2a2622", RUBBER, k=.001); h.ball((-.024, .248, -.004), .0062, BRASS, METAL, k=.001)
	h.tube((.02, .11, -.002), .0085, .006, BRASS, METAL, k=.001)
	for x in (-.031, .031):
		for y in (-.077, .06): h.tube((x, y, .021), .0032, .002, "#8b8372", METAL, k=.0004, rot=(90, 0, 0))
	h.ball((-.03, -.06, .02), .016, "#8a4a2a", DUST, op=2, soft=.02, k=.35, pat=4, color2="#e9dcc0", ps=60); s.P += h.P
	finger(s, [C + V(.05, -.045, -.012), C + V(.057, .0, .012), C + V(.041, .034, .03)], .0165)
	return s, (.02, -.66, -.62), (.46, .13, .02)
def gauge():
	s = Shape(); e, w = V(-.47, -.50, -.13), V(-.13, -.235, -.43); d, R = sleeve(s, e, w); g = e + (w - e) * .56; n = -g / np.linalg.norm(g); n = n - d * (n @ d) * .8; n /= np.linalg.norm(n)
	x = np.cross(V(0, 1, 0), n); x /= np.linalg.norm(x); y = np.cross(n, x); G = np.stack([x, n, -y], 1); c = g + n * .066
	s.add(4, c, [.047, .017, .005], "#d8ccb0", SHELL, k=.006, R=G); s.add(3, c + n * .017, [.042, .005, 1], BRASS, METAL, k=.001, R=G); s.add(4, c + n * .016, [.039, .003, .001], "#f1e7cf", SHELL, k=0, R=G)
	for i in range(11):
		a = np.radians(-125 + 25 * i); p = c + n * .0195 + (x * np.sin(a) + y * np.cos(a)) * .032; s.ball(p, .0019 if i % 5 else .0031, "#c22f1c" if i < 3 else "#2a2622", SHELL, op=2, soft=.0008, k=0)
	for i in range(9): a = np.radians(-125 + 6 * i); s.ball(c + n * .019 + (x * np.sin(a) + y * np.cos(a)) * .026, .0026, "#c9402a", SHELL, op=2, soft=.001, k=0)
	for t in (.33, .8): s.add(3, e + (w - e) * t, [.068 - t * .008, .007, 3.0], "#5b4a38", FABRIC, k=.003, R=R)
	p = w + d * .055; up = V(-.35, .75, .5); up -= d * (up @ d); up /= np.linalg.norm(up); sd = np.cross(d, up); s.limb(w - d * .01, w + d * .05, .046, .044, GLOVE, RUBBER, k=.014); s.add(2, p + d * .025, [.022, .045, .042, .02], GLOVE, RUBBER, k=.02, R=np.stack([up, d, sd], 1))
	for i in range(4): o = p + d * .062 + sd * (.036 - .024 * i); finger(s, [o, o + d * .036 - up * .006, o + d * .058 - up * .028, o + d * .062 - up * .05])
	o = p + d * .005 + sd * .042; finger(s, [o, o + d * .032 + sd * .024 - up * .01, o + d * .062 + sd * .024 - up * .022], .0165); np.save("/tmp/needle.npy", np.stack([c + n * .0205, x, y, n])); return s, (-.62, -.62, -.66), (.06, -.06, -.02)
def thumb():
	s = Shape(); e, w = V(-.40, -.60, -.10), V(-.20, -.27, -.42); d, _ = sleeve(s, e, w); c = w + V(.02, .065, -.03); s.limb(w - d * .01, c + V(0, -.02, 0), .045, .042, GLOVE, RUBBER, k=.02); s.box(c, (.034, .046, .042), .022, GLOVE, RUBBER, k=.02)
	for i in range(4): y = c[1] + .031 - i * .0235; a = V(c[0] + .012, y, c[2] - .044); finger(s, [a, a + V(.046, 0, .004), a + V(.05, -.002, .036), a + V(.018, -.004, .052)], .0145)
	a = c + V(-.004, .034, .012); finger(s, [a, a + V(-.002, .042, .006), a + V(.004, .088, -.002)], .018); return s, (-.52, -.7, -.62), (.03, .0, .02)
def hold():
	s = Shape(); C = V(.17, -.2, -.44); w = C + V(.05, -.07, .02); sleeve(s, (.37, -.56, -.05), w); s.limb(w, C + V(.03, -.03, -.01), .045, .036, GLOVE, RUBBER, k=.02); s.box(C + V(.012, -.024, -.012), (.042, .013, .042), .012, GLOVE, RUBBER, k=.02)
	for i in range(4): z = -.042 + i * .025; finger(s, [C + V(-.01, -.026, z), C + V(-.055, -.026, z - .002), C + V(-.092, -.012, z - .004), C + V(-.096, .014, z - .004)])
	finger(s, [C + V(.045, -.02, .02), C + V(.07, .012, .008), C + V(.066, .042, -.006)], .0165); return s, (-.0, -.66, -.62), (.48, .0, .06)
TEAL, MOSS = "#2f7f7a", "#7d8f4e"
def zebra():
	"""Zebra's right hand, flat and open: for breakers, and for sweeping things aside."""
	s = Shape(); e, w = V(.37, -.50, -.02), V(.17, -.20, -.36); d, R = sleeve(s, e, w, .068, .05, TEAL); f = V(-.10, .22, -.97); f /= np.linalg.norm(f); sd = np.cross(f, V(0, 1, 0)); sd /= np.linalg.norm(sd); up = np.cross(sd, f); s.limb(w - d * .01, w + f * .035, .04, .036, GLOVE, RUBBER, k=.014); p = w + f * .072
	s.add(2, p, [.04, .017, .042, .016], GLOVE, RUBBER, k=.02, R=np.stack([sd, up, -f], 1))
	for i, l in enumerate((.92, 1.0, .95, .78)): o = p + f * .032 + sd * (-.031 + .0205 * i); q = sd * (-.012 + .009 * i); finger(s, [o, o + f * .034 * l + q * .6 + up * .003, o + f * .060 * l + q + up * .0, o + f * .083 * l + q * 1.3 - up * .007], .0118, False, TEAL)
	o = p - f * .025 - sd * .036; finger(s, [o, o - sd * .026 + f * .022 - up * .006, o - sd * .034 + f * .055 - up * .01], .0135, False, TEAL); return s, (-.02, -.62, -.62), (.46, .02, .04)
def giraffe():
	"""Kepler's: a long way from the shoulder, and in no hurry."""
	global TEAL; keep, TEAL = TEAL, "#d0705e"; s, lo, hi = zebra(); TEAL = keep; return s, lo, hi
def koala():
	"""Buttons's right hand, held up flat the way you'd put it on a window. Koalas have two thumbs. The glove has one and a half."""
	s = Shape(); K = "#5f7f8f"; e, w = V(.35, -.60, -.04), V(.165, -.255, -.365); d, R = sleeve(s, e, w, .066, .05, K); c = V(.135, -.165, -.405); s.limb(w - d * .01, c + V(.004, -.03, .006), .042, .036, GLOVE, RUBBER, k=.016); s.box(c, (.036, .040, .016), .018, GLOVE, RUBBER, k=.02, rot=(8, 0, 8))
	for i, (x, l) in enumerate(((-.024, .92), (.004, 1.0), (.031, .86))): o = c + V(x, .036, -.004); q = V(-.10 + .13 * i, 1, -.06); q /= np.linalg.norm(q); finger(s, [o, o + q * .034 * l, o + q * .060 * l + V(0, 0, -.004)], .0148, True, K)
	for y, l, a in ((.010, 1.0, .75), (-.022, .8, .30)): o = c + V(-.034, y, -.002); q = V(-1, a, -.05); q /= np.linalg.norm(q); finger(s, [o, o + q * .028 * l, o + q * .050 * l + V(0, .004, -.004)], .0145, True, K)
	return s, (-.02, -.68, -.50), (.44, -.02, .04)
def foam():
	"""Fourteen seasons old, half a metre tall, and pointing the right way. The wrist's at the origin."""
	s = Shape(); O, C_ = "#e0612a", "#ecdfc2"; s.tube((0, .05, 0), .098, .055, C_, FABRIC, k=.01, rot=(0, 0, 0)); s.tube((0, .085, 0), .102, .012, O, FABRIC, k=.004); s.box((0, .235, -.005), (.125, .125, .062), .05, O, FABRIC, k=.03)
	for i in range(4): y = .145 + .060 * i; s.limb((.105, y, .040), (-.075, y, .066), .036, .034, O, FABRIC, k=.006); s.limb((-.075, y, .066), (-.112, y, .030), .034, .032, O, FABRIC, k=.008)
	s.limb((-.045, .325, .012), (-.062, .43, .006), .052, .050, O, FABRIC, k=.02); s.limb((-.062, .43, .006), (-.040, .525, -.004), .050, .044, O, FABRIC, k=.012)
	s.box((-.036, .535, .036), (.026, .030, .012), .012, C_, FABRIC, op=2, soft=.004, k=0)
	for q in ((.09, .16, -.05), (-.05, .30, -.055), (.03, .47, .03)): s.ball(q, .05, "#a8431c", DUST, op=2, soft=.05, k=.3, pat=4, color2=O, ps=40)
	return s, (-.19, -.03, -.13), (.17, .60, .15)
def grip():
	"""Zebra's left hand on the edge of the binder: thumb in front, everything else behind."""
	s = Shape(); e, w = V(-.44, -.56, -.06), V(-.245, -.275, -.40); d, _ = sleeve(s, e, w, .068, .05, TEAL); c = V(-.215, -.21, -.452); s.limb(w - d * .01, c, .04, .034, GLOVE, RUBBER, k=.02); s.box(c, (.024, .038, .02), .016, GLOVE, RUBBER, k=.018, rot=(-20, 0, -28))
	for i in range(4): o = c + V(-.008 + .012 * i, .03 - .004 * i, -.012); finger(s, [o, o + V(.03, .030 - .014 * i, -.012), o + V(.062, .034 - .022 * i, -.010)], .0118, False, TEAL)
	o = c + V(.004, .008, .018); finger(s, [o, o + V(.028, .026, .012), o + V(.058, .040, .004)], .0135, False, TEAL); return s, (-.56, -.68, -.6), (-.08, -.09, .02)
def sloth():
	"""Gary's arm: the wrist at the origin, the rest of it going back a long way behind."""
	s = Shape(); e, w = V(.0, -.05, .82), V(0, 0, 0); d, R = sleeve(s, e, w, .078, .056, MOSS); s.limb(w + V(0, 0, .01), V(0, .0, -.05), .046, .042, GLOVE, RUBBER, k=.014); s.box((0, -.002, -.085), (.046, .024, .045), .022, GLOVE, RUBBER, k=.02)
	for i in range(5): s.add(3, V(0, -.018 - .0045 * i, .30 + .03 * i), [.064 + .002 * i, .014, 1], CLOTH, FABRIC, k=.012, R=R)
	for i in range(3):
		x = (i - 1) * .032; pts = [V(x, .004, -.12), V(x * 1.15, .010, -.158), V(x * 1.2, .0, -.186)]; finger(s, pts, .0165, False, MOSS); q = [V(x * 1.2, -.002, -.192), V(x * 1.22, -.014, -.232), V(x * 1.2, -.048, -.262), V(x * 1.15, -.088, -.268)]
		for k in range(3): s.limb(q[k], q[k + 1], .0098 - .0024 * k, .0098 - .0024 * (k + 1), CLAW, SKIN, k=.004)
	return s, (-.12, -.16, -.3), (.12, .12, .84)
def paw():
	"""Nibs's right hand, which is very small and has packed for this."""
	s = Shape(); K = "#c98a2e"; e, w = V(.25, -.34, -.02), V(.115, -.145, -.245); d, R = sleeve(s, e, w, .052, .036, K); f = V(-.16, .30, -.94); f /= np.linalg.norm(f); sd = np.cross(f, V(0, 1, 0)); sd /= np.linalg.norm(sd); up = np.cross(sd, f); s.limb(w - d * .01, w + f * .022, .03, .027, GLOVE, RUBBER, k=.012); p = w + f * .046; s.add(2, p, [.029, .015, .029, .014], GLOVE, RUBBER, k=.016, R=np.stack([sd, up, -f], 1))
	for i in range(3): o = p + f * .02 + sd * (-.019 + .019 * i); q = sd * (-.009 + .009 * i); finger(s, [o, o + f * .022 + q + up * .004, o + f * .040 + q * 1.6 - up * .002], .0105, True, K)
	o = p - f * .012 - sd * .026; finger(s, [o, o - sd * .015 + f * .014, o - sd * .018 + f * .034], .0112, True, K); return s, (-.02, -.44, -.42), (.33, .01, .03)
def wing():
	"""Reg's right hand: a glove cut for something that used to be for flying."""
	s = Shape(); K, F_, F2 = "#9c3f33", "#3a2f2b", "#5a4a42"; e, w = V(.40, -.52, -.02), V(.19, -.20, -.36); d, R = sleeve(s, e, w, .07, .048, K); f = V(-.14, .34, -.93); f /= np.linalg.norm(f); sd = np.cross(f, V(0, 1, 0)); sd /= np.linalg.norm(sd); up = np.cross(sd, f); s.limb(w - d * .01, w + f * .03, .04, .034, GLOVE, RUBBER, k=.014); p = w + f * .062; s.add(2, p, [.036, .016, .038, .015], GLOVE, RUBBER, k=.02, R=np.stack([sd, up, -f], 1))
	for i, l in enumerate((.95, 1.15, 1.1, .85)):
		o = p + f * .028 + sd * (-.028 + .0195 * i); q = sd * (-.022 + .017 * i); a, b, c = o, o + f * .046 * l + q * .8 + up * .006, o + f * .115 * l + q * 2.0 - up * .006; s.limb(a, b, .0115, .0100, GLOVE, RUBBER, k=.008); s.limb(b, c, .0095, .0030, F_, FUR, k=.004)
		dd = (c - b) / np.linalg.norm(c - b); X = np.cross(dd, up); X /= np.linalg.norm(X); m = (b + c) / 2 + dd * .012; s.add(0, m, [.0165, .0035, .046 * l, 1], F_, FUR, k=.004, R=np.stack([X, np.cross(dd, X) * -1, dd], 1)); s.add(0, m + dd * .02, [.010, .0045, .024 * l, 1], F2, FUR, op=2, soft=.004, k=0, R=np.stack([X, np.cross(dd, X) * -1, dd], 1))
	o = p - f * .02 - sd * .032; finger(s, [o, o - sd * .022 + f * .02, o - sd * .028 + f * .05], .0125, True, K); return s, (-.04, -.64, -.66), (.49, .04, .04)
def cub():
	"""Ares's right paw, a long time ago, working out which one's the thumb."""
	s = Shape(); G, G2, W = "#cf8a2c", "#b8701d", "#efdcb4"; fur = dict(mat=FUR, pat=3, ps=34, color2=G2); e, w = V(.255, -.40, -.05), V(.120, -.165, -.330); d = (w - e) / np.linalg.norm(w - e); s.limb(e, w, .058, .050, G, k=.01, **fur)
	x = np.cross(d, V(0, 0, 1.)); x /= np.linalg.norm(x); R = np.stack([x, d, np.cross(x, d)], 1); s.limb(e - d * .02, e + d * .085, .072, .076, "#f0e6cd", FABRIC, k=.004); s.add(3, e + d * .085, [.068, .010, 1], ORANGE, FABRIC, k=.003, R=R)
	c = w + V(-.012, .046, -.018); s.ball(c, (.047, .044, .046), G, k=.025, **fur); s.ball(c + V(-.012, -.004, .034), (.026, .024, .012), "#7a4a30", SKIN, k=.008)
	for i in range(3): y = .024 - i * .026; a = c + V(-.030, y, -.018); s.limb(a, a + V(-.022, -.002, .022), .0185, .0180, G, k=.008, **fur); s.limb(a + V(-.022, -.002, .022), a + V(-.004, -.003, .046), .0180, .0165, G, k=.008, **fur); s.ball(a + V(.004, -.003, .050), (.012, .011, .009), "#7a4a30", SKIN, k=.004)
	a = c + V(.004, .026, .006); s.limb(a, a + V(-.006, .034, .002), .0225, .0205, G, k=.012, **fur); s.limb(a + V(-.006, .034, .002), a + V(-.004, .062, -.004), .0205, .0185, G, k=.008, **fur); s.ball(a + V(-.006, .058, .012), (.013, .016, .009), "#7a4a30", SKIN, k=.005); s.limb(a + V(-.004, .074, -.010), a + V(-.004, .088, -.004), .0050, .0012, "#efe4cc", SKIN, k=.002)
	return s, (-.04, -.52, -.46), (.36, .02, .06)
bpy.ops.wm.read_factory_settings(use_empty=True)
for name, fn in (("cub", cub), ("paw", paw), ("wing", wing), ("radio", radio), ("gauge", gauge), ("thumb", thumb), ("hold", hold), ("zebra", zebra), ("grip", grip), ("sloth", sloth), ("giraffe", giraffe), ("koala", koala), ("foam", foam)):
	if ONLY and name not in ONLY: continue
	s, lo, hi = fn(); v, f = s.mesh(lo, hi, .0042 if name != "foam" else .0065, 9000 if name == "radio" else (5000 if name == "foam" else 6000)); (_, v, f, uv, n, _), = finish([(name, s, v, f)], 1024, "hand_" + name, OUT, reach=.01, fine=.0007)
	bpy.ops.wm.read_factory_settings(use_empty=True); B = lambda p: (p[0], -p[2], p[1]); me = bpy.data.meshes.new(name); me.from_pydata([B(p) for p in v], [], f.tolist()); me.uv_layers.new(name="UVMap"); li = np.zeros(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", li); u = uv[li].copy(); u[:, 1] = 1 - u[:, 1]; me.uv_layers[0].data.foreach_set("uv", u.reshape(-1)); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.normals_split_custom_set_from_vertices([B(q) for q in n])
	o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); bpy.ops.export_scene.gltf(filepath="%s/models/hand_%s.glb" % (GAME, name), export_format="GLB", export_yup=True, export_tangents=True, export_materials="NONE", export_animations=False); print("hand", name, len(f), flush=True)
import json
if not ONLY or "gauge" in ONLY: q = np.load("/tmp/needle.npy"); json.dump(q.tolist(), open(GAME + "/data/needle.json", "w"))
