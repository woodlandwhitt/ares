# ARES: Hour Seven

A cinematic first-person sci-fi adventure for Android, from Ian Whittington's animated series **ARES**. Seven animals are sold to the public as goodwill ambassadors to Mars. Nobody tells them it's a rescue mission. The voice in your helmet may not belong to whoever it says it does.

**Play it on Android:** [download the latest build](https://github.com/woodlandwhitt/ares/releases/latest/download/ARES.apk) and open it on your phone.

**The rule:** while anyone is on the radio, the empty suits walk toward the nearest voice. When the air is quiet, they don't move at all.

**So far:** all of it. A backyard in the 1950s, the press conference, chapters 1 to 8, four endings, and Deck C, which is a proof of the rule.

## What's here

- `game/`: the Godot 4.9 project. Open `game/project.godot`.
- `game/data/`: the script, the crew, the map and the light. Change words and names here, not in code.
- `tools/`: everything that makes the art, voices and sound. Each file says how to run it.
- `docs/`: canon, and every decision made along the way.

## Check it

    godot --headless --fixed-fps 60 --path game res://tests/run.tscn -- all 5     # robots play Deck C
    godot --headless --fixed-fps 60 --path game res://tests/backyard_run.tscn     # a robot stays up past its bedtime
    godot --headless --fixed-fps 60 --path game res://tests/mars_run.tscn         # a robot plays chapter 2
    godot --headless --fixed-fps 60 --path game res://tests/pilot_run.tscn        # a robot plays the press conference and chapter 1
    godot --headless --fixed-fps 60 --path game res://tests/wreck_run.tscn        # a robot plays chapter 3
    godot --headless --fixed-fps 60 --path game res://tests/arrival_run.tscn      # a robot plays chapter 4
    godot --headless --fixed-fps 60 --path game res://tests/climb_run.tscn        # a robot plays chapter 5
    godot --headless --fixed-fps 60 --path game res://tests/hush_run.tscn         # a robot plays chapter 6
    godot --headless --fixed-fps 60 --path game res://tests/bones_run.tscn        # a robot plays chapter 7
    godot --headless --fixed-fps 60 --path game res://tests/actual_run.tscn       # a robot plays chapter 8, up to the ship's door
    godot --headless --fixed-fps 60 --path game res://tests/ending_run.tscn       # a robot plays all four endings
    godot --headless --fixed-fps 60 --path game res://tests/basin_run.tscn        # a robot wanders about the Basin
    godot --headless --fixed-fps 60 --path game res://tests/dev_run.tscn          # presses everything in the developer menu
    godot --headless --fixed-fps 60 --path game res://tests/leak_run.tscn         # tries to fall out of every chapter
    godot --headless --fixed-fps 60 --path game res://tests/recap_run.tscn        # the recap for every kind of player, and the comfort settings
    godot --headless --fixed-fps 60 --path game res://tests/tapes_run.tscn        # finds and plays all twenty recordings
    tools/story.sh                                                                # the whole game, one save, every loss and every ending
    tools/check.sh                                                               # every script loads
    tools/shot.sh out.jpg tests/stage.tscn crew                                  # a photograph from the phone's renderer

Every push to `main` has robots play the game, then builds an APK and publishes it as a release.

## Signing

The signing key is never in the code. Builds use the repository secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD` and `KEY_ALIAS` if they exist. Until then they use a throwaway test key kept in the build cache. If that key is ever replaced, Android will ask for the old copy to be uninstalled first. Add the secrets before the game goes on a store.

## Rights

ARES, its characters and its story belong to Ian Whittington. All rights reserved. Third-party work keeps its own licence: see `CREDITS.md`.
