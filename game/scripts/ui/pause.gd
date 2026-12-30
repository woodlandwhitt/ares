extends Control
## Stopped. The world waits.
var level: Level
var menu: Menu
var set_: Settings
var log_panel: ColorRect
var playback: AudioStreamPlayer
var listening: Button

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
	menu.items.append(["Radio log", "Play or read the last 40 lines"])
	menu.items.append(["Crew journal", "Decisions and evidence"])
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
		if log_panel: _dismiss_log()
		else: _close()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not Game.dev.open:
		if log_panel:
			_dismiss_log()
		elif set_.visible:
			set_.visible = false
			menu.visible = true
		else:
			_close()

func _close() -> void:
	_stop_replay()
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
		5: _log()
		6: _log(true)
		7: Game.dev.show_()

# Audition one received line locally, with gameplay still paused. Going
# through Radio or Voice.speak here would move the suits or rewrite history.
func _stop_replay() -> void:
	if is_instance_valid(playback):
		playback.stop()
	if is_instance_valid(listening):
		listening.text = "PLAY"
		listening.remove_theme_color_override("font_color")
	listening = null

func _replay(id: String, button: Button) -> void:
	var same := listening==button
	_stop_replay()
	if same:
		return
	playback.stream = Voice.stream(id)
	if not playback.stream:
		return
	listening = button
	listening.text = "STOP"
	listening.add_theme_color_override("font_color",Game.ORANGE)
	playback.play()

func _dismiss_log() -> void:
	_stop_replay()
	playback = null
	log_panel.queue_free()
	log_panel = null
	menu.visible = true

func _log(journal := false) -> void:
	menu.visible = false
	log_panel = ColorRect.new()
	log_panel.color = Game.INK
	log_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(log_panel)
	var back := Button.new()
	back.text = "‹    CREW JOURNAL    /    BACK" if journal else "‹    RADIO LOG    /    BACK"
	back.add_theme_font_override("font",Game.font("bold"))
	back.add_theme_font_size_override("font_size",23)
	back.position = Vector2(size.x*0.08,23)
	back.size = Vector2(430,65)
	log_panel.add_child(back)
	back.pressed.connect(_dismiss_log)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(size.x*0.08,110)
	scroll.size = Vector2(size.x*0.84,size.y-135)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	log_panel.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",18)
	scroll.add_child(stack)
	var ids := level.hud.history
	var entries := PackedStringArray()
	if journal:
		for slot in ["homeward","double","coast","sender","wake","lodger","dish","dream","bird","street","road","walk"]:
			var section: Dictionary = Game.progress.get(slot,{})
			var trip: Dictionary = section.get("run",section)
			for item in trip.get("evidence",[]) + trip.get("observations",[]) + trip.get("reports",[]):
				entries.append(item)
		var notes: Dictionary = Game.progress.get("journal", {})
		for id in Menu.Chapters.BOOK:
			if notes.has(id):
				entries.append(Menu.Chapters.BOOK[id][0]+"    /    "+notes[id])
	else:
		playback = AudioStreamPlayer.new()
		playback.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
		playback.bus = "Suit"
		log_panel.add_child(playback)
		playback.finished.connect(_stop_replay)
		for id in ids:
			var l: Dictionary = Voice.lines[id]
			entries.append(l.name+"    /    "+l.text)
	var header := Label.new()
	header.text = "CREW AND FIELD NOTES" if journal else "MOST RECENT FIRST"
	if entries.is_empty():
		header.text = "Choose what to write at a chapter break." if journal else "Nothing received yet."
	header.add_theme_color_override("font_color",Game.ORANGE)
	header.add_theme_font_override("font",Game.font("mono"))
	stack.add_child(header)
	for i in entries.size():
		var line := Label.new()
		line.text = entries[i]
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_override("font",Game.font("text"))
		line.add_theme_font_size_override("font_size",roundi(22*float(Game.settings.text_size)))
		line.add_theme_color_override("font_color",Game.CREAM)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if journal:
			stack.add_child(line)
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",20)
		stack.add_child(row)
		var button := Button.new()
		button.text = "PLAY"
		button.custom_minimum_size = Vector2(112,64)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.add_theme_font_override("font",Game.font("bold"))
		button.add_theme_font_size_override("font_size",21)
		button.pressed.connect(_replay.bind(ids[i],button))
		row.add_child(button)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(line)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.022, 0.02, 0.74))
	draw_string(Game.font("title"), Vector2(size.x * 0.09, size.y * 0.27), "Holding position", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Game.CREAM)
