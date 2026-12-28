class_name Settings
extends Control
## Settings, five short pages of them. A row's left end turns it down and its right end turns it up; the middle does too.

signal closed
const PAGES := {
	"Controls": [["sensitivity", "Look sensitivity", [0.4, 0.55, 0.7, 0.85, 1.0, 1.2, 1.45, 1.75, 2.1, 2.5]], ["stick_size", "Stick size", [0.7, 0.85, 1.0, 1.2, 1.4, 1.6]], ["button_size", "Button size", [0.7, 0.85, 1.0, 1.2, 1.4]], ["raise", "Button height", [0.0, 0.06, 0.12, 0.18]],
		["left_handed", "Left-handed", [false, true]], ["invert_y", "Invert look", [false, true]], ["gyro", "Tilt to look", [false, true]], ["vibration", "Vibration", [false, true]]],
	"Picture": [["frame_cap", "Frame limit", ["30 FPS", "60 FPS", "90 FPS", "120 FPS"]], ["quality", "Graphics", ["Low", "Medium", "High"]], ["fov", "Field of view", [0.85, 0.92, 1.0, 1.08, 1.16, 1.24]], ["show_fps", "Show frame rate", [false, true]]],
	"Comfort": [["warning_arc", "Suit direction", [false, true]], ["bob", "Head bob", [0.0, 0.5, 1.0]], ["sway", "Kepler's sway", [0.0, 0.5, 1.0]], ["reduced_flash", "Reduce flashing", [false, true]], ["outlines", "Clear outlines", [false, true]], ["latch", "Tap instead of hold", [false, true]]],
	"Sound": [["dialogue_focus", "Dialogue focus", [false, true]], ["volume", "Volume", [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]], ["music", "Music", [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]], ["subtitles", "Subtitles", [false, true]], ["captions", "Sound captions", [false, true]], ["text_size", "Text size", [1.0, 1.25, 1.5, 2.0]]],
	"Difficulty": [["difficulty", "Difficulty", ["Story", "Crew", "Page 40"]], ["help", "Help when I'm stuck", [false, true]]],
	"Developer": [["dev", "Developer menu", [false, true]], ["dev_button", "DEV button on the screen", [false, true]]]}
const NOTES := {"warning_arc": ["", "An arc points toward the closest moving suit within 14 metres."],
	"dialogue_focus": ["", "Reduce music and background effects while someone speaks."],
	"difficulty": ["Slow suits, and no running out of air. All of the story.", "The way it's meant to be: hard, and fair.", "In the event of mission failure."],
	"quality": ["Lower battery use. Glass tracing off.", "2× MSAA. Ray-traced glass highlights.", "4× MSAA. Ray-traced glass and finer textures."],
	"outlines": ["Things you can use are found by looking.", "A bright box goes round anything you can use, and says what it is."],
	"latch": ["Hold a button down to keep going.", "Tap once to start, and again to stop."],
	"dev": ["Turn it on to jump to any chapter, fly, stop time, see what the phone's doing, and a great deal else.", "Everything in the game, on switches. A copy of your save is kept before you touch anything."],
	"dev_button": ["Get to it from here, or from the pause menu.", "A small button at the top of the screen, wherever you are."],
	"captions": ["", "Knocks, footsteps and doors are written down, with which way they came from."],
	"help": ["Off. You're on your own out there.", "On. If something keeps going wrong, somebody will say what might help."]}
var speed := false                         # the title offers the speed test; the pause can't, or you'd lose your place
var page := 0
var rects: Array[Rect2] = []
var tabs: Array[Rect2] = []
var back := Rect2()
var test := Rect2()
var focus := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS

func _rows() -> Array:
	return PAGES.values()[page]

func _process(_dt: float) -> void:
	if not visible or (Game.dev and Game.dev.open):
		return
	var v := int(Input.is_action_just_pressed("back")) - int(Input.is_action_just_pressed("forward"))
	focus = wrapi(focus + v, 0, _rows().size() + 1)
	if Input.is_action_just_pressed("pick2") or Input.is_action_just_pressed("neck_up"):
		page = (page + 1) % PAGES.size()
		focus = 0
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("right"):
		if focus == _rows().size():
			closed.emit()
		else:
			_step(focus, 1)
	elif Input.is_action_just_pressed("left") and focus < _rows().size():
		_step(focus, -1)
	if Input.is_action_just_pressed("pause"):
		closed.emit()
	queue_redraw()

static func _index(r: Array) -> int:
	var cur: Variant = Game.settings[r[0]]
	if r[2][0] is String:
		return clampi(int(cur), 0, r[2].size() - 1)
	var k := 0
	for j in r[2].size():
		if absf(float(r[2][j]) - float(cur)) < absf(float(r[2][k]) - float(cur)):
			k = j
	return k

func _step(i: int, by: int) -> void:
	var r: Array = _rows()[i]
	var n: int = r[2].size()
	var k := _index(r) + by
	k = wrapi(k, 0, n) if n <= 3 else clampi(k, 0, n - 1)
	Game.set_setting(r[0], k if r[2][0] is String else r[2][k])
	Sfx.ui("tick", -6.0)
	Controls.buzz(10, 0.3)

func _gui_input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and not Controls.on_phone()):
		accept_event()
		if back.grow(8).has_point(e.position):
			Sfx.ui("button", -6.0)
			closed.emit()
			return
		if test.has_area() and test.grow(6).has_point(e.position):
			Sfx.ui("button", -6.0)
			if page == 5:
				Game.dev.show_()
				return
			Game.go("res://scenes/speed.tscn", 0, 0.4)
			return
		for i in tabs.size():
			if tabs[i].has_point(e.position):
				page = i
				focus = 0
				Sfx.ui("tick", -8.0)
				return
		for i in rects.size():
			if rects[i].has_point(e.position):
				focus = i
				_step(i, -1 if e.position.x < rects[i].position.x + rects[i].size.x * 0.62 and _rows()[i][2].size() > 2 else 1)

