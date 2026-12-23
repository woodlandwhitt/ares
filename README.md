# ARES: Hour Seven

A cinematic first-person sci-fi adventure for Android, from Ian Whittington's animated series **ARES**. Seven animals are sold to the public as goodwill ambassadors to Mars. Nobody tells them it's a rescue mission. The voice in your helmet may not belong to whoever it says it does.

**The rule:** while anyone is on the radio, the empty suits walk toward the nearest voice. When the air is quiet, they don't move at all.

## What's here

- `game/`: the Godot 4.8 project. Open `game/project.godot`.
- `game/data/`: the script, the crew, the map and the light. Change words and names here, not in code.
- `tools/`: everything that makes the art, voices and sound. Each file says how to run it.
- `docs/`: canon, and every decision made along the way.

## Check it

    godot --headless --fixed-fps 60 --path game res://tests/run.tscn -- all 5     # robots play Deck C
    godot --headless --fixed-fps 60 --path game res://tests/mars_run.tscn         # a robot plays chapter 2
    tools/check.sh                                                               # every script loads
    tools/shot.sh out.jpg tests/stage.tscn crew                                  # a photograph from the phone's renderer

Every push to `main` builds an APK and publishes it as a release.
