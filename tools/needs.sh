#!/bin/bash
# tools/needs.sh: write game/data/needs.json, the list of files each chapter loads
cd "$(dirname "$0")/.."; T=$(mktemp)
for s in backyard opening launch mars wreck arrival climb hush bones actual aboard basin after_dead after_neighbors press deck title morning road street bird dream dish lodger wake sender coast double homeward meridian free_orbit; do
	[ -f game/scenes/${s%%_*}.tscn ] || continue
	timeout 120 godot --headless --fixed-fps 60 --path game res://tests/needs.tscn -- $s 2>/dev/null | grep "^NEED " | sed "s/^NEED /$s /" >> $T
done
python3 - $T <<'P'
import sys, json, os
o = {}
for l in open(sys.argv[1]):
	k, p = l.split(None, 1); o.setdefault(k, []).append(p.strip())
for k in o: o[k].sort(key=lambda p: -os.path.getsize("game/" + p[6:]) if os.path.exists("game/" + p[6:]) else 0)
json.dump(o, open("game/data/needs.json", "w"), indent=0); print({k: len(v) for k, v in o.items()})
P
rm $T
