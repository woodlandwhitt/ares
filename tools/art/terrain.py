"""The ground of chapter 2: a crash trench, a crack to jump, a ridge, and a basin with something in it. x east, z south, metres.
python terrain.py GAME_DIR      -> models/mars_ground.glb, data/mars_height.bin, data/mars.json"""
import numpy as np, ctypes, sys, json, struct, os
from scipy.ndimage import gaussian_filter, map_coordinates
GAME = sys.argv[1]; N, CELL = 1024, .5; X0, Z0 = -256.0, -352.0          # the near map: 512 m on a side
rng = np.random.default_rng(7); L = ctypes.CDLL("/tmp/terrain.so"); P = lambda a: a.ctypes.data_as(ctypes.c_void_p)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
perm = rng.permutation(4096); val = rng.random(4096)
def vn(x, z, s=0):
	i, j = np.floor(x).astype(int), np.floor(z).astype(int); a, b = x - i, z - j; a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b); h = lambda p, q: val[(perm[(p + s * 57) & 4095] + q * 131 + s) & 4095]
	return (h(i, j) * (1 - a) + h(i + 1, j) * a) * (1 - b) + (h(i, j + 1) * (1 - a) + h(i + 1, j + 1) * a) * b
def fbm(x, z, o=5, s=0, g=.5):
	r, a, t, f = 0, 1.0, 0, 1.0
	for k in range(o): r = r + a * vn(x * f, z * f, s + k); t += a; a *= g; f *= 2.03
	return r / t
# where people walk: the ship, the ridge, and down to the old wreck
PATH = np.array([[0, 60], [0, 0], [-6, -30], [-14, -62], [-4, -98], [-10, -132], [-18, -168], [-24, -205], [-26, -262]], float)
def near(x, z, P_=PATH):
	d = np.full(np.shape(x), 1e9); u = np.zeros(np.shape(x)); acc = 0
	for a, b in zip(P_[:-1], P_[1:]):
		v = b - a; l = np.hypot(*v); t = np.clip(((x - a[0]) * v[0] + (z - a[1]) * v[1]) / l ** 2, 0, 1); q = np.hypot(x - a[0] - t * v[0], z - a[1] - t * v[1]); u = np.where(q < d, acc + t * l, u); d = np.minimum(d, q); acc += l
	return d, u
def terrace(h, step, k=.72): f = h / step; i = np.floor(f); t = f - i; return (i + ss(.5 - (1 - k) * .5, .5 + (1 - k) * .5, t)) * step
def big(x, z):
	"""The country: rolling dust, then mesas out to the horizon."""
	d, u = near(x, z); r = np.hypot(x, z + 120)
	h = (fbm(x / 95, z / 95, 5, 1) - .5) * 9 + (fbm(x / 26, z / 26, 4, 9) - .5) * 1.8 + np.sin((x * .8 + z * .35) / 5.2 + fbm(x / 40, z / 40, 3, 5) * 7) * .10
	wall = ss(30, 78, d + (fbm(x / 34, z / 34, 4, 3) - .5) * 34) * ss(75, -40, z) * ss(-330, -215, z); cl = wall * (17 + 15 * fbm(x / 60, z / 60, 3, 21)); h = h + cl * .45 + terrace(cl + fbm(x / 9, z / 9, 3, 31) * 2.2, 5.2) * .55
	m = fbm(x / 900, z / 900, 5, 41); far = ss(330, 900, r); mesa = ss(.53, .585, m) * (120 + 160 * fbm(x / 1500, z / 1500, 2, 47)) + ss(.42, .56, m) * 30; mesa = terrace(mesa + fbm(x / 120, z / 120, 4, 51) * 26, 34, .6) * .7 + mesa * .3
	return h + far * mesa + far * (fbm(x / 240, z / 240, 4, 61) - .5) * 40
