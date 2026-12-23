# Fetches from Poly Haven (CC0): scanned surfaces and models, as they publish them.
#   python polyhaven.py tex   OUT_DIR 2k asset [asset ...]      -> OUT_DIR/<asset>_{diff,nor_gl,arm}.jpg
#   python polyhaven.py model OUT_DIR 1k asset [asset ...]      -> OUT_DIR/<asset>/<asset>_1k.gltf and what it needs
import sys, os, json, hashlib, urllib.request
from concurrent.futures import ThreadPoolExecutor
UA = {"User-Agent": "ares-art-tools/1.0"}
def get(url): return urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120).read()
def fetch(url, to, md5):
	if os.path.exists(to) and hashlib.md5(open(to, "rb").read()).hexdigest() == md5: return
	b = get(url)
	assert hashlib.md5(b).hexdigest() == md5, url
	os.makedirs(os.path.dirname(to), exist_ok=True); open(to, "wb").write(b)
def one(a):
	f = json.loads(get("https://api.polyhaven.com/files/" + a))
	if KIND == "tex":
		for key, name in (("Diffuse", "diff"), ("nor_gl", "nor_gl"), ("arm", "arm")):
			if key not in f: print("  no", key, "for", a); continue
			x = f[key][RES]["jpg"]; fetch(x["url"], "%s/%s_%s.jpg" % (OUT, a, name), x["md5"])
	else:
		x = f["gltf"][RES]["gltf"]; d = "%s/%s" % (OUT, a)
		fetch(x["url"], "%s/%s" % (d, os.path.basename(x["url"])), x["md5"])
		for rel, y in x["include"].items():
			to = os.path.normpath(os.path.join(d, rel)); assert to.startswith(os.path.normpath(d) + os.sep), rel
			fetch(y["url"], to, y["md5"])
	return a
KIND, OUT, RES = sys.argv[1:4]
os.makedirs(OUT, exist_ok=True)
with ThreadPoolExecutor(4) as ex:
	for a in ex.map(one, sys.argv[4:]): print(a)
