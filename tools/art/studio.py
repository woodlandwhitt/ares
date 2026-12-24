"""The press room: a stage, a curtain, a podium, too many lights. python studio.py GAME_DIR [quick]   -> models/studio.glb, textures/studio_*.png
The crew stand on the stage facing -z; the press are in the dark beyond it."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
GAME = sys.argv[1]; start(9); rnd = random.Random(9); p, q = P(), Q(); H = .4
# the room
p.face([B(-8, 0, -11), B(8, 0, -11), B(8, 0, 3), B(-8, 0, 3)], "cloth", WINE, .1, (0, 0, 1)); p.face([B(-8, 5.6, -11), B(8, 5.6, -11), B(8, 5.6, 3), B(-8, 5.6, 3)], "panel", BLACK, .2, (0, 0, -1))
for s in (-1, 1):
	p.face([B(s * 8, 0, -11), B(s * 8, 0, 3), B(s * 8, 1.1, 3), B(s * 8, 1.1, -11)], "wood", WOOD, .1, (-s, 0, 0)); p.face([B(s * 8, 1.1, -11), B(s * 8, 1.1, 3), B(s * 8, 5.6, 3), B(s * 8, 5.6, -11)], "cloth", GREEN, .1, (-s, 0, 0)); q.box(B(s * 7.97, 1.12, -4), (.06, 14, .07), "wood", WOOD, .1)
	for z in np.arange(-10, 3, 1.4): q.box(B(s * 7.97, .55, z), (.04, .07, 1.1), "wood", WOOD, .1)
p.face([B(-8, 0, -11), B(8, 0, -11), B(8, 5.6, -11), B(-8, 5.6, -11)], "cloth", BLACK, .2, (0, -1, 0))
# the stage, with a step along the front and a lip light under it
p.face([B(-5.2, H, -2.6), B(5.2, H, -2.6), B(5.2, H, 2.6), B(-5.2, H, 2.6)], "wood", WOOD, .15, (0, 0, 1)); p.face([B(-5.2, 0, -2.6), B(5.2, 0, -2.6), B(5.2, H, -2.6), B(-5.2, H, -2.6)], "cloth", NAVY, .1, (0, 1, 0)); q.box(B(0, H - .02, -2.62), (10.5, .06, .06), "metal", BRASS, .1); q.box(B(0, .1, -2.95), (3.0, .7, .2), "wood", WOOD, .1, 0, .01)
for s in (-1, 1): p.face([B(s * 5.2, 0, -2.6), B(s * 5.2, 0, 2.6), B(s * 5.2, H, 2.6), B(s * 5.2, H, -2.6)], "cloth", NAVY, .1, (s, 0, 0))
# the curtain: folds, deeper toward the floor
fold = lambda u, v: B(6.4 - u * 12.8, H * .3 + v * 5.3, 2.25 + (.085 * math.sin(u * 230) + .03 * math.sin(u * 97 + 1)) * (1.15 - .5 * v))
q.sheet(fold, 560, 5, "cloth", TEAL, .1)
q.box(B(0, 5.35, 2.12), (12.9, .1, .5), "cloth", ORANGE, .1, 0, .02); [q.pipe([B(-6.4 + i * .4, 5.12, 2.05), B(-6.4 + i * .4, 4.98, 2.05)], .03, "cloth", BRASS, .1, 5) for i in range(33)]
# podium: a wooden box with a slope, a seal (the game hangs it) and a hedge of microphones
PX, PZ = .55, -1.75
q.box(B(PX, H + .06, PZ), (.86, .62, .12), "wood", WOOD, .1, 0, .012); q.box(B(PX, H + .60, PZ), (.72, .48, 1.0), "wood", WOOD, .1, 0, .012); T = Matrix.Rotation(math.radians(-14), 4, "X"); q.box(B(PX, H + 1.15, PZ), (.92, .66, .06), "wood", WOOD, .1, T, .012); q.box(B(PX, H + 1.19, PZ + .02), (.5, .36, .02), "metal", CREAM, .1, T)
for s in (-1, 1): q.box(B(PX + s * .33, H + .6, PZ - .245), (.05, .03, .98), "metal", BRASS, .1)
for i, (dx, c, r) in enumerate(((-.30, BLACK, .030), (-.21, STEEL, .024), (-.12, BLACK, .034), (-.03, BRASS, .022), (.05, BLACK, .030), (.14, STEEL, .034), (.23, BLACK, .024), (.31, BLACK, .032))):
	a, b = Vector(B(PX + dx * .9, H + 1.22, PZ - .22)), Vector(B(PX + dx * .55, H + 1.40 + (i % 3) * .035, PZ + .02 + (i % 2) * .03)); m = (a + b) / 2 + Vector((dx * .15, .06, .06)); q.pipe([a, m, b], .007, "metal", STEEL, .1, 6); d = (Vector(B(PX, H + 1.62, PZ + .7)) - b).normalized(); q.pipe([b - d * .05, b, b + d * .035, b + d * .055], r * .75, "metal", c, .1, 10, True); q.pipe([b + d * .02, b + d * .06], r, "metal", c, .1, 12, True)
	if i % 2: q.box(b - d * .03, (.07, .05, .045), "metal", [RED, YELLOW, TEAL, WHITE][i // 2], .1, 0, .004)
q.pipe([B(PX + .32, H + 1.18, PZ + .2), B(PX + .32, H + 1.32, PZ + .2)], .032, "metal", WHITE, .0, 12, True)                                       # water, for the pauses
# flags nobody has to recognise
for s in (-1, 1):
	x = s * 4.3; q.disc(B(x, H, 1.3), (0, 0, 1), .19, .05, "metal", BRASS, .1, 18); q.pipe([B(x, H, 1.3), B(x, H + 2.75, 1.3)], .018, "metal", BRASS, .1, 8); q.disc(B(x, H + 2.75, 1.3), (0, 0, 1), .035, .06, "metal", BRASS, .1, 10)
	for k, c in enumerate((ORANGE, CREAM, NAVY)): q.sheet(lambda u, v, k=k: B(x - s * (.03 + (k / 3 + u / 3) * .62 * (.55 + .45 * v)), H + 2.62 - (1 - v) * 1.75 + (k + u) * .05 * (1 - v), 1.3 + .07 * math.sin((k + u) * 5 + v * 2)), 6, 8, "cloth", c, .1, True)
# the rig: a truss and lamps, all pointed at them
for z in (-5.4, -5.75): q.pipe([B(-6.5, 4.9, z), B(6.5, 4.9, z)], .035, "metal", BLACK, .2, 6)
q.pipe([B(-6.5, 5.2, -5.57), B(6.5, 5.2, -5.57)], .035, "metal", BLACK, .2, 6); [q.pipe([B(x, 4.9, -5.4 - .35 * (i % 2)), B(x + .4, 5.2, -5.57)], .015, "metal", BLACK, .2, 5) for i, x in enumerate(np.arange(-6.4, 6.2, .4))]
LAMPS = []
for x in (-4.4, -2.2, 0, 2.2, 4.4):
	at = Vector(B(x, 4.45, -5.5)); d = (Vector(B(x * .25, 1.4, .4)) - at).normalized(); q.pipe([at + Vector((0, 0, .42)), at], .02, "metal", STEEL, .1, 6); q.pipe([at - d * .28, at - d * .2, at + d * .12, at + d * .2], .19, "metal", BLACK, .2, 18, True); q.pipe([at + d * .18, at + d * .22], .215, "metal", STEEL, .2, 18); LAMPS.append([*(at + d * .205), *d])
for s in (-1, 1):          # floods on stands, either side
	x, z = s * 5.7, -4.6; [q.pipe([B(x, 1.0, z), B(x + math.cos(a) * .5, .02, z + math.sin(a) * .5)], .018, "metal", BLACK, .2, 6) for a in (.3, 2.4, 4.5)]; q.pipe([B(x, .9, z), B(x, 2.3, z)], .024, "metal", STEEL, .2, 8); d = (Vector(B(s * .8, 1.3, .3)) - Vector(B(x, 2.35, z))).normalized(); U = Vector((0, 0, 1)); V_ = d.cross(U).normalized()
	for u, v in ((-.2, 0), (.2, 0), (-.2, .38), (.2, .38)): at = Vector(B(x, 2.2 + v, z)) + V_ * u; q.pipe([at - d * .16, at, at + d * .06], .15, "metal", BLACK, .2, 14, True, .17); LAMPS.append([*(at + d * .066), *d])
# where the broadcast is looked at from
for s, x in ((0, -1.9), (1, 3.1)):
	z = -8.2; q.box(B(x, .25, z), (1.6, 1.6, .5), "wood", DARK, .2, 0, .02); q.pipe([B(x, .5, z), B(x, 1.55, z)], .07, "metal", STEEL, .2, 12); q.disc(B(x, .5, z), (0, 0, 1), .42, .12, "metal", GREY, .2, 20); q.box(B(x, 1.85, z), (.42, .86, .50), "metal", TEAL if s else GREY, .2, 0, .05, (), 2); q.box(B(x, 1.88, z + .5), (.34, .3, .36), "metal", BLACK, .2, 0, .02)
	for dx, dy in ((-.1, .1), (.1, .1), (0, -.1)): q.pipe([B(x + dx, 1.85 + dy, z - .42 + 1.0 - .56 - .1), B(x + dx, 1.85 + dy, z + .62)], .06, "metal", BLACK, .1, 12, True)
# a monitor for the talent, so they can see how it's going
q.box(B(-2.75, H + .35, -1.55), (.62, .5, .7), "metal", STEEL, .2, math.radians(32), .02); prop(GAME, "tv", (-2.75, H + .70, -1.55), 32, 1.0)
for x, z in ((-4.7, -2.2), (4.7, -2.2), (-3.7, -2.35), (3.7, -2.35)): prop(GAME, "plant", (x, H, z), rnd.uniform(0, 360), 2.6)
for i, (x, z) in enumerate(((-6.6, -1.6), (6.5, -1.0))): prop(GAME, "stool", (x, 0, z), 30 * i)
for i in range(9): x0 = rnd.uniform(-6, 6); q.pipe([B(x0 + t * rnd.uniform(-.5, .5) * 3, .012, -8 + t * 5.6 + math.sin(t * 9 + i) * .2) for t in np.linspace(0, 1, 16)], .012, "rubber", BLACK, .1, 5)      # cables
# rows of folding chairs
CH = []
for r, z in enumerate((-4.2, -5.35, -6.5)):
	for i in range(7): x = -3.6 + i * 1.2 + (r % 2) * .45 + rnd.uniform(-.08, .08); CH.append((x, z)); y = rnd.uniform(-.2, .2); R = Matrix.Rotation(y, 4, "Z"); q.box(B(x, .44, z), (.42, .4, .03), "metal", DARK, .3, R, .008); q.box(B(x, .74, z - .21), (.42, .03, .24), "metal", DARK, .3, R, .008); [q.pipe([B(x + sx * .19, 0, z + sz * .19), B(x + sx * .19, .44 if sz > 0 else .8, z + sz * .19)], .011, "metal", BLACK, .2, 5) for sx in (-1, 1) for sz in (-1, 1)]
KEY, WARM, BLUE = (1, .93, .80), (1, .78, .5), (.45, .6, 1)
for x, y, z in [(l[0], l[2], -l[1]) for l in LAMPS[:5]]: light("E", (x, y, z - .0), KEY, 170, (.36, .36), (-x * .8, -3.0, 6.0))
for s in (-1, 1): light("E", (s * 5.6, 1.7, -4.7), KEY, 60, (.6, .4), (-s * .75, 0, 1)); light("E", (s * 5.6, 5.0, 1.9), WARM, 70, (.3, .3), (-s * .5, -1, -.6)); light("E", (s * 7.7, 3.0, -8), BLUE, 14, (.3, 1.2), (-s, -.3, .2))
light("E", (0, 5.0, .9), WARM, 130, (9, .1), (0, -1, .62), False); light("E", (0, .3, -2.75), WARM, 10, (9, .05), (0, .1, -1), False)
json.dump({"stage": H, "podium": [PX, H, PZ], "chairs": CH, "lamps": [[l[0], l[2], -l[1], l[3], l[5], -l[4]] for l in LAMPS], "tv": [-2.75, H + .70, -1.55, 32]}, open(GAME + "/data/studio.json", "w"))
bake(GAME, "studio", {"lm_main": 1024}, "quick" in sys.argv, 160)
