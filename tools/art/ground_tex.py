"""Packs scanned surfaces for the ground shader: normal in red and green, light and dark in blue, roughness in alpha.
python ground_tex.py TEX_DIR GAME_DIR"""
import cv2, numpy as np, sys, os
SRC, GAME = sys.argv[1:3]
for out, name, px in (("cloth", "velour_velvet", 1024), ("wood", "wood_floor_worn", 1024), ("pad", "fabric_leather_02", 1024), ("weave", "rough_linen", 1024), ("dust", "moon_dusted_05", 2048), ("ripple", "moon_dusted_02", 2048), ("gravel", "red_laterite_soil_stones", 2048), ("rock", "rock_face_03", 2048), ("strata", "cliff_side", 2048), ("plate", "metal_plate_02", 2048), ("tread", "metal_plate", 1024), ("panel", "blue_metal_plate", 2048), ("rubber", "rubber_tiles", 1024), ("rust", "rusty_metal_04", 2048), ("grate", "metal_grate_rusty", 1024), ("pvc", "weathered_pvc_tank", 2048), ("rib", "painted_metal_shutter", 2048)):
	if os.path.exists("%s/textures/g_%s.png" % (GAME, out)) and "--all" not in sys.argv: continue
	d = cv2.imread("%s/%s_diff.jpg" % (SRC, name)).astype(np.float32); n = cv2.imread("%s/%s_nor_gl.jpg" % (SRC, name)); a = cv2.imread("%s/%s_arm.jpg" % (SRC, name))
	l = cv2.cvtColor(d / 255, cv2.COLOR_BGR2GRAY); l = l / np.maximum(cv2.resize(cv2.GaussianBlur(cv2.resize(l, (128, 128), interpolation=cv2.INTER_AREA), (0, 0), 25, borderType=cv2.BORDER_REFLECT), l.shape[::-1]), .02); l *= .35 + .65 * a[..., 2] / 255.0; l = np.clip((l / l.mean() - 1) * 1.15 * .5 + .5, 0, 1)
	im = np.dstack([l * 255, n[..., 1], n[..., 2], a[..., 1]]).astype(np.uint8); cv2.imwrite("%s/textures/g_%s.png" % (GAME, out), cv2.resize(im, (px, px), interpolation=cv2.INTER_AREA))
# a boot print: an old sole with bars and a heel, pressed into dust. Normal in rg, depth in b, how much of it there is in a
S = 512; y, x = (np.mgrid[0:S, 0:S] / S * 2 - 1) * 1.20; rng = np.random.default_rng(1)
sm = lambda a, b, t: (lambda u: u * u * (3 - 2 * u))(np.clip((t - a) / (b - a), 0, 1))
def sole(x, y):
	"""How far inside a boot this is: a round toe, a waist, a round heel, and a bit of a curve to it."""
	x = x - .045 * np.sin((y + .2) * 1.7); toe = .335 - np.hypot(x, np.maximum(0, np.abs(y + .33) - .20)); heel = .265 - np.hypot(x * 1.02, np.maximum(0, np.abs(y - .56) - .05)); waist = np.where(np.abs(y - .15) < .40, .215 - np.abs(x), -9)
	k = .05; d = np.logaddexp(np.logaddexp(toe / k, heel / k), waist / k) * k; return d
soft = lambda sc, amp: (lambda q: q / q.std() * amp)(cv2.GaussianBlur(rng.normal(0, 1, (S, S)), (0, 0), sc))
s = sole(x, y) + soft(9, .010) + soft(3, .004); ins = sm(-.035, .045, s)
lug = np.clip(np.sin(y * 40 + np.abs(x) * 9) * 1.6 + .1, 0, 1) * sm(.05, .09, s) * (1 - np.exp(-((y - .20) / .07) ** 4)); rim = np.exp(-((s + .055) / .045) ** 2) * (.7 + soft(22, .35))
h = -ins * .80 - lug * .30 + rim * .30 + soft(2.2, .035) * (1 - ins * .5); h = cv2.GaussianBlur(h.astype(np.float64), (0, 0), 1.8)
gy, gx = np.gradient(h); k = 11; nx, ny = -gx * k, gy * k; l = np.sqrt(nx ** 2 + ny ** 2 + 1); a = sm(-.15, .02, s + soft(14, .02))
cv2.imwrite(GAME + "/textures/print.png", (np.dstack([np.clip(-h * .8, 0, 1), ny / l * .5 + .5, nx / l * .5 + .5, a]) * 255).astype(np.uint8))
# noise for large-scale colour: three octaves in three channels, seamless
r = np.zeros((512, 512, 3), np.float32)
for c, sc in enumerate((60, 24, 9)):
	q = cv2.GaussianBlur(np.tile(rng.normal(0, 1, (512, 512)).astype(np.float32), (3, 3)), (0, 0), sc)[512:1024, 512:1024]; r[..., c] = np.clip(q / q.std() * .2 + .5, 0, 1)
cv2.imwrite(GAME + "/textures/macro.png", (r * 255).astype(np.uint8))
