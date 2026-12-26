extends Node
## Presses everything in the developer menu, on every page, in a chapter, in the Basin and at the title.
var bad := 0
var pressed := 0
const SKIP := ["Copy a report", "Copy my save", "Run the speed test", "Speed test", "Title", "Press conference, again", "The Basin", "Save a picture"]

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	var tree := get_tree()
	reparent(tree.root)
	tree.current_scene = null
	Game.settings.dev = true
	Game.settings_changed.emit()
	for at: Array in [["mars", 2], ["basin", 0], ["title", 0]]:
		await _in(at[0], at[1])
	print("   all good, %d pressed" % pressed if bad == 0 else "   FAILED %d" % bad)
	get_tree().quit(bad)

func check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		bad += 1

func _in(ch: String, cp: int) -> void:
	print(ch)
	Game.checkpoint = cp
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % ch)
	for i in 40:
		await get_tree().process_frame
	var d: DevMenu = Game.dev
	for t in DevMenu.TABS.size():
		d.hide_()
		d._tab = t
		d.show_()
		await get_tree().process_frame
		await get_tree().process_frame
		var names: Array = d._list.find_children("*", "Button", true, false).map(func(b): return b.text)
		var n := 0
		for k: String in names:
			if k in SKIP or (t == 0 and (k == "Start" or k.is_valid_int() or k in ["This checkpoint again", "Go for Launch", "Goodwill Ambassadors", "Dead Air", "Good Neighbors"])) or (t == 8 and k != "Keep this one here") or (n > 60 and t != 4):
				continue
			if not d.open:
				d.show_()
				await get_tree().process_frame
				await get_tree().process_frame
			var b: Array = d._list.find_children("*", "Button", true, false).filter(func(q): return q.text == k)
			if b.is_empty():
				continue
			b[0].pressed.emit()
			n += 1
			await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().process_frame
		pressed += n
		check(is_instance_valid(get_tree().current_scene), "%s: %d switches" % [DevMenu.TABS[t], n])
	d.off()
	Game.settings.dev = true
	d.hide_()
	get_tree().paused = false
	check(d.report().length() > 200, "a report of %d letters" % d.report().length())
	if ch == "mars":
		var p: Player = d.player()
		var a := p.global_position
		Player.cheat.fly = true
		p.free = true
		p.pitch = 0.8
		Controls.bot_move = Vector2(0, 1)
		for i in 90:
			await get_tree().physics_frame
		Controls.bot_move = Vector2.ZERO
		check(p.global_position.y > a.y + 3.0, "flying (%.1f up)" % (p.global_position.y - a.y))
		Player.cheat.fly = false
		d._free_cam(true)
		await get_tree().process_frame
		check(d._cam.current, "out of my head")
		d._free_cam(false)
		check(p.cam.current, "and back in it")
		d.time = 0.0
		await get_tree().process_frame
		await get_tree().process_frame
		check(Engine.time_scale < 0.01, "time stopped")
		d.off()
		check(Engine.time_scale == 1.0, "and started")
	print("  errors logged: %d" % DevMenu.log_.bad)
