class_name TouchControls
extends Control
## A thumb anywhere on the left is the stick; a drag anywhere on the right looks around; up to four round buttons sit
## under the right thumb, and the ones that would do nothing right now aren't there. Several fingers work at once.
## (Adapted from the touch controls in Ian's game See Through Me.)

const STICK := 92.0

func _reach() -> float:
	return STICK * float(Game.settings.stick_size)

var buttons := {"jump": ["JUMP", Vector2(0.925, 0.80), 52.0, true], "use": ["USE", Vector2(0.925, 0.565), 48.0, false], "radio": ["RADIO", Vector2(0.815, 0.68), 50.0, true],
	"ability": ["BIG VOICE", Vector2(0.815, 0.90), 42.0, true], "thumb": ["", Vector2(0.72, 0.92), 32.0, false], "pause": ["II", Vector2(0.955, 0.075), 26.0, true], "hint": ["?", Vector2(0.895, 0.075), 26.0, false]}
var hud: Hud
var neck := false                          # Kepler: the ability button is a slider, up for up
var _slid := 0.0
var stick := true                          # false when there's nowhere to go: the whole screen looks around
var _stick := -1
var _origin := Vector2.ZERO
var _pos := Vector2.ZERO
var _look := -1
var _fingers := {}
var _down := {}
var _pair := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func wanted() -> bool:
	return Controls.on_phone() and hud.playing and not get_tree().paused

func _center(a: String) -> Vector2:
	var p: Vector2 = buttons[a][1]
	if bool(Game.settings.left_handed) and p.y > 0.2:
		p.x = 1.0 - p.x
	var r := float(buttons[a][2]) * float(Game.settings.button_size) + 8.0
	var in_ := Fit.safe(self).grow(4.0)
	return Vector2(clampf(size.x * p.x, in_.position.x + r, in_.end.x - r), clampf(size.y * p.y, in_.position.y + r, in_.end.y - r))

func _hit(p: Vector2) -> String:
	var best := ""
	var bd := 1.25
	for a in buttons:
		if buttons[a][3]:
			var d := p.distance_to(_center(a)) / (float(buttons[a][2]) * float(Game.settings.button_size))
			if d < bd:
				bd = d
				best = a
	return best

func _input(e: InputEvent) -> void:
	if not wanted():
		return
	if e is InputEventScreenTouch:
		var left: bool = e.position.x < size.x * 0.42
		if bool(Game.settings.left_handed):
			left = e.position.x > size.x * 0.58
		if e.pressed:
			_down[e.index] = true
			if hud.touch_choice(e.position):
				_fingers[e.index] = "choice"
				get_viewport().set_input_as_handled()
				return
			var a := _hit(e.position)
			if a == "" and hud.holding and hud.holding.touch(e):
				_fingers[e.index] = "held"
				get_viewport().set_input_as_handled()
				return
			if a == "ability" and neck:
				_fingers[e.index] = "neck"
				_slid = 0.0
				Controls.buzz(10, 0.25)
			elif a != "":
				_fingers[e.index] = a
				Controls.press(a)
				Controls.buzz(10, 0.25)
			elif left and stick and _stick < 0:
				_stick = e.index
				_origin = e.position
				_pos = e.position
			elif _look < 0:
				_look = e.index
		else:
			_down.erase(e.index)
			if _fingers.get(e.index, "") == "held":
				if hud.holding:
					hud.holding.touch(e)
				_fingers.erase(e.index)
			if _fingers.get(e.index, "") == "neck":
				if _slid < 12.0:                      # a tap: all the way up, or back to normal
					Controls.press("ability")
					Controls.release("ability")
				_fingers.erase(e.index)
			if _fingers.has(e.index):
				Controls.release(_fingers[e.index])
				_fingers.erase(e.index)
			if e.index == _stick:
				_stick = -1
				Controls.touch_move = Vector2.ZERO
			if e.index == _look:
				_look = -1
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		if _fingers.get(e.index, "") == "held":
			if hud.holding:
				hud.holding.touch(e)
		elif _fingers.get(e.index, "") == "neck":
			_slid += absf(e.relative.y)
			Controls.touch_neck -= e.relative.y
		elif e.index == _stick:
			_pos = e.position
			var v := _pos - _origin
			var r := _reach()
			if v.length() > r * 1.12:                     # a thumb that slides on brings the stick with it, but not at once
				_origin = _pos - v.normalized() * r * 1.12
			v = v.limit_length(r)
			var was := Controls.touch_move.length()
			Controls.touch_move = Vector2(v.x, -v.y) / r
			if was < 0.97 and Controls.touch_move.length() >= 0.97:
				Controls.buzz(8, 0.2)                      # that's as far as it goes: running
		elif e.index == _look or _fingers.get(e.index, "") in ["use", "jump", "radio", "ability"]:
			Controls.touch_look += e.relative
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	visible = wanted()
	if not visible and (_stick >= 0 or _look >= 0 or not _fingers.is_empty()):
		_stick = -1
		_look = -1
		_fingers.clear()
		_down.clear()
		Controls.release_all()
	# two fingers held still: "where was I going?"
	_pair = _pair + dt if _down.size() >= 2 and _stick < 0 and _fingers.is_empty() else 0.0
	if _pair > 0.7:
		_pair = -99.0
		Controls.press("hint")
		Controls.release("hint")
	queue_redraw()

