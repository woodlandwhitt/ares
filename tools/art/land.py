"""What every landscape here is made with: noise, erosion, and turning a height map into tiles, rocks and boot prints. (terrain.py came first and keeps its own copy.)"""
import numpy as np, ctypes, json, struct, os, subprocess
from scipy.ndimage import gaussian_filter, map_coordinates
HERE = os.path.dirname(os.path.abspath(__file__))
if not os.path.exists("/tmp/terrain.so"): subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC", "-o", "/tmp/terrain.so", HERE + "/terrain.c", "-lm"], check=True)
C = ctypes.CDLL("/tmp/terrain.so"); PT = lambda a: a.ctypes.data_as(ctypes.c_void_p)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
_r = np.random.default_rng(7); perm = _r.permutation(4096); val = _r.random(4096)          # the same country as terrain.py's
def vn(x, z, s=0):
	i, j = np.floor(x).astype(int), np.floor(z).astype(int); a, b = x - i, z - j; a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b); h = lambda p, q: val[(perm[(p + s * 57) & 4095] + q * 131 + s) & 4095]
	return (h(i, j) * (1 - a) + h(i + 1, j) * a) * (1 - b) + (h(i, j + 1) * (1 - a) + h(i + 1, j + 1) * a) * b
def fbm(x, z, o=5, s=0, g=.5):
	r, a, t, f = 0, 1.0, 0, 1.0
	for k in range(o): r = r + a * vn(x * f, z * f, s + k); t += a; a *= g; f *= 2.03
	return r / t
def terrace(h, step, k=.72): f = h / step; i = np.floor(f); t = f - i; return (i + ss(.5 - (1 - k) * .5, .5 + (1 - k) * .5, t)) * step
def near(x, z, P):
	"""How far from a line, and how far along it."""
	d = np.full(np.shape(x), 1e9); u = np.zeros(np.shape(x)); acc = 0
	for a, b in zip(P[:-1], P[1:]):
		v = b - a; l = np.hypot(*v); t = np.clip(((x - a[0]) * v[0] + (z - a[1]) * v[1]) / l ** 2, 0, 1); q = np.hypot(x - a[0] - t * v[0], z - a[1] - t * v[1]); u = np.where(q < d, acc + t * l, u); d = np.minimum(d, q); acc += l
	return d, u
