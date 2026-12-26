"""Pictures for the backyard: a handful of oak leaves, billowing smoke that repeats, and the turf. python yard_tex.py GAME_DIR TEX_DIR"""
import sys, math, numpy as np, cv2, random, shutil
GAME, TEX = sys.argv[1:3]; r = random.Random(4); S = 1024
im = np.zeros((S, S, 4), np.float32); im[..., :3] = (.10, .17, .10)
def leaf(cx, cy, a, l, col):
	pts = []; n = 60
	for s in (1, -1):
		for i in range(n + 1):
			t = i / n if s > 0 else 1 - i / n; w = l * .30 * math.sin(math.pi * min(1, t ** .85)) ** .7 * (1 + .34 * math.sin(t * math.pi * 7.0 + .6)) * (.55 + .75 * t); pts.append((t * l, s * w))
	c, q = math.cos(a), math.sin(a); P = np.array([[cx + x * c - y * q, cy + x * q + y * c] for x, y in pts]); lay = np.zeros((S, S), np.uint8); cv2.fillPoly(lay, [(P * 16).astype(np.int32)], 255, cv2.LINE_AA, 4); m = lay.astype(np.float32)[..., None] / 255
	yy, xx = np.mgrid[0:S, 0:S]; u = (xx - cx) * c + (yy - cy) * q; v = -(xx - cx) * q + (yy - cy) * c; sh = 1 + .16 * np.sin((u - np.abs(v) * 1.1) / l * 44) * (np.abs(v) > 2) - .24 * (np.abs(v) < 4) + .22 * np.sign(v); C = np.clip(np.array(col)[None, None] * sh[..., None], 0, 1)
	im[..., :3] = im[..., :3] * (1 - m) + C * m; im[..., 3:] = np.maximum(im[..., 3:], m)
	return P
for i in range(34):
	a = r.uniform(0, 6.28); d = r.uniform(0, .27) * S; cx, cy = S / 2 + math.cos(a) * d, S / 2 + math.sin(a) * d; g = r.uniform(.72, 1.15); leaf(cx, cy, a + r.uniform(-.7, .7), r.uniform(.17, .25) * S, (.10 * g, .33 * g, .20 * g * r.uniform(.7, 1.2)))
o = cv2.resize(im, (256, 256), interpolation=cv2.INTER_AREA); cv2.imwrite(GAME + "/textures/leaf_oak.png", (np.clip(o, 0, 1) * 255).astype(np.uint8))
# cauliflower, three sizes of it
N = 512; rng = np.random.default_rng(3)
def cells(k, seed):
	g = np.random.default_rng(seed).random((k, k, 2)); y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N * k; best = np.full((N, N), 9., np.float32); ix, iy = x.astype(int), y.astype(int)
	for dy in (-1, 0, 1):
		for dx in (-1, 0, 1): j, i = (iy + dy) % k, (ix + dx) % k; px, py = ix + dx + g[j, i, 0], iy + dy + g[j, i, 1]; best = np.minimum(best, (x - px) ** 2 + (y - py) ** 2)
	return np.clip(1 - np.sqrt(best) / 1.05, 0, 1)
def bil(k, s): a = cells(k, s) * .55 + cells(k * 2, s + 1) * .28 + cells(k * 4, s + 2) * .17; return (a - a.min()) / (a.max() - a.min())
cv2.imwrite(GAME + "/textures/g_billow.png", (np.dstack([bil(16, 9), bil(8, 5), bil(4, 1)]) * 255).astype(np.uint8))
d = cv2.imread(TEX + "/leafy_grass_diff.jpg"); cv2.imwrite(GAME + "/textures/turf.jpg", cv2.resize(d, (1024, 1024), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_JPEG_QUALITY, 88]); cv2.imwrite(GAME + "/textures/turf_n.jpg", cv2.resize(cv2.imread(TEX + "/leafy_grass_nor_gl.jpg"), (512, 512), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_JPEG_QUALITY, 90])
