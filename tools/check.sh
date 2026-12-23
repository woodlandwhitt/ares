#!/bin/bash
# Parse every script, and say which don't.
cd "$(dirname "$0")/../game"
for f in $(find scripts tests -name '*.gd'); do godot --headless --path . --check-only --script "$f" 2>&1 | grep -A1 "Parse Error\|Compile Error" | grep -v "depended\|^--" ; done | sort | uniq
