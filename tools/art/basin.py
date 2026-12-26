"""The Basin: half a kilometre of Mars you can go anywhere in. The camp's at 0,0, as it is in every chapter, and the wreck's where it always was.
x east, z south, metres.  python basin.py GAME_DIR   -> models/basin_ground.glb, data/basin_height.bin, data/basin.json, textures/basin_map.png"""
import numpy as np, sys, json, time, cv2
from land import *
GAME = sys.argv[1]; t0 = time.time(); A = lambda *p: np.array(p, float)
P = dict(camp=(0, 0), wreck=(-22, -238), boneyard=(128, -42), lake=(-128, 66), diamond=(-8, 118), field=(138, -188), mesa=(172, 74), arch=(78, 96), pit=(-176, -206), ridge=(14, -126), pool=(-158, 126), slot=(-150, -78))
SLOT = A([-52, -46], [-84, -66], [-112, -58], [-140, -84], [-172, -76], [-196, -104], [-190, -136]); SLW = 3.6
TRAILS = [A([0, 0], [60, -14], [128, -42]), A([0, 0], [-60, 30], [-100, 52]), A([0, 0], [-4, 60], [-8, 100]), A([0, 0], [6, -60], [14, -126], [-10, -190], [-22, -222]), A([0, 0], [44, 56], [78, 96], [150, 84]), A([128, -42], [138, -116], [138, -166]), A([0, 0], [-30, -28], [-52, -46]), A([-178, -136], [-176, -180])]
D = lambda x, z, k: np.hypot(x - P[k][0], z - P[k][1])
def big(x, z):
	h = (fbm(x / 95, z / 95, 5, 1) - .5) * 15 + (fbm(x / 30, z / 30, 4, 9) - .5) * 2.6 + np.sin((x * .8 + z * .35) / 5.2 + fbm(x / 40, z / 40, 3, 5) * 7) * .12
	h = h * (1 - .92 * ss(70, 16, np.hypot(x, z)))
	# the ridge to the north, and the hollow the wreck's in behind it
	up, down = ss(-52, -132, z), ss(-140, -200, z); w = ss(190, 60, np.abs(x + 5) + (fbm(x / 50, z / 50, 3, 61) - .5) * 60); h = h + w * (up * 15 - down * 25) + (1 - w) * (up * 5 - down * 6); bas = np.hypot((x + 26) / 1.35, z + 250); h = h * (1 - .8 * ss(74, 36, bas)) + ss(74, 36, bas) * .8 * -12
	# the mesa, in steps. Every step's a bit higher than you can jump
	q = D(x, z, "mesa") + (fbm(x / 24, z / 24, 4, 71) - .5) * 26; m = np.zeros_like(h)
	for k, (r, top) in enumerate(((50, 8), (40, 17), (31, 26), (22, 35), (13, 43))): m = np.maximum(m, top * ss(r + 1.6, r - 1.2, q + np.sin(np.arctan2(z - P["mesa"][1], x - P["mesa"][0]) * 2 + k * 1.9) * 5))
	h = h * (1 - ss(56, 46, q)) + m + ss(56, 46, q) * 1.5
	# far off, more of it
	r = np.hypot(x, z + 74); far = ss(300, 800, r); k = fbm(x / 900, z / 900, 5, 41); mesa = ss(.53, .585, k) * (120 + 160 * fbm(x / 1500, z / 1500, 2, 47)) + ss(.42, .56, k) * 30; mesa = terrace(mesa + fbm(x / 120, z / 120, 4, 51) * 26, 34, .6) * .7 + mesa * .3
	# nobody walks off the edge: the country climbs until it's a wall, and it's a wall all the way round
	qx, qz = np.abs(x) - 104, np.abs(z + 74) - 104; e = np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0) - 104 + (fbm(x / 62, z / 62, 4, 53) - .5) * 74; e = np.maximum(e, np.maximum(np.abs(x) - 226, np.abs(z + 74) - 226))
	rim = ss(-4, 26, e); wall = terrace(44 * rim * (.75 + .5 * fbm(x / 26, z / 26, 3, 57)), 8.5, .72); h = h + wall * ss(420, 200, r)
	return h + far * mesa + far * (fbm(x / 240, z / 240, 4, 61) - .5) * 40
