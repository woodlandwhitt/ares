"""The crew of the Ares, and the suits of the crew before them. python crew.py OUT_DIR [who,...]
Sculpts each body and head (y up, facing +z), bakes textures, and saves the pieces for rig.py to put on the skeleton."""
import sys, os, json, pickle, numpy as np
from sculpt import *
OUT = sys.argv[1]; WHO = sys.argv[2].split(",") if len(sys.argv) > 2 else None
CREAM, ORANGE, TEAL, BRASS, DARK, RUB = "#e6dac0", "#dc5f22", "#2f7f7a", "#b88a3e", "#2a2622", "#33302d"
# legs, torso, arms, shoulders, girth, whole size, head size, how far the head sits up and forward, helmet size, accent
C = {
	"ares": dict(leg=.93, torso=1.06, arm=1.0, sh=1.18, g=1.14, S=1.0, HS=1.0, helm=.265, up=.17, fwd=.01, accent=ORANGE),
	"zebra": dict(leg=.95, torso=.95, arm=.98, sh=1.0, g=.92, S=.97, HS=.95, helm=.262, up=.16, fwd=.03, accent=TEAL),
	"kepler": dict(leg=1.18, torso=.95, arm=1.12, sh=.98, g=.95, S=1.12, HS=1.12, helm=.262, neck=1.22, up=0, fwd=.10, accent="#d9a13a"),
	"buttons": dict(leg=.62, torso=.92, arm=.86, sh=1.0, g=1.22, S=.62, HS=1.28, helm=.262, up=.18, fwd=.0, accent="#5f8f9e"),
	"reg": dict(leg=.78, torso=.95, arm=1.05, sh=.95, g=1.0, S=.88, HS=1.05, helm=.24, up=.12, fwd=.07, accent="#9c3f33"),
	"nibs": dict(leg=.7, torso=1.15, arm=.85, sh=.85, g=.92, S=.4, HS=1.5, helm=.225, up=.16, fwd=.01, accent="#c98a2e"),
	"gary": dict(leg=.66, torso=1.0, arm=1.28, sh=1.0, g=1.1, S=.78, HS=1.1, helm=.235, up=.15, fwd=.04, accent="#7d8f4e"),
	"spokes": dict(leg=1.02, torso=1.02, arm=1.0, sh=1.06, g=.96, S=1.04, HS=1.0, helm=.235, up=.16, fwd=.012, accent=ORANGE, plain=True),
	"human": dict(leg=1.0, torso=1.0, arm=1.0, sh=1.0, g=.98, S=1.03, HS=1.0, helm=.2, up=.15, fwd=.0, accent="#6b2f22"),
}
def joints(c):
	"""Where the skeleton's joints go for this body, before its overall size is applied."""
	c["up"] = .68 * c["helm"] * c["HS"] + c.get("neck", 0); l, t, a, s = c["leg"], c["torso"], c["arm"], c["sh"]; hip = .104 + .828 * l; J = {"pelvis": (0, hip - .015, -.03), "hip": (.125 * (.6 + .4 * c["g"]), hip, 0)}
	J["knee"] = (J["hip"][0], .104 + .428 * l, 0); J["ankle"] = (J["hip"][0], .104, -.03); J["toe"] = (J["hip"][0], .015, .113)
	y = lambda h: hip + (h - .932) * t
	J["waist"] = (0, y(1.12), 0); J["chest"] = (0, y(1.315), 0); J["neck"] = (0, y(1.488), -.011); J["sh"] = (.2 * s, y(1.441), -.05)
	J["elbow"] = (J["sh"][0] + .274 * a, y(1.441), -.05); J["wrist"] = (J["elbow"][0] + .273 * a, y(1.441), -.05); J["head"] = (0, J["neck"][1] + c["up"], c["fwd"]); return J
