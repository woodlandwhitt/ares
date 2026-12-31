extends Node
## Photograph every shot of a chapter's film: reelpeek OUTDIR scene film
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = true
	Game.set_meta("safe", true)
	Game.settings.sway = 1.0
	Game.progress = {"chapter": "aboard", "checkpoint": 1, "done": {"ending": "launch"}, "ends": ["launch"], "said": [], "heard": [], "back": {}, "bones": 0}
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_update_mode(vp, RenderingServer.VIEWPORT_UPDATE_DISABLED)
	var l = load("res://scenes/%s.tscn" % a[1]).instantiate()
	add_child(l)
	for i in 900:
		await get_tree().process_frame
	Game.set_meta("films", true)
	for f: String in a[2].split(","):
		var film: Node3D = l.film(f)
		l.roll_film(film)
		await get_tree().process_frame
		var was := -1
		while is_instance_valid(film) and not film.done:
			await get_tree().process_frame
			if not is_instance_valid(film) or film.done:
				break
			if film.shot != was and film.elapsed > film.duration * 0.5:
				was = film.shot
				if OS.has_environment("CLEAN"):
					for c: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
						c.visible = false
				RenderingServer.viewport_set_update_mode(vp, RenderingServer.VIEWPORT_UPDATE_ALWAYS)
				for i in 7:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [a[0], f, was], 0.88)
				RenderingServer.viewport_set_update_mode(vp, RenderingServer.VIEWPORT_UPDATE_DISABLED)
		for i in 20:
			await get_tree().process_frame
	get_tree().quit()
