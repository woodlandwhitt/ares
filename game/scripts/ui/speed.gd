extends Control
## The speed test: six of the heaviest places in the game, a few seconds each, turning on the spot. Then one card with everything
## on it that anybody would need to know, to be screenshotted. Nothing it does is saved.

const PLACES := [["mars", 2, "Mars, by day"], ["wreck", 0, "Mars, at night"], ["climb", 1, "The ridge"], ["wreck", 4, "The crew quarters"], ["bones", 1, "The big hall"], ["bones", 5, "The tunnel"]]
const SETTLE := 2.5
const MEASURE := 6.0

var _rows: Array = []                      # [name, average, slowest, sharpness]
var _now := ""
var _done := false
var _level: Node
var _kept := {}
var _cp := 0
var _back := Rect2()
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 95
	var face := Control.new()
	face.set_anchors_preset(PRESET_FULL_RECT)
	face.draw.connect(_paint.bind(face))
	face.gui_input.connect(_touched)
	layer.add_child(face)
	add_child(layer)
	set_meta("face", face)
	_kept = Game.progress.duplicate(true)
	_cp = Game.checkpoint
	Game.measuring = true
	AudioServer.set_bus_mute(0, true)
	_run()

func _exit_tree() -> void:
	Game.progress = _kept
	Game.checkpoint = _cp
	Game.measuring = false
	Game.remove_meta("safe") if Game.has_meta("safe") else null
	AudioServer.set_bus_mute(0, false)

func _process(dt: float) -> void:
	_t += dt
	(get_meta("face") as Control).queue_redraw()
	if _done and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("pause")):
		_leave()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_leave()

func _run() -> void:
	Game.set_meta("safe", true)
	var on := true
	for p: Array in PLACES:
		_now = p[2]
		Game.checkpoint = p[1]
		Game.progress.done = {"words": 1}
		var path := "res://scenes/%s.tscn" % p[0]
		ResourceLoader.load_threaded_request(path)
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		_level = (ResourceLoader.load_threaded_get(path) as PackedScene).instantiate()
		add_child(_level)
		var hud: CanvasLayer = _level.get("hud")
		var vp := get_viewport()
		var cap := vp.scaling_3d_scale
		var t := 0.0
		var ms := PackedFloat32Array()
		while t < SETTLE + MEASURE and on:
			var was := Time.get_ticks_usec()
			await get_tree().process_frame
			if not is_inside_tree():
				return
			var d := (Time.get_ticks_usec() - was) / 1000000.0
			t += d
			Game.fade(0.0, 0.0)
			if hud:
				hud.visible = false
			if is_instance_valid(_level) and _level.get("player"):
				_level.player.yaw += d * TAU / MEASURE * 0.8
			if t > SETTLE:
				ms.append(d * 1000.0)
		ms.sort()
		var sum := 0.0
		for m in ms:
			sum += m
		_rows.append([p[2], 1000.0 * ms.size() / maxf(1.0, sum), 1000.0 / maxf(1.0, ms[int((ms.size() - 1) * 0.99)]), cap])
		Radio.clear()
		Voice.stop_all()
		_level.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	_done = true

func _leave() -> void:
	if is_instance_valid(_level) and not _done:
		_level.queue_free()
	Radio.clear()
	Voice.stop_all()
	Game.go("res://scenes/title.tscn", _cp, 0.2)

func _touched(e: InputEvent) -> void:
	if ((e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and not Controls.on_phone())) and _back.has_point(e.position):
		_leave()

func _paint(f: Control) -> void:
	var s := f.size
	var b := Game.font("bold")
	var m := Game.font("mono")
	var x := s.x * 0.08
	if _done:
		f.draw_rect(Rect2(Vector2.ZERO, s), Color(0.045, 0.034, 0.03, 1.0))
	else:
		f.draw_rect(Rect2(0, s.y - 120, s.x, 120), Color(0.03, 0.02, 0.02, 0.72))
		f.draw_string(b, Vector2(x, s.y - 66), "Speed test: %s" % _now, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Game.CREAM)
		f.draw_rect(Rect2(x, s.y - 40, s.x * 0.6, 6), Color(Game.CREAM, 0.2))
		f.draw_rect(Rect2(x, s.y - 40, s.x * 0.6 * clampf(_t / (PLACES.size() * (SETTLE + MEASURE + 1.5)), 0.0, 1.0), 6), Game.ORANGE)
	_back = Rect2(s.x - 230, s.y - 84, 180, 54)
	f.draw_rect(_back, Color(Game.ORANGE, 0.9))
	f.draw_string(b, _back.position + Vector2(26, 36), "Done" if _done else "Stop", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Game.INK)
	if not _done:
		return
	f.draw_string(Game.font("title"), Vector2(x, 74), "Speed test", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Game.CREAM)
	f.draw_string(b, Vector2(x + s.x * 0.36, 118), "frames a second", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(Game.CREAM, 0.6))
	f.draw_string(b, Vector2(x + s.x * 0.56, 118), "at its slowest", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(Game.CREAM, 0.6))
	for i in _rows.size():
		var y := 156.0 + i * 46.0
		var r: Array = _rows[i]
		f.draw_string(b, Vector2(x, y), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Game.CREAM)
		f.draw_string(b, Vector2(x + s.x * 0.36, y), "%.0f" % r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Game.GREEN if r[1] > 55.0 else (Color("ffb45e") if r[1] > 40.0 else Game.RED))
		f.draw_string(b, Vector2(x + s.x * 0.56, y), "%.0f" % r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Game.CREAM, 0.8))
	var w := DisplayServer.window_get_size()
	var y := 156.0 + _rows.size() * 46.0 + 26.0
	for l: String in ["%s   %s" % [OS.get_model_name(), RenderingServer.get_video_adapter_name()], "Graphics %s   screen %d x %d   build %d" % [["Low", "Medium", "High"][clampi(int(Game.settings.quality), 0, 2)], w.x, w.y, int(Game.read_json("res://data/build.json").build)]]:
		f.draw_string(m, Vector2(x, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(m, l, 18, s.x * 0.66), Color(Game.CREAM, 0.75))
		y += 28.0
	f.draw_string(b, Vector2(x, s.y - 40), "Take a screenshot of this and send it.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ffb45e"))
