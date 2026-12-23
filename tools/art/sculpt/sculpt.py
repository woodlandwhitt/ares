"""Shapes as lists of primitives -> a light mesh with color, normal and occlusion/roughness/metal textures baked from the full detail."""
import ctypes, numpy as np, os, subprocess, cv2
HERE = os.path.dirname(os.path.abspath(__file__))
SO = "/tmp/sdf.so"
if not os.path.exists(SO) or os.path.getmtime(SO) < os.path.getmtime(HERE + "/sdf.c"):
	subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", "-shared", "-fPIC", "-o", SO, HERE + "/sdf.c", "-lm"])
L = ctypes.CDLL(SO)
DT = np.dtype([("type", "i4"), ("op", "i4"), ("mat", "i4"), ("pat", "i4"), ("k", "f4"), ("soft", "f4"), ("m", "f4", 12), ("p", "f4", 4), ("rgb", "f4", 3), ("rgb2", "f4", 3), ("ps", "f4")])
assert DT.itemsize == L.prim_size(), (DT.itemsize, L.prim_size())
FABRIC, SHELL, RUBBER, FUR, SKIN, METAL, GLASS, DUST = range(8)
def F(a): return a.ctypes.data_as(ctypes.c_void_p)
def hexc(h):
	if not isinstance(h, str): return h
	h = h.lstrip("#"); return [(int(h[i:i + 2], 16) / 255.0) ** 2.2 for i in (0, 2, 4)]
def euler(r):
	x, y, z = np.radians(r); cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
	return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
class Shape:
	def __init__(s): s.P = []; s.base = np.eye(4)
	def add(s, type_, at, p, color="#808080", mat=FABRIC, k=0.02, rot=(0, 0, 0), op=0, soft=0.5, pat=0, color2=None, ps=1.0, R=None, mirror=False):
		M = np.eye(4); M[:3, :3] = euler(rot) if R is None else R; M[:3, 3] = at
		for side in ((1, -1) if mirror else (1,)):
			W = s.base @ (M if side == 1 else np.diag([-1, 1, 1, 1.0]) @ M @ np.diag([-1, 1, 1, 1.0]))
			I = np.linalg.inv(W); r = np.zeros((), DT); r["type"], r["op"], r["mat"], r["pat"], r["k"], r["soft"] = type_, op, mat, pat, k, soft
			r["m"] = I[:3].reshape(-1); q = list(p) + [0] * 4; r["p"] = q[:4]; r["rgb"] = hexc(color) if color is not None else [-1, 0, 0]; r["rgb2"] = hexc(color2 or color or "#000000"); r["ps"] = ps
			s.P.append(r)
		return s
	def ball(s, at, r, *a, **k): return s.add(0, at, r if hasattr(r, "__len__") else [r] * 3, *a, **k)
	def box(s, at, h, r, *a, **k): return s.add(2, at, [*h, r], *a, **k)
	def ring(s, at, R_, r, *a, flat=1.0, **k): return s.add(3, at, [R_, r, flat], *a, **k)
	def tube(s, at, r, h, *a, edge=0.01, **k): return s.add(4, at, [r, h, edge], *a, **k)
	def limb(s, a, b, r0, r1, *x, **k):
		a, b = np.array(a, float), np.array(b, float); y = b - a; h = np.linalg.norm(y); y /= h
		t = np.array([0, 0, 1.0]) if abs(y[2]) < 0.9 else np.array([1.0, 0, 0]); xx = np.cross(y, t); xx /= np.linalg.norm(xx); zz = np.cross(xx, y)
		return s.add(1, a, [r0, r1, h], *x, R=np.stack([xx, y, zz], 1), **k)
	def arr(s): return np.array(s.P, DT)
	def dist(s, p): p = np.ascontiguousarray(p, np.float32); d = np.zeros(len(p), np.float32); a = s.arr(); L.values(F(a), len(a), len(p), F(p), F(d)); return d
	def mesh(s, lo, hi, step, faces):
		from skimage.measure import marching_cubes
		import fast_simplification
		lo, hi = np.array(lo, np.float32), np.array(hi, np.float32); n = np.ceil((hi - lo) / step).astype(int) + 1
		D = np.zeros(tuple(n), np.float32); a = s.arr(); L.grid(F(a), len(a), F(lo), ctypes.c_float(step), int(n[0]), int(n[1]), int(n[2]), F(D))
		v, f, _, _ = marching_cubes(D, 0.0, spacing=(step,) * 3, gradient_direction="ascent"); v = v + lo
		if len(f) > faces: v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), 1 - faces / len(f), agg=4)
		return clean(v, f[:, ::-1])           # the mesher winds them inside out