def body(who, c):
	J = joints(c); s = Shape(); g = c["g"]; A = c["accent"]; hum = who == "human"; cloth, shell = (("#b9b09c", "#c9c1ad") if hum else (CREAM, "#efe6d0"))
	b = lambda n: np.array(J[n], float); hip, knee, ank, sh, el, wr, nk, ch, wa = map(b, ("hip", "knee", "ankle", "sh", "elbow", "wrist", "neck", "chest", "waist"))
	kw = dict(mirror=True)
	# seat, waist, legs
	s.ball((0, hip[1] + .03, -.005), (.165 * g, .13, .145 * g), cloth, FABRIC, k=.03)
	s.limb((0, hip[1] + .05, 0), (0, ch[1] - .02, 0), .14 * g, .16 * g, cloth, FABRIC, k=.05)
	for i in range(4): s.ring((0, wa[1] - .035 + i * .03, 0), .138 * g, .019, cloth, FABRIC, k=.012)
	s.limb(hip + [.0, .0, 0], knee, .115 * g, .092 * g, cloth, FABRIC, k=.045, **kw)
	s.limb(knee, ank + [0, .06, 0], .092 * g, .082 * g, cloth, FABRIC, k=.02, **kw)
	for i in range(3): s.ring(knee + [0, .035 - i * .032, 0], .078 * g, .021, cloth, FABRIC, k=.012, **kw)
	s.ball(knee + [0, .0, .075 * g], (.06 * g, .075, .04), A if not hum else "#8d8572", SHELL, k=.006, **kw)
	s.ball((hip + knee) / 2 + [0, 0, 0], (.12 * g, .022, .12 * g), A, FABRIC, op=2, soft=.004, k=0, **kw)
	# boots: a cuff, a fat toe, a sole with a tread
	s.ring(ank + [0, .085, .0], .083 * g, .015, BRASS if not hum else "#77705f", METAL, k=.004, **kw)
	s.limb(ank + [0, .07, 0], ank + [0, -.02, .01], .08 * g, .078 * g, "#d9cdb2" if not hum else "#8f8774", RUBBER, k=.015, **kw)
	s.ball(ank + [0, -.045, .095], (.082 * g, .062, .135), "#d9cdb2" if not hum else "#8f8774", RUBBER, k=.03, **kw)
	s.box(ank + [0, -.088, .055], (.08 * g, .018, .165), .017, RUB, RUBBER, k=.004, **kw)
	for i in range(6): s.box(ank + [0, -.106, -.08 + i * .055], (.085 * g, .008, .012), .004, None, RUBBER, op=1, k=.003, **kw)
	s.ball(ank + [0, -.03, .2], (.07 * g, .035, .05), A, RUBBER, op=2, soft=.004, k=0, **kw)
	# the hard upper body
	s.ball(ch + [0, .02, .0], (.2 * g * (.55 + .45 * c["sh"]), .205 * c["torso"], .165 * g), shell, SHELL, k=.018)
	s.ball(ch + [0, .09, -.01], (.215 * g * (.5 + .5 * c["sh"]), .12 * c["torso"], .15 * g), shell, SHELL, k=.05)
	s.ring(ch + [0, -.13 * c["torso"], 0], .158 * g, .014, BRASS if not hum else "#7b735f", METAL, k=.004)
	s.box(ch + [0, .035, 0], (.4, .012, .4), .004, A, SHELL, op=2, soft=.003, k=0); s.box(ch + [0, .066, 0], (.4, .005, .4), .003, A, SHELL, op=2, soft=.003, k=0)
	# arms
	s.limb(sh + [-.03, 0, 0], el, .092 * g, .076 * g, cloth, FABRIC, k=.03, **kw)
	s.limb(el, wr, .076 * g, .062 * g, cloth, FABRIC, k=.02, **kw)
	for i in range(4): s.ring(sh + [.02 + i * .03, 0, 0], .084 * g - i * .002, .019, cloth, FABRIC, k=.012, rot=(0, 0, 90), **kw)
	for i in range(3): s.ring(el + [-.03 + i * .03, 0, 0], .068 * g, .018, cloth, FABRIC, k=.012, rot=(0, 0, 90), **kw)
	s.tube((sh + el) / 2 + [.03, 0, 0], .12 * g, .012, A, FABRIC, op=2, soft=.004, k=0, rot=(0, 0, 90), **kw)
	s.ring(wr + [-.025, 0, 0], .062 * g, .014, BRASS if not hum else "#7b735f", METAL, k=.003, rot=(0, 0, 90), **kw)
	hand(s, wr, g, who, A)
	# what they breathe from
	s.box(ch + [0, .0, -.235 * g], (.165 * g, .235 * c["torso"], .085), .045, "#ddd0b4" if not hum else "#a59c86", SHELL, k=.008)
	s.box(ch + [0, .0, -.235 * g], (.4, .008, .4), .003, None, SHELL, op=3, k=.006, soft=.006)
	for x in (-.09, .09): s.limb(ch + [x * g, -.16, -.335 * g], ch + [x * g, .12, -.335 * g], .05, .05, A if x > 0 else "#d8cbb0", SHELL, k=.004); s.tube(ch + [x * g, .18, -.335 * g], .022, .022, BRASS, METAL, k=.003)
	s.box(ch + [0, .2 * c["torso"], -.23 * g], (.07, .03, .05), .012, DARK, RUBBER, k=.004)
	# the box on the chest, its knobs and hoses
	s.box(ch + [0, -.035, .165 * g], (.092, .06, .035), .014, "#cfc3a6" if not hum else "#8d8470", SHELL, k=.004)
	s.box(ch + [-.03, -.022, .2 * g], (.04, .026, .006), .003, "#10201c", GLASS, k=.001)
	for i in range(3): s.tube(ch + [.035 + i * .022, -.02, .203 * g], .0085, .008, ["#c9402a", BRASS, "#d8cfae"][i], METAL, k=.001, rot=(90, 0, 0))
	s.tube(ch + [-.045, -.068, .2 * g], .01, .007, "#c9402a", SHELL, k=.001, rot=(90, 0, 0)); s.box(ch + [.03, -.07, .2 * g], (.035, .006, .004), .002, DARK, RUBBER, k=.001)
	for x in (-1, 1):
		p = [ch + [x * .075, -.075, .175 * g], ch + [x * .15 * g, -.15, .16 * g], ch + [x * .215 * g, -.12, .02], ch + [x * .19 * g, -.05, -.17 * g]]
		q = [bez(p, t) for t in np.linspace(0, 1, 7)]
		for i in range(6): s.limb(q[i], q[i + 1], .0135, .0135, "#3a3530" if x > 0 else "#9e4a22", RUBBER, k=.003)
	s.box((0, hip[1] + .12, 0), (.16 * g, .022, .15 * g), .02, "#8a7a5a", FABRIC, k=.004)
	for x in (-.11, .1): s.box((x * g, hip[1] + .085, .13 * g), (.04, .05, .025), .014, "#b7a885", FABRIC, k=.006, rot=(8, x * 120, 0))
	# the collar the helmet locks to
	R = .165 * (.6 + .4 * g)
	s.limb(nk + [0, -.06, 0], nk + [0, -.03, 0], R * .98, R * .92, cloth, FABRIC, k=.02); s.tube(nk + [0, .035, 0], R * .9, .06, None, FABRIC, op=1, k=.01); s.ball(nk + [0, -.02, 0], (R * .86, .03, R * .86), "#2b2622", FABRIC, k=.01)
	s.ring(nk + [0, .02, .0], R, .02, BRASS if not hum else "#7b735f", METAL, k=.003)
	if who == "kepler":        # a very long collar
		h = b("head"); a0 = nk + [0, .02, 0]; n = 15
		for i in range(n):
			t0, t1 = i / n, (i + 1) / n; q = lambda t: a0 + (h - [0, .13, .02] - a0) * t + np.array([0, 0, .03 * np.sin(t * 3)]); r = lambda t: .135 - .045 * t
			s.limb(q(t0), q(t1), r(t0), r(t1), cloth, FABRIC, k=.01); s.ring(q(t0) + [0, .02, 0], r(t0) - .008, .022, cloth if i % 4 else A, FABRIC, k=.012)
		s.ring(h + [0, -.15, -.02], .115, .018, BRASS, METAL, k=.003)
	if hum:                    # what the years did
		for p, r in (((.13, 1.2, .1), .07), ((-.1, .8, .09), .08), ((.5, 1.45, -.03), .05), ((-.14, 1.36, -.02), .07)): s.ball(p, r, "#8a4524", DUST, op=2, soft=.05, k=.85, pat=4, color2="#5c2c17", ps=22)
		s.box((0, .2, 0), (1, .22, 1), .01, "#8a4a2a", DUST, op=2, soft=.3, k=.55)
		for p, q_ in (((.12, 1.18, .155), (.05, .02, .03)), ((-.13, .78, .1), (.035, .06, .03))): s.ball(p, q_, "#1a1210", DUST, op=1, k=.01)
		rng = np.random.default_rng(4)
		for i in range(7):     # cable where a person was
			a_ = np.array([.12, 1.18, .13]) if i < 4 else np.array([-.13, .78, .08]); e = a_ + rng.uniform([-.05, -.16, .03], [.07, -.02, .09]); m = (a_ + e) / 2 + [0, .03, .03]
			for u, v in ((a_, m), (m, e)): s.limb(u, v, .006, .005, ["#2a2422", "#6d2d1a", "#3b3f3a"][i % 3], RUBBER, k=.003)
	return s, J
