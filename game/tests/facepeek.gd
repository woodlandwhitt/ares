extends Node3D
## Portraits. args: OUT who,who,... each one at rest, saying ah, saying oo, glad, and afraid
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = true
	Game.settings.quality = 2
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.30, 0.34, 0.36)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.62, 0.68, 0.80)
	e.environment.ambient_light_energy = 0.55
	e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.75, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 24
	cam.near = 0.02
	for w: String in a[1].split(","):
		var b := CrewBody.make(w, true)
		add_child(b)
		b.rotation.y = PI
		b.play("Idle", 0.6)
		b.gaze = cam
		var k := 0
		for q: Array in [["", ""], ["AZAZAZAZ", ""], ["OZOZOZOZ", ""], ["", "glad"], ["", "afraid"]]:
			b._track = "x" + q[0]
			b._track_t = 0.0
			b.mood = q[1]
			b._mood_t = 9.0
			b._blink = 9.0
			for i in 14: await get_tree().process_frame
			var h := (b.skel.global_transform * b.skel.get_bone_global_pose(b.skel.find_bone("Head"))).origin
			var r: float = CrewBody.FACE.get(w, [1.0])[0]
			cam.position = h + Vector3(0.30 if k < 4 else 0.0, 0.05, 1.05) * r * (1.25 if w == "ares" else 1.0)
			cam.look_at(h + Vector3(0, 0.01, 0) * r)
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s_%s_%d.jpg" % [a[0], w, k], 0.93)
			k += 1
		b.queue_free()
	get_tree().quit()
