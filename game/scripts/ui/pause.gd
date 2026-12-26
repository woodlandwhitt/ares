extends Control
## Stopped. The world waits.
var level: Level
var menu: Menu
var set_: Settings

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Controls.release_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu = Menu.new()
	menu.items = [["Keep going", ""], ["Where was I?", ""], ["Settings", ""], ["Back to the last checkpoint", ""], ["Leave", "Your place is kept"]]
	if level.chapter == "backyard":
		menu.items[3] = ["Skip to the press conference", ""]
	elif level.chapter == "opening":
		menu.items[3] = ["Skip to the launch", ""]
	if OS.has_feature("dev") or OS.has_feature("editor"):
		menu.items.append(["Developer", "Test builds only"])
	menu.at = Vector2(0.09, 0.34)
	add_child(menu)
	menu.chosen.connect(_chosen)
	set_ = Settings.new()
	set_.visible = false
	add_child(set_)
	set_.closed.connect(func():
		set_.visible = false
		menu.visible = true)

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and not set_.visible:
		get_viewport().set_input_as_handled()
		_close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if set_.visible:
			set_.visible = false
			menu.visible = true
		else:
			_close()

func _close() -> void:
	get_tree().paused = false
	if not Controls.on_phone():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()

func _chosen(i: int) -> void:
	match i:
		0: _close()
		1:
			_close()
			level.help_out()
		2:
			menu.visible = false
			set_.visible = true
		3:
			get_tree().paused = false
			if level.chapter == "backyard":
				Game.go("res://scenes/opening.tscn")
			elif level.chapter == "opening":
				Game.go("res://scenes/launch.tscn")
			else:
				Game.again()
		4:
			Game.save()
			Game.go("res://scenes/title.tscn")
		5: _dev()

## Only in test builds: skip about, see what the Hosts hear, stop them.
func _dev() -> void:
	menu.visible = false
	var d := Menu.new()
	d.at = Vector2(0.09, 0.34)
	d.line = 52.0
	d.size_ = 26
	var fill := func():
		d.items = [["Skip to the next checkpoint", "now at %d" % Game.checkpoint], ["Hosts", "stopped" if Game.has_meta("no_hosts") else "awake"], ["Can't be caught", "on" if Game.has_meta("safe") else "off"],
			["Fill the air", "%d%%" % int(level.player.air * 100)], ["What it has heard", "%d lines" % Game.progress.heard.size()], ["Frame rate", "on" if Game.settings.show_fps else "off"], ["Back", ""]]
	fill.call()
	add_child(d)
	d.chosen.connect(func(i: int):
		match i:
			0:
				var top: int = {"mars": 3, "deck": 3, "launch": 4, "wreck": 5, "arrival": 4, "climb": 6, "hush": 5, "bones": 5, "actual": 6, "aboard": 1}.get(level.chapter, 0)
				get_tree().paused = false
				if level.chapter in ["backyard", "opening"] or (level.chapter == "launch" and Game.checkpoint >= 4) or (level.chapter == "mars" and Game.checkpoint >= 3) or (level.chapter == "wreck" and Game.checkpoint >= 5) or (level.chapter == "arrival" and Game.checkpoint >= 4) or (level.chapter == "climb" and Game.checkpoint >= 6) or (level.chapter == "hush" and Game.checkpoint >= 5) or (level.chapter == "bones" and Game.checkpoint >= 5) or (level.chapter == "actual" and Game.checkpoint >= 6):
					Game.go("res://scenes/%s.tscn" % {"backyard": "opening", "opening": "launch", "launch": "mars", "mars": "wreck", "wreck": "arrival", "arrival": "climb", "climb": "hush", "hush": "bones", "bones": "actual", "actual": "aboard"}[level.chapter], 0, 0.3)
				else:
					Game.go("res://scenes/%s.tscn" % level.chapter, mini(Game.checkpoint + 1, top), 0.3)
			1, 2:
				var k: String = ["no_hosts", "safe"][i - 1]
				if Game.has_meta(k): Game.remove_meta(k)
				else: Game.set_meta(k, true)
			3: level.player.air = 1.0
			4: level.hud.tell(", ".join(PackedStringArray(Game.progress.heard.slice(maxi(0, Game.progress.heard.size() - 14)))), 8.0)
			5: Game.set_setting("show_fps", not Game.settings.show_fps)
			6:
				d.queue_free()
				menu.visible = true
				return
		fill.call())

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.022, 0.02, 0.74))
	draw_string(Game.font("title"), Vector2(size.x * 0.09, size.y * 0.27), "Holding position", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Game.CREAM)
