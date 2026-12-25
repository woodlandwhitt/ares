"""Fur, close up: forty thousand hairs laid over one another, seamless. python fur.py GAME_DIR -> textures/g_fur.png (normal in r and g, light and dark in b, roughness in a)"""
import cv2, numpy as np, sys
S = 1024; rng = np.random.default_rng(7); K = 2 * np.pi / S
ph = rng.uniform(0, 2 * np.pi, 8)
def way(x, y): return .55 * np.sin(K * x + ph[0]) + .5 * np.sin(K * 2 * y + ph[1]) + .35 * np.sin(K * (3 * x + 2 * y) + ph[2]) + .25 * np.sin(K * (5 * y - 2 * x) + ph[3]) + np.pi / 2
Z = np.zeros((S, S), np.float32); T = np.zeros((S, S), np.float32)
for n in range(42000):
	x, y = rng.uniform(0, S, 2); a = way(x, y) + rng.normal(0, .22); L = rng.uniform(26, 62); bend = rng.normal(0, .35); z = n / 42000 * .75 + rng.uniform(0, .25); w = rng.uniform(1.0, 2.3); tone = rng.uniform(.30, 1.0); m = 9; px, py = x, y
	for i in range(m):
		qx, qy = px + np.cos(a) * L / m, py + np.sin(a) * L / m; a += bend / m; th = max(1, int(round(w * (1 - i / m * .7)))); v = z + .16 * (1 - i / m)
		for ox in ((0, -S) if max(px, qx) > S - 4 else ((0, S) if min(px, qx) < 4 else (0,))):
			for oy in ((0, -S) if max(py, qy) > S - 4 else ((0, S) if min(py, qy) < 4 else (0,))):
				p, q = (int((px + ox) * 16), int((py + oy) * 16)), (int((qx + ox) * 16), int((qy + oy) * 16)); cv2.line(Z, p, q, float(v), th, cv2.LINE_AA, 4); cv2.line(T, p, q, float(tone * (.65 + .35 * i / m)), th, cv2.LINE_AA, 4)
		px, py = qx, qy
b = lambda a, s: cv2.GaussianBlur(np.tile(a, (3, 3)), (0, 0), s)[S:2 * S, S:2 * S]
h = b(Z, .7); gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)); k = 4.0; nx, ny = -gx * k, gy * k; l = np.sqrt(nx ** 2 + ny ** 2 + 1)
c = b(T, .6); c = c - b(c, 40); o = h - b(h, 9); t = np.clip(.5 + c * .75 + o * .9, 0, 1); r = np.clip(.62 - c * .35, 0, 1)
cv2.imwrite(sys.argv[1] + "/textures/g_fur.png", (np.dstack([t, ny / l * .5 + .5, nx / l * .5 + .5, r]) * 255).astype(np.uint8)); print("fur", t.mean(), t.std())