def carve(x, z, h):
	d, u = near(x, z); calm = ss(17, 5, d); h = h * (1 - .55 * calm) + calm * .55 * (fbm(x / 70, z / 70, 2, 71) - .5) * 5
	# the ground climbs to the ridge, then falls away into a basin
	up = ss(-55, -140, z); down = ss(-143, -205, z); w = ss(120, 40, np.abs(x + 12)); h = h + w * (up * 13.5 - down * 30) + (1 - w) * (up * 9 - down * 10)
	crest = np.exp(-((z + 141 + (fbm(x / 20, z / 20, 3, 81) - .5) * 9) / 4.6) ** 2) * ss(4.5, 13, np.abs(x + 11.5)) * ss(70, 30, np.abs(x + 11)) * 3.2; h = h + crest
	bas = np.hypot((x + 26) / 1.35, z + 250); h = h * (1 - .8 * ss(70, 34, bas)) + ss(70, 34, bas) * .8 * -19.5
	# the trench the ship dug, and what it threw up on either side
	t = ss(118, 92, z) * ss(3.4, 9, z); c = np.sin(z / 23) * 1.5; q = np.abs(x - c) + (fbm(x / 4, z / 4, 3, 91) - .5) * 2.4; h = h + t * (-2.5 * ss(5.6, 1.4, q) + 1.7 * np.exp(-((q - 7.4) / 1.9) ** 2)); n_ = np.hypot(x, z - 1.5); h = h + 2.0 * np.exp(-((n_ - 7.5) / 1.8) ** 2) * ss(-.2, .7, (-z + 1.5) / np.maximum(n_, .1)) * ss(.96, .8, np.abs(x) / np.maximum(n_, .1)) * .55
	# the crack: too wide to walk, not too wide to jump
	cx = 27 + np.sin(z / 11) * 1.8 + (fbm(z / 5 + 3, z * 0 + 2, 3, 95) - .5) * 1.6; wide = 2.95 * ss(-66, -44, z) * ss(8, -8, z); g = np.abs(x - cx); h = h - 8.5 * ss(wide, wide - .75, g) * (wide > .6)
	pad = ss(9, 4, np.hypot(x - 34, z + 27)); lip = ss(6.5, 3, np.abs(x - 23.0)) * ss(12, 6, np.abs(z + 27)); base = -.4; k = np.maximum(pad, lip) * (g > wide * .9); h = h * (1 - k) + base * k
	return h
xs = X0 + np.arange(N) * CELL; zs = Z0 + np.arange(N) * CELL; X, Z = np.meshgrid(xs, zs); H = big(X, Z).astype(np.float32); H0 = H.copy()
L.erode(P(H), N, 260000, 11, ctypes.c_float(2.2), ctypes.c_float(.28), ctypes.c_float(.22)); H = gaussian_filter(H, .55); edge = ss(0, 40, np.minimum.reduce([X - xs[0], xs[-1] - X, Z - zs[0], zs[-1] - Z])); H = (H0 + (H - H0) * edge).astype(np.float32); H = carve(X, Z, H).astype(np.float32)
S = np.zeros_like(H); L.sky(P(np.ascontiguousarray(H)), N, ctypes.c_float(CELL), P(S)); gz, gx = np.gradient(H, CELL); slope = np.hypot(gx, gz); lap = gaussian_filter(H, 3) - H
def at(x, z, A=None):
	A = H if A is None else A; x, z = np.asarray(x, float), np.asarray(z, float); r = map_coordinates(A, [np.atleast_1d((z - Z0) / CELL), np.atleast_1d((x - X0) / CELL)], order=1, mode="nearest"); return r if x.ndim else float(r[0])
def height(x, z):
	ins = (x > xs[0] + .1) & (x < xs[-1] - .1) & (z > zs[0] + .1) & (z < zs[-1] - .1); return np.where(ins, at(x, z), carve(x, z, big(x, z)))
tr = ss(118, 92, Z) * ss(3.4, 9, Z); q = np.abs(X - np.sin(Z / 23) * 1.5); SC = np.maximum(tr * ss(6.5, 2, q) * .8, ss(13, 4, np.hypot(X, Z - 1)) * .9); SC = np.maximum(SC, ss(46, 14, np.hypot((X + 26) / 1.6, Z + 252)) * .75)
def paint(x, z):
	s = at(x, z, slope); rock = ss(.62, 1.15, s + (fbm(x / 6, z / 6, 3, 101) - .5) * .5); gr = ss(.46, .68, fbm(x / 13, z / 13, 4, 111) + at(x, z, lap) * .25 + ss(.2, .6, s) * .15); a = np.clip(at(x, z, S) ** 1.6 * 1.12, .12, 1); return np.stack([rock, gr, a, at(x, z, SC)], -1)
