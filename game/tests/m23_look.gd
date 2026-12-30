extends Node
## m23_look OUT x,y,z:x,y,z[:fov] ... : pictures of Off the Dial's town on its own, from where you say, looking where you
## say. s0, s1 and s2 turn to WMRD, Free Radio and Mars; w20 stops the ring twenty metres out on the way there; d0.9 is dusk.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = false
	var city := MorphCity.new()
	add_child(city)
	var t0 := Time.get_ticks_msec()
	city.setup()
	print("built in ", Time.get_ticks_msec() - t0, " ms")
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 3000
	cam.current = true
	for i in 3:
		await get_tree().process_frame
	var n := 0
	for w: String in a.slice(1):
		if w.begins_with("s"):
			city.dial.set_process(true)
			city.dial.jump(int(w.substr(1)))
			continue
		if w.begins_with("d"):
			city.set_dusk(float(w.substr(1)))
			continue
		if w.begins_with("h"):                      # a Warden, or his suit
			var q := w.substr(1).split_floats(",")
			var b := M23Double.make(city.dial, n)
			add_child(b)
			b.position = Vector3(q[0], q[1], q[2])
			b.rotation.y = q[3]
			b.glow = 1.0
			b.walk(1.2)
			b.anim.advance(0.5)
			b._lift = q[4] if q.size() > 4 else 0.0
			continue
		if w.begins_with("a"):                      # Addie
			var q := w.substr(1).split_floats(",")
			var b := M23Addie.make(city.dial)
			add_child(b)
			b.position = Vector3(q[0], q[1], q[2])
			b.rotation.y = q[3]
			continue
		if w.begins_with("w"):
			var q := w.substr(1).split(",")
			city.dial.set_process(false)
			city.dial.turn(int(q[0]), Vector3(float(q[2]), float(q[3]), float(q[4])), true)
			city.dial.ring = float(q[1])
			city.dial.set_process(true)
			city.dial._process(0.0)
			city.dial.set_process(false)
			continue
		var q := w.split(":")
		var f := q[0].split_floats(",")
		var t := q[1].split_floats(",")
		cam.position = Vector3(f[0], f[1], f[2])
		cam.look_at(Vector3(t[0], t[1], t[2]))
		cam.fov = float(q[2]) if q.size() > 2 else 62.0
		for i in 2:
			var t1 := Time.get_ticks_msec()
			await get_tree().process_frame
			if OS.has_environment("FRAMES"):
				print("frame ", Time.get_ticks_msec() - t1)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[0] % n, 0.88)
		print("shot ", a[0] % n, "  draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "  tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		n += 1
	get_tree().quit()
