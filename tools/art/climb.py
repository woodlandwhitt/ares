"""The ground of chapter 5: from camp round the back of a mesa, through the fins, under an arch, along a ledge with the sunset on your left,
up to an antenna, and straight down a dune toward home. x east, z south, metres. The camp is at 0,0, as in chapter 2.
python climb.py GAME_DIR      -> models/climb_ground.glb, data/climb_height.bin, data/climb.json"""
import numpy as np, sys, json, time
from land import *
GAME = sys.argv[1]; t0 = time.time()
A = lambda *p: np.array(p, float)
# the way up, and how high it is at each corner
UP = A([0, -6], [6, 30], [4, 56], [-9, 66], [-9, 72], [17, 79], [17, 85], [-4, 92], [-4, 98], [8, 112], [14, 132], [18, 150], [30, 178], [44, 212], [53, 238], [69, 250], [101, 225], [124, 207], [126.6, 205], [127.4, 204.4], [131, 201.5], [140, 194], [148, 188])
UPH = A(0, 1, 2.6, 3, 3, 3.6, 3.8, 4.4, 4.6, 6, 9, 12, 18, 26, 31, 35, 39, 43, 43.3, 46.1, 47.2, 52, 55)
S = A(148, 188); F = A(-.6187, -.7857); R = A(.7857, -.6187)                # the top; toward camp, which is also toward the sunset; and right of that
DOWN = np.array([S + F * 9, S + F * 114])
ba = lambda a, b: S + F * b + R * a
HOME = np.array([ba(0, 112), ba(-13, 135), ba(9, 169), ba(0, 201), ba(0, 238)])     # it winds, so that a star can tell you which way is which
WRONG = [np.array([ba(-13, 135), ba(-24, 150)]), np.array([ba(9, 169), ba(27, 184)])]; FORK = [HOME[1], HOME[2], HOME[3]]
def ab(x, z): dx, dz = x - S[0], z - S[1]; return dx * R[0] + dz * R[1], dx * F[0] + dz * F[1]
SEG = along(UP)
def big(x, z):
	r = np.hypot(x - 60, z - 60); h = (fbm(x / 95, z / 95, 5, 1) - .5) * 8 + (fbm(x / 26, z / 26, 4, 9) - .5) * 1.6 + np.sin((x * .8 + z * .35) / 5.2 + fbm(x / 40, z / 40, 3, 5) * 7) * .10
	h = h * (1 - .85 * ss(85, 25, np.hypot(x, z - 15)))
	# the mesa: worn round at the corners, bitten into, in layers
	a, b = ab(x, z); near_l = ss(34, 6, np.abs(b)) * ss(-128, -104, a) * ss(44, 18, a); wob = ((fbm(x / 70, z / 70, 4, 3) - .5) * 74 + (fbm(x / 22, z / 22, 4, 7) - .5) * 26) * (1 - .93 * near_l) + (fbm(x / 12, z / 12, 2, 13) - .5) * 4.6 * (1 - .5 * near_l); edge = -7 + 19 * ss(-32, -14, a)
	pa, pb = np.abs(a + 6) - 112 + 48, np.abs(b - edge + 80) - 80 + 48; q = np.hypot(np.maximum(pa, 0), np.maximum(pb, 0)) + np.minimum(np.maximum(pa, pb), 0) - 48 + wob
	gul = np.abs(fbm(x / 20, z / 20, 2, 23) - .5) * 2; m = 55 * ss(34 + 16 * gul, -1, q) + 13 * ss(-20, -62, q) * fbm(x / 34, z / 34, 4, 21); tm = .06 + .54 * ss(-12, -34, b); m = terrace(m + (fbm(x / 13, z / 13, 2, 31) - .5) * 3, 7.5) * tm + m * (1 - tm)
	h = h * (1 - ss(20, 0, q)) + m
	# a shoulder of it comes down to the west, and that's what you climb
	d, u = near(x, z, UP); hp = np.interp(u, SEG, UPH); sh = ss(SEG[9], SEG[12], u) * ss(SEG[16], SEG[14], u) * ss(46, 5, d + (fbm(x / 26, z / 26, 4, 25) - .5) * 34); h = np.maximum(h, h * (1 - sh) + (hp + (fbm(x / 12, z / 12, 4, 27) - .3) * 5 * ss(4, 16, d)) * sh)
	# and sand has blown up against the north face
	hd = np.interp(b, [0, 13, 30, 80, 104, 130], [55, 53.8, 45, 18, 5.2, 0]); du = ss(-4, 8, b) * ss(132, 100, b) * ss(62, 8, np.abs(a) + (fbm(x / 40, z / 40, 3, 29) - .5) * 30); h = np.maximum(h, hd * du)
	# rows of rock the wind has cut, all pointing the way it blows
	yd = 1 - np.abs(fbm(a / 13 + fbm(x / 40, z / 40, 2, 33) * 2, b / 62, 3, 35) - .5) * 2; field = ss(112, 136, b) * ss(250, 205, b) * ss(120, 70, np.abs(a + 20)) * ss(16, 34, np.hypot(x, z)); h = h + field * ss(.80, .93, yd) * (6.5 + 5 * fbm(x / 20, z / 20, 3, 37)) * ss(.35, .55, fbm(x / 33, z / 33, 3, 39) + .12)
	# the old country to the north: the ridge from chapter 2, and the basin with the wreck in it
	up, down = ss(-55, -140, z), ss(-143, -205, z); w = ss(150, 50, np.abs(x + 12)); h = h + w * (up * 13.5 - down * 30) + (1 - w) * (up * 9 - down * 10); bas = np.hypot((x + 26) / 1.35, z + 250); h = h * (1 - .8 * ss(70, 34, bas)) + ss(70, 34, bas) * .8 * -19.5
	# mesas to the horizon, thinning out toward the sun so there's a horizon to see
	k = fbm(x / 900, z / 900, 5, 41); far = ss(330, 900, r); sunward = ss(.80, .97, ((x - S[0]) * F[0] + (z - S[1]) * F[1]) / np.maximum(1, np.hypot(x - S[0], z - S[1]))) * ss(5200, 1500, r)
	mesa = ss(.53, .585, k) * (120 + 160 * fbm(x / 1500, z / 1500, 2, 47)) + ss(.42, .56, k) * 30; mesa = terrace(mesa + fbm(x / 120, z / 120, 4, 51) * 26, 34, .6) * .7 + mesa * .3
	return h + far * mesa * (1 - .72 * sunward) + far * (fbm(x / 240, z / 240, 4, 61) - .5) * 40 * (1 - .5 * sunward)
