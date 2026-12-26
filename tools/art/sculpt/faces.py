"""What each face can do. For every corner of a head: how much it goes with the jaw, the lips, the brows and the corners of the mouth, and how
long the fur is there. The game bends the face with these (shaders/face.gdshaderinc), so a mouth's part of a face and not a flap on it."""
import numpy as np
def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
# mouth: middle, half width, how much the corners turn up (y per x squared). brow: middle of the left one, size. fur: longest, in head units. bare: places with none
F = {
	"ares": dict(mouth=(0, -.0620, .148), w=.044, curve=3.0, bow=16, brow=(.048, .094, .082), br=(.052, .024, .05), fur=.017, bare=[((0, -.004, .165), .036), ((.043, .040, .094), .034)]),
	"cub": dict(mouth=(0, -.0520, .122), w=.034, curve=5.0, bow=18, brow=(.046, .094, .078), br=(.046, .024, .05), fur=.012, bare=[((0, -.004, .138), .026), ((.048, .036, .078), .040)]),
	"zebra": dict(mouth=(0, -.0850, .224), w=.040, curve=2.0, bow=20, brow=(.056, .087, .060), br=(.050, .026, .05), fur=.006, bare=[((0, -.060, .215), .052), ((.062, .050, .058), .032)]),
	"kepler": dict(mouth=(0, -.0700, .203), w=.038, curve=4.0, bow=20, brow=(.054, .090, .055), br=(.048, .024, .05), fur=.007, bare=[((0, -.050, .190), .044), ((.056, .052, .057), .036)]),
	"buttons": dict(mouth=(0, -.0620, .100), w=.036, curve=4.0, bow=14, brow=(.054, .080, .080), br=(.046, .024, .05), fur=.019, bare=[((0, .006, .115), .046), ((.052, .040, .084), .030)]),
	"reg": dict(mouth=(0, .010, .125), w=.030, curve=0.0, bow=0, beak=True, brow=(.042, .088, .042), br=(.044, .024, .04), fur=.0, bare=[]),
	"nibs": dict(mouth=(0, -.0170, .124), w=.024, curve=6.0, bow=34, brow=(.034, .103, .046), br=(.040, .022, .04), fur=.010, bare=[((0, .008, .138), .022), ((.038, .056, .062), .034)]),
	"gary": dict(mouth=(0, -.0380, .104), w=.044, curve=9.0, bow=13, brow=(.044, .076, .080), br=(.046, .024, .05), fur=.020, bare=[((0, .004, .105), .036), ((.044, .040, .075), .032)]),
	"ian": dict(mouth=(0, -.0400, .088), w=.035, curve=8.0, bow=12, brow=(.034, .0750, .072), br=(.040, .020, .04), fur=0, bare=[]),
	"shelby": dict(mouth=(0, -.0385, .084), w=.030, curve=8.0, bow=14, brow=(.032, .0720, .068), br=(.036, .018, .04), fur=0, bare=[]),
}
PEOPLE = ("ian", "shelby")
def weights(who, v):
	"""rgba for every vertex: jaw, lips, brows, corners; and how long the fur is."""
	c, L = np.zeros((len(v), 4), np.float32), np.zeros(len(v), np.float32)
	if who not in F: return c, L
	f = F[who]; m, w = np.array(f["mouth"]), f["w"]; x, y, z = v.T; ax = np.abs(x); lip = m[1] + f["curve"] * x * x; front = sm(m[2] - w * 2.4, m[2] - w * 1.0, z)
	split = sm(w * 1.15, w * .70, ax)                                     # a clean edge where the lips part, and a soft one past the corners
	hard, soft = sm(lip + .0012, lip - .0012, y), sm(lip + w * .55, lip - w * .75, y)
	c[:, 0] = np.clip((hard * split + soft * (1 - split)) * front, 0, 1) * sm(m[1] - w * 4.2, m[1] - w * 2.0, y)
	deep = (m[2] - f["bow"] * x * x) - z > .0045                           # inside: the top teeth stay where they are; the tongue doesn't
	c[:, 0] = np.where(deep & (ax < w * .95) & (y > m[1] - .026) & (y < m[1] + .022) & (z > m[2] - .075), sm(m[1] - .0062, m[1] - .0075, y - f["curve"] * x * x), c[:, 0])
	if f.get("beak"): c[:, 0] = 0
	d = np.sqrt((x / (w * 1.35)) ** 2 + ((y - m[1]) / (w * .75)) ** 2 + ((z - m[2]) / (w * 1.7)) ** 2); c[:, 1] = np.exp(-d * d * 1.1)
	b = np.array(f["brow"]); r = np.array(f["br"]); e = ((ax - b[0]) / r[0]) ** 2 + ((y - b[1]) / r[1]) ** 2 + ((z - b[2]) / r[2]) ** 2; c[:, 2] = np.exp(-e * 1.2)
	k = ((ax - w) / (w * .75)) ** 2 + ((y - (m[1] + f["curve"] * w * w)) / (w * .85)) ** 2 + ((z - m[2] + w * .5) / (w * 1.4)) ** 2; c[:, 3] = np.exp(-k * 1.2)
	L[:] = f["fur"]
	for at, r in f["bare"]: q = np.sqrt((ax - abs(at[0])) ** 2 + (y - at[1]) ** 2 + (z - at[2]) ** 2); L *= sm(r * .80, r * 1.5, q)
	L *= .35 + .65 * sm(.12, .02, z)                                         # short on the face, long round the back of it
	return c, L
