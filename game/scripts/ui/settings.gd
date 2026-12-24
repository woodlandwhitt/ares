class_name Settings
extends Control
## One page of settings. Tap a row to change it.

signal closed
const ROWS := [["difficulty", "Difficulty", ["Story", "Crew", "Page 40"]], ["sensitivity", "Look speed", [0.6, 0.8, 1.0, 1.25, 1.5, 1.9]], ["quality", "Graphics", ["Battery saver", "Balanced", "Best"]], ["volume", "Volume", [0.0, 0.25, 0.5, 0.75, 1.0]],
	["subtitles", "Subtitles", [false, true]], ["text_size", "Text size", [1.0, 1.25, 1.5, 2.0]], ["button_size", "Button size", [0.85, 1.0, 1.2, 1.4]], ["bob", "Head bob", [0.0, 0.5, 1.0]],
	["left_handed", "Left-handed", [false, true]], ["invert_y", "Invert look", [false, true]], ["gyro", "Tilt to look", [false, true]], ["vibration", "Vibration", [false, true]], ["reduced_flash", "Reduce flashing", [false, true]], ["show_fps", "Show frame rate", [false, true]]]
const NOTE := {"difficulty": ["Slow Hosts. No oxygen. All of the story.", "The way it's meant to be: hard, and fair.", "In the event of mission failure."]}
var rects: Array[Rect2] = []
var back := Rect2()
var focus := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_dt: float) -> void:
	if not visible:
		return
	var v := int(Input.is_action_just_pressed("back")) - int(Input.is_action_just_pressed("forward"))
	focus = wrapi(focus + v, 0, ROWS.size() + 1)
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("right"):
		if focus == ROWS.size():
			closed.emit()
		else:
			_next(focus)
	if Input.is_action_just_pressed("pause"):
		closed.emit()
	queue_redraw()

func _next(i: int) -> void:
	var r: Array = ROWS[i]
	var cur: Variant = Game.settings[r[0]]
	var k := 0
	if r[2][0] is String:
		k = int(cur)
	else:
		var bd := 1e9
		for j in r[2].size():
			var d := absf(float(r[2][j]) - float(cur))
			if d < bd:
				bd = d
				k = j
	k = (k + 1) % r[2].size()
	Game.set_setting(r[0], k if r[2][0] is String else r[2][k])
	Sfx.ui("tick", -6.0)
	Controls.buzz(10, 0.3)

func _gui_input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and not Controls.on_phone()):
		accept_event()
		if back.has_point(e.position):
			Sfx.ui("button", -6.0)
			closed.emit()
			return
		for i in rects.size():
			if rects[i].has_point(e.position):
				focus = i
				_next(i)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.045, 0.034, 0.03, 0.94))
	var b := Game.font("bold")
	var t := Game.font("text")
	draw_string(Game.font("title"), Vector2(size.x * 0.06, 70), "Settings", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Game.CREAM)
	rects = []
	var cols := 2
	var per := int(ceil(ROWS.size() / float(cols)))
	var w := size.x * 0.43
	var h := minf(62.0, (size.y - 190.0) / per)
	for i in ROWS.size():
		var r := Rect2(size.x * 0.06 + (i / per) * (w + size.x * 0.02), 98 + (i % per) * h, w, h - 7)
		rects.append(r)
		draw_rect(r, Color(1, 0.95, 0.85, 0.09 if i == focus else 0.045))
		if i == focus:
			draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Game.ORANGE)
		var rs := int(minf(23.0, r.size.y * 0.52))
		draw_string(b, r.position + Vector2(18, r.size.y * 0.5 + rs * 0.36), ROWS[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, rs, Game.CREAM)
		var v: Variant = Game.settings[ROWS[i][0]]
		var s: String = ROWS[i][2][int(v)] if ROWS[i][2][0] is String else (("On" if v else "Off") if v is bool else "%d%%" % int(round(float(v) * 100)))
		rs = Fit.size(b, s, rs, r.size.x - Fit.wide(b, ROWS[i][1], rs) - 52.0)
		var sw := Fit.wide(b, s, rs)
		Fit.mark(s, Rect2(r.end.x - sw - 18, r.position.y + r.size.y * 0.5 - rs * 0.5, sw, rs), r)
		draw_string(b, Vector2(r.end.x - sw - 18, r.position.y + r.size.y * 0.5 + rs * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, rs, Color("ffb45e"))
	back = Rect2(size.x * 0.06, size.y - 76, 190, 54)
	draw_rect(back, Color(Game.ORANGE, 1.0 if focus == ROWS.size() else 0.8))
	draw_string(b, back.position + Vector2(26, 36), "Done", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Game.INK)
	draw_string(t, Vector2(size.x * 0.06 + 220, size.y - 42), NOTE.difficulty[int(Game.settings.difficulty)], HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(t, NOTE.difficulty[int(Game.settings.difficulty)], 20, size.x * 0.88 - 240), Color(Game.CREAM, 0.7))
