"""The front of a dust storm. The working out's in storm.c: this builds it, runs it, and keeps the picture.
python stormwall.py GAME_DIR -> textures/g_storm.png   (red, green = which way it faces, blue = how much sky gets down to it, alpha = how thick)"""
import numpy as np, cv2, os, subprocess, sys, tempfile
W, H = 3072, 1152; here = os.path.dirname(os.path.abspath(__file__))
with tempfile.TemporaryDirectory() as t:
	subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", here + "/storm.c", "-lm", "-o", t + "/storm"], check=True); subprocess.run([t + "/storm", str(W), str(H), t + "/o.raw"], check=True)
	a = np.fromfile(t + "/o.raw", np.uint8).reshape(H, W, 4)
	cv2.imwrite(sys.argv[1] + "/textures/g_storm.png", a[..., [2, 1, 0, 3]]); print("storm", (a[..., 3] > 128).mean())