def flat(x, z, h, k, r0, r1, y, rough=.35):
	g = ss(r1, r0, D(x, z, k) + (fbm(x / 9, z / 9, 3, 87) - .5) * 5); return h * (1 - g) + (y + (fbm(x / 8, z / 8, 3, 77) - .5) * rough) * g
def carve(x, z, h):
	h = flat(x, z, h, "camp", 12, 34, .4, .25); h = flat(x, z, h, "boneyard", 26, 48, 2.0); h = flat(x, z, h, "diamond", 26, 46, 1.4, .14); h = flat(x, z, h, "field", 30, 52, -3.0)
	# the lake: a dish full of dust as fine as flour, and level as water
	d = D(x, z, "lake") + (fbm(x / 26, z / 26, 3, 93) - .5) * 16; rim = np.exp(-((d - 46) / 7) ** 2) * 3.4; g = ss(48, 36, d); h = h * (1 - ss(62, 48, d)) + ss(62, 48, d) * 1.0 + rim; h = h * (1 - g) + (-5.0 + .02 * np.sin(x * .7) * np.sin(z * .6)) * g
	# a small deep hole, a long way from anywhere
	d = D(x, z, "pit"); h = h + np.exp(-((d - 21) / 5) ** 2) * 3.0; g = ss(20, 8, d); h = h * (1 - g) + (h.mean() * 0 - 9.0 + (fbm(x / 5, z / 5, 2, 95) - .5) * .5) * g
	h = flat(x, z, h, "pool", 9, 22, 3.0, .2)
	# the slot: ten metres down, and in places you could touch both sides
	d, u = near(x + (fbm(x / 11, z / 11, 3, 97) - .5) * 5, z + (fbm(x / 11, z / 11, 3, 98) - .5) * 5, SLOT); s = along(SLOT)[-1]; deep = ss(0, 26, u) * ss(s, s - 20, u); w = SLW + 1.2 * np.sin(u / 9); lip = ss(16, 5, d) * deep * 4.0; h = h + lip; fl = np.minimum(h, -8.0 * deep + 1.5 * (1 - deep) + (fbm(x / 5, z / 5, 2, 99) - .5) * .5); g = ss(w + 1.5, w - .2, d); h = h * (1 - g) + fl * g
	# trails: not made by anybody, just the easy way
	for t in TRAILS:
		d, u = near(x, z, t); g = ss(7, 1.5, d) * .55; h = h - g * .15
	return h
L = Land(-256.0, -330.0, big, carve, lambda x, z: np.full(np.shape(x), 20.0), lambda X, Z: ss(13, 4, np.hypot(X, Z - 1)) * .9 + ss(30, 12, np.hypot(X + 22, Z + 238)) * .5)
# what you stand on is exactly what you see
L.H = L.soft(1).astype(np.float32); L.mips = {}; L.soft_ = L.soft; L.soft = lambda step: L.H if step <= 1 else L.soft_(step)
L.tiles(8); tris = L.write(GAME + "/models/basin_ground.glb"); Hm = L.H[::2, ::2].astype(np.float32); Hm.tofile(GAME + "/data/basin_height.bin")
rng = np.random.default_rng(21); rocks = {}
def anywhere(r): return r.uniform(-236, 236), r.uniform(-310, 160)
def beside(w):
	def f(r): t = TRAILS[r.integers(len(TRAILS))]; s = along(t); q = r.random() * s[-1]; return np.interp(q, s, t[:, 0]) + r.normal(0, w), np.interp(q, s, t[:, 1]) + r.normal(0, w)
	return f
def clear(x, z, s):
	p = np.array(x), np.array(z); keep = dict(camp=9, diamond=27, lake=42, field=26, boneyard=20, pool=9, pit=6, wreck=34); return any(np.hypot(x - P[k][0], z - P[k][1]) < r + s for k, r in keep.items()) or min(float(near(*p, t)[0]) for t in TRAILS) < 1.0 + s * 1.3 or float(near(*p, SLOT)[0]) < 5.5 + s