def wide(u): 
	"""How wide the ledge is: roomy, with two places where only one can pass."""
	s = u - SEG[15]; L = SEG[17] - SEG[15]; w = 4.2 + 1.5 * np.sin(s / 6.5); neck = np.maximum(ss(5, 1.5, np.abs(s - L * .40)), ss(5, 1.5, np.abs(s - L * .74))); on = ss(-9, 3, s) * ss(L + 6, L - 4, s); return (5.5 * (1 - on) + w * on) * (1 - neck * on) + 1.75 * neck * on
def carve(x, z, h):
	# the way up
	d, u = near(x, z, UP); hp = np.interp(u, SEG, UPH) + (fbm(x / 7, z / 7, 3, 71) - .5) * .5; w = wide(u); soft = 3.2 + 7 * ss(SEG[10], SEG[12], u) * ss(SEG[15], SEG[14], u); k = ss(w + soft, w - .3, d + (fbm(x / 3, z / 3, 2, 73) - .5) * .7); h = h * (1 - k) + hp * k
	# walls either side of the fins and the arch, so there's only one way on
	vy = ss(52, 60, z) * ss(170, 158, z); cx = np.interp(z, [50, 60, 98, 120, 150, 170], [4, 4, 4, 10, 18, 26]); hw = np.interp(z, [50, 62, 96, 120, 150, 170], [26, 23, 23, 12, 7, 9]); out = np.abs(x - cx) - hw + (fbm(x / 9, z / 9, 3, 75) - .5) * 5 * ss(0, 6, np.abs(x - cx) - 3); fl = np.interp(z, [50, 62, 98, 112, 132, 150, 170], [2, 3, 4.6, 6, 9, 12, 16])
	h = h * (1 - vy * ss(6, -1, out)) + (fl + (fbm(x / 9, z / 9, 3, 77) - .5) * .5) * vy * ss(6, -1, out); h = h + vy * ss(0, 4.5, out) * ss(40, 6, out + (fbm(x / 18, z / 18, 3, 80) - .5) * 26) * (6 + 5 * fbm(x / 12, z / 12, 3, 79)) * (1 - .62 * ss(4, -8, x) * ss(112, 98, z)); h = h * (1 - .8 * ss(-24, -34, x) * ss(-110, -90, x) * ss(105, 90, z) * ss(20, 34, z)) + 9.5 * np.exp(-(((x + 74) / 13) ** 2 + ((z - 50) / 11) ** 2))
	for zf, gx in ((66 + 3, -9), (79 + 3, 17), (92 + 3, -4)):                 # the fins: too tall to see over, unless you're a giraffe
		zz = zf + np.sin(x / 7 + zf) * .9; f = ss(2.0, 1.1, np.abs(z - zz)) * ss(1.9, 3.0, np.abs(x - gx) + (fbm(x / 2, z / 2, 2, int(zf)) - .5) * .5) * ss(4, 0, out); h = h + f * (4.85 + .35 * np.sin(x / 3 + zf))
	gate = ss(1.9, 1.0, np.abs(z - 150 - (x - 18) * -.2)) * ss(1.95, 2.9, np.abs(x - 18)) * ss(14, 9, np.abs(x - 18)); h = h + gate * 5.6
	# the top: flat enough to stand about on
	k = ss(17, 10, np.hypot(x - S[0], z - S[1])); h = h * (1 - k) + (55 + (fbm(x / 9, z / 9, 3, 81) - .5) * .7) * k
	# straight down: a dune poured against the mesa, dished so that you stay in it
	a, b = ab(x, z); hd = np.interp(b, [6, 13, 30, 80, 104, 118], [55, 53.8, 45, 18, 5.2, 2.4]); hd = np.where(True, hd, 0); k = ss(9, 14, b) * ss(122, 112, b) * ss(20, 7, np.abs(a) + (fbm(x / 9, z / 9, 3, 83) - .5) * 4); h = h * (1 - k) + (hd + np.minimum(.032 * a * a, 4.5) + np.sin(b / 1.7 + a * .1) * .05) * k
	# the wind's rock, between the dune and home, and the ways through it
	ho = np.minimum(near(x, z, HOME)[0], np.minimum(near(x, z, WRONG[0])[0], near(x, z, WRONG[1])[0])); ho = ho + (fbm(x / 6, z / 6, 3, 89) - .5) * 3.2; bn = b + (fbm(x / 13, z / 13, 3, 92) - .5) * 26 * ss(4, 14, ho); rock = ss(114, 124, bn) * ss(206, 194, bn) * ss(52, 30, np.abs(a + (fbm(x / 20, z / 20, 3, 90) - .5) * 30))
	rock = rock * np.maximum(ss(25, 31, x), ss(104, 112, z))
	fl = 2.2 - 2.1 * ss(118, 236, b) + (fbm(x / 14, z / 14, 3, 87) - .5) * .7; top = fl + 5.6 + 3.4 * fbm(a / 7, b / 24, 3, 91); h = h * (1 - rock) + top * rock; k = ss(7.6, 5.0, ho) * ss(108, 118, b); h = h * (1 - k) + fl * k; k = ss(204, 214, b) * ss(272, 246, b) * ss(30, 12, np.abs(a)); h = h * (1 - k) + fl * k
	return h
