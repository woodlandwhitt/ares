extends Node
## Photographs of the settings pages, the title and the recap. args: OUT
func _ready() -> void:
	var o := OS.get_cmdline_user_args()[0]
	Game.testing = true
	if OS.has_environment("ARES_TEXT_SIZE"): Game.settings.text_size = float(OS.get_environment("ARES_TEXT_SIZE"))
	Game.progress.chapter = "actual"
	Game.progress.checkpoint = 2
	Game.progress.ends = ["dead"]
	Game.progress.done = {"told_door": true, "told_odds": true, "lost_kepler": false, "lost_nibs": true, "ending": "dead"}
	Game.progress.said = []
	Game.progress.patches = Patches.ALL.keys().slice(0, 17)
	Game.progress.basin = {"bag": ["glasses", "thermos"]}
	Game.progress.back = {"chapter": "mars", "checkpoint": 1}
	var t = load("res://scenes/title.tscn").instantiate()
	add_child(t)
	for i in 40: await get_tree().process_frame
	await _snap(o + "_title")
	t._chapters()
	for i in 8: await get_tree().process_frame
	await _snap(o + "_list")
	if OS.has_environment("LIST"): get_tree().quit(); return
	t._patches()
	t._kit._pick = 3
	for i in 6: await get_tree().process_frame
	await _snap(o + "_patches")
	t._kit._close()
	Game.settings.dev = true
	t.menu.visible = false
	t.set_.visible = true
	for p in t.set_.PAGES.size():
		t.set_.page = t.set_.PAGES.keys()[p] if t.set_.get("page") is String else p
		for i in 3: await get_tree().process_frame
		await _snap(o + "_set%d" % p)
	t.queue_free()
	var r := Recap.new()
	add_child(r)
	for i in 12: await get_tree().process_frame
	await _snap(o + "_re0")
	for n in 9:
		for i in 28: await get_tree().process_frame
		await _snap(o + "_re%d" % (n + 1))
	get_tree().quit()

func _snap(p: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(p + ".jpg", 0.9)
