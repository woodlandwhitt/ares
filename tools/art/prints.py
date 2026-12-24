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
