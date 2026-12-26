"""The back of a house in nineteen fifty-something. python yard.py GAME_DIR [quick]   -> models/yard.glb, textures/yard_*.png
The lawn, the fence and everything further off are in yard_bits.py. The house faces -z; the porch light's on."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit
GAME = sys.argv[1]; start(5); rnd = random.Random(5)
T = ("cfd8c9", "f1ece0", "4b4540", "1c1a19", "b5452a", "2f7f7a", "b88a3e", "8a4634", "94714c", "e9c88c", "9a948a", "4f6b4a", "ebc868", "8a8f92", "5a3c26", "bcd3d6"); palette(T)
SIDE, TRIM, ROOF, BLK, RED_, SHUT, BRS, BRICK, DECK, WALL, CONC, GRN, CURT, STL, WD, BLUE = range(16)
kit.SKY[:] = [.030, .042, .085]
p, q = P(), Q(); Z = 7.0
DOOR, KIT, BED = (-1.55, -.55, .45, 2.52), (2.2, 3.9, 1.20, 2.30), (-5.7, -4.4, 1.25, 2.30); HOLES = (DOOR, KIT, BED)
# clapboard, a board at a time
rows = 17; y0_ = .32
for r in range(rows):
	a, b = y0_ + r * .155, y0_ + (r + 1) * .155 + .012; cuts = sorted([(h[0], h[1]) for h in HOLES if h[2] < (a + b) / 2 < h[3]]); x = -8.0
	for c0, c1 in cuts + [(8.0, 8.0)]:
		n = max(1, int((c0 - x) / 2.7))
		for i in range(n): u0, u1 = x + (c0 - x) * i / n, x + (c0 - x) * (i + 1) / n; p.face([B(u0, a, Z - .024), B(u1, a, Z - .024), B(u1, b, Z), B(u0, b, Z)], "wood", SIDE, .12, (0, 1, 0)); p.face([B(u0, a, Z - .024), B(u1, a, Z - .024), B(u1, a - .030, Z + .002), B(u0, a - .030, Z + .002)], "wood", SIDE, .12, (0, 1, -1))
		x = c1
p.face([B(-8, 0, Z - .01), B(8, 0, Z - .01), B(8, y0_, Z - .01), B(-8, y0_, Z - .01)], "plate", BRICK, .4, (0, 1, 0))
for s in (-1, 1): p.face([B(s * 8, 0, Z), B(s * 8, 0, Z + 6), B(s * 8, 3.0, Z + 6), B(s * 8, 3.0, Z)], "wood", SIDE, .2, (s, 0, 0)); q.box(B(s * 7.96, 1.5, Z - .03), (.10, .07, 3.0), "wood", TRIM, .1)
# what's behind the glass: a kitchen with the light on, a hall, and a small dark room with stars on the curtains
def inside(x0, x1, y0, y1, d, c, floor=WD):
	p.face([B(x0, y0, Z + d), B(x1, y0, Z + d), B(x1, y1, Z + d), B(x0, y1, Z + d)], "panel", c, .1, (0, 1, 0)); p.face([B(x0, y0, Z), B(x1, y0, Z), B(x1, y0, Z + d), B(x0, y0, Z + d)], "wood", floor, .1, (0, 0, 1)); p.face([B(x0, y1, Z), B(x1, y1, Z), B(x1, y1, Z + d), B(x0, y1, Z + d)], "panel", TRIM, .1, (0, 0, -1))
	for x, s in ((x0, 1), (x1, -1)): p.face([B(x, y0, Z), B(x, y0, Z + d), B(x, y1, Z + d), B(x, y1, Z)], "panel", c, .1, (s, 0, 0))
inside(1.4, 5.0, .45, 2.75, 2.6, WALL); inside(-2.2, .2, .45, 2.75, 3.2, WALL); inside(-6.4, -3.8, .45, 2.75, 2.0, BLUE)
q.box(B(3.9, .95, Z + 2.3), (2.0, .55, 1.0), "panel", TRIM, .1, 0, .01); q.box(B(3.9, 1.47, Z + 2.3), (2.05, .6, .04), "panel", RED_, .1); q.box(B(3.7, 2.2, Z + 2.45), (1.6, .3, .6), "panel", SHUT, .1, 0, .01); q.box(B(1.95, 1.35, Z + 2.2), (.7, .7, 1.8), "panel", TRIM, .1, 0, .06, (), 3); q.pipe([B(1.62, 1.2, Z + 1.82), B(1.62, 1.6, Z + 1.82)], .014, "metal", STL, .1, 6)
for i, c in enumerate((RED_, CURT, SHUT)): q.pipe([B(3.2 + i * .16, 1.49, Z + 2.2), B(3.2 + i * .16, 1.62 + i * .03, Z + 2.2)], .055, "metal", c, .1, 14, True)
q.pipe([B(3.05, 2.75, Z + 1.2), B(3.05, 2.42, Z + 1.2)], .006, "metal", BLK, .1, 5); q.pipe([B(3.05, 2.42, Z + 1.2), B(3.05, 2.36, Z + 1.2), B(3.05, 2.24, Z + 1.2)], .05, "metal", RED_, .1, 18, False, .20)
q.box(B(-1.0, 1.72, Z + 3.17), (.46, .03, .36), "wood", WD, .1, 0, .01); q.box(B(-1.0, 1.72, Z + 3.15), (.36, .02, .26), "panel", BLUE, .1); q.box(B(-1.85, .85, Z + 2.8), (.5, .4, .8), "wood", WD, .1, 0, .01)
# windows: frames, panes, a sill, shutters; half a curtain in each
for (x0, x1, y0, y1), n, dark in ((KIT, 2, False), (BED, 2, True)):
	w, h, cx, cy = x1 - x0, y1 - y0, (x0 + x1) / 2, (y0 + y1) / 2
	for x in (x0 - .045, x1 + .045): q.box(B(x, cy, Z - .035), (.10, .06, h + .18), "wood", TRIM, .1)
	q.box(B(cx, y1 + .06, Z - .04), (w + .24, .08, .13), "wood", TRIM, .1); q.box(B(cx, y0 - .05, Z - .06), (w + .26, .14, .06), "wood", TRIM, .1); q.box(B(cx, cy + .02, Z - .012), (w, .04, .045), "wood", TRIM, .1); q.box(B(cx, cy, Z - .012), (.05, .04, h), "wood", TRIM, .1)
	for s in (-1, 1):
		X = cx + s * (w / 2 + .30); q.box(B(X, cy, Z - .035), (.36, .04, h + .10), "wood", SHUT, .1)
		for k in range(9): q.box(B(X, y0 + .08 + k * (h - .1) / 9, Z - .060), (.28, .03, .045), "wood", SHUT, .1, Matrix.Rotation(.5, 4, "X"))
	q.pipe([B(x0, y1 - .02, Z + .07), B(x1, y1 - .02, Z + .07)], .012, "metal", BRS, .1, 6)
# the door: a frame, a screen door (the game hangs the screen), and the real one standing open behind it
for x in (DOOR[0] - .05, DOOR[1] + .05): q.box(B(x, 1.49, Z - .035), (.11, .07, 2.16), "wood", TRIM, .1)
q.box(B(-1.05, 2.58, Z - .04), (1.24, .09, .14), "wood", TRIM, .1); q.box(B(-1.05, .455, Z - .02), (1.0, .14, .03), "wood", WD, .1)
for x in (-1.49, -.61): q.box(B(x, 1.48, Z - .005), (.09, .035, 2.05), "wood", SHUT, .1)
for y, h in ((.56, .22), (1.33, .08), (2.45, .11)): q.box(B(-1.05, y, Z - .005), (.80, .035, h), "wood", SHUT, .1)
q.pipe([B(-.62, 1.30, Z - .06), B(-.62, 1.45, Z - .06)], .011, "metal", BRS, .1, 6); q.box(B(-2.05, 1.48, Z + .56), (.045, .9, 2.02), "wood", RED_, .1, 0, .01)
# the porch
X0, X1, F = -3.5, 1.7, .45; n = 24
for i in range(n): a, b = X0 + (X1 - X0) * i / n, X0 + (X1 - X0) * (i + 1) / n - .010; p.face([B(a, F, 5.0), B(b, F, 5.0), B(b, F, Z), B(a, F, Z)], "wood", DECK, .35, (0, 0, 1))
q.box(B((X0 + X1) / 2, F - .07, 4.985), (X1 - X0, .03, .13), "wood", TRIM, .2)
for i in range(26): x = X0 + .1 + i * .2; q.box(B(x, .17, 5.02), (.14, .015, .30), "wood", TRIM, .3)      # lattice under it
for s, x in ((-1, X0), (1, X1)): p.face([B(x, 0, 5.0), B(x, 0, Z), B(x, F, Z), B(x, F, 5.0)], "wood", TRIM, .3, (s, 0, 0))
for k, (y, z) in enumerate(((.30, 4.80), (.15, 4.50))): q.box(B(-1.05, y - .02, z), (1.7, .34, .045), "wood", DECK, .4); q.box(B(-1.05, (y - .04) / 2, z + .14), (1.62, .025, y - .04), "wood", TRIM, .3)
for x in (X0 + .08, -1.98, -.12, X1 - .08):
	q.box(B(x, F + 1.18, 5.10), (.115, .115, 2.36), "wood", TRIM, .1, 0, .012); q.box(B(x, F + .06, 5.10), (.17, .17, .12), "wood", TRIM, .1, 0, .01); q.box(B(x, F + 2.30, 5.10), (.17, .17, .10), "wood", TRIM, .1, 0, .01)
for a, b in ((X0 + .14, -2.04), (-.06, X1 - .14)):
	q.box(B((a + b) / 2, F + .88, 5.10), (b - a, .085, .05), "wood", TRIM, .1); q.box(B((a + b) / 2, F + .16, 5.10), (b - a, .05, .045), "wood", TRIM, .1); m = int((b - a) / .125)
	for i in range(m): q.box(B(a + (b - a) * (i + .5) / m, F + .52, 5.10), (.032, .032, .68), "wood", TRIM, .1)
for x in (X0 + .08, X1 - .08): q.box(B(x, F + .88, 6.05), (.05, 1.85, .085), "wood", TRIM, .1); [q.box(B(x, F + .50, 5.24 + i * .125), (.032, .032, .72), "wood", TRIM, .1) for i in range(14)]
# its roof, blue underneath the way they do it to keep the wasps off, and a light with a moth problem
RY = lambda z: 2.84 + (z - 4.7) * .16
n = 12
for i in range(n): a, b = X0 - .2 + (X1 - X0 + .4) * i / n, X0 - .2 + (X1 - X0 + .4) * (i + 1) / n - .006; p.face([B(a, RY(4.7), 4.7), B(b, RY(4.7), 4.7), B(b, RY(Z), Z), B(a, RY(Z), Z)], "wood", BLUE, .15, (0, 0, -1))
q.box(B((X0 + X1) / 2, RY(4.7) + .05, 4.68), (X1 - X0 + .44, .05, .17), "wood", TRIM, .1); q.pipe([B(X0 - .24, RY(4.7) + .08, 4.60), B(X1 + .24, RY(4.7) + .06, 4.60)], .05, "metal", TRIM, .2, 10)
for r in range(9): z = 4.62 + r * .29; p.face([B(X0 - .24, RY(z) + .165, z), B(X1 + .24, RY(z) + .165, z), B(X1 + .24, RY(z + .32) + .145, z + .32), B(X0 - .24, RY(z + .32) + .145, z + .32)], "plate", ROOF, .5, (0, 0, 1)); p.face([B(X0 - .24, RY(z) + .14, z), B(X1 + .24, RY(z) + .14, z), B(X1 + .24, RY(z) + .165, z), B(X0 - .24, RY(z) + .165, z)], "plate", ROOF, .5, (0, 1, 0))
LX, LY = -.22, 2.18
q.disc(B(LX, LY, Z - .03), (0, 1, 0), .075, .03, "metal", BLK, .2, 18); q.pipe([B(LX, LY, Z - .05), B(LX, LY + .06, Z - .14), B(LX, LY + .02, Z - .20)], .012, "metal", BLK, .2, 8); q.pipe([B(LX, LY + .03, Z - .20), B(LX, LY - .01, Z - .20), B(LX, LY - .06, Z - .20)], .03, "metal", BLK, .2, 16, True, .10)
# the big roof, a chimney, and somebody's idea of how to get a picture
RZ = lambda z: 2.98 + (z - 6.45) * .56
for r in range(19): z = 6.45 + r * .33; p.face([B(-8.4, RZ(z) + .03, z), B(8.4, RZ(z) + .03, z), B(8.4, RZ(z + .36) + .01, z + .36), B(-8.4, RZ(z + .36) + .01, z + .36)], "plate", ROOF, .5, (0, 1, 1)); p.face([B(-8.4, RZ(z) - .005, z), B(8.4, RZ(z) - .005, z), B(8.4, RZ(z) + .03, z), B(-8.4, RZ(z) + .03, z)], "plate", ROOF, .5, (0, 1, 0))
p.face([B(-8.4, 2.95, 6.45), B(8.4, 2.95, 6.45), B(8.4, 2.95, Z), B(-8.4, 2.95, Z)], "wood", TRIM, .1, (0, 0, -1)); q.box(B(0, 2.93, 6.44), (16.9, .04, .16), "wood", TRIM, .1); q.pipe([B(-8.5, 3.0, 6.36), B(8.5, 2.97, 6.36)], .055, "metal", TRIM, .2, 10); q.pipe([B(7.8, 2.96, 6.36), B(7.8, 2.8, 6.85), B(7.8, .2, 6.90)], .04, "metal", TRIM, .2, 8)
for r in range(14):
	y = 4.6 + r * .16
	for i in range(4): q.box(B(4.75 + i * .26 + (.13 if r % 2 else 0) - .13, y, 9.6), (.245, .62, .145), "plate", BRICK, .4 + .1 * (i % 2))
q.box(B(5.07, 6.86, 9.6), (1.24, .80, .10), "panel", CONC, .4); [q.pipe([B(4.85 + i * .44, 6.9, 9.6), B(4.85 + i * .44, 7.2, 9.6)], .11, "metal", BRICK, .4, 12, True) for i in range(2)]
AX, AZ = -3.4, 10.6; q.pipe([B(AX, 4.9, AZ), B(AX, 8.3, AZ)], .022, "metal", STL, .3, 6); q.pipe([B(AX - .15, 8.05, AZ + .9), B(AX + .15, 8.05, AZ - .9)], .014, "metal", STL, .3, 6)
for i in range(6): z = AZ + .82 - i * .33; w = .62 - i * .05; cx = AX - .137 + i * .055; q.pipe([B(cx - w, 8.07, z - w * .16), B(cx + w, 8.07, z + w * .16)], .008, "metal", STL, .3, 5)
q.pipe([B(AX, 6.2, AZ), B(AX + 1.6, 4.9, AZ - .2)], .004, "metal", BLK, .3, 4); q.pipe([B(AX, 6.2, AZ), B(AX - 1.6, 4.9, AZ - .2)], .004, "metal", BLK, .3, 4)
WARM = (1.0, .74, .42)
light("E", (LX, LY - .10, Z - .20), WARM, 26, (.14, .14), (-.05, -1, -.25)); light("E", (LX, LY - .02, Z - .30), WARM, 12, (.12, .12), (0, .2, -1)); light("E", (3.05, 2.22, Z + 1.2), (1.0, .82, .55), 46, (.3, .3), (0, -1, 0)); light("E", (3.05, 2.5, Z + 1.2), (1.0, .82, .55), 14, (.3, .3), (0, 1, 0)); light("E", (-1.0, 2.65, Z + 1.6), (1.0, .80, .52), 34, (.3, .3), (0, -1, 0)); light("E", (-5.0, 1.0, Z + 1.0), (.55, .7, 1.0), 2.0, (.2, .2), (0, 1, 0))
bake(GAME, "yard", {"lm_main": 2048}, "quick" in sys.argv, 72)