def bez(p, t): p = [np.array(x, float) for x in p]; return (1 - t) ** 3 * p[0] + 3 * (1 - t) ** 2 * t * p[1] + 3 * (1 - t) * t * t * p[2] + t ** 3 * p[3]
def hand(s, w, g, who, A, x0=1.0):
	k = dict(mirror=True); G = "#cabd9f" if who != "human" else "#837b69"; tip = {"ares": "#c98b34", "human": "#6d6656"}.get(who, A)
	s.limb(w + [-.01, 0, 0], w + [.05, -.005, 0], .05 * g, .05 * g, G, RUBBER, k=.012, **k)
	s.box(w + [.075, -.008, .0], (.045, .024, .046), .022, G, RUBBER, k=.02, **k)
	n = 3 if who in ("reg", "gary", "nibs") else 4
	for i in range(n):
		z = (.036 - i * .072 / (n - 1)); a, b, c = w + [.108, -.01, z], w + [.142, -.028, z * 1.04], w + [.147, -.062, z]
		s.limb(a, b, .0165, .0155, G, RUBBER, k=.008, **k); s.limb(b, c, .0155, .014, tip, RUBBER, k=.006, **k)
		if who in ("ares", "gary", "reg"): s.limb(c + [-.002, -.006, 0], c + [-.012, -.036 if who == "ares" else -.055, 0], .0075, .0015, "#efe4cc" if who != "reg" else "#2b2624", SKIN, k=.002, **k)
	a, b = w + [.055, -.02, .045], w + [.1, -.038, .078]; s.limb(a, b, .019, .016, G, RUBBER, k=.012, **k); s.limb(b, b + [.03, -.012, .004], .016, .013, tip, RUBBER, k=.005, **k)
	s.ring(w + [.052, -.006, 0], .05 * g, .004, A, RUBBER, k=.002, rot=(0, 0, 90), **k)
NECK = {"ares": ("#7a3a12", .072), "zebra": ("#efe8da", .062), "buttons": ("#8d9196", .068), "nibs": ("#c39a66", .05), "gary": ("#8b6c49", .062)}
def neck(h, who, c):
	"""What shows when the helmet's off."""
	if who not in NECK: return
	col, r = NECK[who]; d = -c["up"] / c["HS"]; kw = dict(mat=FUR, pat=1, color2="#16110e", ps=95) if who == "zebra" else dict(mat=FUR, pat=3, ps=30, color2="#4f220a" if who == "ares" else None)
	h.limb((0, d - .02, -c["fwd"]), (0, -.02, -.02), r * 1.12, r, col, k=.03, **kw)
