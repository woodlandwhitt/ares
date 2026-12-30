extends Node
## m23_peek OUT STAGE [WAIT] views... : Off the Dial in play, at a stage, from a camera you place ("x,y,z:x,y,z[:fov]"),
## "t0", "t1" and "t2" go to a station, "wait:3" waits, "do:l.x()" does, "here" shoots again, "ride:X:yaw:pitch" is on the train. Or through Buttons's own eyes ("eyes:x,y,z:yaw:pitch"). HUD=1 keeps the visor on.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = false
	Game.set_meta("safe", true)
	Controls.touch_active = false
	var stage := int(a[1])
	Game.progress = {"chapter": "", "checkpoint": 0, "done": {}, "said": [], "heard": [], "back": {}, "bones": 0,
		"meridian": {"run": {"v": 2, "stage": stage, "order": ["W", "M", "R", "D"], "cards": [], "cut": [] if stage < 5 else [0, 1, 2], "faults": 0, "rescues": 0, "falls": 0, "time": 0.0, "opened": true, "met": [], "minty": false}}}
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
		elif q[0].begins_with("t") and q[0].length() == 2:          # "t0", "t1", "t2": turn the dial, and let the ring go by
			l.dial.jump(int(q[0][1]))
			l._turning(l.dial.at, Vector3.ZERO)
			continue
		elif q[0] == "ride":                   # "ride:X:yaw:pitch[:along]": aboard, with the train that far down the line
			if not l._bound:
				l._aboard()
			l.look.train.position.x = float(q[1])
			l.player.global_position = Vector3(float(q[1]) - 15.5 + (float(q[4]) if q.size() > 4 else 0.6), 1.14, l.look.train.position.z)
			l.player.face(deg_to_rad(float(q[2])), deg_to_rad(float(q[3])))
			l.player.cam.current = true
		elif q[0] == "wait":
			await get_tree().create_timer(float(q[1])).timeout
			continue
		elif q[0] == "do":
			var e := Expression.new()
			e.parse(q[1], ["l"])
			e.execute([l])
			continue
		elif q[0] == "here":                   # wherever the eyes are by now
			pass
		else:
			var f := q[0].split_floats(",")
			var t := q[1].split_floats(",")
			cam.current = true
			cam.position = Vector3(f[0], f[1], f[2])
			cam.look_at(Vector3(t[0], t[1], t[2]))
			cam.fov = float(q[2]) if q.size() > 2 else 62.0
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[0] % n, 0.88)
		print("shot ", a[0] % n)
		n += 1
	get_tree().quit()
