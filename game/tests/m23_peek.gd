extends Node
## m23_peek OUT STAGE [WAIT] views... : Off the Dial in play, at a stage, from a camera you place ("x,y,z:x,y,z[:fov]"),
## or through Buttons's own eyes ("eyes:x,y,z:yaw:pitch"). HUD=1 keeps the visor on.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = false
	Game.set_meta("safe", true)
	Controls.touch_active = false
	var stage := int(a[1])
	Game.progress = {"chapter": "", "checkpoint": 0, "done": {}, "said": [], "heard": [], "back": {}, "bones": 0,
		"meridian": {"run": {"stage": stage, "order": ["W", "M", "R", "D"], "cards": [], "cut": [] if stage < 3 else [0, 1, 2], "faults": 0, "rescues": 0, "time": 0.0, "opened": true}}}
	var l: Node = load("res://scenes/meridian.tscn").instantiate()
	add_child(l)
	var hud := OS.has_environment("HUD")
	for i in int(a[2]):
		await get_tree().process_frame
	if not hud:
		for c in l.find_children("*", "CanvasLayer", true, false): c.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 3000
	var n := 0
	for w: String in a.slice(3):
		var q := w.split(":")
		if q[0] == "eyes":
			var f := q[1].split_floats(",")
			l.player.global_position = Vector3(f[0], f[1], f[2])
			l.player.face(deg_to_rad(float(q[2])), deg_to_rad(float(q[3])))
			l.player.cam.current = true
		elif q[0] == "do":
			var e := Expression.new()
			e.parse(q[1], ["l"])
			e.execute([l])
			continue
		else:
			var f := q[0].split_floats(",")
			var t := q[1].split_floats(",")
			cam.current = true
			cam.position = Vector3(f[0], f[1], f[2])
			cam.look_at(Vector3(t[0], t[1], t[2]))
			cam.fov = float(q[2]) if q.size() > 2 else 62.0
		for i in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[0] % n, 0.88)
		print("shot ", a[0] % n)
		n += 1
	get_tree().quit()
