extends Node
## The prologue as it plays, a picture every so often. args: OUT every-seconds [from] [to]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.settings.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 1
	if OS.has_environment("ARES_TEXT_SIZE"): Game.settings.text_size = float(OS.get_environment("ARES_TEXT_SIZE"))
	Game.testing = true
	Game.set_meta("safe", true)
	Game.progress = {"chapter": "", "checkpoint": 0, "done": {}, "heard": [], "said": [], "ends": [], "bones": 0, "back": {}}
	Controls.touch_active = OS.has_environment("TOUCH")
	var l = load("res://scenes/backyard.tscn").instantiate()
	add_child(l)
	var t := 0.0
	var every := float(a[1])
	var next := float(a[2]) if a.size() > 2 else every
	var end := float(a[3]) if a.size() > 3 else 999.0
	var n := 0
	get_window().disable_3d = true
	while not l.over and t < end:
		await get_tree().process_frame
		t += get_process_delta_time()
		if Engine.get_process_frames() % 400 == 0: print(Time.get_ticks_msec() / 1000, 's: ', snappedf(t, 0.1), ' stage ', l.stage, ' up ', l.up.t, ' ', l.up.at(l.up.t))
		if l.stage >= 2 and l.stage < 5 and l.player.free:
			var to: Vector3 = l.up.body.global_position - l.player.eye()
			l.player.yaw = lerp_angle(l.player.yaw, atan2(-to.x, -to.z), 0.05)
			l.player.pitch = lerpf(l.player.pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()) - 0.06, -0.2, 1.3), 0.05)
		if l.stage == 4 and l.hud.touch.buttons.thumb[3] and not l.thumbed and t > next - 0.5: l._thumb()
		if t > next - 0.35: get_window().disable_3d = false
		if t >= next:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s_%03d.jpg" % [a[0], int(t * 10)], 0.9)
			get_window().disable_3d = true
			next += every
			n += 1
	print("film ", n, " ", t)
	get_tree().quit()
