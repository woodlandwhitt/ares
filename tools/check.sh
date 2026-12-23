#!/bin/bash
# Load every script and print any mistakes.
cd "$(dirname "$0")/../game"; timeout 100 godot --headless --path . res://tests/parse.tscn 2>&1 | grep -E "Parse Error|Compile Error|BROKEN|read|res://scripts.*:[0-9]+\)" | grep -v "backtrace" | awk '!s[$0]++' | head -30
