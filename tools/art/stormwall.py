"""The front of a dust storm: a few thousand puffs piled on one another, big ones first and little ones sitting on those, the way they really heap up.
python stormwall.py GAME_DIR -> textures/g_storm.png   (red, green = which way it faces, blue = how far down between puffs, alpha = how thick)"""
import numpy as np, cv2, sys
W, H = 2048, 768; rng = np.random.default_rng(5)
def wave(x, seed):
	r = np.random.default_rng(seed); return sum(r.uniform(.5, 1) / k ** .8 * np.sin(2 * np.pi * (k * x / W + r.random())) for k in range(1, 12)) / 2.4
Z = np.full((H, W), -1e3, np.float32)
def puff(x, y, r, z0, k):
	R = int(r) + 1; y0, y1 = max(0, int(y) - R), min(H, int(y) + R + 1)
	if y1 <= y0: return
	xs = np.arange(int(x) - R, int(x) + R + 1); dx, dy = np.meshgrid(xs - x, np.arange(y0, y1) - y); q = r * r - dx * dx - (dy * 1.12) ** 2; z = np.where(q > 0, z0 + np.sqrt(np.maximum(q, 0)) * k, -1e3).astype(np.float32)
	ix = np.ix_(np.arange(y0, y1), xs % W); Z[ix] = np.maximum(Z[ix], z)
top = H * (.36 - .17 * wave(np.arange(W), 3))
for i in range(150):                                       # the body of it, leaning back as it goes up
	x = rng.uniform(0, W); r = rng.uniform(95, 165); y = rng.uniform(top[int(x)] + r * .9, H + 60); puff(x, y, r, (y / H) * 260 - 130, .85)
for n, lo, hi, sink, edge in ((420, 44, 92, .50, .55), (1300, 20, 46, .62, .5), (3600, 9, 22, .74, .4)):
	ys, xs = np.nonzero(Z > -500); G = cv2.morphologyEx((Z > -500).astype(np.uint8), cv2.MORPH_GRADIENT, np.ones((9, 9), np.uint8)); ey, ex = np.nonzero(G * (Z > -500)); done = Z.copy()
	for i in range(n):
		if rng.random() < edge * .35: j = rng.integers(len(ey)); y, x = ey[j], ex[j]
		else: j = rng.integers(len(ys)); y, x = ys[j], xs[j]
		r = rng.uniform(lo, hi); puff(x + rng.uniform(-3, 3), y + rng.uniform(-3, 3), r, done[y, x] - r * sink, .9)
on = (Z > -500).astype(np.float32)
def fbm(oct, seed):
	r = np.random.default_rng(seed); o = np.zeros((H, W), np.float32); a = 1
	for k in oct: g = r.random((H // k + 2, W // k), np.float32); g = np.concatenate([g[:, -1:], g, g[:, :2]], 1); o += a * cv2.resize(g, (int(g.shape[1] * k), int(g.shape[0] * k)), interpolation=cv2.INTER_CUBIC)[:H, k:k + W]; a *= .5
	return o / o.max()
pad = lambda a: np.concatenate([a[:, -200:], a, a[:, :200]], 1); blur = lambda a, s: cv2.GaussianBlur(pad(a), (0, 0), s, borderType=cv2.BORDER_REPLICATE)[:, 200:-200]
low = np.where(on > 0, Z, 0); w = blur(on, 5) + 1e-4; full = np.where(on > 0, Z, blur(low, 5) / w); full = blur(full, 2.6) * .72 + blur(full, 9) * .28
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); q1, q2 = fbm((128, 64, 32, 16, 8), 9) - .5, fbm((128, 64, 32, 16, 8), 10) - .5          # torn about a bit by the wind
f3 = np.concatenate([full] * 3, 1); full = cv2.remap(f3, xx + W + q1 * 70, yy + q2 * 60, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); o3 = np.concatenate([on] * 3, 1); on = cv2.remap(o3, xx + W + q1 * 70, yy + q2 * 60, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
full += (fbm((48, 24, 12), 12) - .5) * 24
gx = (np.roll(full, -1, 1) - np.roll(full, 1, 1)) * .5; gy = np.gradient(full, axis=0); n = np.dstack([-gx, gy, np.full_like(gx, 1.0)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
ao = np.zeros_like(full)
for s, k in ((7, .030), (22, .020), (60, .012)): ao += np.clip((full - blur(full, s)) * k, -.4, .3)
ao = np.clip(.62 + ao, 0, 1); a = blur(on, 6); a = np.clip((a - .30 + (fbm((64, 32, 16, 8, 4), 21) - .5) * .5) * 1.6, 0, 1); a = np.maximum(a, np.clip(blur(on, 14) * 3.4 - 2.2, 0, 1))
im = np.dstack([ao, n[..., 1] * .5 + .5, n[..., 0] * .5 + .5, a]); cv2.imwrite(sys.argv[1] + "/textures/g_storm.png", (im * 255).round().astype(np.uint8)); print("storm", on.mean())