def along(P): return np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
class Land:
	def __init__(self, x0, z0, big, carve, walk, scorch=None, drops=260000, N=1024, cell=.5):
		"""walk(x, z) -> metres from anywhere a person goes. The near map is 512 m on a side; big and carve go on to the horizon."""
		self.x0, self.z0, self.N, self.cell, self.big, self.carve, self.walk = x0, z0, N, cell, big, carve, walk
		xs, zs = x0 + np.arange(N) * cell, z0 + np.arange(N) * cell; X, Z = np.meshgrid(xs, zs); H = big(X, Z).astype(np.float32); H0 = H.copy()
		C.erode(PT(H), N, drops, 11, ctypes.c_float(2.2), ctypes.c_float(.28), ctypes.c_float(.22)); H = gaussian_filter(H, .55)
		edge = ss(0, 40, np.minimum.reduce([X - xs[0], xs[-1] - X, Z - zs[0], zs[-1] - Z])); H = (H0 + (H - H0) * edge).astype(np.float32); self.H = H = np.ascontiguousarray(carve(X, Z, H).astype(np.float32))
		S = np.zeros_like(H); C.sky(PT(H), N, ctypes.c_float(cell), PT(S)); gz, gx = np.gradient(H, cell); self.S, self.slope, self.lap = S, np.hypot(gx, gz), gaussian_filter(H, 3) - H; self.SC = scorch(X, Z) if scorch else np.zeros_like(H); self.g = gx, gz
		self.xs, self.zs = xs, zs; self.groups = {}; self.mips = {}
	def at(self, x, z, A=None):
		A = self.H if A is None else A; x, z = np.asarray(x, float), np.asarray(z, float); r = map_coordinates(A, [np.atleast_1d((z - self.z0) / self.cell), np.atleast_1d((x - self.x0) / self.cell)], order=1, mode="nearest"); return r if x.ndim else float(r[0])
	def height(self, x, z, A=None):
		ins = (x > self.xs[0] + .1) & (x < self.xs[-1] - .1) & (z > self.zs[0] + .1) & (z < self.zs[-1] - .1); return np.where(ins, self.at(x, z, A), self.carve(x, z, self.big(x, z)))
	def paint(self, x, z):
		s = self.at(x, z, self.slope); rock = ss(.62, 1.15, s + (fbm(x / 6, z / 6, 3, 101) - .5) * .5); gr = ss(.46, .68, fbm(x / 13, z / 13, 4, 111) + self.at(x, z, self.lap) * .25 + ss(.2, .6, s) * .15); return np.stack([rock, gr, np.clip(self.at(x, z, self.S) ** 1.6 * 1.12, .12, 1), self.at(x, z, self.SC)], -1)
	def soft(self, step):
		"""The near map with everything too small for this size of triangle taken out of it."""
		if step <= self.cell: return self.H
		if step not in self.mips: self.mips[step] = gaussian_filter(self.H, .55 * step / self.cell)
		return self.mips[step]
	def tile(self, x0, z0, size, step, skirt=1.2, farv=False):
		A = self.soft(min(step, 4))
		n = int(round(size / step)) + 1; x, z = np.meshgrid(x0 + np.arange(n) * step, z0 + np.arange(n) * step); h = self.height(x.ravel(), z.ravel(), A).reshape(n, n); e = step * .5; H = lambda x, z: self.height(x, z, A)
		nx = (H((x - e).ravel(), z.ravel()) - H((x + e).ravel(), z.ravel())).reshape(n, n) / (2 * e); nz = (H(x.ravel(), (z - e).ravel()) - H(x.ravel(), (z + e).ravel())).reshape(n, n) / (2 * e); nn = np.stack([nx, np.ones_like(nx), nz], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
		c = self.paint(x.ravel(), z.ravel()) if not farv else np.stack([ss(.45, .9, np.hypot(nx, nz)).ravel(), np.full(n * n, .3), np.full(n * n, .95), np.zeros(n * n)], -1)
		v = np.stack([x, h, z], -1).reshape(-1, 3); nn = nn.reshape(-1, 3); i = np.arange(n * n).reshape(n, n); a, b, c_, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel()
		alt = (np.abs(h[:-1, :-1] - h[1:, 1:]) <= np.abs(h[:-1, 1:] - h[1:, :-1])).ravel()[:, None]; f = np.concatenate([np.where(alt, np.stack([a, b, d], 1), np.stack([a, b, c_], 1)), np.where(alt, np.stack([a, d, c_], 1), np.stack([b, d, c_], 1))])
		f = f[:, ::-1]; sk, sf, off = [], [], len(v)
		for ring in (i[0, :], i[-1, ::-1], i[::-1, 0], i[:, -1]):
			m = len(ring); sk.append(ring); p = off + np.arange(m); off += m; a1, a2 = np.stack([ring[:-1], p[:-1], ring[1:]], 1), np.stack([ring[1:], p[:-1], p[1:]], 1); sf += [a1, a2, a1[:, ::-1], a2[:, ::-1]]
		r = np.concatenate(sk); return np.concatenate([v, v[r] - [0, skirt, 0]]), np.concatenate([nn, nn[r]]), np.concatenate([c, c[r]]), np.concatenate([f] + sf)
	def tiles(self, fine=9):
		T = 32
		for j in range(16):
			for i in range(16):
				x0, z0 = self.x0 + i * T, self.z0 + j * T; gx, gz = np.meshgrid(np.linspace(x0, x0 + T, 7), np.linspace(z0, z0 + T, 7)); d = self.walk(gx, gz).min()
				step = .5 if d < fine else (1 if d < 30 else (2 if d < 90 else 4)); key = ("n", int(x0), int(z0)) if step < 1 else ("m%g" % step, int(i // (2 if step == 1 else 4)), int(j // (2 if step == 1 else 4)))
				n = int(T / step); self.groups.setdefault(key, []).append(self.tile(min(x0, self.xs[-1] - T), min(z0, self.zs[-1] - T), T, step, .7 + step * 1.1))
		cx, cz = self.x0 + 256, self.z0 + 256
		for R, size, step, inner in ((512, 128, 8, 256), (1536, 512, 32, 512), (6144, 1536, 96, 1536)):
			k = int(2 * R / size)
			for j in range(k):
				for i in range(k):
					x0, z0 = cx - R + i * size, cz - R + j * size
					if abs(x0 + size / 2 - cx) < inner and abs(z0 + size / 2 - cz) < inner: continue
					self.groups.setdefault(("f%d" % R, i * 2 // k, j * 2 // k), []).append(self.tile(x0, z0, size, step, step * 1.6, True))
	def write(self, path):
		B, views, acc, meshes, nodes, tris = bytearray(), [], [], [], [], 0
		def add(a, kind, target, comp, mm=False):
			while len(B) % 4: B.append(0)
			views.append({"buffer": 0, "byteOffset": len(B), "byteLength": a.nbytes, "target": target}); B.extend(a.tobytes()); d = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a) if a.ndim > 1 else a.size, "type": kind}
			if mm: d["min"], d["max"] = [float(q) for q in a.min(0)], [float(q) for q in a.max(0)]
			if comp == 5121: d["normalized"] = True
			acc.append(d); return len(acc) - 1
		for key, ts in self.groups.items():
			v, n, c, f, o = [], [], [], [], 0
			for a, b, cc, ff in ts: v.append(a); n.append(b); c.append(cc); f.append(ff + o); o += len(a)
			v, n, c, f = map(np.concatenate, (v, n, c, f)); mid = np.round((v.min(0) + v.max(0)) / 2); tris += len(f)
			pr = {"attributes": {"POSITION": add((v - mid).astype(np.float32), "VEC3", 34962, 5126, True), "NORMAL": add(n.astype(np.float32), "VEC3", 34962, 5126), "COLOR_0": add((np.clip(c, 0, 1) * 255).astype(np.uint8), "VEC4", 34962, 5121)}, "indices": add(f.astype(np.uint32).ravel(), "SCALAR", 34963, 5125), "material": 0}
			meshes.append({"name": "_".join(map(str, key)).replace(".", "p").replace("-", "s"), "primitives": [pr]}); nodes.append({"mesh": len(meshes) - 1, "name": meshes[-1]["name"], "translation": [float(q) for q in mid]})
		j = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "materials": [{"name": "ground"}], "buffers": [{"byteLength": len(B) + (-len(B)) % 4}], "bufferViews": views, "accessors": acc}).encode()
		while len(j) % 4: j += b" "
		while len(B) % 4: B.append(0)
		open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(B)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(B), 0x004E4942) + bytes(B)); return tris
	def scatter(self, rocks, rng, kind, n, size, where, clear, sink=.0, flat=.5):
		"""Rocks lie where they'd lie, and never on the way: clear(x, z, s) says no."""
		out, tries = [], 0
		while len(out) < n and tries < n * 60:
			tries += 1; x, z = where(rng); s = np.exp(rng.normal(0, .38)) * size
			if not (self.xs[0] + 3 < x < self.xs[-1] - 3 and self.zs[0] + 3 < z < self.zs[-1] - 3) or abs(self.at(x, z, self.slope)) > flat * 2 or clear(x, z, s): continue
			out.append([round(float(q), 3) for q in (x, self.at(x, z) - s * sink, z, rng.uniform(0, 6.28), rng.uniform(-.25, .25), rng.uniform(-.25, .25), s * rng.uniform(.8, 1.2), s * rng.uniform(.7, 1.1), s)])
		rocks.setdefault(kind, []).extend(out)
	def prints(self, way, stride=.5, skip=None):
		out, side, s = [], 1, 0.0; seg = along(way)
		while s < seg[-1]:
			f = lambda q: (np.interp(q, seg, way[:, 0]) + np.sin(q / 7) * .4, np.interp(q, seg, way[:, 1])); (x, z), (x2, z2) = f(s), f(s + .5); a = np.arctan2(-(x2 - x), -(z2 - z))
			if not skip or not skip(x, z): out.append([round(float(q), 3) for q in (x + np.cos(a) * .15 * side, z - np.sin(a) * .15 * side, a, side)])
			side = -side; s += stride * (1 + .06 * np.sin(s * 3.1))
		return out
	def picture(self, path):
		import cv2; H, (gx, gz) = self.H, self.g; lit = np.clip((gx * .55 + gz * .45 + .5) / np.sqrt(1 + self.slope ** 2), 0, 1); im = (np.stack([lit * .55, lit * .7, lit], -1) * (.45 + .55 * self.S[..., None]) * 255).astype(np.uint8).copy(); return im
