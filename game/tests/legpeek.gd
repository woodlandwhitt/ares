extends "res://tests/return_run.gd"
## Fly one part of Chapters 17 to 20 and say how it went, or photograph it: legpeek OUTDIR key stage index [seconds apart]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = true
	Game.set_meta("safe", true)
	seed(5)
	Game.settings.subtitles = true
	Controls.touch_active = OS.has_environment("TOUCH")
	Game.progress = {"chapter":"ended","checkpoint":0,"ends":["dead"],"said":[],"heard":[],"back":{},"done":{},"bones":0,"wake":{"answer":"keep","first":1,"call":[1,0,2]},
		"coast":{"answer":"cable"},"double":{"answer":"knock"}}
	Game.progress[a[1]] = {"run": {"step": a[2], "opened": true, "seed": 77, "old": "keep", "order": [1,0,2], "parts": [], "tapes": [], "evidence": [], "time": 0.0, "rescues": 0, "hits": 0, "slips": 0,
		"index": int(a[3]), "pos": [], "hull": 100, "sound": "knock", "replied": true, "approach": true, "large_globe": true}}
	var shots := DisplayServer.get_name() != "headless"
	var vp := get_viewport().get_viewport_rid()
	if shots:
		RenderingServer.viewport_set_update_mode(vp, RenderingServer.VIEWPORT_UPDATE_DISABLED)
	L = load("res://scenes/%s.tscn" % a[1]).instantiate()
	add_child(L)
	await tick(0.3)
	if a.size() > 5 and a[5] == "third":
		L.drive.third = true
		L._view()
	_shoot(a[0], float(a[4]) if a.size() > 4 else 1.0, vp, shots)
	if a[2] == "run":
		await _chase()
	elif a[2] == "mars":
		await fly()
		print("mars: range %.1f ok %s action '%s' speed %.1f stable %.2f stage %s mode %s next %d quiet %s hull %d" % [L.panel.range_m, L.panel.ok, L.hud.action, L.drive.velocity.length(), L._stable, L.stage, L.mode, L.glide.next, L.quiet(), L.drive.hull])
	elif a[2] in ["box", "escape"]:
		L.player.face(PI if a[2] == "box" else PI * 0.9)
		for i in 900:
			if i == 420:
				L.player.face(0.3)
			if not Radio.busy(): Radio.say("arc85", L.player, {"world": true, "tape": false})
			await get_tree().process_frame
	get_tree().quit()

func _shoot(out: String, gap: float, vp: RID, on: bool) -> void:
	var n := 0
	while on:
		await tick(gap)
		RenderingServer.viewport_set_update_mode(vp, RenderingServer.VIEWPORT_UPDATE_ALWAYS)
		for k in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [out, n], 0.88)
		RenderingServer.viewport_set_update_mode(vp, RenderingServer.VIEWPORT_UPDATE_DISABLED)
		n += 1
