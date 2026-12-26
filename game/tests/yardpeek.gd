extends Node
## Photographs of the backyard. args: OUT frames-before "x,y,z:x,y,z:fov[:launch seconds]" ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.settings.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 1
	Game.testing = true
	Game.progress = {"chapter": "", "checkpoint": 0, "done": {}, "heard": [], "said": [], "ends": [], "bones": 0, "back": {}}
	var l = load("res://scenes/backyard.tscn").instantiate()
	add_child(l)
	Controls.touch_active = OS.has_environment("TOUCH")
	get_window().disable_3d = true
	for i in int(a[1]): await get_tree().process_frame
	Game.fade(0.0, 0.0)
	if not OS.has_environment("HUD"):
		for c in l.find_children("*", "CanvasLayer", true, false): c.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.near = 0.03
	cam.far = 9000
	var n := 0
	for w: String in a.slice(2):
		var q := w.split(":")
		var v := func(s: String) -> Vector3: var x := s.split(","); return Vector3(float(x[0]), float(x[1]), float(x[2]))
		if q.size() > 3 and float(q[3]) >= 0.0:
			l.up.go()
			l.up.t = float(q[3]) - 0.4
			if q.size() > 4: l._boom_t = 0.5; l.yard.wave = float(q[4]); l.yard.gale = 1.0; l.yard.blown = 1.0
		if q[0] == "as":
			pass
		elif q[0] == "me":
			cam.global_transform = l.player.cam.global_transform
			cam.rotation = Vector3(float(q[1].split(",")[1]), float(q[1].split(",")[0]), 0)
			cam.fov = float(q[2])
			cam.current = true
		else:
			cam.look_at_from_position(v.call(q[0]), v.call(q[1]))
			cam.fov = float(q[2])
			cam.current = true
		for i in 3: await get_tree().process_frame
		get_window().disable_3d = false
		for i in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%02d.jpg" % [a[0], n], 0.92)
		get_window().disable_3d = true
		n += 1
	get_tree().quit()