SKINC, SKIN2, NAVY, NAVY2, SHIRT = "#c99a78", "#b98566", "#2b3140", "#232836", "#ece9e1"
def civilian(who, c):
	"""The spokesperson: a good suit, an orange tie, and nothing you could pick out of a line-up."""
	J = joints(c); s = Shape(); g = c["g"]; b = lambda n: np.array(J[n], float); hip, knee, ank, sh, el, wr, nk, ch, wa = map(b, ("hip", "knee", "ankle", "sh", "elbow", "wrist", "neck", "chest", "waist")); kw = dict(mirror=True)
	s.ball((0, hip[1] + .02, -.01), (.155, .12, .115), NAVY, FABRIC, k=.03); s.limb(hip + [-.02, 0, 0], knee + [-.02, 0, 0], .088, .066, NAVY, FABRIC, k=.03, **kw); s.limb(knee + [-.02, 0, 0], ank + [-.02, .03, 0], .066, .06, NAVY, FABRIC, k=.02, **kw)
	s.ball(ank + [-.02, -.05, .06], (.045, .045, .125), "#17120f", SHELL, k=.01, **kw); s.box(ank + [-.02, -.088, .05], (.046, .012, .13), .008, "#0d0a09", RUBBER, k=.003, **kw)
	# shirt first, then the jacket cut open over it
	s.limb((0, wa[1] - .1, .01), (0, nk[1] - .02, -.01), .12, .07, SHIRT, FABRIC, k=.02)
	J0 = Shape(); J0.limb((0, hip[1] - .06, -.012), (0, ch[1] - .02, -.012), .158, .152, NAVY, FABRIC, k=.0); J0.ball(ch + [0, .04, -.02], (.195, .15, .13), NAVY, FABRIC, k=.05); J0.limb(ch + [-.0, .125, -.035], sh + [-.0, -.005, 0], .062, .068, NAVY, FABRIC, k=.05, **kw)
	J0.box(ch + [0, .05, .2], (.052, .2, .15), .02, None, FABRIC, op=1, k=.012, rot=(0, 0, 0)); s.P += J0.P
	s.limb(sh + [-.02, 0, 0], el, .068, .054, NAVY, FABRIC, k=.03, **kw); s.limb(el, wr + [-.03, 0, 0], .054, .043, NAVY, FABRIC, k=.02, **kw); s.tube(wr + [-.025, 0, 0], .037, .014, SHIRT, FABRIC, k=.002, rot=(0, 0, 90), edge=.006, **kw); s.ball(wr + [-.026, -.036, .008], .006, BRASS, METAL, k=.001, **kw)
	for x in (.05,): s.limb((x + .005, nk[1] - .02, .045), (x - .02, ch[1] - .1, .165), .02, .026, NAVY2, FABRIC, k=.004, **kw); s.limb((x + .03, nk[1] - .06, .07), (x + .04, ch[1] + .03, .14), .02, .02, NAVY2, FABRIC, k=.006, **kw)
	s.ball((0, ch[1] - .16, .150), .011, "#141009", SHELL, k=.001); s.box((.095, ch[1] + .02, .138), (.03, .008, .008), .003, SHIRT, FABRIC, k=.002, rot=(0, 30, 6)); s.ball((-.08, ch[1] + .05, .148), .010, ORANGE, METAL, k=.001)
	# the tie
	s.limb((0, nk[1] - .055, .072), (0, ch[1] + .0, .135), .017, .026, ORANGE, FABRIC, k=.003); s.limb((0, ch[1] + .0, .135), (0, ch[1] - .13, .150), .026, .022, ORANGE, FABRIC, k=.004); s.ball((0, nk[1] - .05, .07), (.02, .018, .016), "#c9521b", FABRIC, k=.003)
	for i in range(7): s.box((0, nk[1] - .08 - i * .034, .1), (.05, .0035, .09), .001, "#f0c08a", FABRIC, op=2, soft=.002, k=0, rot=(0, 0, 32))
	s.ring((0, nk[1] - .01, -.01), .066, .013, SHIRT, FABRIC, k=.004, flat=2.0)
	for x in (-1, 1): s.box((x * .03, nk[1] - .03, .062), (.026, .014, .004), .003, SHIRT, FABRIC, k=.003, rot=(-30, x * 18, x * 28))
	bare = dict(mirror=True); s.limb(wr + [-.02, 0, 0], wr + [.03, 0, 0], .029, .03, SKINC, RUBBER, k=.01, **bare); s.box(wr + [.062, -.004, 0], (.04, .015, .04), .014, SKINC, RUBBER, k=.018, **bare)
	for i in range(4):
		z = .031 - i * .0205; l = [.07, .08, .075, .058][i]; a, b_, e = wr + [.092, -.004, z], wr + [.092 + l * .55, -.012, z * 1.1], wr + [.092 + l * .92, -.034, z * 1.12]; s.limb(a, b_, .0095, .0088, SKINC, RUBBER, k=.005, **bare); s.limb(b_, e, .0088, .0072, SKINC, RUBBER, k=.004, **bare); s.ball(e + [.002, .005, 0], (.007, .003, .005), "#e4c0a6", RUBBER, op=2, soft=.002, k=0, **bare)
	a, b_ = wr + [.04, -.006, .036], wr + [.078, -.02, .062]; s.limb(a, b_, .0125, .0105, SKINC, RUBBER, k=.008, **bare); s.limb(b_, b_ + [.028, -.012, .004], .0105, .008, SKINC, RUBBER, k=.004, **bare)
	return s, J
def eye(r, iris, pupil=.42, size=.6, white="#f3ece0"):
	s = Shape(); s.ball((0, 0, 0), r, white, GLASS, k=0); s.ball((0, 0, r), r * size, iris, GLASS, op=2, soft=r * .06, k=0); s.ball((0, 0, r), r * size * pupil * 1.25, "#080605", GLASS, op=2, soft=r * .05, k=0)
	s.ball((r * .28, r * .34, r * .9), r * .16, "#ffffff", GLASS, op=2, soft=r * .05, k=0); return s
def lid(r, col, lash=0, mat=FUR):
	s = Shape(); s.ball((0, 0, 0), r * 1.1, col, mat, k=0); s.box((0, -r * 2, 0), (r * 3, r * 2.0, r * 3), .001, col, mat, op=1, k=r * .12); s.ball((0, 0, 0), r * .98, "#000000", mat, op=1, k=0)
	for i in range(lash): a = -.7 + 1.4 * i / max(1, lash - 1); s.limb((np.sin(a) * r * 1.0, r * .04, np.cos(a) * r * 1.0), (np.sin(a) * r * 1.55, r * .1 + r * .12, np.cos(a) * r * 1.6), r * .075, r * .02, "#1a120d", FUR, k=0)
	return s