func _value(r: Array) -> String:
	var v: Variant = Game.settings[r[0]]
	return r[2][_index(r)] if r[2][0] is String else ("Low" if float(v) < 0.01 else "+%d%%" % int(round(float(v) * 100))) if r[0] == "raise" else (("On" if v else "Off") if v is bool else "%d%%" % int(round(float(v) * 100)))

func _draw() -> void:
	var in_ := Fit.safe(self)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.045, 0.034, 0.03, 0.95))
	var b := Game.font("bold")
	var t := Game.font("text")
	var x := maxf(in_.position.x + 24.0, size.x * 0.05)
	draw_string(Game.font("title"), Vector2(x, 70), "Settings", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Game.CREAM)
	tabs = []
	var tw := 210.0
	for i in PAGES.size():
		var r := Rect2(x, 104 + i * 74.0, tw, 64)
		tabs.append(r)
		draw_rect(r, Color(1, 0.95, 0.85, 0.13 if i == page else 0.04))
		if i == page:
			draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Game.ORANGE)
		draw_string(b, r.position + Vector2(20, 41), PAGES.keys()[i], HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(b, PAGES.keys()[i], 25, tw - 34.0), Game.CREAM if i == page else Color(Game.CREAM, 0.65))
	rects = []
	var rows := _rows()
	var left := x + tw + 24.0
	var right := minf(in_.end.x - 20.0, size.x * 0.95)
	var show := page == 0
	var w := minf(right - left - (250.0 if show else 0.0), 860.0)
	var h := minf(74.0, (size.y - 104.0 - 100.0) / rows.size())
	for i in rows.size():
		var r := Rect2(left, 104 + i * h, w, h - 8)
		rects.append(r)
		draw_rect(r, Color(1, 0.95, 0.85, 0.10 if i == focus else 0.045))
		var mid := r.position.y + r.size.y * 0.5
		var rs := int(minf(25.0, r.size.y * 0.44))
		var n: int = rows[i][2].size()
		var k := _index(rows[i])
		var vs := _value(rows[i])
		var two := n <= 2
		var cx := r.position.x + r.size.x * (0.86 if two else 0.76)
		draw_string(b, Vector2(r.position.x + 20, mid + rs * 0.36), rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(b, rows[i][1], rs, r.size.x * 0.48), Game.CREAM)
		var vz := Fit.size(b, vs, rs, r.size.x * 0.24)
		draw_string(b, Vector2(cx - Fit.wide(b, vs, vz) * 0.5, mid + vz * 0.36 - (0.0 if two else 5.0)), vs, HORIZONTAL_ALIGNMENT_LEFT, -1, vz, Color("ffb45e") if vs != "Off" else Color(Game.CREAM, 0.55))
		if not two:
			for s: float in [-1.0, 1.0]:
				var ax := cx + s * r.size.x * 0.185
				var can := n <= 3 or (k > 0 if s < 0.0 else k < n - 1)
				draw_colored_polygon(PackedVector2Array([Vector2(ax + s * 9, mid), Vector2(ax - s * 6, mid - 11), Vector2(ax - s * 6, mid + 11)]), Color(Game.CREAM, 0.9 if can else 0.2))
			var bw := r.size.x * 0.22
			for j in n:
				draw_rect(Rect2(cx - bw * 0.5 + bw * j / n, r.end.y - 9, bw / n - 3.0, 4), Game.ORANGE if j <= k else Color(Game.CREAM, 0.18))
	if show:                                 # what it'll look like under your thumb
		var c := Vector2(left + w + 128.0, 210.0)
		var sr := TouchControls.STICK * float(Game.settings.stick_size)
		draw_circle(c, sr, Color(Game.INK, 0.5), true, -1.0, true)
		draw_circle(c, sr, Color(Game.CREAM, 0.5), false, 2.0, true)
		draw_circle(c, 34.0 * sqrt(float(Game.settings.stick_size)), Color(Game.CREAM, 0.6), true, -1.0, true)
		var br := 52.0 * float(Game.settings.button_size)
		var bc := Vector2(c.x, 210.0 + 92.0 * 1.6 + 92.0)
		draw_circle(bc, br, Color(Game.INK, 0.5), true, -1.0, true)
		draw_circle(bc, br, Color(Game.CREAM, 0.8), false, 2.0, true)
		var fs := int(17.0 * float(Game.settings.button_size))
		draw_string(b, bc + Vector2(-Fit.wide(b, "JUMP", fs) * 0.5, fs * 0.36), "JUMP", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Game.CREAM)
	var y := 104.0 + rows.size() * h + 30.0
	for r: Array in rows:
		if NOTES.has(r[0]):
			var s: String = NOTES[r[0]][_index(r) if r[2][0] is String else int(bool(Game.settings[r[0]]))]
			draw_string(t, Vector2(left + 4, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(t, s, 21, w), Color(Game.CREAM, 0.7))
			y += 32.0
	back = Rect2(x, size.y - 82, 170, 56)
	draw_rect(back, Color(Game.ORANGE, 1.0 if focus == rows.size() else 0.85))
	draw_string(b, back.position + Vector2(26, 38), "Done", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Game.INK)
	test = Rect2()
	if (speed and page == 1) or (page == 5 and bool(Game.settings.dev)):
		var ts := "Run a speed test" if page == 1 else "Open the menu"
		test = Rect2(left, size.y - 82, 250, 56)
		draw_rect(test, Color(1, 0.95, 0.85, 0.14))
		draw_string(b, test.position + Vector2(26, 38), ts, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Game.CREAM)
