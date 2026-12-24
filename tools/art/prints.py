"""Things with words on them: the banner, the seal on the podium, the labels in the cabin. python prints.py GAME_DIR"""
import sys, math
from PIL import Image, ImageDraw, ImageFont
G = sys.argv[1]; T, B, M = (lambda s: ImageFont.truetype(G + "/fonts/title.ttf", s)), (lambda s: ImageFont.truetype(G + "/fonts/text_bold.ttf", s)), (lambda s: ImageFont.truetype(G + "/fonts/mono.ttf", s))
CREAM, ORANGE, NAVY, TEAL, INK = "#e9dcc0", "#d9622a", "#1f2a44", "#2f7f7a", "#1b1614"
def mid(d, xy, s, f, c, **k): d.text(xy, s, font=f, fill=c, anchor="mm", **k)
def spaced(d, x, y, s, f, c, gap):
	w = sum(d.textlength(q, font=f) + gap for q in s) - gap; x -= w / 2
	for q in s: d.text((x, y), q, font=f, fill=c, anchor="lm"); x += d.textlength(q, font=f) + gap
def star(d, x, y, r, c, n=5, k=.42, a0=-math.pi / 2): d.polygon([(x + math.cos(a0 + math.pi * i / n) * r * (1 if i % 2 == 0 else k), y + math.sin(a0 + math.pi * i / n) * r * (1 if i % 2 == 0 else k)) for i in range(2 * n)], fill=c)
def paw(d, x, y, r, c):
	d.ellipse((x - r * .55, y - r * .05, x + r * .55, y + r * .85), fill=c)
	for a, q, s in ((-.72, -.28, .27), (-.27, -.68, .29), (.27, -.68, .29), (.72, -.28, .27)): d.ellipse((x + r * (a - s * .8), y + r * (q - s), x + r * (a + s * .8), y + r * (q + s)), fill=c)
# the banner: somebody added the last line after the lawyers called
S = 2; W, H = 2048 * S, 277 * S; im = Image.new("RGBA", (W, H), NAVY); d = ImageDraw.Draw(im); d.rectangle((0, 0, W, 12 * S), fill=ORANGE); d.rectangle((0, H - 12 * S, W, H), fill=ORANGE); f = T(104 * S)
while d.textlength("THE FIRST FRONTIER INITIATIVE", font=f) > W * .80: f = T(f.size - 4)
mid(d, (W / 2, H * .40), "THE FIRST FRONTIER INITIATIVE", f, CREAM); g = B(41 * S); a, b = "A GOODWILL MISSION FOR ALL MANKIND", "(AND ANIMALKIND)"; la, lb = d.textlength(a, font=g), d.textlength(b, font=g); x = (W - la - lb - 26 * S) / 2; d.text((x, H * .76), a, font=g, fill=ORANGE, anchor="lm")
t = Image.new("RGBA", (int(lb + 40 * S), 70 * S), "#efe6d0"); td = ImageDraw.Draw(t); mid(td, (t.width / 2, t.height / 2), b, g, INK); t = t.rotate(1.6, expand=True, resample=Image.BICUBIC); im.alpha_composite(t, (int(x + la + 8 * S), int(H * .76 - t.height / 2)))
for s in (-1, 1): cx = W / 2 + s * W * .455; star(d, cx, H * .5, 56 * S, ORANGE); paw(d, cx, H * .52, 20 * S, NAVY)
im.resize((2048, 277), Image.LANCZOS).save(G + "/textures/print_banner.png")
# the seal
W = 1024; im = Image.new("RGBA", (W, W), (0, 0, 0, 0)); d = ImageDraw.Draw(im); c = W / 2; d.ellipse((8, 8, W - 8, W - 8), fill="#b88a3e"); d.ellipse((26, 26, W - 26, W - 26), fill=NAVY); d.ellipse((190, 190, W - 190, W - 190), fill="#b88a3e"); d.ellipse((202, 202, W - 202, W - 202), fill=CREAM)
def arc(s, r, a0, a1, f, up=True):
	n = len(s)
	for i, q in enumerate(s):
		a = a0 + (a1 - a0) * (i + .5) / n; t = Image.new("RGBA", (120, 120), (0, 0, 0, 0)); ImageDraw.Draw(t).text((60, 60), q, font=f, fill=CREAM, anchor="mm"); t = t.rotate(-math.degrees(a) - 90 + (0 if up else 180), resample=Image.BICUBIC); im.alpha_composite(t, (int(c + math.cos(a) * r - 60), int(c + math.sin(a) * r - 60)))
