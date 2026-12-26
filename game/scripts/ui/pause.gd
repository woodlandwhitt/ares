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
	elif level.chapter == "basin":
		menu.items[1] = ["What was I doing?", ""]
		menu.items[3] = ["Start again from camp", "Everything in your bag stays in it"]
		menu.items[4] = ["Go in", "Back to the title. It'll all still be here"]
	elif level.chapter == "opening":
		menu.items[3] = ["Skip to the launch", ""]
	if bool(Game.settings.dev):
		menu.items.append(["Developer", "Everything, on switches"])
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
	if e.is_action_pressed("pause") and not set_.visible and not Game.dev.open:
		get_viewport().set_input_as_handled()
		_close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not Game.dev.open:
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
		5: Game.dev.show_()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.022, 0.02, 0.74))
	draw_string(Game.font("title"), Vector2(size.x * 0.09, size.y * 0.27), "Holding position", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Game.CREAM)
