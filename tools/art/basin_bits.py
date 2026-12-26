"""Things people left in the Basin, and the jetpack. python basin_bits.py GAME_DIR   -> models/basin_bits.glb. Paint's in the vertices."""
import sys, os
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "hulls.py")).read()
exec(compile(src.split("# ---- the capsule")[0], "hulls.py", "exec"))
import json
from mathutils import noise
V = Vector; RED, WHITE, WOOD, IRON, GOLD, BLUE, OLIVE, YEL, PINK, GREENL, NAVY, GREY, ROCK = map(L, ("#b5301f", "#f1ece0", "#94714c", "#55575a", "#c08a2c", "#3f6f9a", "#6a7048", "#d9a22a", "#e08f86", "#6d8a4e", "#22304a", "#9a968c", "#ff0000"))
fresh(); r = random.Random(12); tau = math.tau
# ---- the jetpack: two fire extinguishers, a tray, a harness, and a kettle's worth of pipe
m = Mesh("jetpack")
for s in (-1, 1):
	x = s * .105; m.lathe([(.001, .66), (.030, .655), (.062, .630), (.076, .590), (.078, .54), (.078, .10), (.070, .070), (.040, .058), (.001, .056)], RED, .45, 24, M=Matrix.Translation((x, 0, 0)))
	m.lathe([(.0785, .47), (.0795, .468), (.0795, .392), (.0785, .39)], WHITE, .2, 24, M=Matrix.Translation((x, 0, 0))); m.pipe([(x, 0, .64), (x, 0, .70)], .018, GOLD, .3, 10); m.box((x, .005, .715), (.075, .022, .018), IRON, .4, bev=.004); m.pipe([(x, 0, .70), (x + s * .05, .03, .74), (x + s * .115, .02, .66), (x + s * .12, 0, .40), (x + s * .11, 0, .06)], .010, DARK, .4, 8)
	m.lathe([(.020, .07), (.026, .03), (.040, -.06), (.048, -.085)], IRON, .5, 18, M=Matrix.Translation((x + s * .02, 0, 0)), thick=.004); m.box((x, .088, .43), (.050, .003, .032), YEL, .2, bev=.002)
