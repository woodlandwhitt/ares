"""Scanned rocks, crates, pipes and instruments from Poly Haven (CC0), thinned for a phone and packed one to a file.
python props.py GAME_DIR MODELS_DIR [only,...]     (needs Blender as a module: pip install bpy)"""
import bpy, sys, os, glob, mathutils
GAME, SRC = sys.argv[1:3]; ONLY = sys.argv[3].split(",") if len(sys.argv) > 3 else []
#        file          model                      triangles pixels  parts (by a piece of their names)
LIST = {"chess": ("chess_set", 4500, 1024, []), "ukulele": ("Ukulele_01", 1800, 512, []), "postcards": ("postcard_set_01", 900, 512, []), "duck": ("rubber_duck_toy", 800, 256, []), "spectacles": ("round_spectacles", 1200, 256, []), "baseball": ("baseball_01", 500, 256, []), "photo": ("standing_picture_frame_01", 700, 256, []), "alarm": ("alarm_clock_01", 1500, 512, []),
	"cans": ("russian_food_cans_01", 2200, 512, []), "pot": ("pot_enamel_01", 1200, 512, []), "suitcase": ("vintage_suitcase", 1500, 512, []), "notepads": ("office_notepads", 900, 512, []), "boombox": ("boombox", 2600, 512, []), "jug": ("metal_jug", 900, 256, []), "kettle": ("vintage_electric_kettle", 1500, 512, []),
	"tv_camera": ("vintage_video_camera", 5000, 1024, []), "press_camera": ("Camera_01", 3000, 512, []), "binder": ("binder_notebook", 2500, 1024, []), "thermos": ("modified_thermos", 1500, 512, []), "pillow": ("throw_pillows_01", 1600, 512, []), "tv": ("Television_01", 3000, 1024, []),
	"plant": ("potted_plant_04", 5000, 1024, []), "extinguisher": ("korean_fire_extinguisher_01", 1800, 512, []), "stool": ("metal_stool_02", 1200, 512, []),
	# the backyard
	"lawn_chair": ("painted_wooden_chair_01", 724, 512, []), "gnome": ("garden_gnome", 2600, 512, []), "sprinkler": ("garden_sprinkler_01", 1400, 256, []), "can": ("watering_can_metal_01", 1200, 256, []), "tyre": ("old_tyre", 1100, 512, []), "basket": ("wicker_basket_01", 1600, 256, []), "bucket": ("wooden_bucket_01", 900, 256, []), "bush": ("shrub_02", 5200, 512, ["shrub_02_a"]), "side_table": ("side_table_01", 1100, 512, []), "bat": ("baseball_bat", 500, 256, []), "trash": ("metal_trash_can", 2400, 512, ["_rust"]),
	"stone_a": ("moon_rock_02", 90, 256, []), "stone_b": ("moon_rock_03", 110, 256, []), "stone_c": ("namaqualand_boulder_05", 120, 256, []),
	"rock_a": ("moon_rock_04", 700, 512, []), "rock_b": ("namaqualand_boulder_05", 900, 512, []), "rock_c": ("moon_rock_07", 700, 512, []),
	"boulder_a": ("namaqualand_boulder_04", 2600, 1024, []), "boulder_b": ("namaqualand_boulder_06", 2600, 1024, []), "boulder_c": ("moon_rock_06", 2400, 1024, []), "boulder_d": ("namaqualand_boulder_03", 2600, 1024, []),
	"slab": ("moon_rock_01", 1800, 1024, []), "spire": ("moon_rock_05", 2200, 1024, []), "cliff": ("namaqualand_cliff_02", 6000, 1024, []), "outcrop": ("namaqualand_cliff_01", 5000, 1024, []),
	"radio": ("vintage_radio_transceiver", 9000, 1024, []), "instrument": ("vintage_spacecraft_instrument", 5000, 1024, []), "crate": ("old_military_crate", 3000, 1024, []), "toolbox": ("metal_toolbox", 3500, 512, []),
	"tool_chest": ("metal_tool_chest", 4000, 512, []), "strip_light": ("mounted_fluorescent_lights", 1800, 512, []), "cage_light": ("industrial_wall_lamp", 1600, 512, []), "shelves": ("steel_frame_shelves_01", 2600, 512, []),
	"cabinet_a": ("utility_box_01", 2600, 1024, []), "cabinet_b": ("utility_box_02", 3000, 1024, []), "breaker": ("power_box_01", 5000, 1024, []), "drum": ("barrel_03", 1100, 512, []), "cart": ("industrial_storage_cart", 4500, 512, []),
	"medkit": ("medical_box", 2000, 512, []), "searchlight": ("portable_searchlight", 4000, 512, []), "clipboard": ("clipboard", 1500, 512, []), "tape": ("portable_cassette_player", 4500, 1024, []),
	"compressor": ("old_military_compressor", 8000, 1024, []), "bin": ("industrial_pastic_container", 2200, 512, []), "rack": ("worn_metal_rack", 2600, 512, []), "crane": ("overhead_crane", 9000, 1024, []), "tank": ("small_lpg_tank", 2600, 512, [])}
os.makedirs(GAME + "/props", exist_ok=True)
for name, (src, tris, px, parts) in LIST.items():
	if ONLY and name not in ONLY: continue
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=glob.glob("%s/%s/*.gltf" % (SRC, src))[0])
	obs = [o for o in bpy.data.objects if o.type == "MESH"]
	if parts:
		for o in [o for o in obs if not any(p in o.name for p in parts)]: bpy.data.objects.remove(o)
		obs = [o for o in bpy.data.objects if o.type == "MESH"]
	bpy.context.view_layer.update()
	for o in obs: o.select_set(True); bpy.context.view_layer.objects.active = o
	bpy.ops.object.make_single_user(object=True, obdata=True); bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.transform_apply()
	names = [o.name for o in obs]
	if len(obs) > 1: bpy.ops.object.join()
	o = bpy.context.view_layer.objects.active; o.name = o.data.name = "Prop"
	for e in [e for e in bpy.data.objects if e.type != "MESH"]: bpy.data.objects.remove(e)
	n = sum(len(p.vertices) - 2 for p in o.data.polygons)
	if n > tris * 1.1: m = o.modifiers.new("d", "DECIMATE"); m.ratio = tris / n; bpy.ops.object.modifier_apply(modifier="d")
	b = [mathutils.Vector(c) for c in o.bound_box]; lo = [min(c[i] for c in b) for i in range(3)]; hi = [max(c[i] for c in b) for i in range(3)]
	if name.split("_")[0] in ("stone", "rock", "boulder", "slab", "spire", "cliff", "outcrop"):          # rocks sit on their middle, a little sunk
		k = 2.0 / max(hi[0] - lo[0], hi[1] - lo[1])
		o.data.transform(mathutils.Matrix.Scale(k, 4) @ mathutils.Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2] - (hi[2] - lo[2]) * .12)))
	if name == "shelves": o.data.transform(mathutils.Matrix.Scale(2.1 / (hi[2] - lo[2]), 4))
	for i in bpy.data.images:
		if i.size[0] > px: i.scale(px, px)
	bpy.ops.export_scene.gltf(filepath="%s/props/%s.glb" % (GAME, name), export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88, export_apply=True, export_animations=False)
	print("PROP", name, n, "->", sum(len(p.vertices) - 2 for p in o.data.polygons), "size", [round(hi[i] - lo[i], 2) for i in range(3)], [m.name for m in o.data.materials], len(names), flush=True)
