# Credits

**ARES** was created by Ian Whittington. This game is built with Claude, for WhitCo Productions.

Everything from someone else is listed here. Anything not listed was made for this game.

## Engine

- **Godot Engine 4.9 (dev 1)** (godotengine.org), MIT licence.

## Scans, from Poly Haven (polyhaven.com), CC0 1.0

- **Ground and rock:** moon_dusted_02, moon_dusted_05, red_laterite_soil_stones, rock_face_03, cliff_side.
- **Metal:** metal_plate_02, metal_plate, blue_metal_plate, rubber_tiles, painted_metal_shutter, rusty_metal_04, metal_grate_rusty, weathered_pvc_tank.
- **Cloth and wood:** velour_velvet, wood_floor_worn, fabric_leather_02, rough_linen.
- **Rocks:** moon_rock_01 to moon_rock_07, namaqualand_boulder_03 to namaqualand_boulder_06, namaqualand_cliff_01, namaqualand_cliff_02.
- **Things:** vintage_radio_transceiver, vintage_spacecraft_instrument, portable_cassette_player, old_military_crate, metal_toolbox, metal_tool_chest, mounted_fluorescent_lights, industrial_wall_lamp, steel_frame_shelves_01, utility_box_01, utility_box_02, power_box_01, barrel_03, industrial_storage_cart, medical_box, portable_searchlight, clipboard, old_military_compressor, industrial_pastic_container, worn_metal_rack, overhead_crane, small_lpg_tank, vintage_video_camera, Camera_01, binder_notebook, modified_thermos, throw_pillows_01, Television_01, potted_plant_04, korean_fire_extinguisher_01, metal_stool_02, chess_set, Ukulele_01, postcard_set_01, rubber_duck_toy, round_spectacles, baseball_01, standing_picture_frame_01, alarm_clock_01, russian_food_cans_01, pot_enamel_01, vintage_suitcase, office_notepads, boombox, metal_jug, vintage_electric_kettle.
- **The backyard:** leafy_grass, painted_wooden_chair_01, side_table_01, garden_gnome, garden_sprinkler_01, watering_can_metal_01, old_tyre, wicker_basket_01, wooden_bucket_01, shrub_02, baseball_bat, metal_trash_can.

Fetched by `tools/art/polyhaven.py`, thinned for phones by `tools/art/props.py` and recolored by the game's shaders.

## Planets

- **Earth:** NASA's Blue Marble and Black Marble, public domain, from the copies in the `three-globe` package (Vasco Asturiano, MIT). The clouds are made up.
- **Mars:** Viking color mosaic MDIM 2.1, USGS Astrogeology Science Center / NASA, public domain. Regraded, with finer detail made up.

NASA and USGS don't endorse this game.

## Movement

- **Universal Animation Library 1 and 2** by Quaternius, CC0 1.0. Reshaped to fit seven animals by `tools/art/sculpt/rig.py`.

## Voices

- **VoxCPM2** by OpenBMB, Apache Licence 2.0. Every voice was invented from a written description of the character, then directed line by line. They are synthetic. No real person's voice was copied.
- The best take of each line was picked by measurement: words checked with **Whisper** (OpenAI, MIT) through **faster-whisper** (SYSTRAN, MIT), the speaker with **ECAPA-TDNN** (SpeechBrain, Apache Licence 2.0), pitch with **Praat** through **parselmouth** (GPL, used as a tool and not shipped), and lip-sync timing with **wav2vec 2.0** (Meta, MIT) in torchaudio.

## Type, SIL Open Font Licence 1.1

- **Dela Gothic One** by artakana. **Barlow** and **Barlow Condensed** by Jeremy Tribby. **Share Tech Mono** by Carrois Apostrophe. The first crew's handwriting is **Reenie Beanie** by James Grieshaber and **Covered By Your Grace** by Kimberly Geswein.

## Off the Dial, the crossover with Ashfall: Meridian

*Ashfall: Meridian* (github.com/woodlandwhitt/ashfall) is Ian Whittington's other game. Its Meridian, in 1923 and after,
lends this crossover its look, its people and its sound.

- **1923's stonework, glass, awnings and paint, and what's left of them:** Ashfall's own shaders and facade builder (`shaders/m23_*`, `scripts/world/m23_facade.gd`, `textures/m23_gnoise.png`, `textures/m23_gfbm.png`), made for that game, rebuilt here so one street can be 1923, Ashfall or Mars.
- **The townspeople, the Wardens and Addie:** Ashfall's own people (`models/m23/town_*.scn`, `warden.scn`, `addie.scn`, `textures/m23_face*`, `m23_body*`, `m23_hair*`), made for that game on **Quaternius**' Universal Base Characters with his Universal Animation Library, both CC0 1.0. Their heads, tailoring and hats are Ashfall's own.
- **The trees:** made in code for Ashfall (`models/m23/trees.scn`, `textures/m23_leaf.png`).
- **The horse:** Quaternius' "Ultimate Animated Animals" horse, CC0 1.0, as packed for Ashfall (`models/m23/horse.glb`).
- **WMRD's records:** "Maple Leaf Rag" (Scott Joplin, 1899), "Alexander's Ragtime Band" (Irving Berlin, 1911) and "Jeanie with the Light Brown Hair" (Stephen Foster, 1854), all public domain, played for Ashfall from the scores in the music21 corpus (BSD licence) with synthesized instruments and a gramophone's sound. "The Halcyon Waltz" was written for Ashfall.
- **The city's sounds:** the steam whistle, the engine's chuff, a streetcar's bell, the gulls, the harbour and the bell that strikes twelve, made for Ashfall by its own code. The crowd, the wind and the counter are ARES's own.
- **Sign lettering:** Playfair Display by Claus Eggers Sørensen, SIL Open Font Licence 1.1 (`fonts/LICENSE_m23_PlayfairDisplay_OFL.txt`).
- **WMRD and Free Radio's voices:** Ashfall's own two announcers: **Piper** (MIT) with its LibriTTS voice (Zen et al., 2019, openslr.org/60, CC BY 4.0), speakers 288 and 380. Twelve of WMRD's lines and seven of Free Radio's are Ashfall's own recordings.
- **Addie and the operator's voices:** **Kokoro** (82M, hexgrad, Apache Licence 2.0) through kokoro-onnx (thewh1teagle, MIT). Addie is the voice Ashfall gave her.
- **The crew's voices:** their own, from this game. Each new line was read by **Pocket TTS** (Kyutai, CC BY 4.0, in the sherpa-onnx package) after that character's recordings (seventeen of them by **Kokoro** instead, where that came out clearer), then rebuilt out of those same recordings by **kNN-VC** (Baas, van Niekerk and Kamper, 2023, MIT) with **WavLM** (Microsoft, MIT). Checked and timed with NVIDIA's **Parakeet** (CC BY 4.0). `tools/voice/crossover.py` does it.

## Made for this game

The seven crew, their suits and hands, the spokesperson, the press, the press room, the cabin and its binder, the crew quarters, what the dust remembers, the first crew's suits, the camp, its shelter and the box, the capsule, the *Providence* inside and out, the terrain, the script, every sound effect and all of the music. The tools that make them are in `tools/`.

The two nonverbal whistles in *Pretty Bird* share an original bird call made for ARES with OpenAI Sound. The imitation reverses and filters that call.