m.box((0, 0, .33), (.30, .030, .035), GREY, .5, bev=.006); m.box((0, 0, .14), (.30, .030, .035), GREY, .5, bev=.006); m.box((0, -.060, .36), (.26, .055, .42), OLIVE, .5, bev=.025)
for s in (-1, 1): m.pipe([(s * .085, -.09, .56), (s * .095, -.17, .60), (s * .10, -.24, .54), (s * .10, -.25, .40), (s * .10, -.19, .24), (s * .10, -.09, .17)], .014, YEL, .4, 6)
m.box((0, -.25, .40), (.20, .012, .030), YEL, .4, bev=.004); m.box((0, -.262, .40), (.042, .012, .042), IRON, .4, bev=.004)
m.out()
m = Mesh("bench"); m.box((0, 0, .78), (1.3, .56, .05), WOOD, .6, bev=.006)
for s in (-1, 1): [m.pipe([(s * .52, 0, .77), (s * .60, q * .30, .0)], .022, WOOD, .6, 6) for q in (-1, 1)]; m.pipe([(s * .56, -.17, .34), (s * .56, .17, .34)], .016, WOOD, .6, 6)
m.box((.40, .05, .84), (.24, .18, .07), IRON, .5, bev=.006); m.pipe([(-.45, -.1, .815), (-.18, .02, .815)], .012, IRON, .4, 8); m.out()
# ---- a door, and that's all
m = Mesh("door_frame"); [m.box((s * .50, 0, 1.06), (.11, .16, 2.12), WHITE, .7, bev=.008) for s in (-1, 1)]; m.box((0, 0, 2.17), (1.12, .16, .11), WHITE, .7, bev=.008); m.box((0, 0, .02), (1.12, .34, .05), GREY, .7, bev=.008); m.out()
m = Mesh("door_leaf"); m.box((.44, 0, 1.06), (.87, .045, 2.06), TEAL, .55, bev=.006)
for z, h in ((.52, .72), (1.50, .84)): [m.box((.44 + s * .20, q * .022, z), (.30, .012, h), L("#276a66"), .5, bev=.006) for s in (-1, 1) for q in (-1, 1)]
[m.lathe([(.001, .066), (.022, .062), (.033, .045), (.028, .028), (.012, .018), (.012, .0)], BRASS, .4, 16, M=Matrix.Translation((.80, q * .022, 1.0)) @ Matrix.Rotation(-q * math.pi / 2, 4, "X")) for q in (-1, 1)]; m.box((.44, -.024, 1.62), (.12, .006, .05), BRASS, .3, bev=.002); m.out()
# ---- flags and signs
m = Mesh("flagpole"); m.pipe([(0, 0, -.25), (0, 0, 2.55)], .020, GREY, .4, 10); m.lathe([(.001, 2.62), (.028, 2.60), (.036, 2.575), (.02, 2.55)], GOLD, .3, 14); [m.pipe([(0, 0, .42), (math.cos(tau * i / 3) * .30, math.sin(tau * i / 3) * .30, -.05)], .012, GREY, .4, 6) for i in range(3)]; m.out()
m = Mesh("sign"); m.pipe([(0, 0, -.25), (0, 0, 1.18)], .028, GREY, .6, 8); m.box((0, -.030, 1.20), (.98, .020, .66), YEL, .45, bev=.012); m.box((0, -.041, 1.20), (.90, .004, .58), L("#1c1a18"), .4, bev=.004); m.box((0, -.0435, 1.20), (.875, .003, .555), YEL, .4, bev=.004); m.out()
# ---- loot
m = Mesh("crate"); m.box((0, 0, .16), (.62, .42, .32), CREAM, .7, bev=.014); [m.box((s * .24, 0, .16), (.05, .43, .33), ORANGE, .6, bev=.008) for s in (-1, 1)]; m.box((0, 0, .325), (.56, .36, .012), DARK, .2); m.box((0, -.213, .22), (.09, .02, .07), IRON, .4, bev=.004); m.out()
m = Mesh("crate_lid"); m.box((0, -.21, .025), (.64, .44, .05), CREAM, .7, bev=.012); [m.box((s * .24, -.21, .027), (.05, .45, .055), ORANGE, .6, bev=.008) for s in (-1, 1)]; m.out()
m = Mesh("cell"); m.lathe([(.001, .155), (.012, .154), (.013, .146), (.036, .142), (.038, .136), (.038, .008), (.034, .0), (.001, .0)], BLUE, .4, 20); m.lathe([(.0385, .10), (.0392, .099), (.0392, .062), (.0385, .061)], WHITE, .2, 20); m.out()
m = Mesh("valve"); ring = [(.055 * math.cos(tau * i / 20), .055 * math.sin(tau * i / 20), .085) for i in range(21)]; m.pipe(ring, .010, RED, .4, 8); [m.pipe([(0, 0, .085), (.052 * math.cos(tau * i / 4), .052 * math.sin(tau * i / 4), .085)], .006, RED, .4, 6) for i in range(4)]; m.pipe([(0, 0, .0), (0, 0, .10)], .014, BRASS, .3, 10); m.pipe([(-.06, 0, .025), (.06, 0, .025)], .024, BRASS, .4, 12); m.out()
m = Mesh("coil"); [m.pipe([((.055 + .004 * (k % 2)) * math.cos(tau * i / 18), (.055 + .004 * (k % 2)) * math.sin(tau * i / 18), .010 + k * .011) for i in range(19)], .0062, L("#b5602a"), .4, 6) for k in range(5)]; m.out()
m = Mesh("rounder"); b = bmesh.new(); bmesh.ops.create_icosphere(b, subdivisions=3, radius=.115)
for v in b.verts: v.co *= 1 + .05 * noise.noise(v.co * 14)
m.add(b, L("#a87858"), .5, Matrix.Translation((0, 0, .10))); m.out()
# ---- a shelter: half a barrel of parachute on hoops
m = Mesh("shelter"); n = 14
for k in range(6):
	b = bmesh.new(); y0, y1 = -1.0 + k / 3, -1.0 + (k + 1) / 3; f = lambda i, y: V((math.cos(math.pi * i / n) * .95 * (1 - .05 * math.cos(y * 9.4)), y, math.sin(math.pi * i / n) * 1.12 * (1 - .05 * math.cos(y * 9.4)))); q = [[b.verts.new(f(i, y)) for i in range(n + 1)] for y in (y0, (y0 + y1) / 2, y1)]
	for a, c in zip(q[:-1], q[1:]):
		for i in range(n): b.faces.new([a[i], a[i + 1], c[i + 1], c[i]]).smooth = True
	m.add(b, ORANGE if k % 2 else WHITE, .5)
