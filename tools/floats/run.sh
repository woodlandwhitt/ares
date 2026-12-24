#!/bin/bash
# tools/floats/run.sh scene checkpoint seconds [radius] ["frame:expression"...]: list what's floating
cd "$(dirname "$0")/../.."; [ -x /tmp/floats ] || gcc -O3 -march=native -o /tmp/floats tools/floats/floats.c -lm
timeout 500 godot --headless --fixed-fps 60 --path game res://tests/floats.tscn -- /tmp/f_$1_$2.bin "$@" 2>&1 | grep -E "SCRIPT|bad:|at: res" | head
/tmp/floats /tmp/f_$1_$2.bin ${TOL:-0.02}
