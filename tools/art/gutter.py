"""Fill the black between the pieces of a painted texture with whatever's nearest, so that nobody has seams from across a room.
python gutter.py FILE.png ...    (does nothing to a file that's already been done)"""
import sys, cv2, numpy as np
def fill(im):
	bg = (im.max(2) == 0); part = bg.mean()
	if part < .002 or part > .98: return None
	_, lab = cv2.distanceTransformWithLabels(bg.astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
	ys, xs = np.nonzero(~bg); look = np.zeros((lab.max() + 1, 3), np.uint8); look[lab[ys, xs]] = im[ys, xs]; out = im.copy(); out[bg] = look[lab[bg]]; return out
if __name__ == "__main__":
	n = 0
	for p in sys.argv[1:]:
		im = cv2.imread(p); o = fill(im) if im is not None else None
		if o is not None: cv2.imwrite(p, o); n += 1
	print("filled", n, "of", len(sys.argv) - 1)