[m.pipe([(math.cos(math.pi * i / 16) * .93, y, math.sin(math.pi * i / 16) * 1.10) for i in range(17)], .014, GREY, .4, 6) for y in (-1.0, 0, 1.0)]; m.out()
m = Mesh("shelter_pack"); m.pipe([(-.34, 0, .13), (.34, 0, .13)], .125, ORANGE, .5, 18); [m.pipe([(x + .0, .128 * math.cos(tau * i / 16), .13 + .128 * math.sin(tau * i / 16)) for i in range(17)], .010, OLIVE, .4, 6) for x in (-.2, .2)]; m.out()
# ---- the ball field
def slab(name, pts, h, col): m = Mesh(name); b = bmesh.new(); a = [b.verts.new((x, y, h)) for x, y in pts]; c = [b.verts.new((x, y, -.10)) for x, y in pts]; b.faces.new(a); n = len(pts); [b.faces.new([a[(i + 1) % n], a[i], c[i], c[(i + 1) % n]]) for i in range(n)]; bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); m.add(b, col, .4); m.out()
slab("plate", [(-.216, .216), (-.216, 0), (0, -.216), (.216, 0), (.216, .216)], .025, WHITE); slab("base", [(-.20, -.20), (.20, -.20), (.20, .20), (-.20, .20)], .055, WHITE); slab("rubber", [(-.305, -.076), (.305, -.076), (.305, .076), (-.305, .076)], .030, WHITE)
m = Mesh("backstop"); P_ = [(-2.6, .9), (-1.0, 0), (1.0, 0), (2.6, .9)]
for x, y in P_: m.pipe([(x, y, -.3), (x, y, 2.6)], .035, IRON, .6, 8)
for (x0, y0), (x1, y1) in zip(P_[:-1], P_[1:]):
	for z in (.05, 1.3, 2.55): m.pipe([(x0, y0, z), (x1, y1, z)], .018, IRON, .6, 6)
	n = 16
	for i in range(-9, n + 1):
		for sg in (1, -1):
			a, c = [], []
			for t in (0, 1): a.append(i / n + t * 2.5 / 2.02 * .62)
			x_ = [min(1, max(0, q)) for q in a]; z_ = [.05 + 2.5 * ((q - a[0]) / (a[1] - a[0])) for q in x_]
			if x_[1] - x_[0] < .02: continue
			if sg < 0: x_ = [1 - q for q in x_]
			m.pipe([(x0 + (x1 - x0) * x_[0], y0 + (y1 - y0) * x_[0], z_[0]), (x0 + (x1 - x0) * x_[1], y0 + (y1 - y0) * x_[1], z_[1])], .0045, GREY, .4, 3)
m.out()
# ---- the boneyard: machines that came first, and stopped
def leg(m, a, foot, w=.035, c=GREY): m.pipe([a, ((a[0] + foot[0]) / 2, (a[1] + foot[1]) / 2, (a[2] + foot[2]) / 2 + .05), foot], w, c, .6, 8); m.lathe([(.001, .05), (.05, .045), (.16, .015), (.17, -.02)], c, .6, 14, M=Matrix.Translation(foot))
m = Mesh("probe_a"); m.lathe([(.001, 1.05), (.52, 1.02), (.60, .92), (.60, .60), (.48, .50), (.001, .48)], GOLD, .6, 8)          # a lander, sat down for good
for i in range(3): a = tau * i / 3 + .3; leg(m, (math.cos(a) * .5, math.sin(a) * .5, .62), (math.cos(a) * 1.25, math.sin(a) * 1.25, .03)); m.box((math.cos(a + 1.05) * .92, math.sin(a + 1.05) * .92, .98), (.78, .52, .025), NAVY, .5, (0, .10, a + 1.05), .006)
m.pipe([(0, 0, 1.0), (.05, 0, 1.65)], .025, GREY, .5, 8); m.lathe([(.001, .0), (.20, .03), (.36, .12), (.42, .20)], WHITE, .6, 24, M=Matrix.Translation((.05, 0, 1.62)) @ Matrix.Rotation(.7, 4, "Y"), thick=.012); m.pipe([(.05, 0, 1.62), (.26, 0, 1.86)], .012, GREY, .4, 6); m.box((-.2, .1, 1.12), (.22, .22, .16), WHITE, .5, bev=.01); m.out()
m = Mesh("probe_b"); m.box((0, 0, .72), (1.25, .72, .30), WHITE, .7, bev=.03); m.box((0, 0, .89), (1.55, 1.02, .035), NAVY, .6, (0, .05, 0), .006)           # a rover that nearly made it
for x in (-.62, .02, .66):
	for s in (-1, 1): m.lathe([(.05, -.10), (.23, -.10), (.245, -.07), (.245, .07), (.23, .10), (.05, .10)], DARK, .7, 20, M=Matrix.Translation((x, s * .62, .22 - (.10 if x > .5 and s > 0 else 0))) @ Matrix.Rotation(math.pi / 2, 4, "X")); m.pipe([(x, s * .62, .24), (x, s * .42, .62)], .024, GREY, .5, 6)
