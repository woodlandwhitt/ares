"""Packs scanned surfaces for the ground shader: normal in red and green, light and dark in blue, roughness in alpha.
python ground_tex.py TEX_DIR GAME_DIR"""
import cv2, numpy as np, sys, os
SRC, GAME = sys.argv[1:3]
for out, name, px in (("cloth", "velour_velvet", 512), ("wood", "wood_floor_worn", 1024), ("pad", "fabric_leather_02", 512), ("dust", "moon_dusted_05", 1024), ("ripple", "moon_dusted_02", 1024), ("gravel", "red_laterite_soil_stones", 1024), ("rock", "rock_face_03", 1024), ("strata", "cliff_side", 1024), ("plate", "metal_plate_02", 1024), ("tread", "metal_plate", 512), ("panel", "blue_metal_plate", 1024), ("rubber", "rubber_tiles", 512), ("rust", "rusty_metal_04", 1024), ("grate", "metal_grate_rusty", 512), ("pvc", "weathered_pvc_tank", 1024), ("rib", "painted_metal_shutter", 1024)):
	if os.path.exists("%s/textures/g_%s.png" % (GAME, out)) and "--all" not in sys.argv: continue
	d = cv2.imread("%s/%s_diff.jpg" % (SRC, name)).astype(np.float32); n = cv2.imread("%s/%s_nor_gl.jpg" % (SRC, name)); a = cv2.imread("%s/%s_arm.jpg" % (SRC, name))
	l = cv2.cvtColor(d / 255, cv2.COLOR_BGR2GRAY); l = l / np.maximum(cv2.resize(cv2.GaussianBlur(cv2.resize(l, (128, 128), interpolation=cv2.INTER_AREA), (0, 0), 25, borderType=cv2.BORDER_REFLECT), l.shape[::-1]), .02); l *= .35 + .65 * a[..., 2] / 255.0; l = np.clip((l / l.mean() - 1) * 1.15 * .5 + .5, 0, 1)
	im = np.dstack([l * 255, n[..., 1], n[..., 2], a[..., 1]]).astype(np.uint8); cv2.imwrite("%s/textures/g_%s.png" % (GAME, out), cv2.resize(im, (px, px), interpolation=cv2.INTER_AREA))
# a boot print: an old sole with bars and a heel, pressed into dust. Normal in rg, depth in b, how much of it there is in a
S = 512; y, x = np.mgrid[0:S, 0:S] / S * 2 - 1; y *= 1.0
def sole(x, y): w = .30 + .09 * np.cos((y + .35) * 2.6) - .05 * np.exp(-((y - .22) / .2) ** 2); return np.minimum(w - np.abs(x + .03 * np.sin(y * 2.4)), .86 - np.abs(y)) 
s = sole(x, y); ins = np.clip(s * 26, 0, 1); bars = np.clip(np.sin(y * 46) * 3 + .5, 0, 1) * np.clip((s - .055) * 40, 0, 1) * (np.abs(y - .22) > .09); rim = np.exp(-((s + .035) / .04) ** 2)
h = -ins * .75 - bars * .35 + rim * .42; rng = np.random.default_rng(1); q = cv2.GaussianBlur(rng.normal(0, 1, (S, S)), (0, 0), 7); h += q / q.std() * .05; h = cv2.GaussianBlur(h, (0, 0), 3.2)
gy, gx = np.gradient(h); k = 13; nx, ny = -gx * k, gy * k; l = np.sqrt(nx ** 2 + ny ** 2 + 1); a = np.clip((s + .15) * 9, 0, 1)
cv2.imwrite(GAME + "/textures/print.png", (np.dstack([np.clip(h * .5 + .75, 0, 1), ny / l * .5 + .5, nx / l * .5 + .5, a]) * 255).astype(np.uint8))
# noise for large-scale colour: three octaves in three channels, seamless
r = np.zeros((512, 512, 3), np.float32)
for c, sc in enumerate((60, 24, 9)):
	q = cv2.GaussianBlur(np.tile(rng.normal(0, 1, (512, 512)).astype(np.float32), (3, 3)), (0, 0), sc)[512:1024, 512:1024]; r[..., c] = np.clip(q / q.std() * .2 + .5, 0, 1)
cv2.imwrite(GAME + "/textures/macro.png", (r * 255).astype(np.uint8))