def walk(x, z): return np.minimum(np.minimum(near(x, z, UP)[0], near(x, z, DOWN)[0] - 3), near(x, z, HOME)[0] - 3)
L = Land(-160.0, -140.0, big, carve, walk, lambda X, Z: ss(13, 4, np.hypot(X, Z - 1)) * .9)
L.tiles(8); tris = L.write(GAME + "/models/climb_ground.glb"); L.H[::2, ::2].astype(np.float32).tofile(GAME + "/data/climb_height.bin")
rng = np.random.default_rng(11); rocks = {}; ALL = [UP, DOWN, HOME]
def beside(w, lines=ALL, weights=(.6, .1, .3)):
	def f(r): P = lines[r.choice(len(lines), p=weights)]; s = along(P); q = r.random() * s[-1]; return np.interp(q, s, P[:, 0]) + r.normal(0, w), np.interp(q, s, P[:, 1]) + r.normal(0, w)
	return f
def clear(x, z, s):
	a, b = ab(np.array(x), np.array(z)); d = near(np.array(x), np.array(z), UP)[0]
	return d < max(1.0, s * 1.4) or np.hypot(x, z) < 7 + s or np.hypot(x + 8, z + 4.5) < 2.5 or (abs(a) < 6 + s * 2 and 6 < b < 118) or (116 < b < 206 and s > .22 and min(near(np.array(x), np.array(z), q)[0] for q in [HOME] + WRONG) < 7) or np.hypot(x - S[0], z - S[1]) < 6 + s * 2 or (s > .4 and 58 < z < 100 and abs(x - 4) < 24) or (s > .3 and np.hypot(x - 18, z - 150) < 6) or (abs(x) < 9 and -12 < z < 1)
