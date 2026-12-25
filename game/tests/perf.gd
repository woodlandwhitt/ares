extends Node
## perf scene checkpoint frames [exprs]: what each view costs, all the way round
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.settings.quality = 1
	Game.testing = false
	Game.set_meta("safe", true)
	Controls.touch_active = true
	Game.checkpoint = int(a[1])
	Game.progress.done = JSON.parse_string(OS.get_environment("DONE")) if OS.has_environment("DONE") else {"words": 1}
	var l = load("res://scenes/%s.tscn" % a[0]).instantiate()
	add_child(l)
	get_viewport().msaa_3d = Viewport.MSAA_2X
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for i in int(a[2]):
		await get_tree().process_frame
		for w: String in a.slice(3):
			if w.begins_with("%d:" % i):
				var e := Expression.new()
				e.parse(w.split(":", true, 1)[1], ["l", "C", "S"])
				e.execute([l, Controls, self])
				if e.has_execute_failed(): print("bad: ", w, " ", e.get_error_text())
	var worst := [0, 0, 0.0]
	var yaw: float = l.player.yaw
	var ms := []
	for i in 4:
		l.player.yaw = yaw + i * TAU / 4
		for j in 1: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		worst[0] = maxi(worst[0], RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		worst[1] = maxi(worst[1], RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
		worst[2] = maxf(worst[2], RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
		ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	var o := 0
	var os := 0
	var d := 0
	for q: Light3D in l.find_children("*", "Light3D", true, false):
		if not q.is_visible_in_tree() or q.light_energy <= 0.0: continue
		if q is DirectionalLight3D: d += 1
		else:
			o += 1
			if q.shadow_enabled: os += 1
	ms.sort()
	var crew := 0
	for b in get_tree().get_nodes_in_group("crew"): if b.is_visible_in_tree(): crew += 1
	print("%-8s %d  draws %4d  tris %7d  shadow tris %7d  lamps %2d (shadows %d) sun %d  crew %d  cost med %.0f max %.0f  vram %d MB nodes %d" % [a[0], int(a[1]), worst[0], worst[1], worst[2], o, os, d, crew, ms[2], ms[-1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	get_tree().quit()