m.pipe([(.48, .15, .88), (.52, .15, 1.55)], .028, GREY, .5, 8); m.box((.54, .15, 1.62), (.16, .34, .16), WHITE, .5, (0, .22, .0), .02); [m.lathe([(.001, .02), (.045, .018), (.050, .0), (.050, -.04)], DARK, .2, 16, M=Matrix.Translation((.635, .15 + s * .09, 1.60)) @ Matrix.Rotation(math.pi / 2 + .22, 4, "Y")) for s in (-1, 1)]; m.out()
m = Mesh("probe_c"); m.lathe([(.001, .42), (.16, .39), (.30, .29), (.40, .13), (.42, .0), (.40, -.13), (.30, -.29), (.16, -.39), (.001, -.42)], STEEL, .5, 28, M=Matrix.Translation((0, 0, .26)) @ Matrix.Rotation(.5, 4, "X"))      # the very first: a ball with four whiskers
[m.pipe([(sx * .22, sy * .22, .45), (sx * .9, sy * 1.5, .75 + .3 * (sx > 0)), (sx * 1.3, sy * 2.2, .70 + .2 * (sx > 0))], .010, STEEL, .5, 6) for sx in (-1, 1) for sy in (-1, 1)]; m.out()
m = Mesh("probe_d"); m.pipe([(-.9, 0, .35), (.9, .1, .52)], .30, CREAM, .75, 16); m.box((-.2, 1.25, .40), (1.0, 2.0, .03), NAVY, .7, (.18, .06, .1), .006); m.box((.4, -1.3, .15), (1.0, 1.9, .03), NAVY, .7, (-.05, .22, -.25), .006); [m.pipe([(x, .2, .42), (x, 2.2, .52)], .010, GREY, .5, 4) for x in (-.6, .1)]; m.lathe([(.02, .0), (.12, .10), (.30, .38), (.34, .46)], IRON, .7, 18, M=Matrix.Translation((-1.15, 0, .34)) @ Matrix.Rotation(-math.pi / 2, 4, "Y"), thick=.012); m.out()
# ---- the listening field
m = Mesh("horn"); m.pipe([(0, 0, -.3), (.02, 0, 2.1)], .030, IRON, .7, 8); m.lathe([(.035, .0), (.045, .10), (.085, .24), (.17, .38), (.29, .47), (.30, .48)], GREY, .75, 22, M=Matrix.Translation((.02, -.02, 2.1)) @ Matrix.Rotation(math.pi / 2, 4, "X"), thick=.01); m.box((.02, .06, 2.1), (.13, .12, .13), IRON, .6, bev=.01); m.pipe([(.02, .1, 2.05), (.05, .2, 1.0), (.04, .15, .05), (.3, .5, .02), (.9, .7, .015)], .008, DARK, .3, 5); m.out()
# ---- somebody's idea of a holiday
m = Mesh("pool")
for k, (z, c) in enumerate(((.075, BLUE), (.205, WHITE), (.335, BLUE))): m.lathe([(1.35 + .085 * math.cos(math.pi / 2 - tau * i / 14), z + .085 * math.sin(math.pi / 2 - tau * i / 14)) for i in range(15)], c, .4, 48)
m.lathe([(.001, .19), (1.30, .19)], L("#b77a50"), .3, 40); m.out()
# ---- the arch: one piece of rock with a hole in it. Red in the paint tells the ground's shader it's bare rock
m = Mesh("arch"); b = bmesh.new(); N_, K = 54, 22; rings = []
for i in range(N_ + 1):
	a = -.10 + (math.pi + .20) * i / N_; c = V((math.cos(a) * 8.6, 0, math.sin(a) * 7.6)); u = V((math.cos(a), 0, math.sin(a))); w = 1.55 + 1.5 * abs(math.cos(a)) ** 2.2; row = []
	for k in range(K):
		q = tau * k / K; p = c + u * math.cos(q) * w * .92 + V((0, 1, 0)) * math.sin(q) * w * 1.15; p += (p - c).normalized() * (noise.noise(p * .45) * 1.0 + noise.noise(p * 1.3 + V((3, 1, 7))) * .42 + .18 * math.sin(p.z * 3.2)); row.append(b.verts.new(p))
	rings.append(row)
for a_, c_ in zip(rings[:-1], rings[1:]):
	for k in range(K): b.faces.new([a_[k], c_[k], c_[(k + 1) % K], a_[(k + 1) % K]]).smooth = True
bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); m.add(b, (1.0, .3, .92), .0); m.out()
save("basin_bits")