for k in ("stone_a", "stone_b", "stone_c"): L.scatter(rocks, rng, k, 900, .12, anywhere, clear, .1, 1.2); L.scatter(rocks, rng, k, 420, .22, beside(12), clear, .1, 1.0)
for k in ("rock_a", "rock_b", "rock_c"): L.scatter(rocks, rng, k, 210, .62, anywhere, clear, .12, .9)
for k in ("boulder_a", "boulder_b", "boulder_c", "boulder_d"): L.scatter(rocks, rng, k, 46, 1.35, anywhere, clear, .15, .8)
L.scatter(rocks, rng, "spire", 26, 1.9, anywhere, clear, .15, .8)
pr = L.prints(TRAILS[3], .55, lambda x, z: np.hypot(x, z) < 14)
at = lambda x, z: round(float(L.at(x, z)), 2)
json.dump({"x0": L.x0, "z0": L.z0, "n": 512, "cell": 1.0, "rocks": rocks, "prints": pr, "places": {k: [v[0], at(*v), v[1]] for k, v in P.items()}, "slot": [[float(a), at(a, b), float(b)] for a, b in SLOT]}, open(GAME + "/data/basin.json", "w"))
# the map: paper, with the hills pencilled in by somebody who likes hills
N = 1024; H = cv2.resize(Hm, (N, N), interpolation=cv2.INTER_CUBIC); gz, gx = np.gradient(cv2.GaussianBlur(H, (0, 0), 2.2), .5); lit = np.clip((gx * .7 + gz * .7), -1.2, 1.2); r2 = np.random.default_rng(5); paper = 236 + cv2.GaussianBlur(r2.normal(0, 1, (N, N)).astype(np.float32), (0, 0), 1.2) * 9 + cv2.GaussianBlur(r2.normal(0, 1, (N, N)).astype(np.float32), (0, 0), 40) * 90
ink = np.zeros((N, N), np.float32); yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); wob = cv2.GaussianBlur(r2.normal(0, 1, (N, N)).astype(np.float32), (0, 0), 6) * 26
for a, thr, dens in ((.8, .10, 5.2), (-.7, .42, 5.8), (.25, .75, 4.6)):          # hatching: one way, then the other, then again
	c, s = np.cos(a), np.sin(a); ln = np.abs(((xx * c + yy * s + wob) / dens) % 1 - .5) * 2; ink = np.maximum(ink, np.clip((ln - .62) * 5, 0, 1) * np.clip((-lit - thr) * 4, 0, 1) * .62)
hs = cv2.GaussianBlur(H, (0, 0), 3) + wob * .02
for st, w, o in ((4, 1.1, .34), (16, 1.9, .55)): f = np.abs((hs / st) % 1 - .5) * 2; g = np.hypot(*np.gradient(hs / st)) * 2 + 1e-4; ink = np.maximum(ink, np.clip(1.2 - (1 - f) / g / w, 0, 1) * o * (g < .9))
base = np.stack([paper * .80, paper * .90, paper * .97], -1); inkc = np.array([52, 62, 88], np.float32); im = base * (1 - ink[..., None]) + inkc * ink[..., None]; im = np.clip(im, 0, 255).astype(np.uint8); cv2.imwrite(GAME + "/textures/basin_map.png", im)
bl = np.clip(np.stack([paper * .80, paper * .90, paper * .97], -1) * .985, 0, 255); cv2.imwrite(GAME + "/textures/basin_blank.jpg", bl.astype(np.uint8)[::2, ::2], [cv2.IMWRITE_JPEG_QUALITY, 88])
print("%.0f s" % (time.time() - t0), "triangles", tris, "groups", len(L.groups), {k: at(*v) for k, v in P.items()})
if len(sys.argv) > 2: cv2.imwrite(sys.argv[2], cv2.resize(L.picture(""), (1024, 1024)))
