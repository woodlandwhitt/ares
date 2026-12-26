extends Node
## The whole thing for real, scene change and all: from the yard, down to a dot, to the television. args: OUT every
## Back up user:// first.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		var n := Node.new()
		n.set_script(get_script())
		get_tree().root.add_child.call_deferred(n)
		return
	Game.testing = false
	Game.settings.quality = 1
	Game.progress = {"chapter": "", "checkpoint": 0, "done": {}, "heard": [], "said": [], "ends": [], "bones": 0, "back": {}}
	Controls.touch_active = true
	get_tree().change_scene_to_file("res://scenes/backyard.tscn")
	get_window().disable_3d = true
	var pics := DisplayServer.get_name() != "headless"
	var t := 0.0
	var after := -1.0
	var i := 0
	while after < 14.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var l := get_tree().current_scene
		if l and l.name == "Backyard" and l.over and after < 0.0:
			after = 0.0
			print("over at ", t)
			get_window().disable_3d = false
		if after >= 0.0:
			after += get_process_delta_time()
			if after > i * float(a[1]) and after < 9.0:
				if pics:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("%s_%03d.jpg" % [a[0], i], 0.9)
				i += 1
		if t > 200.0: break
		if Engine.get_process_frames() % 100 == 0: print(snappedf(t, 0.1), " ", l.name if l else "-", " after ", snappedf(after, 0.1), " ", l.get("stage") if l else null)
	print("now in ", get_tree().current_scene.name, "  saved ", FileAccess.file_exists("user://save.json"), "  ", Game.progress.chapter, Game.progress.done)
	get_tree().quit()
