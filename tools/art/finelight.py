"""Stored light is eight bits deep, and in a dark corner eight bits is stairs. This works out the slope the stairs came from and
stores it finer: colour times alpha. Run after any bake, before importing. python3 tools/art/finelight.py game/textures"""
import cv2, glob, os, re, sys, numpy as np
for p in sorted(glob.glob(sys.argv[1] + "/*.png")):
	if not re.search(r"_(lm|pw)_?\w*\.png$", p): continue
	im = cv2.imread(p, cv2.IMREAD_UNCHANGED)
	if im.ndim == 3 and im.shape[2] == 4: continue                          # done already
	a = (im if im.ndim == 3 else cv2.merge([im] * 3)).astype(np.float32); v = a.copy()
	k = np.ones((7, 7), np.uint8); span = (cv2.dilate(a, k) - cv2.erode(a, k)).max(-1); flat = np.clip((9 - span) / 5, 0, 1)[..., None]       # only where it's really a gentle slope
	for i in range(60): b = cv2.GaussianBlur(v, (0, 0), 1.6); v += flat * (np.clip(b, a - .62, a + .62) - v)                                  # smooth, but never further from the truth than the rounding was
	m = cv2.dilate(v.max(-1), np.ones((5, 5), np.uint8)); m = cv2.GaussianBlur(m, (0, 0), 1.5); m = np.maximum(m, v.max(-1)); m8 = np.clip(np.ceil(m * 1.004 + .5), 4, 255)
	c = np.clip(np.round(v * 255 / m8[..., None]), 0, 255); cv2.imwrite(p, np.dstack([c, m8]).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
	print(os.path.basename(p), "%.0f%% smoothed, %d KB" % (flat.mean() * 100, os.path.getsize(p) // 1024), "worst error %.2f" % abs(c * m8[..., None] / 255 - a).max())