func _draw() -> void:
	var f := Game.font("bold")
	for a in buttons:
		var b: Array = buttons[a]
		if not b[3]:
			continue
		var c := _center(a)
		var r := float(b[2]) * float(Game.settings.button_size)
		var lit: bool = a in _fingers.values() or (a == "ability" and "neck" in _fingers.values())
		if a == "ability" and neck and hud.player:
			_slider(c, r, lit)
			continue
		draw_circle(c, r, Color(Game.INK, 0.62 if lit else 0.32), true, -1.0, true)
		draw_circle(c, r, Color(Game.ORANGE if lit else Game.CREAM, 0.8), false, 2.0, true)
		if a == "thumb":
			var s := r * 0.5
			draw_rect(Rect2(c + Vector2(-s * 0.55, -s * 0.1), Vector2(s * 1.25, s * 0.9)), Color(Game.CREAM, 0.9))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.5, -s * 0.1), c + Vector2(-s * 0.1, -s), c + Vector2(s * 0.3, -s), c + Vector2(s * 0.15, -s * 0.1)]), Color(Game.CREAM, 0.9))
			continue
		var words: PackedStringArray = String(b[0]).split(" ")
		var fs := int((17.0 if words.size() == 1 else 14.0) * float(Game.settings.button_size))
		for w in words:
			fs = Fit.size(f, w, fs, r * 1.66)
		for i in words.size():
			var w := f.get_string_size(words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, c + Vector2(-w * 0.5, fs * 0.36 + (i - (words.size() - 1) * 0.5) * fs), words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Game.CREAM, 0.95))
	if _stick >= 0:
		var r := _reach()
		var flat_out := Controls.touch_move.length() >= 0.97
		draw_circle(_origin, r, Color(Game.INK, 0.25), true, -1.0, true)
		draw_circle(_origin, r, Color(Game.ORANGE if flat_out else Game.CREAM, 0.75 if flat_out else 0.5), false, 3.0 if flat_out else 2.0, true)
		draw_circle(_origin + (_pos - _origin).limit_length(r), 34.0 * sqrt(float(Game.settings.stick_size)), Color(Game.CREAM, 0.6), true, -1.0, true)
	elif stick:
		var h := Vector2(size.x * (0.87 if bool(Game.settings.left_handed) else 0.13), size.y * 0.74)
		draw_circle(h, _reach() * 0.8, Color(Game.CREAM, 0.16), false, 2.0, true)

## Kepler's neck: a rail with a giraffe's worth of travel on it.
func _slider(c: Vector2, r: float, lit: bool) -> void:
	var f := Game.font("bold")
	var p := hud.player
	var up := r * 2.6
	var down := r * 1.2
	var k := p.neck / p.NECK.y if p.neck > 0.0 else -p.neck / p.NECK.x
	var at := c + Vector2(0, -k * up if k > 0.0 else -k * down)
	draw_line(c + Vector2(0, -up), c + Vector2(0, down), Color(Game.INK, 0.35), 14.0, true)
	draw_line(c + Vector2(0, -up), c + Vector2(0, down), Color(Game.CREAM, 0.35), 2.0, true)
	for s in [-1.0, 1.0]:
		var e := c + Vector2(0, -up - 12 if s < 0 else down + 12)
		draw_colored_polygon(PackedVector2Array([e + Vector2(0, s * 9), e + Vector2(-8, 0), e + Vector2(8, 0)]), Color(Game.CREAM, 0.6))
	draw_circle(at, r * 0.86, Color(Game.INK, 0.75 if lit else 0.5), true, -1.0, true)
	draw_circle(at, r * 0.86, Color(Game.ORANGE if lit else Game.CREAM, 0.9), false, 2.0, true)
	var fs := int(17.0 * float(Game.settings.button_size))
	var w := f.get_string_size("NECK", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, at + Vector2(-w * 0.5, fs * 0.36), "NECK", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Game.CREAM, 0.95))
