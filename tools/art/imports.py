# Sets how the engine stores the game's photographs: compressed for the graphics chip, with smaller copies for distance,
# and the ones that hold a surface's lie marked as such. Run after new textures have been imported once, then import again.
# Usage: python imports.py GAME_DIR
import sys, os, re
n = 0
for d in ("models", "textures", "props", "decals"):
	for root, _, files in os.walk(os.path.join(sys.argv[1], d)):
		for f in files:
			if not re.search(r"\.(png|jpg)\.import$", f): continue
			p = os.path.join(root, f)
			s = open(p).read(); o = s
			lie = "1" if re.search(r"(_nor_gl|_nor_gl_[0-9]k|_nor)\.(png|jpg)\.import$", f) else "2"
			light = bool(re.match(r"(deck|cabin|studio|quarters|den|hall|tube)_(lm|pw|power)", f))            # stored light: no blocks, no small copies
			for k, v in (("compress/mode", "0" if light or f.startswith("macro") else "2"), ("mipmaps/generate", "false" if light else "true"), ("compress/high_quality", "true" if f.startswith("g_") or "_nor" in f else "false"), ("detect_3d/compress_to", "0"), ("process/fix_alpha_border", "false" if light else "true"), ("compress/normal_map", lie),
					("mipmaps/preserve_alpha_test_coverage", "true" if f.startswith("hair_") else "false")):
				s = re.sub(r"(?m)^%s=.*$" % re.escape(k), "%s=%s" % (k, v), s)
			if s != o:
				open(p, "w").write(s); n += 1
print(n, "changed")