def heads(who):
	"""(skull, jaw, jaw hinge, eyes [(x, y, z), r, iris, pupil, turn], lid color, how closed they usually are, lashes)"""
	h, j = Shape(), Shape(); m = dict(mirror=True)
	if who == "ares":
		G, D1, D2, W = "#cf8a2c", "#7a3a12", "#4f220a", "#efdcb4"; fur = dict(mat=FUR, pat=3, ps=34)
		h.ball((0, .02, 0), (.108, .112, .108), G, k=.02, color2="#b8701d", **fur); h.ball((.052, -.028, .058), (.05, .05, .048), G, k=.03, color2="#b8701d", **fur, **m)
		h.limb((0, .055, .088), (0, .0, .148), .032, .026, "#dd9c3c", FUR, k=.03); h.ball((0, -.03, .1), (.058, .044, .055), W, FUR, k=.03); h.ball((.024, -.04, .138), (.031, .026, .028), W, FUR, k=.012, **m)
		h.ball((0, -.004, .162), (.03, .018, .017), "#4a231a", SKIN, k=.008); h.ball((.014, -.004, .176), (.006, .005, .008), "#150806", SKIN, op=1, k=.004, **m)
		h.limb((.018, .083, .098), (.08, .092, .066), .017, .011, "#8a4513", FUR, k=.012, **m); h.ball((.045, .042, .1), (.032, .026, .03), "#7d4315", FUR, op=1, k=.014, **m)
		for x in (.028, .04): h.ball((x, -.036, .163 - x * .2), .0022, "#4a2a18", SKIN, op=2, soft=.002, k=0, **m)
		h.ball((.092, .125, .0), (.038, .042, .018), G, k=.014, color2="#b8701d", **fur, **m); h.ball((.092, .123, .017), (.024, .028, .012), "#e0a98a", FUR, op=2, soft=.008, k=0, **m)
		rng = np.random.default_rng(3)
		for row, (R0, R1, z0, z1, r0, n, c) in enumerate(((.095, .158, .022, .035, .04, 17, D1), (.1, .188, -.03, -.03, .05, 16, D2), (.07, .16, -.075, -.1, .06, 12, D2))):
			for i in range(n):
				a = 2 * np.pi * (i + .5 * row) / n + rng.uniform(-.06, .06); q = np.array([np.sin(a), np.cos(a)]); f = rng.uniform(.9, 1.1) * (1.12 if q[1] < -.3 else 1)
				h.limb((q[0] * R0, q[1] * R0 + .01, z0), (q[0] * R1 * f, q[1] * R1 * f + .01, z1), r0, r0 * .32, c, k=.012, color2="#9a4f1a" if row == 0 else "#6e3210", **fur)
		j.ball((0, -.078, .088), (.04, .02, .045), W, FUR, k=.02); j.limb((0, -.075, .03), (0, -.08, .11), .034, .026, "#e2bf83", FUR, k=.02); j.limb((0, -.09, .1), (0, -.142, .092), .026, .006, D1, FUR, k=.012)
		return h, j, (0, -.045, .02), [((.043, .04, .094), .0255, "#b5701a", .5, 4)], "#c37f27", .14, 0
	if who == "spokes":        # from the chin to the smile; above that there's only ever a light in the way
		sk = dict(mat=RUBBER, pat=4, color2=SKIN2, ps=9); H = "#3b2a1c"
		h.ball((0, .045, -.008), (.074, .098, .092), SKINC, k=.02, **sk); h.ball((0, -.018, .02), (.06, .066, .062), SKINC, k=.03, **sk); h.ball((.045, -.02, .045), (.026, .03, .026), "#d2a080", RUBBER, k=.025, **m); h.limb((0, -.03, -.03), (0, -.19, -.022), .054, .058, SKINC, RUBBER, k=.03)
		h.limb((0, .045, .082), (0, .008, .104), .01, .014, SKINC, RUBBER, k=.014); h.ball((.011, .004, .096), (.009, .008, .01), SKINC, RUBBER, k=.006, **m); h.ball((.076, .02, -.01), (.01, .028, .018), SKIN2, RUBBER, k=.008, **m)
		# the smile. It doesn't move, whatever he's saying
		h.ball((0, -.074, .050), (.040, .026, .036), SKINC, k=.024, **sk); h.ball((0, -.080, .078), (.017, .013, .012), "#d2a080", RUBBER, k=.014)
		up_ = lambda x: np.array([x, -.0230 + 4.2 * x * x, .0905 - 11.5 * x * x]); lo_ = lambda x: np.array([x, -.0455 + 13.5 * x * x, .0880 - 11.5 * x * x]); X = np.linspace(-.036, .036, 13)
		for x0, x1 in zip(X[:-1], X[1:]): m_ = (up_((x0 + x1) / 2) + lo_((x0 + x1) / 2)) / 2; g_ = up_((x0 + x1) / 2)[1] - lo_((x0 + x1) / 2)[1]; h.ball(m_ + [0, 0, .001], (.0045, max(.002, g_ * .42), .010), "#3b1512", RUBBER, op=1, k=.002)
		for i in range(10): x = -.0275 + i * .0061; c_ = (up_(x) * .58 + lo_(x) * .42); h.box(c_ - [0, 0, .0052], (.00285, max(.003, (up_(x)[1] - lo_(x)[1]) * .42), .003), .0012, "#fbf8f0", GLASS, k=.0006, rot=(0, x * 1100, 0))
		for f_, r_, k_ in ((up_, .0036, .004), (lo_, .0046, .005)):
			for x0, x1 in zip(X[:-1], X[1:]): h.limb(f_(x0) + [0, .0015 if f_ is up_ else -.0015, 0], f_(x1) + [0, .0015 if f_ is up_ else -.0015, 0], r_ * (1 - (x0 / .05) ** 2), r_ * (1 - (x1 / .05) ** 2), "#b87562", RUBBER, k=k_)
		h.limb((.044, -.022, .068), (.050, .004, .064), .0042, .003, SKIN2, RUBBER, k=.007, **m); h.ball((.052, -.002, .05), (.02, .02, .018), SKINC, RUBBER, k=.02, **m)
		h.ball((0, .085, -.018), (.084, .07, .094), H, FUR, k=.004); h.ball((0, .03, -.05), (.082, .08, .07), H, FUR, k=.01); h.limb((-.04, .118, .055), (.05, .128, .045), .022, .028, "#4a3524", FUR, k=.012); h.limb((.05, .128, .045), (.078, .09, .01), .026, .014, H, FUR, k=.012)
		return h, None, (0, -.03, .01), None, "#c99a78", 0, 0
	if who == "zebra":
		W, B = "#efe8da", "#16110e"; st = dict(mat=FUR, pat=1); P = (0, 0, 0, 1.0)
		def stripe(sh, *a, ps=95, **k): sh.add(*a, W, k=k.pop("k", .03), color2=B, ps=ps, **st, **k)
		stripe(h, 0, (0, .045, -.01), (.083, .1, .1, 1)); h.limb((0, .025, .045), (0, -.052, .19), .07, .05, W, k=.03, color2=B, ps=80, **st); stripe(h, 0, (.045, -.015, .035), (.045, .062, .06, 1), **m)
		h.ball((0, -.06, .205), (.05, .043, .038), "#2a2220", SKIN, k=.02); h.ball((.022, -.047, .238), (.009, .012, .012), "#0a0706", SKIN, op=1, k=.006, **m)
		h.limb((.054, .125, -.03), (.082, .215, -.045), .028, .01, W, k=.014, color2=B, ps=60, **st, **m); h.ball((.074, .175, -.022), (.012, .035, .012), "#6b5a52", FUR, op=2, soft=.006, k=0, **m)
		for i in range(12):
			t = i / 11; a = .9 - t * 2.7; c = np.array([0, .045 + .098 * np.cos(a), -.01 + .1 * np.sin(a)]); e = c + np.array([0, .052 * np.cos(a * .7), .052 * np.sin(a * .7)]); h.limb(c, e, .017, .012, B if i % 3 else W, FUR, k=.006)
		h.limb((.03, .092, .075), (.085, .082, .045), .013, .01, W, FUR, k=.01, **m); h.ball((.066, .05, .058), (.026, .024, .024), B, FUR, op=1, k=.01, **m)
		j.limb((0, -.05, .03), (0, -.098, .165), .037, .03, W, k=.02, color2=B, ps=80, **st); j.ball((0, -.1, .18), (.036, .022, .028), "#2a2220", SKIN, k=.016)
		return h, j, (0, -.03, .01), [((.062, .05, .058), .0225, "#3a2413", .55, 22)], "#e6dfd0", .38, 0
	if who == "kepler":
		W, B = "#e9cb93", "#a35a22"; sp = dict(mat=FUR, pat=2)
		h.ball((0, .045, -.012), (.074, .086, .092), W, k=.02, color2=B, ps=24, **sp); h.limb((0, .02, .04), (0, -.045, .17), .062, .044, "#e9cf9e", FUR, k=.035); h.ball((.04, .0, .03), (.04, .05, .05), W, k=.03, color2=B, ps=28, **sp, **m)
		h.ball((0, -.05, .183), (.048, .034, .034), "#c9a184", SKIN, k=.02); h.ball((.021, -.035, .211), (.007, .01, .01), "#5b3a2c", SKIN, op=1, k=.006, **m)
		h.limb((.03, .115, -.005), (.04, .182, -.02), .0145, .013, W, FUR, k=.012, **m); h.ball((.041, .193, -.022), (.019, .017, .019), "#4a2510", FUR, k=.008, **m)
		h.limb((.07, .075, -.035), (.155, .1, -.055), .023, .008, W, FUR, k=.012, **m); h.ball((.115, .09, -.032), (.035, .012, .01), "#d9a68c", FUR, op=2, soft=.006, k=0, **m)
		h.ball((.06, .052, .056), (.03, .028, .028), "#c79a62", FUR, op=1, k=.012, **m); h.limb((.03, .092, .07), (.078, .088, .042), .01, .008, "#c99a5e", FUR, k=.01, **m)
		j.limb((0, -.045, .03), (0, -.085, .15), .034, .026, "#edd6aa", FUR, k=.02); j.ball((0, -.084, .163), (.034, .018, .024), "#c9a184", SKIN, k=.014)
		return h, j, (0, -.025, .01), [((.056, .052, .057), .0265, "#5a3a1a", .6, 20)], "#dcb67c", .3, 5
	if who == "buttons":
		G, L_, D1 = "#8d9196", "#d9dad8", "#6b6f75"; fur = dict(mat=FUR, pat=3, ps=30)
		h.ball((0, .03, 0), (.122, .112, .102), G, k=.02, color2=D1, **fur); h.ball((.062, -.022, .04), (.058, .054, .052), "#a7abae", k=.03, color2="#8d9196", **fur, **m); h.ball((0, -.045, .065), (.05, .04, .04), L_, FUR, k=.03)
		h.ball((.145, .098, -.015), (.072, .07, .034), G, k=.016, color2=D1, **fur, **m); h.ball((.148, .092, .018), (.048, .046, .02), "#f0eee8", FUR, op=2, soft=.012, k=0, **m)
		rng = np.random.default_rng(5)
		for i in range(9): a = -.7 + i * .42; c = np.array([.145 + .055 * np.cos(a), .098 + .055 * np.sin(a), .0]); h.limb(c, c + [.03 * np.cos(a), .03 * np.sin(a) - .006, rng.uniform(-.01, .02)], .02, .005, "#e6e5e0" if i % 2 else G, FUR, k=.01, **m)
		for i in range(5): h.limb((-.03 + i * .015, .13, .02), (-.05 + i * .025, .165, .03), .016, .004, G, FUR, k=.01)
		h.ball((0, .008, .102), (.033, .047, .028), "#1b1918", SKIN, k=.008); h.ball((.013, -.028, .121), (.006, .006, .008), "#050404", SKIN, op=1, k=.004, **m); h.ball((.054, .04, .088), (.024, .02, .022), D1, FUR, op=1, k=.01, **m)
		j.ball((0, -.074, .058), (.045, .022, .04), L_, FUR, k=.02)
		return h, j, (0, -.05, .02), [((.052, .04, .084), .0195, "#6a4520", .6, 8)], "#84888d", .62, 0
	if who == "reg":
		P, P2, H = "#b8665a", "#8c4038", "#d8bd84"; sk = dict(mat=SKIN, pat=4, color2=P2, ps=26)
		h.ball((0, .055, -.005), (.068, .072, .08), P, k=.02, **sk); h.limb((0, .03, -.015), (0, -.1, -.06), .046, .05, P, k=.03, **sk)
		for i in range(4): h.ring((0, .0 - i * .026, -.028 - i * .008), .045, .011, P, k=.01, rot=(18, 0, 0), **sk)
		h.limb((0, .045, .055), (0, .03, .128), .037, .029, H, SKIN, k=.012); h.limb((0, .032, .125), (0, -.03, .17), .03, .007, "#3a302b", SKIN, k=.018); h.ball((0, .05, .065), (.036, .03, .024), "#caa08a", SKIN, k=.01)
		h.ball((.014, .052, .098), (.004, .005, .012), "#3a2a20", SKIN, op=1, k=.004, **m); h.limb((.018, .092, .056), (.066, .084, .026), .015, .009, P2, SKIN, k=.012, **m); h.ball((.046, .06, .052), (.021, .019, .02), "#5e2a26", SKIN, op=1, k=.01, **m)
		rng = np.random.default_rng(8)
		for i in range(22): a = 2 * np.pi * i / 22; q = np.array([np.sin(a), 0, np.cos(a)]); c = np.array([0, -.105, -.045]) + q * .055; h.limb(c, c + q * .075 + [0, rng.uniform(.0, .045), 0], .026, .007, "#efe7d8" if i % 3 else "#d6cbb6", FUR, k=.012)
		for i in range(6): h.limb((rng.uniform(-.03, .03), .12, rng.uniform(-.04, .02)), (rng.uniform(-.06, .06), .155, rng.uniform(-.07, .02)), .0022, .001, "#efe7d8", FUR, k=.001)
		j.limb((0, .006, .04), (0, .0, .118), .026, .011, "#cfae74", SKIN, k=.01); j.ball((0, -.005, .04), (.034, .02, .03), P, SKIN, k=.012)
		return h, j, (0, .012, .03), [((.043, .06, .05), .0165, "#d8b13a", .38, 16)], "#a4564b", .42, 0
	if who == "nibs":
		T, L_, D1 = "#c39a66", "#eadcbe", "#3c2818"; fur = dict(mat=FUR, pat=3, ps=40)
		h.ball((0, .045, -.012), (.07, .074, .08), T, k=.02, color2="#a57d4b", **fur); h.limb((0, .025, .045), (0, -.005, .122), .043, .021, L_, FUR, k=.03); h.limb((0, .06, .045), (0, .016, .115), .028, .015, T, FUR, k=.02)
		h.ball((0, .008, .136), (.0145, .012, .011), "#1c1210", SKIN, k=.004); h.ball((.04, -.005, .03), (.032, .034, .036), L_, FUR, k=.03, **m); h.ball((.04, .055, .06), (.036, .036, .03), D1, FUR, op=2, soft=.01, k=0, **m)
		h.ball((.076, .055, -.035), (.012, .026, .02), D1, FUR, k=.008, **m); h.ball((.038, .056, .066), (.027, .027, .026), D1, FUR, op=1, k=.01, **m); h.limb((.014, .095, .058), (.05, .108, .035), .008, .005, "#8a6236", FUR, k=.008, **m)
		for i in range(4): h.limb((-.02 + i * .013, .11, .0), (-.028 + i * .02, .142, .004), .011, .003, T, FUR, k=.008)
		j.limb((0, -.012, .035), (0, -.025, .1), .026, .014, L_, FUR, k=.015)
		return h, j, (0, -.005, .02), [((.0365, .056, .064), .0245, "#5a3716", .4, 8)], "#6b4c2c", -.06, 0
	if who == "gary":
		B, P, D1 = "#8b6c49", "#dcc6a2", "#46301e"; fur = dict(mat=FUR, pat=3, ps=26)
		h.ball((0, .03, -.01), (.1, .096, .092), B, k=.02, color2="#6a4f34", **fur); h.ball((0, .012, .042), (.082, .072, .054), P, FUR, k=.022); h.ball((0, -.026, .078), (.044, .03, .032), "#e6d5b6", FUR, k=.02)
		h.ball((0, -.004, .108), (.023, .016, .014), "#1d1613", SKIN, k=.006); h.ball((.054, .014, .08), (.036, .015, .03), D1, FUR, op=2, soft=.007, k=0, rot=(0, 20, -24), **m); h.ball((.04, .026, .088), (.0215, .02, .02), D1, FUR, op=1, k=.009, **m)
		rng = np.random.default_rng(6)
		for i in range(26): a = -2.5 + 5.0 * i / 25; c = np.array([.085 * np.sin(a), .035 + .085 * np.cos(a), .012]); h.limb(c, c + [.045 * np.sin(a) * 1.1, .03 * np.cos(a) - .02, rng.uniform(-.01, .03)], .026, .006, B if i % 2 else "#7a5c3c", k=.012, color2="#5f452c", **fur)
		for i in range(9): x = -.055 + i * .0138; h.limb((x * .8, .112, .03), (x * 1.25 + .006, .073 + abs(x) * .1, .083), .015, .004, "#7a5c3c", FUR, k=.008)
		j.ball((0, -.055, .062), (.044, .02, .036), "#e6d5b6", FUR, k=.018)
		for i in range(9): a = -1.05 + 2.1 * i / 8; j.ball((.05 * np.sin(a), -.03 - .016 * np.cos(a), .1 - .03 * abs(np.sin(a))), .0042, "#5a3d2a", SKIN, op=2, soft=.003, k=.8)
		return h, j, (0, -.035, .015), [((.039, .026, .082), .0175, "#2f1d10", .6, 8)], "#cbb48f", .5, 0
