class_name Credits
extends CanvasLayer
## Everybody's names, and then a page.

signal finished

const ROLL := [["big", "ARES"], ["mid", "HOUR SEVEN"], ["gap", ""], ["small", "Created by"], ["mid", "IAN WHITTINGTON"], ["small", "WhitCo Productions"], ["gap", ""], ["gap", ""],
	["small", "THE CREW OF THE ARES"], ["row", "Ares"], ["row", "Zebra"], ["row", "Kepler"], ["row", "Buttons"], ["row", "Reg"], ["row", "Nibs"], ["row", "Gary"], ["gap", ""],
	["small", "THE CREW OF THE PROVIDENCE"], ["row", "Hale"], ["row", "Marsh"], ["row", "Pruitt"], ["row", "Delacroix"], ["row", "Okafor"], ["row", "Lindqvist"], ["gap", ""],
	["small", "They were launched."], ["gap", ""], ["gap", ""],
	["small", "VOICES"], ["text", "Every voice in the story was made by a computer. No real person's was copied."], ["gap", ""],
	["small", "OFF THE DIAL"], ["text", "The town, its people and its radio, from Ashfall: Meridian"], ["text", "The two announcers are computers too, taught by LibriTTS's volunteer readers"], ["gap", ""], ["small", "THINGS AND ROCKS"], ["text", "Scans from Poly Haven, given away for nothing"], ["gap", ""],
	["small", "MOVEMENT"], ["text", "Universal Animation Library, by Quaternius"], ["gap", ""], ["small", "MADE WITH"], ["text", "Godot Engine"], ["gap", ""], ["gap", ""], ["small", "No eucalyptus was wasted."]]

var ending: Array = ["", ""]
var page := true                          # Zebra's, at the end of Chapter 8
var tune := "music_last"
var _face: Control
var _t := 0.0
var _phase := 0                           # 0 which one it was, 1 the names, 2 the page
var _hold := 0.0
var _tall := 0.0
var _done := false

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_face = Control.new()
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.draw.connect(_paint)
	add_child(_face)
	Sfx.ui(tune, -5.0, 1.0, "Music", self)

func _input(e: InputEvent) -> void:
	# held, it hurries
	if e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton:
		_hold = 1.0 if e.is_pressed() else 0.0

func _process(dt: float) -> void:
	_t += dt * (1.0 + 5.0 * _hold * (1.0 if _phase < 2 else 0.2))
	if _phase == 0 and _t > 6.5:
		_phase = 1
		_t = 0.0
	elif _phase == 1 and _tall > 0.0 and _t * 46.0 > _tall + _face.size.y * 0.72:
		if not page:
			if not _done:
				_done = true
				finished.emit()
			return
		_phase = 2
		_t = 0.0
		Sfx.ui("page_0", -8.0, 0.8)
	elif _phase == 2 and _t > 11.0 and not _done:
		_done = true
		finished.emit()
	_face.queue_redraw()

func _mid(f: Font, y: float, s: String, size: int, c: Color) -> void:
	var n := Fit.size(f, s, size, _face.size.x * 0.86)
	_face.draw_string(f, Vector2(_face.size.x * 0.5 - Fit.wide(f, s, n) * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, c)

func _paint() -> void:
	var s := _face.size
	_face.draw_rect(Rect2(Vector2.ZERO, s), Color(0.012, 0.009, 0.010))
	match _phase:
		0:
			var a := smoothstep(0.3, 1.4, _t) * (1.0 - smoothstep(5.4, 6.4, _t))
			_mid(Game.font("title"), s.y * 0.48, ending[0], 78, Color(Game.CREAM, a))
			var ls := Fit.lines(Game.font("text"), ending[1], 23, s.x * 0.62)
			for i in ls.size():
				_mid(Game.font("text"), s.y * 0.57 + i * 31.0, ls[i], 23, Color(Game.ORANGE, a * smoothstep(1.2, 2.2, _t)))
		1:
			var y := s.y * 1.02 - _t * 46.0
			var from := y
			for r: Array in ROLL:
				var h: float = {"big": 128.0, "mid": 52.0, "small": 34.0, "row": 38.0, "text": 34.0, "gap": 40.0}[r[0]]
				y += h
				if y < -20.0 or y > s.y + 130.0:
					continue
				var k := smoothstep(0.0, s.y * 0.14, y - 30.0) * smoothstep(s.y, s.y * 0.88, y)
				match r[0]:
					"big": _mid(Game.font("title"), y, r[1], 128, Color(Game.CREAM, k))
					"mid": _mid(Game.font("bold"), y, r[1], 36, Color(Game.ORANGE if r[1] == "HOUR SEVEN" else Game.CREAM, k))
					"small": _mid(Game.font("mono"), y, r[1], 18, Color(Game.ORANGE, 0.9 * k))
					"row": _mid(Game.font("bold"), y, r[1], 27, Color(Game.CREAM, k))
					"text": _mid(Game.font("text"), y, r[1], 22, Color(Game.CREAM, 0.9 * k))
			_tall = y - from
		2:
			_page(s)

## The last page in the binder. It was a longer sentence, once.
func _page(s: Vector2) -> void:
	var a := smoothstep(0.0, 1.2, _t) * (1.0 - smoothstep(9.6, 10.8, _t))
	var h := s.y * 0.82
	var w := minf(h * 0.92, s.x * 0.9)
	var r := Rect2((s - Vector2(w, h)) * 0.5, Vector2(w, h))
	_face.draw_rect(Rect2(r.position + Vector2(8, 10), r.size), Color(0, 0, 0, 0.5 * a))
	_face.draw_rect(r, Color(0.925, 0.885, 0.785, a))
	for i in 3:
		_face.draw_circle(r.position + Vector2(24, h * (0.2 + 0.3 * i)), 8.0, Color(0.012, 0.009, 0.010, a), true, -1.0, true)
	var ink := Color(0.13, 0.10, 0.09, a)
	var mono := Game.font("mono")
	_face.draw_string(mono, r.position + Vector2(62, h * 0.16), "PAGE 40", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.70, 0.27, 0.12, a))
	var text := "In the event of mission failure, all personnel are considered."
	var typed := text.substr(0, int(clampf((_t - 1.6) * 17.0, 0.0, text.length())))
	var ls := Fit.lines(mono, text, 29, w - 130.0)
	var n := 0
	for i in ls.size():
		var show := typed.length() - n
		n += ls[i].length() + 1
		if show > 0:
			_face.draw_string(mono, r.position + Vector2(62, h * 0.32 + i * 46.0), ls[i].substr(0, show), HORIZONTAL_ALIGNMENT_LEFT, -1, 29, ink)
	if _t > 7.4:
		_mid(mono, s.y * 0.965, "NEXT   /   9   GOOD MORNING, PROBABLY", 18, Color(Game.ORANGE, a * smoothstep(7.4, 8.2, _t)))
	if _t > 6.4:
		_face.draw_string(mono, r.position + Vector2(62, h * 0.90), "Z.", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.16, 0.20, 0.42, a * smoothstep(6.4, 6.9, _t)))
