extends Node
## Pictures of the developer menu. args: folder scene checkpoint page,page
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	await get_tree().process_frame
	var tree := get_tree()
	reparent(tree.root)
	tree.current_scene = null
	process_mode = PROCESS_MODE_ALWAYS
	Game.settings.dev = true
	Game.settings_changed.emit()
	Game.checkpoint = int(a[2])
	if a[1] != "none":
		tree.change_scene_to_file("res://scenes/%s.tscn" % a[1])
		for i in 30: await tree.process_frame
	var d: DevMenu = Game.dev
	for p in a[3].split(","):
		if p == "over":
			d.hide_()
			for k in ["stats", "graph", "where", "suits", "things", "goal", "shapes"]: d.on[k] = true
			d._shapes(true)
			d._wake()
		else:
			d.hide_()
			d._tab = int(p)
			d.show_()
		for i in 8: await tree.process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [a[0], p], 0.9)
	tree.quit()