def helmet(who, c, J):
	"""A shell open at the front, with a rim and discs at the ears. The glass is a separate, simple sphere."""
	R = c["helm"]; s = Shape(); hum = who == "human"; col = "#efe6d0" if not hum else "#c2b9a3"
	s.ball((0, 0, 0), R * 1.035, col, SHELL, k=0); s.ball((0, 0, 0), R * .985, "#3a342c", FABRIC, op=1, k=.002)
	s.ball((0, R * .02, R * .86), (R * .98, R * .86, R * .92), None, SHELL, op=1, k=.006); s.box((0, -R * 1.55, 0), (R * 2, R * .8, R * 2), .01, None, SHELL, op=1, k=.004)
	last = None
	for i in range(65):      # the rim, following the edge of the opening
		t = 2 * np.pi * i / 64; d = np.array([np.sin(t) * .87, np.cos(t) * .76 + .015, 0]); d[2] = np.sqrt(max(.02, 1 - d[0] ** 2 - d[1] ** 2)) * .92 + .0
		p = d / np.linalg.norm(d) * R * 1.012
		if last is not None: s.limb(last, p, .0085, .0085, BRASS if not hum else "#7b735f", METAL, k=.004)
		last = p
	for x in (-1, 1): s.tube((x * R * 1.0, -.01, -.02), .045, .016, c["accent"], SHELL, k=.004, rot=(0, 0, 90)); s.tube((x * R * 1.06, -.01, -.02), .022, .012, BRASS, METAL, k=.003, rot=(0, 0, 90))
	s.box((0, R * .6, -R * .1), (.018, R, R * 1.4), .004, c["accent"], SHELL, op=2, soft=.002, k=0)
	if not hum: s.box((R * .62, R * .82, R * .02), (.02, .02, .032), .006, DARK, RUBBER, k=.004, rot=(0, 0, -35)); s.tube((R * .62, R * .82, R * .02 + .035), .014, .006, "#fff1c9", GLASS, k=.001, rot=(90, 0, 0))
	return s
