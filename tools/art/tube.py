"""What's under the Providence: a lava tube eighty metres long, strung with wire, and a ring of places to sit.
python tube.py GAME_DIR [quick]   -> models/tube.glb, textures/tube_*.png, data/tube.json
z runs from the foot of the ladder (0) to the daylight (84). The floor is wherever the dust has settled."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit
GAME = sys.argv[1]; start(55); rnd = random.Random(55); rng = np.random.default_rng(55)
kit.palette(("c2b79c", "8f8672", "5f5a50", "3a3631", "a8441d", "c89030", "2c5e5a", "dcd3bc", "8a4a2a", "201e1c", "6c7a6e", "a9452a", "4b443c", "d5a13c", "28364a", "eee7d6"))
BONE, TAN, GREY, DARK, ORANGE, YELLOW, TEAL, PALE, RUST, BLACK, SAGE, RED, IRON, AMBER, NAVY, WHITE = range(16)
LEN = 84.0; RING = 42.0
# ---- noise that wraps round the tube
PERM = rng.permutation(4096)
def lat(ix, iy, iz): return ((PERM[(PERM[(PERM[ix & 4095] + iy) & 4095] + iz) & 4095]) / 2047.5 - 1)
def noise3(p):
	i = np.floor(p).astype(int); f = p - i; f = f * f * (3 - 2 * f); r = 0
	for a in (0, 1):
		for b in (0, 1):
			for c in (0, 1): r = r + lat(i[..., 0] + a, i[..., 1] + b, i[..., 2] + c) * np.where(a, f[..., 0], 1 - f[..., 0]) * np.where(b, f[..., 1], 1 - f[..., 1]) * np.where(c, f[..., 2], 1 - f[..., 2])
	return r
def fbm(p, o=5, g=.5): return sum(noise3(p * 2.03 ** k + 17.3 * k) * g ** k for k in range(o))
sm = lambda a, b, t: (lambda u: u * u * (3 - 2 * u))(np.clip((t - a) / (b - a), 0, 1))
cx = lambda z: 5.2 * np.sin((np.asarray(z, float) - 6) * .062) * sm(0, 14, z)
def wide(z): z = np.asarray(z, float); return 7.4 + 3.6 * np.exp(-((z - RING) / 9.5) ** 2) - 3.3 * np.exp(-((z - 63) / 4.2) ** 2) + .8 * np.sin(z * .31) - 2.6 * sm(9, 0, z) + 1.0 * sm(76, 84, z)
def tall(z): z = np.asarray(z, float); return 7.2 + 4.6 * np.exp(-((z - RING) / 10) ** 2) - 2.6 * np.exp(-((z - 63) / 4.5) ** 2) + .7 * np.sin(z * .23 + 1) - 2.4 * sm(8, 0, z)
def deck(z): z = np.asarray(z, float); return 4.0 * sm(17, 6.5, z) + 6.2 * sm(70, 83, z)          # a ledge at one end, and a slope up to the light at the other
def floor(x, z):
	x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float)); u = (x - cx(z)) / wide(z); q = np.stack([x * .22, z * 0 + 3.1, z * .22], -1); flat = 1 - .75 * np.exp(-((z - RING) / 5) ** 2) * np.exp(-((x - cx(z)) / 5.5) ** 2)
	return deck(z) + (.22 * fbm(q, 3) + .05 * np.sin(x * 3.1 + 1.6 * np.sin(z * .8)) * .5) * flat + 1.5 * sm(.55, 1.05, np.abs(u)) ** 2
def section(z, t):
	"""A point on the tube: t goes 0 to 1 across the floor and back over the top."""
	z, t = np.broadcast_arrays(np.asarray(z, float), np.asarray(t, float)); F = .34; w, h, c = wide(z), tall(z), cx(z); on = t < F; fx = c + (t / F * 2 - 1) * w * 1.0; fy = floor(fx, z)
	a = np.clip((t - F) / (1 - F), 0, 1) * math.pi; ca, sa = np.cos(a), np.sin(a); ox = np.sign(ca) * np.abs(ca) ** .86; oy = np.maximum(sa, 0) ** .80; y0 = deck(z) + 1.4 * (1 - oy) ** 2; P0 = np.stack([c + ox * w, y0 * (1 - oy) + (deck(z) + h) * oy, z], -1)
	n = np.stack([-ox, -oy, z * 0], -1); n /= np.maximum(1e-6, np.linalg.norm(n, axis=-1, keepdims=True))
	big_ = fbm(P0 * np.array([.16, .22, .10]) + 5, 4); fine = fbm(P0 * np.array([.8, 1.3, .55]) + 11, 4); lines = np.abs(((P0[..., 1] - deck(z)) * .62 + .35 * noise3(P0 * .35)) % 1 - .5) * 2           # the levels the lava stopped at, one below another
	drip = np.maximum(0, noise3(P0 * np.array([1.6, .2, 1.6]) + 31)) ** 2 * sm(.72, .95, oy); d = (big_ * 1.15 + fine * .34 - sm(.35, 1, lines) * .34 * sm(1.0, .6, oy) + drip * 1.7) * sm(0, .07, np.minimum(a, math.pi - a) / math.pi)
	Q_ = P0 + n * d[..., None]; return np.where(on[..., None], np.stack([fx, fy, z], -1), Q_), on
NZ, NT = 300, 124; Zs = np.linspace(0, LEN, NZ + 1); Ts = np.concatenate([np.linspace(0, .34, 41), np.linspace(.34, 1, NT - 40)[1:]]); NT = len(Ts); G, ON = section(Zs[:, None], Ts[None, :]); G[:, -1] = G[:, 0]
Ez = np.gradient(G, axis=0); Et = np.gradient(G, axis=1); Et[:, 0] = Et[:, -1] = (G[:, 1] - G[:, -2]) / 2; Nn = np.cross(Ez, Et); Nn /= np.maximum(1e-9, np.linalg.norm(Nn, axis=-1, keepdims=True)); mid = np.stack([cx(Zs), deck(Zs) + tall(Zs) * .45, Zs], -1)[:, None]; Nn *= np.sign((Nn * (mid - G)).sum(-1).mean())
ROCK = []
def shell():
	n = 75
	for k in range(NZ // n):
		a = k * n; g, nn = G[a:a + n + 1], Nn[a:a + n + 1]; me = bpy.data.meshes.new("lm_rock_%d" % k); R, C = g.shape[:2]; v = g.reshape(-1, 3); idx = np.arange(R * C).reshape(R, C); f = np.stack([idx[:-1, :-1], idx[1:, :-1], idx[1:, 1:], idx[:-1, 1:]], -1).reshape(-1, 4)
		fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 3]] - v[f[:, 0]]); 
		if (fn * nn.reshape(-1, 3)[f[:, 0]]).sum(-1).mean() < 0: f = f[:, ::-1]
		me.from_pydata([B(*p) for p in v], [], f.tolist()); li = np.zeros(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", li); r_, c_ = li // C, li % C
		uv = me.uv_layers.new(name="UVMap"); m = np.stack([v[li][:, 0] + v[li][:, 1], v[li][:, 2]], -1); uv.data.foreach_set("uv", m.astype(np.float32).reshape(-1)); arc = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(g, axis=1), axis=-1).mean(0))]); arc /= arc[-1]
		u2 = me.uv_layers.new(name="UV2"); u2.data.foreach_set("uv", np.stack([.004 + .992 * r_ / (R - 1), .004 + .992 * arc[c_]], -1).astype(np.float32).reshape(-1)); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
		on = ON[a:a + n + 1].reshape(-1); up = nn.reshape(-1, 3)[:, 1]; dust = np.clip(on * 1.0 + sm(.55, .9, up) * .9, 0, 1); wear = np.clip(.5 + .5 * fbm(v * .3 + 3, 3), 0, 1); col = np.stack([dust, wear, dust * 0, dust * 0 + 1], -1)
		for nm_, cc in (("Color", col), ("bounce", np.where(dust[:, None] > .5, np.array([[.30, .135, .075, 1]]), np.array([[.115, .092, .082, 1]])))): at = me.color_attributes.new(nm_, "FLOAT_COLOR", "CORNER"); at.data.foreach_set("color", cc[li].astype(np.float32).reshape(-1))
		me.color_attributes.active_color_name = "Color"; me.color_attributes.render_color_index = 0; me.normals_split_custom_set_from_vertices([B(*q) for q in nn.reshape(-1, 3)]); me.materials.append(mat("rock")); o = bpy.data.objects.new(me.name, me); kit.SC.collection.objects.link(o); ROCK.append(o)
fl = lambda x, z: float(floor(x, z)); X = lambda z, u=0.0: float(cx(z) + u * wide(z))
# ---- the wire: poles, horns, bulbs, and what hangs between them
q = Q("wire"); SPK = []; BULBS = []
def horn(x, y, z, tx, tz, s=1.0):
	d = B(tx - x, -.12, tz - z).normalized(); a = B(x, y, z); q.pipe([a - d * .10 * s, a, a + d * .14 * s, a + d * .26 * s, a + d * .34 * s], .05 * s, "metal", [TAN, SAGE, BONE][len(SPK) % 3], .6, 18, True, .21 * s); q.disc(a - d * .17 * s, d, .075 * s, .10 * s, "metal", IRON, .5, 18); q.disc(a + d * .16 * s, d, .05 * s, .05 * s, "metal", BLACK, .3, 14)
def pole(x, z, h, lean=0.0): y = fl(x, z); q.pipe([B(x, y - .3, z), B(x + lean, y + h, z)], .035, "metal", [IRON, RUST, GREY][rnd.randrange(3)], .7, 9); q.disc(B(x, y - .02, z), (0, 0, 1), .13, .05, "metal", IRON, .7, 16); return (x + lean, y + h, z)
def sagging(a, b, sag, r=.011, c=BLACK, bulbs=0, n=14):
	f = lambda t: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - sag * 4 * t * (1 - t), a[2] + (b[2] - a[2]) * t); q.pipe([B(*f(i / n)) for i in range(n + 1)], r, "rubber", c, .4, 6)
	for k in range(bulbs): p = f((k + .5) / bulbs); q.pipe([B(p[0], p[1], p[2]), B(p[0], p[1] - .07, p[2])], .014, "metal", DARK, .3, 7); q.disc(B(p[0], p[1] - .115, p[2]), (0, 0, 1), .032, .05, "metal", AMBER, .1, 12); BULBS.append([round(v, 3) for v in (p[0], p[1] - .09, p[2])])
SP = [(20, -.62), (26, .66), (32, -.70), (37, .74), (47, -.74), (52, .66), (57, -.52), (66, .50), (71, -.50)]; tops = []
for i, (z, u) in enumerate(SP): x = X(z, u); t = pole(x, z, 2.7 + (i % 3) * .3, rnd.uniform(-.12, .12)); horn(t[0], t[1] - .12, t[2], X(z), z + (2 if i % 2 else -2)); tops.append(t); SPK.append([round(t[0], 3), round(t[1] - .12, 3), round(t[2], 3)])
for a, b in zip(tops[:-1], tops[1:]): sagging(a, b, rnd.uniform(.5, 1.0), bulbs=3); sagging((a[0], a[1] - .3, a[2]), (b[0], b[1] - .25, b[2]), rnd.uniform(.9, 1.6), .008, RUST)
sagging((0.4, deck(1) + 3.4, 1.0), tops[0], .8, bulbs=4)
for i in range(22):                                        # antennas: anything long, stood on end
	z = rnd.uniform(16, 74); u = rnd.choice((-1, 1)) * rnd.uniform(.55, .82); x = X(z, u); y = fl(x, z); h = rnd.uniform(1.6, 4.4); q.pipe([B(x, y - .2, z), B(x + rnd.uniform(-.1, .1), y + h, z)], .012, "metal", [GREY, TAN, RUST][i % 3], .6, 7)
	for k in range(rnd.randint(2, 5)): w_ = rnd.uniform(.12, .5); hy = y + h - .1 - k * .28; q.pipe([B(x - w_, hy, z), B(x + w_, hy, z)], .006, "metal", GREY, .4, 6)
	if i % 3 == 0: j = min(range(len(tops)), key=lambda n: abs(tops[n][2] - z)); sagging((x, y + h, z), tops[j], .4, .006, BLACK)
# ---- the ring: six posts with six helmets, and between them six more with nothing on
C = (X(RING), RING); PLACES = []; NEW = []; HE = (1.56, 1.60, 1.50, 1.66, 1.52, 1.58); NH = (("ares", 1.72), ("kepler", 2.62), ("zebra", 1.62), ("nibs", .74), ("reg", 1.34), ("buttons", 1.02)); q = Q("ring")
for i in range(12):
	a = math.tau * i / 12 + .26; r = 3.0; x, z = C[0] + math.sin(a) * r, C[1] + math.cos(a) * r; y = fl(x, z); old = i % 2 == 0; h = HE[i // 2] if old else NH[i // 2][1]; col = (RUST, IRON) if old else (TAN, GREY)
	if not old and h < .9: q.box(B(x, y + .14, z), (.46, .40, .34), "metal", YELLOW, .6, a, .015); base = y + .31
	else: base = y
	q.pipe([B(x, base, z), B(x, y + h - .30, z)], .024, "metal", col[0], .7, 10); q.disc(B(x, base - .01, z), (0, 0, 1), .15, .035, "metal", col[1], .7, 20)
	for k in range(3): b = a + math.tau * k / 3; q.pipe([B(x, base + .22, z), B(x + math.sin(b) * .24, base + .01, z + math.cos(b) * .24)], .010, "metal", col[1], .6, 6)
	if old: q.ring(B(x, y + h - .26, z), (1, 0, 0), (0, 1, 0), .15, .012, "metal", RUST, .6, 24, 6)
	else:   # a little speaker, facing in, with a clip under it for whatever goes there
		d = B(C[0] - x, 0, C[1] - z).normalized(); q.disc(B(x, y + h - .16, z) - d * .05, d, .10, .10, "metal", SAGE, .5, 22); q.disc(B(x, y + h - .16, z) + d * .045, d, .080, .012, "metal", BLACK, .3, 22); q.ring(B(x, y + h - .30, z), (1, 0, 0), (0, 1, 0), .13, .010, "metal", GREY, .6, 24, 6)
	(PLACES if old else NEW).append([round(v, 3) for v in (x, y, z, h, a)] + ([] if old else [NH[i // 2][0]]))
	mx, mz = C[0] + math.sin(a) * .5, C[1] + math.cos(a) * .5; q.pipe([B(x, y + h - .35, z), B(x - math.sin(a) * .06, y + .5, z - math.cos(a) * .06), B(x - math.sin(a) * .5, fl(x, z) + .02, z - math.cos(a) * .5), B((x + mx) / 2, fl((x + mx) / 2, (z + mz) / 2) + .02, (z + mz) / 2), B(mx, fl(mx, mz) + .03, mz)], .009, "rubber", BLACK if old else ORANGE, .3, 6)
y = fl(*C); q.box(B(C[0], y + .10, C[1]), (.5, .5, .24), "metal", IRON, .7, .3, .02); q.disc(B(C[0], y + .22, C[1]), (0, 0, 1), .13, .06, "metal", BLACK, .4, 24); q.disc(B(C[0], y + .28, C[1]), (0, 0, 1), .05, .02, "metal", AMBER, .2, 16)
q = Q("wire"); sagging((C[0], fl(*C) + 9.5, C[1]), (C[0] + .1, fl(*C) + .3, C[1]), 0, .02, BLACK, 0, 6)
for i, t in enumerate(tops):
	if abs(t[2] - RING) < 14: sagging(t, (C[0], fl(*C) + 6.2 + i * .1, C[1]), .7, .009, BLACK, 1)
# ---- the ladder's foot and the ledge
q = Q("ledge"); y0 = fl(0, 1.2)
for s in (-1, 1): q.pipe([B(s * .25, y0 - .1, .55), B(s * .25, y0 + 5.2, .55)], .025, "metal", GREY, .5, 8)
for i in range(17): q.pipe([B(-.25, y0 + .25 + i * .3, .55), B(.25, y0 + .25 + i * .3, .55)], .016, "metal", GREY, .5, 7)
rx = [X(6.3, u) for u in np.linspace(-.80, -.22, 5)]; [q.pipe([B(x, fl(x, 6.3) - .2, 6.3), B(x, fl(x, 6.3) + .95, 6.3)], .022, "metal", YELLOW, .7, 8) for x in rx]; q.pipe([B(x, fl(x, 6.3) + .95, 6.3) for x in rx], .022, "metal", YELLOW, .7, 8)
for a in (("suitcase", (X(4, -.6), fl(X(4, -.6), 4.0), 4.0), 30, .8), ("boombox", (X(3, .55), fl(X(3, .55), 3.0), 3.0), 200, .8), ("stool", (X(24, .3), fl(X(24, .3), 24.0) - .02, 24.0), 20), ("radio", (X(50, .55), fl(X(50, .55), 50.0), 50.0), 250, 1.0), ("tape", (X(48, .3), fl(X(48, .3), 48) + .08, 48.0), 30, 1.4), ("drum", (X(29, .72), fl(X(29, .72), 29.0) - .05, 29.0), 0), ("tv", (X(55, .62), fl(X(55, .62), 55.0) - .02, 55.0), 215, 1.0), ("boombox", (X(34, -.55), fl(X(34, -.55), 34.0) - .02, 34.0), 60, .9), ("alarm", (X(39, .42), fl(X(39, .42), 39.0), 39.0), 190, 1.2)): prop(GAME, *a)
# where Gary goes: down the middle, more or less, round one side of the ring, through the neck and up to the light
WAY = [[round(X(z, u), 3), z] for z, u in ((1.6, 0), (5, .1), (9, .25), (14, .1), (19, -.1), (24, .12), (29, -.05), (34, .08), (38, .24), (42, .36), (46, .22), (50, .02), (55, -.08), (60, 0), (64, .02), (69, -.05), (74, 0), (79, 0), (83, 0))]
W_ = 1.0; NX = 40; nx, nz = 53, 175; GX = np.linspace(-13, 13, nx); GZ = np.linspace(-.5, 86.5, nz); H = floor(GX[None, :], GZ[:, None])
json.dump({"speakers": SPK, "bulbs": BULBS, "places": PLACES, "new": NEW, "ring": [round(C[0], 3), round(fl(*C), 3), RING], "way": WAY, "height": {"x0": -13.0, "z0": -.5, "dx": GX[1] - GX[0], "dz": GZ[1] - GZ[0], "nx": nx, "nz": nz, "h": np.round(H, 3).reshape(-1).tolist()},
	"wide": [round(float(wide(z)), 2) for z in range(0, 86, 2)], "mid": [round(float(cx(z)), 2) for z in range(0, 86, 2)]}, open(GAME + "/data/tube.json", "w"))
print("speakers", len(SPK), "bulbs", len(BULBS), "way", round(sum(math.dist(a, b) for a, b in zip(WAY[:-1], WAY[1:])), 1), "m")
if "data" in sys.argv: sys.exit()
shell(); kit.READY = ROCK
LAMP, SUN, SKYB, AMB = (1, .70, .38), (1, .72, .48), (.5, .62, .9), (1, .55, .2)
for i, b in enumerate(BULBS): light("E", (b[0], b[1] - .10, b[2]), LAMP, 5.5, (.12, .12), (0, -1, 0), False); light("E", (b[0], b[1] + .06, b[2]), LAMP, 2.6, (.10, .10), (0, 1, 0), i % 4 == 0)
light("E", (C[0], fl(*C) + 5.4, C[1]), LAMP, 60, (.5, .5), (0, -1, 0)); light("E", (0.2, deck(1) + 4.9, 1.1), (.70, .85, 1), 42, (.8, .8), (.1, -1, .3))
light("E", (X(84), fl(X(84), 83) + 4.4, 84.5), SUN, 1500, (8, 5), (0, -.18, -1)); light("E", (X(84), fl(X(84), 83) + 5.4, 84.4), SKYB, 700, (8, 5), (0, -.4, -1), False)
bake(GAME, "tube", {"lm_rock_%d" % k: 1024 for k in range(4)}, "quick" in sys.argv, 80)
