"""The inside of the ascent stage: a round room with six seats in it, two windows, a low door, and three switches that matter.
python pod.py GAME_DIR [quick]      -> models/pod.glb, textures/pod_*.png, data/pod.json. The door and the windows are at -z; the floor is y = 0."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit
GAME = sys.argv[1]; start(71); rnd = random.Random(71); p, q = P(), Q()
kit.palette(("d9ceb2", "b9ad92", "6d6a62", "35322e", "b9501f", "2c6f69", "b08238", "1b1918", "b02c1a", "cf9c30", "2a3550", "6a1f22", "7d5230", "ece4d0", "56684a", "74777a"))
N = 12; R0 = 2.06; RING = [(0, 2.06), (.42, 2.06), (1.62, 2.06), (2.12, 1.56), (2.42, .92)]                       # height, how far out
def pt(a, r, y): return B(math.sin(a) * r, y, math.cos(a) * r)
def corner(k): return math.tau * (k + .5) / N
def up(a): return Vector(B(-math.sin(a), 0, -math.cos(a)))
fl = math.cos(math.pi / N)
# floor
for k in range(N):
	a0, a1 = corner(k - 1), corner(k)
	for r0, r1 in ((0, .95), (.95, 2.06)):
		pts = [pt(a0, r1, 0), pt(a1, r1, 0)] + ([pt(a1, r0, 0), pt(a0, r0, 0)] if r0 else [pt(0, 0, 0)]); p.face(pts, "tread", DARK if r0 else GREY, .55, (0, 0, 1))
q.ring(pt(0, 0, .006), (1, 0, 0), (0, 1, 0), .95, .012, "metal", YELLOW, .5, 48, 6)
WINS = []
for k in range(N):
	a0, a1, am = corner(k - 1), corner(k), math.tau * k / N; n = up(am)
	win = k in (N // 2 - 1, N // 2 + 1); front = k == N // 2
	for i, ((y0, r0), (y1, r1)) in enumerate(zip(RING[:-1], RING[1:])):
		m, c, w = [("rubber", GREY, .4), ("pad", CREAM, .3), ("panel", BONE, .3), ("panel", CREAM, .3)][i]
		if front and i == 1: m, c = "panel", BONE
		if win and i == 1:                                   # a square hole with round ideas
			L0, L1 = pt(a0, r0, 0), pt(a1, r0, 0); du = (L1 - L0); W_ = du.length; du.normalize(); cx, cy, hw, hh = W_ / 2, 1.33, .27, .20; F = lambda u, y: L0 + du * u + Vector((0, 0, y)); m = "panel"
			for u0, u1, v0, v1 in ((0, cx - hw, y0, y1), (cx + hw, W_, y0, y1), (cx - hw, cx + hw, y0, cy - hh), (cx - hw, cx + hw, cy + hh, y1)): p.face([F(u0, v0), F(u1, v0), F(u1, v1), F(u0, v1)], m, c, w, n)
			for (u0, v0), (u1, v1) in (((cx - hw, cy - hh), (cx + hw, cy - hh)), ((cx + hw, cy - hh), (cx + hw, cy + hh)), ((cx + hw, cy + hh), (cx - hw, cy + hh)), ((cx - hw, cy + hh), (cx - hw, cy - hh))):
				o = -n * .16; p.face([F(u0, v0), F(u1, v1), F(u1, v1) + o, F(u0, v0) + o], "metal", DARK, .3, F(cx, cy) - (F(u0, v0) + F(u1, v1)) / 2); q.pipe([F(u0, v0) + n * .012, F(u1, v1) + n * .012], .028, "rubber", BLACK, .2, 10)
			for u, v in [(cx + sx * hw * t, cy + sy * (hh + .055)) for sx in (-1, 1) for sy in (-1, 1) for t in (.25, .8)] + [(cx + sx * (hw + .055), cy + sy * hh * .5) for sx in (-1, 1) for sy in (-1, 1)]: q.disc(F(u, v), n, .012, .010, "metal", BRASS, .2, 8)
			WINS.append([*[round(v, 4) for v in ((F(cx, cy) - n * .10).x, F(cx, cy).z, -(F(cx, cy) - n * .10).y)], round(am, 4)]); continue
		p.face([pt(a0, r0, y0), pt(a1, r0, y0), pt(a1, r1, y1), pt(a0, r1, y1)], m, c, w, n)
		if i == 1 and not front and k % 2 == 0: [q.disc(pt(am + da, r0 * fl, y), n, .015, .012, "metal", BRASS, .2, 8) for da in (-.17, .17) for y in (.72, 1.05, 1.38)]
	# ribs up the corners
	q.pipe([pt(a1, r * .985, y) for y, r in RING], .030, "metal", STEEL if k % 3 else ORANGE, .35, 8)
	q.pipe([pt(a0, 2.02, .44), pt(a1, 2.02, .44)], .022, "metal", ORANGE, .3, 8); q.pipe([pt(a0, 2.02, 1.64), pt(a1, 2.02, 1.64)], .020, "metal", BRASS, .3, 8)
# the ceiling: a round hatch, and a ring of light round it
p.face([pt(corner(k), .92, 2.42) for k in range(N)], "panel", BONE, .3, (0, 0, -1)); q.disc(pt(0, 0, 2.42), (0, 0, -1), .50, .05, "metal", STEEL, .3, 40); q.disc(pt(0, 0, 2.37), (0, 0, -1), .40, .03, "metal", GREY, .3, 40); q.ring(pt(0, 0, 2.32), (1, 0, 0), (0, 1, 0), .20, .014, "metal", RED, .3, 36, 8)
[q.pipe([pt(a, .02, 2.33), pt(a, .20, 2.32)], .010, "metal", RED, .3, 8) for a in (0, 2.09, 4.19)]; q.ring(pt(0, 0, 2.395), (1, 0, 0), (0, 1, 0), .70, .034, "metal", WHITE, .0, 60, 10); q.ring(pt(0, 0, 2.415), (1, 0, 0), (0, 1, 0), .70, .055, "metal", STEEL, .2, 60, 8)
# the door: low, thick, and right at the front
DZ = -2.06 * fl; q.box(B(0, .52, DZ + .02), (.92, .07, 1.10), "metal", STEEL, .4, 0, .02); q.box(B(0, .52, DZ + .055), (.76, .06, .98), "panel", CREAM, .4, 0, .03); q.ring(B(0, .56, DZ + .12), (1, 0, 0), (0, 0, 1), .13, .014, "metal", RED, .3, 32, 8); [q.pipe([B(0, .56, DZ + .12), B(math.cos(a) * .13, .56 + math.sin(a) * .13, DZ + .12)], .010, "metal", RED, .3, 8) for a in (.5, 2.6, 4.7)]; q.disc(B(0, .56, DZ + .085), B(0, 0, 1), .03, .05, "metal", BRASS, .3, 18)
for y in (.14, .90): q.box(B(0, y, DZ + .092), (.56, .012, .05), "metal", ORANGE, .3, 0, .006)
for s in (-1, 1): [q.pipe([B(s * .40, y - .06, DZ + .07), B(s * .40, y + .06, DZ + .07)], .022, "metal", STEEL, .3, 12) for y in (.24, .82)]
# over the door: the panel. Three things on it that matter, and a few that never did
PY, PZ = 1.34, DZ + .05; q.box(B(0, PY, DZ + .03), (.98, .09, .50), "metal", GREY, .35, 0, .02); q.box(B(0, PY, DZ + .078), (.92, .012, .44), "metal", DARK, .2, 0, .006)
for x in (-.27, 0, .27): q.box(B(x, PY - .01, DZ + .088), (.22, .010, .30), "metal", [BONE, ORANGE, BONE][round(x / .27) + 1], .3, 0, .006)
for i in range(11):
	x = -.40 + i * .08; q.disc(B(x, PY + .185, DZ + .084), B(0, 0, 1), .010, .008, "metal", rnd.choice((YELLOW, RED, WHITE, GREEN)), .1, 10)
for s in (-1, 1):
	for j in range(4): q.pipe([B(s * .425, PY - .15 + j * .07, DZ + .086), B(s * .425, PY - .15 + j * .07 + rnd.choice((-.012, .012)), DZ + .116)], .005, "metal", WHITE, .1, 8)
# seats: six of them, in a ring, facing each other
SEATS = []
def seat(a, r, c, s=1.0):
	T0 = Matrix.Translation(pt(a, r, 0)) @ Matrix.Rotation(a, 4, "Z"); D = Vector((0, 0, 0)); A = lambda x, y, z: T0 @ Vector((x, -z, y)); RT = Matrix.Rotation(a, 4, "Z"); T = RT @ Matrix.Rotation(math.radians(9), 4, "X"); h = .74 * s; y = .40 * s                     # local: sits facing -z, its back at +z
	q.box(A(0, y / 2, .05), (.17, .22, y), "metal", STEEL, .3, RT, .02); q.box(A(0, .03, .05), (.42, .46, .06), "metal", DARK, .3, RT, .015); q.box(A(0, y + .03, -.02), (.52 * s, .60 * s, .07), "metal", STEEL, .2, RT, .025); q.box(A(0, y + .09, -.02), (.46 * s, .56 * s, .08), "pad", c, .2, RT, .035, (), 2)
	T = RT @ Matrix.Rotation(math.radians(-9), 4, "X"); k = A(0, y + .055 + h / 2, .30 * s); q.box(k + T @ Vector((0, -.05, 0)), (.52 * s, .05, h + .06), "metal", STEEL, .2, T, .03); q.box(k, (.44 * s, .08, h), "pad", c, .2, T, .035, (), 2); q.box(k + T @ Vector((0, .02, h / 2 + .10)), (.28 * s, .10, .16 * s), "pad", c, .2, T, .035, (), 2)
	for e in (-1, 1): q.box(k + T @ Vector((e * .225 * s, .03, 0)), (.05, .1, h * .9), "pad", DARK, .2, T, .02); q.box(A(e * .28 * s, y + .24, .02), (.05, .34 * s, .035), "rubber", DARK, .2, RT, .012); q.pipe([A(e * .28 * s, y + .05, .10), A(e * .28 * s, y + .23, .10)], .014, "metal", STEEL, .2, 6)
	SEATS.append([round(math.sin(a) * r, 4), round(math.cos(a) * r, 4), round(a, 4), round(y + .135, 4), s])
for a, c in ((-22, ORANGE), (22, ORANGE), (-66, TEAL), (66, TEAL), (-110, ORANGE), (110, ORANGE)): seat(math.radians(a), 1.46, c)
# rails, pipes, bags in nets, the plate
for k in range(N):
	if k in (5, 6, 7): continue
	a0, a1 = corner(k - 1), corner(k); q.pipe([pt(a0, 1.93, 1.80), pt(a1, 1.93, 1.80)], .016, "metal", YELLOW, .4, 8); q.pipe([pt(a0, 1.90, .33), pt(a1, 1.90, .33)], .028, "rubber", TEAL, .3, 8); q.pipe([pt(a0, 1.93, .27), pt(a1, 1.93, .27)], .018, "rubber", BLACK, .3, 8)
for a, y, s, c in ((44, 2.02, 1, WOOD), (-44, 2.02, 1.1, GREEN), (88, 2.0, .9, NAVY), (-88, 2.0, 1, ORANGE)):
	a = math.radians(a); RT = Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(math.radians(45), 4, "X"); q.box(pt(a, 1.60, y), (.46 * s, .22, .24), "cloth", c, .3, RT, .07, (), 2); [q.box(pt(a, 1.60, y) + RT @ Vector((e * .14, .006, 0)), (.03, .24, .26), "cloth", BRASS, .3, RT, .01) for e in (-1, 1)]
PL = math.radians(150); plate = pt(PL, 2.06 * fl - .012, 1.33); RT = Matrix.Rotation(PL, 4, "Z")
PL2 = math.radians(120); at = pt(PL2, 2.06 * fl - .02, 1.24); RT = Matrix.Rotation(PL2, 4, "Z"); q.box(at, (.62, .03, .46), "metal", BRASS, .35, RT, .012); q.box(at + up(PL2) * .012, (.56, .02, .40), "metal", YELLOW, .15, RT, .006); [q.disc(at + up(PL2) * .014 + RT @ Vector((sx * .275, 0, sz * .195)), up(PL2), .012, .012, "metal", STEEL, .2, 10) for sx in (-1, 1) for sz in (-1, 1)]
prop(GAME, "extinguisher", (math.sin(math.radians(-138)) * 1.80, 0, math.cos(math.radians(-138)) * 1.80), 40)
prop(GAME, "medkit", (math.sin(math.radians(180 - 40)) * 1.72, 0, math.cos(math.radians(180 - 40)) * 1.72), -40, .9)
WARM, DAWN, RED_ = (1, .80, .56), (1, .66, .42), (1, .14, .06)
for k in range(8): a = math.tau * k / 8; light("1", (math.sin(a) * .70, 2.33, math.cos(a) * .70), WARM, 21, (.30, .10), (math.sin(a) * .35, -1, math.cos(a) * .35), k % 2 == 0)
for w in WINS: light("E", (w[0], w[1], w[2]), DAWN, 26, (.5, .36), (-math.sin(w[3]), -.25, -math.cos(w[3])))
light("E", (0, .10, 0), (1, .5, .2), 3, (1.2, 1.2), (0, 1, 0), False)
json.dump({"seats": SEATS, "windows": WINS, "panel": [0, PY, round(DZ + .094, 4)], "door": round(DZ, 4), "plate": [round(at.x, 4), round(at.z, 4), round(-at.y, 4), round(PL2, 4)]}, open(GAME + "/data/pod.json", "w"))
bake(GAME, "pod", {"lm_main": 1024}, "quick" in sys.argv, 160)