for k in ("stone_a", "stone_b", "stone_c"): L.scatter(rocks, rng, k, 850, .11, beside(12), clear, .1, 1.2); L.scatter(rocks, rng, k, 170, .3, beside(18), clear, .1, 1.0)
for k in ("rock_a", "rock_b", "rock_c"): L.scatter(rocks, rng, k, 62, .62, beside(24), clear, .12, .9)
for k in ("boulder_a", "boulder_b", "boulder_c", "boulder_d"): L.scatter(rocks, rng, k, 13, 1.25, beside(30), clear, .15, .8)
L.scatter(rocks, rng, "spire", 9, 1.6, beside(32), clear, .15, .8)
way = UP[1:20]; pr = L.prints(way, .5, lambda x, z: np.hypot(x, z) < 14)
json.dump({"x0": L.x0, "z0": L.z0, "n": 512, "cell": 1.0, "rocks": rocks, "prints": pr, "up": [[*map(float, p), float(h)] for p, h in zip(UP, UPH)], "homeward": HOME.tolist(), "wrong": [w.tolist() for w in WRONG], "top": list(map(float, S)), "home": list(map(float, F)), "ledge": [float(SEG[15]), float(SEG[17])]}, open(GAME + "/data/climb.json", "w"))
print("%.0f s" % (time.time() - t0), "triangles", tris, "groups", len(L.groups), {k: round(float(L.at(*v)), 1) for k, v in dict(camp=(0, 0), fin=(4, 69), gap=(-9, 69), arch=(18, 150), wall=(23, 149), ledge=(101, 225), below=(92, 212), top=S, dune=S + F * 60, flat=S + F * 122, wreck=(-26, -250)).items()}, {k: len(v) for k, v in rocks.items()}, "prints", len(pr))
im = L.picture("x"); import cv2
def dot(p, c): cv2.circle(im, (int((p[0] - L.x0) * 2), int((p[1] - L.z0) * 2)), 3, c, -1)
for p in UP: dot(p, (0, 255, 255))
for p in HOME: dot(p, (255, 128, 0))
for w in WRONG: dot(w[1], (0, 0, 255))
cv2.imwrite("/tmp/climb.jpg", im)
