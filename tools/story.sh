#!/bin/bash
# tools/story.sh OUT: play the whole game, one save carried from chapter to chapter: every combination of who's lost, and every ending
cd "$(dirname "$0")/.."; O=${1:-/tmp/story}; mkdir -p "$O"
r(){ # from-save to-save robot args...
	local a=$1 b=$2 t=$3; shift 3
	if [ -n "$a" ]; then cp "$O/$a.json" "$O/$b.json" || return 1; else echo '{"chapter":"backyard","checkpoint":0,"done":{},"heard":[],"said":[],"ends":[],"back":{},"bones":0}' > "$O/$b.json"; fi
	ARES_STORY="$O/$b.json" timeout 900 godot --headless --fixed-fps 60 --path game res://tests/${t}_run.tscn -- "$@" > "$O/$b.log" 2>&1
	echo "$b: exit $?  $(grep -c 'SCRIPT ERROR' "$O/$b.log") errors  $(grep -c ' FAIL' "$O/$b.log") fails"
}
r "" 0 backyard; r 0 1 pilot all
r 1 2 mars 0
r 2 3 wreck 0
r 3 4 arrival 0
r 3 4k arrival 0 kind
r 4 5h climb 0 home & r 4k 5l climb 0 lost; wait
r 5h 6hh hush 0 home save & r 5h 6hl hush 0 home leave; wait
r 5l 6lh hush 0 lost save & r 5l 6ll hush 0 lost leave; wait
for k in hh hl lh ll; do r 6$k 7${k}h bones 0 tell & r 6$k 7${k}l bones 0 more; wait; done
i=0; for k in hhh hhl hlh hll lhh lhl llh lll; do
	r 7$k 8$k actual 0 quiet; e=(launch goodwill dead launch goodwill dead goodwill launch); r 8$k 9$k ending ${e[$i]} 0; i=$((i+1)); done
r 8hhh 8all tapes; r 8all 9all ending neighbors 0
echo STORYDONE