if __name__ == "__main__":
	for who, c in C.items():
		if WHO and who not in WHO: continue
		d = "%s/%s" % (OUT, who); os.makedirs(d, exist_ok=True); info = {"c": c}; plain = c.get("plain")
		s, J = (civilian if plain else body)(who, c); top = J["neck"][1] + .1 + (c["up"] if who == "kepler" else 0); x = J["wrist"][0] + .2
		v, f = s.mesh((-x, -.03, -.5), (x, top, .4), .0085 if not plain else .006, 7000 if who == "human" else 9000); P = [("body", s, v, f)]; R = c["helm"]
		if not plain: hs = helmet(who, c, J); hv, hf = hs.mesh((-R * 1.25,) * 3, (R * 1.25,) * 3, .006, 2200); P.append(("helmet", hs, hv, hf))
		r = finish(P, 1024, who + "_suit", d); parts = {p[0]: p[1:] for p in r}
		if who != "human":
			h, j, hinge, eyes, lc, shut, lash = heads(who); neck(h, who, c); hv, hf = h.mesh((-.27,) * 3, (.27, .27, .27), .0042 if not plain else .0024, 6500 if not plain else 9000); P = [("skull", h, hv, hf)]
			if j: jv, jf = j.mesh((-.1, -.2, -.05), (.1, .06, .26), .0035, 900); P.append(("jaw", j, jv, jf))
			info.update(hinge=hinge, shut=shut)
			if eyes:
				(ep, er, ic, pu, turn), = eyes; info.update(eye=ep, eye_r=er, turn=turn)
				e = eye(er, ic, pu); ev, ef = e.mesh((-er * 1.2,) * 3, (er * 1.2,) * 3, er / 9, 420); P.append(("eye", e, ev, ef)); l = lid(er, lc, lash, SKIN if who == "reg" else FUR); lv, lf = l.mesh((-er * 1.8,) * 3, (er * 1.8,) * 3, er / 11, 420 if not lash else 900); P.append(("lid", l, lv, lf))
			r = finish(P, 1024, who + "_head", d, reach=.012, fine=.0007); parts.update({p[0]: p[1:] for p in r})
		info["J"] = J; pickle.dump((info, parts), open(d + "/parts.pkl", "wb")); print(who, {k: len(p[1]) for k, p in parts.items()}, flush=True)
