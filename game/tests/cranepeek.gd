extends Node
## Photograph a chapter's way in: cranepeek OUTDIR scene [seconds apart]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var gap := float(a[2]) if a.size() > 2 else 0.9
	Game.testing = true
	Game.set_meta("safe", true)
	Game.set_meta("films", true)
	Game.checkpoint = 0
	Game.progress = {"chapter": "aboard", "checkpoint": 1, "done": {"ending": "launch"}, "ends": ["launch"], "said": [], "heard": [], "back": {}, "bones": 0}
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_update_mode(vp, RenderingServer.VIEWPORT_UPDATE_DISABLED)
	var l = load("res://scenes/%s.tscn" % a[1]).instantiate()
	add_child(l)
	var t := 0.0
	var next := 0.1
	var n := 0
	var seen := false
	for i in 2400:
		await get_tree().process_frame
		var cam := get_viewport().get_camera_3d()
		if cam == null or (l.player and cam == l.player.cam):
			if seen:
				break
			continue
		seen = true
		t += get_process_delta_time()
		if t >= next:
			next += gap
			RenderingServer.viewport_set_update_mode(vp, RenderingServer.VIEWPORT_UPDATE_ALWAYS)
			for k in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [a[0], a[1], n], 0.88)
			RenderingServer.viewport_set_update_mode(vp, RenderingServer.VIEWPORT_UPDATE_DISABLED)
			n += 1
	print("crane %s: %d pictures, %.1fs" % [a[1], n, t])
	get_tree().quit()