verts, cols, idx, chunks = [], [], [], []
def tile(x0, z0, size, step, skirt=1.2, farv=False):
	n = int(round(size / step)) + 1; x, z = np.meshgrid(x0 + np.arange(n) * step, z0 + np.arange(n) * step); h = height(x.ravel(), z.ravel()).reshape(n, n); e = step * .5
	nx = (height((x - e).ravel(), z.ravel()) - height((x + e).ravel(), z.ravel())).reshape(n, n) / (2 * e); nz = (height(x.ravel(), (z - e).ravel()) - height(x.ravel(), (z + e).ravel())).reshape(n, n) / (2 * e); nn = np.stack([nx, np.ones_like(nx), nz], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
	c = paint(x.ravel(), z.ravel()) if not farv else np.stack([ss(.45, .9, np.hypot(nx, nz)).ravel(), np.full(n * n, .3), np.full(n * n, .95), np.zeros(n * n)], -1)
	v = np.stack([x, h, z], -1).reshape(-1, 3); nn = nn.reshape(-1, 3); i = np.arange(n * n).reshape(n, n); a, b, c_, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel()
	alt = ((np.add.outer(np.arange(n - 1), np.arange(n - 1)) & 1) == 0).ravel()[:, None]; f = np.concatenate([np.where(alt, np.stack([a, b, d], 1), np.stack([a, b, c_], 1)), np.where(alt, np.stack([a, d, c_], 1), np.stack([b, d, c_], 1))])
	f = f[:, ::-1]; sk, sf, off = [], [], len(v)
	for ring in (i[0, :], i[-1, ::-1], i[::-1, 0], i[:, -1]):
		m = len(ring); sk.append(ring); p = off + np.arange(m); off += m; a1, a2 = np.stack([ring[:-1], p[:-1], ring[1:]], 1), np.stack([ring[1:], p[:-1], p[1:]], 1); sf += [a1, a2, a1[:, ::-1], a2[:, ::-1]]
	r = np.concatenate(sk); return np.concatenate([v, v[r] - [0, skirt, 0]]), np.concatenate([nn, nn[r]]), np.concatenate([c, c[r]]), np.concatenate([f] + sf)
groups = {}
def put(key, t): groups.setdefault(key, []).append(t)
T = 32
for j in range(N * CELL // T if False else 16):
	for i in range(16):
		x0, z0 = X0 + i * T, Z0 + j * T; gxs, gzs = np.meshgrid(np.linspace(x0, x0 + T, 5), np.linspace(z0, z0 + T, 5)); d = near(gxs, gzs)[0].min(); d = min(d, np.hypot(np.maximum(np.maximum(x0 - 34, 34 - x0 - T), 0), np.maximum(np.maximum(z0 + 27, -27 - z0 - T), 0)))
		step = .5 if d < 9 and z0 > -200 else (1 if d < 34 else (2 if d < 90 else 4)); put(("n", x0, z0) if step < 1 else ("m%g" % step, int(i // (2 if step == 1 else 4)), int(j // (2 if step == 1 else 4))), tile(min(x0, 224), min(z0, 128), T, step, .7 + step * 1.1) if x0 + T < X0 + 511.9 and z0 + T < Z0 + 511.9 else tile(x0, z0, T, step, .7 + step * 1.1))
for R, size, step in ((512, 128, 8), (1536, 512, 32), (6144, 1536, 96)):
	cx, cz = X0 + 256, Z0 + 256; inner = {512: 256, 1536: 512, 6144: 1536}[R]; k = int(2 * R / size)
	for j in range(k):
		for i in range(k):
			x0, z0 = cx - R + i * size, cz - R + j * size
			if abs(x0 + size / 2 - cx) < inner and abs(z0 + size / 2 - cz) < inner: continue
			put(("f%d" % R, i * 2 // k, j * 2 // k), tile(x0, z0, size, step, step * 1.6, True))
# one glTF, a mesh for each group
bin_, views, acc, meshes, nodes = b"", [], [], [], []
def add(a, kind, target, comp, mm=False):
	global bin_
	while len(bin_) % 4: bin_ += b"\0"
	views.append({"buffer": 0, "byteOffset": len(bin_), "byteLength": a.nbytes, "target": target}); bin_ += a.tobytes(); d = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a) if a.ndim > 1 else a.size, "type": kind}
	if mm: d["min"], d["max"] = [float(q) for q in a.min(0)], [float(q) for q in a.max(0)]
	if comp == 5121: d["normalized"] = True
	acc.append(d); return len(acc) - 1
tris = 0
for key, ts in groups.items():
	v, n, c, f, o = [], [], [], [], 0
	for a, b, cc, ff in ts: v.append(a); n.append(b); c.append(cc); f.append(ff + o); o += len(a)
	v, n, c, f = np.concatenate(v), np.concatenate(n), np.concatenate(c), np.concatenate(f); mid = np.round((v.min(0) + v.max(0)) / 2); tris += len(f)
	pr = {"attributes": {"POSITION": add((v - mid).astype(np.float32), "VEC3", 34962, 5126, True), "NORMAL": add(n.astype(np.float32), "VEC3", 34962, 5126), "COLOR_0": add((np.clip(c, 0, 1) * 255).astype(np.uint8), "VEC4", 34962, 5121)}, "indices": add(f[:, ::1].astype(np.uint32).ravel(), "SCALAR", 34963, 5125), "material": 0}
	meshes.append({"name": "_".join(map(str, key)).replace(".", "p"), "primitives": [pr]}); nodes.append({"mesh": len(meshes) - 1, "name": meshes[-1]["name"], "translation": [float(q) for q in mid]})
j = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "materials": [{"name": "ground"}], "buffers": [{"byteLength": len(bin_)}], "bufferViews": views, "accessors": acc}).encode()
while len(j) % 4: j += b" "
while len(bin_) % 4: bin_ += b"\0"
open(GAME + "/models/mars_ground.glb", "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(bin_)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(bin_), 0x004E4942) + bin_)
H[::2, ::2].astype(np.float32).tofile(GAME + "/data/mars_height.bin")       # a metre between posts, for feet
# rocks: where they lie, how big, which way
rocks = {}
def scatter(kind, n, size, where, sink=.0, flat=.5):
	out = []
	while len(out) < n:
		x, z = where(rng); s = np.exp(rng.normal(0, .38)) * size
		if abs(at(x, z, slope)) > flat * 2 or near(x, z)[0] < max(1.2, s * 1.3) or (abs(x - 27) < 5 and -66 < z < 10) or np.hypot(x, z) < 7 + s or np.hypot(x - 34, z + 27) < 3 or np.hypot(x + 21, z + 17) < 11 or np.hypot(x + 9, z + 5) < 5 or (np.hypot((x + 26) / 2.4, z + 252) < 22): continue
		out.append([round(float(q), 3) for q in (x, at(x, z) - s * sink, z, rng.uniform(0, 6.28), rng.uniform(-.25, .25), rng.uniform(-.25, .25), s * rng.uniform(.8, 1.2), s * rng.uniform(.7, 1.1), s)])
	rocks.setdefault(kind, []).extend(out)
def beside(w):
	def f(r):
		i = r.integers(0, len(PATH) - 1); t = r.random(); p = PATH[i] * (1 - t) + PATH[i + 1] * t; return p[0] + r.normal(0, w), p[1] + r.normal(0, w * .6)
	return f
for k in ("stone_a", "stone_b", "stone_c"): scatter(k, 900, .11, beside(17), .1, 1.2)
for k in ("stone_a", "stone_b", "stone_c"): scatter(k, 170, .3, beside(26), .1, 1.0)
for k in ("rock_a", "rock_b", "rock_c"): scatter(k, 60, .62, beside(30), .12, .9)
for k in ("boulder_a", "boulder_b", "boulder_c", "boulder_d"): scatter(k, 11, 1.25, beside(34), .15, .8)
scatter("spire", 8, 1.6, beside(38), .15, .8)
prints, side = [], 1; way = np.array([[-5, -8], [-9, -24], [-15, -44], [-15, -66], [-7, -92], [-7, -118], [-11, -140], [-17, -160]], float)
seg = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(way, axis=0).T))]); s = 0.0
while s < seg[-1]:
	x, z = np.interp(s, seg, way[:, 0]) + np.sin(s / 7) * .5, np.interp(s, seg, way[:, 1]); x2, z2 = np.interp(s + .5, seg, way[:, 0]) + np.sin((s + .5) / 7) * .5, np.interp(s + .5, seg, way[:, 1]); a = np.arctan2(-(x2 - x), -(z2 - z)); prints.append([round(float(q), 3) for q in (x + np.cos(a) * .15 * side, z - np.sin(a) * .15 * side, a + rng.normal(0, .05) - side * .09)]); side = -side; s += .78 + rng.normal(0, .05)
json.dump({"x0": X0, "z0": Z0, "n": N // 2, "cell": CELL * 2, "rocks": rocks, "prints": prints}, open(GAME + "/data/mars.json", "w"))
print("triangles", tris, "groups", len(groups), "heights", {k: round(float(at(*v)), 2) for k, v in dict(ship=(0, 0), lip=(23, -27), pad=(34, -27), crack=(27.5, -27), ridge=(-11, -140), basin=(-26, -250), boulders=(-21, -16), mast=(-8, -4)).items()})
import cv2; g = np.clip((H - H.min()) / 60, 0, 1); lit = np.clip((-gx * .7 + .5 * gz * 0 + .45) / np.sqrt(1 + slope ** 2), 0, 1); im = (np.stack([lit * .5, lit * .65, lit], -1) * (.5 + .5 * S[..., None]) * 255).astype(np.uint8); cv2.imwrite("/tmp/terrain.jpg", im)