arc("FIRST FRONTIER INITIATIVE", 398, math.radians(-206), math.radians(26), B(76)); arc("ADSUM  MAXIME", 398, math.radians(140), math.radians(40), B(58), False)
d.ellipse((300, 410, 724, 834), fill=TEAL); d.ellipse((330, 440, 694, 804), fill="#3d948e"); d.rectangle((202, 660, W - 202, W), fill=(0, 0, 0, 0)) if 0 else None; paw(d, c, 590, 120, CREAM); d.arc((236, 430, W - 236, 700), 195, 345, fill=ORANGE, width=16); star(d, 292, 520, 44, ORANGE); star(d, 732, 520, 30, ORANGE); star(d, c, 320, 58, ORANGE)
im.resize((512, 512), Image.LANCZOS).save(G + "/textures/print_seal.png")
# the breaker box: numbers only, because the names are in the binder
W, H = 660, 540; im = Image.new("RGBA", (W, H), "#d8ccb0"); d = ImageDraw.Draw(im); d.rectangle((14, 14, W - 14, H - 14), outline=INK, width=4); d.rectangle((14, 14, W - 14, 84), fill="#b5301c"); mid(d, (W / 2, 50), "BREAKERS", T(46), CREAM); mid(d, (W / 2, H - 36), "SEE BINDER.  NO, REALLY.", M(24), INK)
for i in range(6): x, y = 125 + (i % 3) * 205, 190 + (i // 3) * 190; d.rounded_rectangle((x - 70, y - 78, x + 70, y + 82), 12, outline=INK, width=3); mid(d, (x + 48, y - 52), str(i + 1), B(40), INK)
im.save(G + "/textures/print_breakers.png")
# ---- the Providence: what they wrote instead of talking
import os, random
from PIL import ImageFilter
SRC = sys.argv[2] if len(sys.argv) > 2 else "/home/claude/ares_src/fonts"; HB, HR = (lambda s: ImageFont.truetype(SRC + "/CoveredByYourGrace.ttf", s)), (lambda s: ImageFont.truetype(SRC + "/ReenieBeanie.ttf", s)); rnd = random.Random(4)
NOTES = [("Is that you at the door?\nKnock twice.", HR, "#22304a"), ("That was ME.\nI knocked twice.", HB, "#3a1f1a"), ("It knocks now.", HR, "#22304a"), ("No names.\nPlease.", HB, "#1d1b1a"), ("Hale asked for the salt\nout loud.\nEverybody froze.", HR, "#3a1f1a"), ("You don't have to say sorry.\nJust write it down.", HB, "#22304a"), ("Who was humming?", HR, "#1d1b1a"), ("NOT ME", HB, "#7d2f1d")]
W = 1024; im = Image.new("RGBA", (W, W // 2), (0, 0, 0, 0))
for i, (t, f, c) in enumerate(NOTES):
	n = Image.new("RGBA", (232, 232), ["#e6dcb8", "#ddd5c2", "#e8dfa8", "#d8d0ba"][i % 4]); d = ImageDraw.Draw(n)
	for y in range(40, 230, 26): d.line((8, y, 224, y), fill=(120, 130, 150, 60))
	fs = 66
	while max(d.textlength(l, font=f(fs)) for l in t.split("\n")) > 212: fs -= 2
	h = fs * .95 * len(t.split("\n")); [d.text((116 + rnd.randint(-3, 3), 116 - h / 2 + fs * .48 + k * fs * .95), l, font=f(fs), fill=c, anchor="mm") for k, l in enumerate(t.split("\n"))]; n = n.rotate(rnd.uniform(-2, 2), expand=False, resample=Image.BICUBIC); im.alpha_composite(n, (12 + (i % 4) * 256, 12 + (i // 4) * 256))
im.save(G + "/textures/print_notes.png")
def daub(text, f, size, col, name):          # painted on a wall, by hand, with whatever there was
	wide = int(f(size).getlength(text)) + 90; import numpy as np; rough = np.asarray(Image.fromarray((np.random.default_rng(3).random((size, wide // 2)) * 255).astype("uint8")).resize((wide, int(size * 1.5)), Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.6))) / 255.0
	im = Image.new("L", (wide, int(size * 1.5)), 0); d = ImageDraw.Draw(im); d.text((wide / 2, size * .75), text, font=f(size), fill=255, anchor="mm", stroke_width=3); a = im.filter(ImageFilter.GaussianBlur(1.2)); px = a.load()
	a = Image.fromarray((np.asarray(a) * np.clip((rough - .36) * 5, .12, 1)).astype('uint8'))
	for _ in range(9):                               # and it ran
		x = rnd.randint(int(wide * .06), int(wide * .94)); ys = [y for y in range(im.height) if im.load()[x, y] > 200]
		if ys: d2 = ImageDraw.Draw(a); d2.line((x, max(ys), x + rnd.randint(-2, 2), min(im.height - 4, max(ys) + rnd.randint(14, 60))), fill=200, width=3)
	o = Image.new("RGBA", a.size, col); o.putalpha(a); o.save(G + "/textures/print_%s.png" % name)
daub("DON'T ANSWER IT", HB, 210, "#141010", "dont"); daub("IT ISN'T ME", HR, 230, "#5c1d12", "isnt")
im = Image.new("RGBA", (512, 256), (0, 0, 0, 0)); d = ImageDraw.Draw(im)                                 # fifty-two days
for k in range(52): g, i = divmod(k, 5); x, y = 24 + (g % 6) * 80, 18 + (g // 6) * 118; j = lambda: rnd.randint(-3, 3); d.line((x + i * 12 + j(), y + j(), x + i * 12 + j(), y + 84 + j()) if i < 4 else (x - 8 + j(), y + 70 + j(), x + 48 + j(), y + 14 + j()), fill="#171312", width=4)
im.save(G + "/textures/print_days.png")
im = Image.new("RGBA", (768, 768), (0, 0, 0, 0)); d = ImageDraw.Draw(im)                                 # one name to a locker
for i, n in enumerate(("PRUITT", "OKAFOR", "MARSH", "LINDQVIST", "HALE", "DELACROIX")): d.rectangle((20, 10 + i * 128, 748, 118 + i * 128), fill="#d8c9a0"); d.rectangle((28, 18 + i * 128, 740, 110 + i * 128), outline=INK, width=3); mid(d, (384, 64 + i * 128), n, B(76), INK)
im.save(G + "/textures/print_names.png")
# their page forty: the same page, one word further on
W, H = 620, 800; im = Image.new("RGBA", (W, H), "#dcd0b0"); d = ImageDraw.Draw(im); d.text((50, 60), "TERMS OF VOLUNTEERING", font=B(46), fill=INK, anchor="lm"); d.rectangle((50, 92, 570, 97), fill="#c4541f"); d.text((50, 140), "38. The Initiative is not a promise.", font=B(26), fill="#6b6050", anchor="lm"); d.text((50, 176), "39. Neither is this.", font=B(26), fill="#6b6050", anchor="lm")
for k, l in enumerate(("40. In the event of", "mission failure, all", "personnel are", "considered to")): d.text((50, 260 + k * 74), l, font=B(62), fill=INK, anchor="lm")
rnd = random.Random(8); pts = [(0, 0), (W, 0), (W, 520)]; x = W
while x > 0: x -= rnd.randint(14, 40); pts.append((max(0, x), 536 + (W - x) * .07 + rnd.randint(-13, 13)))
m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).polygon(pts, fill=255); im.putalpha(m); im.crop((0, 0, W, 620)).save(G + "/textures/print_page40.png")
# a line of dust, going one way
import numpy as np
W, H = 256, 768; r = np.random.default_rng(6); y, x = np.mgrid[0:H, 0:W].astype(np.float32); a = np.zeros((H, W), np.float32)
for s in (-1, 1):
	c = W / 2 + s * 46 + 14 * np.sin(y / 90 + s); a += np.exp(-((x - c) / 15) ** 2) * (.55 + .45 * np.sin(y / 34 + s * 1.7))
blur = lambda n, k: np.asarray(Image.fromarray((r.random((H // k, W // k)) * 255).astype("uint8")).resize((W, H), Image.BICUBIC), np.float32) / 255
a *= .35 + 1.0 * blur(0, 24); a *= .5 + .8 * blur(0, 5); a *= np.clip(np.minimum(y, H - y) / 90, 0, 1); o = Image.new("RGBA", (W, H), "#7a3d22"); o.putalpha(Image.fromarray((np.clip(a * .9, 0, .85) * 255).astype("uint8"))); o.save(G + "/textures/print_drag.png")