def clean(v, f):
	f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]; u, i = np.unique(f, return_inverse=True); return v[u].astype(np.float32), i.reshape(-1, 3).astype(np.int32)
def normals(v, f):
	n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); o = np.zeros_like(v)
	for i in range(3): np.add.at(o, f[:, i], n)
	return o / np.maximum(np.linalg.norm(o, axis=1, keepdims=True), 1e-9)
def unwrap(v, f, size):
	import xatlas
	A = xatlas.Atlas(); A.add_mesh(v, f, normals(v, f)); c = xatlas.ChartOptions(); c.max_iterations = 1; c.normal_deviation_weight = 1.2; p = xatlas.PackOptions(); p.resolution = size; p.padding = 4; p.bilinear = True
	A.generate(c, p); vm, ff, uv = A[0]; return vm, ff.astype(np.int32), uv
def tangents(v, f, n, uv):
	e1, e2 = v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]; a, b = uv[f[:, 1]] - uv[f[:, 0]], uv[f[:, 2]] - uv[f[:, 0]]
	r = a[:, 0] * b[:, 1] - b[:, 0] * a[:, 1]; r = np.where(np.abs(r) < 1e-12, 1e-12, r)[:, None]; t = (e1 * b[:, 1:2] - e2 * a[:, 1:2]) / r; bt = (e2 * a[:, 0:1] - e1 * b[:, 0:1]) / r
	T, B = np.zeros_like(v), np.zeros_like(v)
	for i in range(3): np.add.at(T, f[:, i], t); np.add.at(B, f[:, i], bt)
	T -= n * (T * n).sum(1, keepdims=True); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); w = np.where((np.cross(n, T) * B).sum(1) < 0, -1.0, 1.0); return T, w
def raster(uv, f, attrs, size):
	"""Interpolate vertex attributes over the texture. Returns a mask and an array for each attribute."""
	import ctypes as C
	src = "/tmp/ras.c"; so = "/tmp/ras.so"
	if not os.path.exists(so):
		open(src, "w").write('''#include <math.h>
void ras(const float*uv,const int*f,int nf,const float*a,int na,int S,float*out,unsigned char*m){for(int t=0;t<nf;t++){const int*q=f+3*t;float x[3],y[3];for(int i=0;i<3;i++){x[i]=uv[2*q[i]]*S-.5f;y[i]=uv[2*q[i]+1]*S-.5f;}
float A=(x[1]-x[0])*(y[2]-y[0])-(x[2]-x[0])*(y[1]-y[0]);if(fabsf(A)<1e-9f)continue;int x0=floorf(fminf(x[0],fminf(x[1],x[2]))-1.5f),x1=ceilf(fmaxf(x[0],fmaxf(x[1],x[2]))+1.5f),y0=floorf(fminf(y[0],fminf(y[1],y[2]))-1.5f),y1=ceilf(fmaxf(y[0],fmaxf(y[1],y[2]))+1.5f);
if(x0<0)x0=0;if(y0<0)y0=0;if(x1>=S)x1=S-1;if(y1>=S)y1=S-1;float px=1.2f/sqrtf(fabsf(A));for(int j=y0;j<=y1;j++)for(int i=x0;i<=x1;i++){float w1=((i-x[0])*(y[2]-y[0])-(x[2]-x[0])*(j-y[0]))/A,w2=((x[1]-x[0])*(j-y[0])-(i-x[0])*(y[1]-y[0]))/A,w0=1-w1-w2;
float lo=fminf(w0,fminf(w1,w2));if(lo<-px)continue;int k=j*S+i;int in=lo>=0;if(m[k]==2||(m[k]==1&&!in))continue;m[k]=in?2:1;for(int c=0;c<na;c++)out[k*na+c]=w0*a[q[0]*na+c]+w1*a[q[1]*na+c]+w2*a[q[2]*na+c];}}}''')
		subprocess.check_call(["gcc", "-O3", "-ffast-math", "-shared", "-fPIC", "-o", so, src, "-lm"])
	lib = C.CDLL(so); A = np.ascontiguousarray(np.concatenate(attrs, 1), np.float32); out = np.zeros((size * size, A.shape[1]), np.float32); m = np.zeros(size * size, np.uint8)
	uv = np.ascontiguousarray(uv, np.float32); f = np.ascontiguousarray(f, np.int32); lib.ras(F(uv), F(f), len(f), F(A), A.shape[1], size, F(out), F(m)); return m > 0, out
