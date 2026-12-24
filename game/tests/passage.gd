extends Node3D
## Crosses from nowhere into a chapter, and photographs the way. args: OUT_PREFIX chapter
class Eye extends Node:
	var out := ""
	var n := 0
	var said := ""
	func _process(_dt: float) -> void:
		var p := Game.passage
		var now := "%s on %.2f wait %s scene %s" % [p.showing, snappedf(p.on, 0.25), p.waiting, get_tree().current_scene.name if get_tree().current_scene else "-"]
		if now != said:
			said = now
			print("  %5.1fs  %s" % [Time.get_ticks_msec() * 0.001, now])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s_%02d.jpg" % [out, n], 0.88)
			n += 1
		if not p.visible and get_tree().current_scene and not get_tree().current_scene.name.begins_with("Passage") and Time.get_ticks_msec() > 3000:
			await get_tree().create_timer(1.0).timeout
			get_viewport().get_texture().get_image().save_jpg("%s_end.jpg" % out, 0.88)
			get_tree().quit()

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = false
	Game.set_meta("safe", true)
	var e := Eye.new()
	e.out = a[0]
	get_tree().root.add_child.call_deferred(e)
	await get_tree().process_frame
	Game.on_to(a[1], "...ALL PERSONNEL ARE CONSIDERED TO", "HAVE")
