#!/bin/bash
# tools/shot.sh OUT.jpg SCENE [args...]: a picture from the phone's own renderer, drawn in software.
O=$1; S=$2; shift 2; cd "$(dirname "$0")/../game"
timeout ${T:-170} xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-method mobile --audio-driver Dummy ${X:-} --resolution ${R:-1280x576} res://$S -- $O "$@" 2>&1 | grep -vE "^Godot|^Vulkan|^$|lavapipe|WARNING|at: |interpolat" | head -${N:-20}