def srgb(x): return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.maximum(x, 1e-6) ** (1 / 2.4) - 0.055)
def dilate(img, m, n=6):
	m = m.astype(np.uint8); k = np.ones((3, 3), np.float32); im = img.astype(np.float32)
	for _ in range(n):
		w = cv2.filter2D(m.astype(np.float32), -1, k, borderType=cv2.BORDER_CONSTANT); s = cv2.filter2D(im * m[..., None], -1, k, borderType=cv2.BORDER_CONSTANT); new = (m == 0) & (w > 0)
		im[new] = s[new] / w[new][:, None]; m[new] = 1
	return im
def finish(parts, size, name, out, reach=0.02, fine=0.0018):
	"""parts: [(part name, Shape, v, f)] sharing one texture. Writes <out>/<name>_{col,nor,orm}.png and returns [(part, v, f, uv, n, t)]."""
	V, Fs, off, own = [], [], 0, []
	for i, (pn, sh, v, f) in enumerate(parts): V.append(v); Fs.append(f + off); own.append(np.full(len(v), i)); off += len(v)
	v, f, own = np.concatenate(V), np.concatenate(Fs), np.concatenate(own); n0 = normals(v, f); vm, f2, uv = unwrap(v, f, size); v2, n2, own2 = v[vm], n0[vm], own[vm]; t2, w2 = tangents(v2, f2, n2, uv)
	mask, A = raster(uv, f2, [v2, n2, t2, w2[:, None], own2[:, None].astype(np.float32)], size); idx = np.flatnonzero(mask); A = A[idx]
	pos, nn, tt, ww, ow = A[:, :3].copy(), A[:, 3:6], A[:, 6:9], np.sign(A[:, 9:10]), np.round(A[:, 10]).astype(int)
	nn = np.ascontiguousarray(nn / np.linalg.norm(nn, axis=1, keepdims=True)); tt = tt - nn * (tt * nn).sum(1, keepdims=True); tt /= np.maximum(np.linalg.norm(tt, axis=1, keepdims=True), 1e-9)
	col, no, orm = (np.zeros((len(idx), 3), np.float32) for _ in range(3))
	for i, (pn, sh, _, _) in enumerate(parts):
		q = np.flatnonzero(ow == i); a = sh.arr(); p_, n_ = np.ascontiguousarray(pos[q]), np.ascontiguousarray(nn[q]); c_, o_, r_ = (np.zeros((len(q), 3), np.float32) for _ in range(3))
		L.bake(F(a), len(a), len(q), F(p_), F(n_), F(c_), F(o_), F(r_), ctypes.c_float(reach), ctypes.c_float(fine)); col[q], no[q], orm[q] = c_, o_, r_
	bt = np.cross(nn, tt) * ww; tn = np.stack([(no * tt).sum(1), -(no * bt).sum(1), np.maximum((no * nn).sum(1), 0.05)], 1); tn /= np.linalg.norm(tn, axis=1, keepdims=True)
	def img(x):
		im = np.zeros((size * size, 3), np.float32); im[idx] = x; return dilate(im.reshape(size, size, 3), mask.reshape(size, size))
	os.makedirs(out, exist_ok=True)
	for k, x in (("col", srgb(col)), ("nor", tn * 0.5 + 0.5), ("orm", orm)): cv2.imwrite("%s/%s_%s.png" % (out, name, k), (np.clip(img(x), 0, 1) * 255 + 0.5).astype(np.uint8)[..., ::-1])
	res = []
	for i, (pn, *_r) in enumerate(parts):
		q = own2[f2[:, 0]] == i; ff = f2[q]; u, inv = np.unique(ff, return_inverse=True); res.append((pn, v2[u], inv.reshape(-1, 3), uv[u], n2[u], np.concatenate([t2[u], w2[u][:, None]], 1)))
	return res
