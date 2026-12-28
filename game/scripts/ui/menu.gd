class_name Menu
extends Control
## A column of big, plain choices on a dark band. Used by the title, the pause and the settings.

signal chosen(i: int)
const Chapters := preload("res://scripts/ui/chapters.gd")
const Home := preload("res://scripts/ui/home.gd")
var home: Home
var chapters: Chapters
var items: Array = []                    # [text, note] or {setting}
var focus := 0
var rects: Array[Rect2] = []
var at := Vector2(0.075, 0.44)           # fraction of the screen
var line := 62.0
var size_ := 34
var wide := 620.0
var foot := 26.0                         # kept clear at the bottom
var cols := 1                            # a long list goes in two, with the note under the name
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(dt: float) -> void:
	_t += dt
	if not visible or (Game.dev and Game.dev.open):
		return
	var v := int(Input.is_action_just_pressed("back") or Input.is_action_just_pressed("look_down")) - int(Input.is_action_just_pressed("forward") or Input.is_action_just_pressed("look_up"))
	var dx := int(Input.is_action_just_pressed("right") or Input.is_action_just_pressed("look_right")) - int(Input.is_action_just_pressed("left") or Input.is_action_just_pressed("look_left"))
	if chapters and (dx != 0 or v != 0):
		focus = chapters.navigate(focus, dx, v)
		Sfx.ui("tick", -14.0)
	elif v != 0 and not items.is_empty():
		focus = wrapi(focus + v, 0, items.size())
		Sfx.ui("tick", -14.0)
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("use"):
		_go(focus)
	queue_redraw()

func _go(i: int) -> void:
	if i >= 0 and i < items.size():
		Sfx.ui("button", -6.0)
		Controls.buzz(12, 0.3)
		chosen.emit(i)

func _gui_input(e: InputEvent) -> void:
	var p := Vector2.INF
	if e is InputEventScreenTouch and e.pressed:
		p = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not Controls.on_phone():
		p = e.position
	elif e is InputEventMouseMotion:
		for i in rects.size():
			if rects[i].has_point(e.position):
				focus = i
	if p != Vector2.INF:
		for i in rects.size():
			if rects[i].has_point(p):
				focus = i
				accept_event()
				_go(i)
				return

func _draw() -> void:
	if home:
		home.paint(self,items,focus,float(Game.settings.text_size))
		rects = home.slots
		return
	if chapters:
		chapters.layout(Fit.safe(self), items, float(Game.settings.text_size))
		rects = chapters.slots
		chapters.paint(self, items, focus)
		return
	rects = []
	var f := Game.font("bold")
	var n := Game.font("text")
	var x := size.x * at.x
	var y := size.y * at.y
	var room := size.y - y - foot                    # a long list gets smaller before it leaves the screen
	if cols > 1:
		_columns(x, y, room, f, n)
		return
	var line := minf(self.line, room / maxf(1.0, items.size()))
	var size_ := int(minf(self.size_, line * 0.66))
	for i in items.size():
		var r := Rect2(x - 18, y + i * line, wide, line - 6)
		rects.append(r)
		var on := i == focus
		if on:
			draw_rect(Rect2(r.position.x, r.position.y + 6, 5, r.size.y - 12), Game.ORANGE)
		draw_string(f, Vector2(x + (8 if on else 0), r.position.y + line * 0.62), items[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, size_, Game.CREAM if on else Color(Game.CREAM, 0.68))
		if String(items[i][1]) != "":
			var w := f.get_string_size(items[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
			var ns := Fit.size(n, items[i][1], mini(19, size_ - 2), size.x * 0.97 - x - w - 24)
			Fit.mark(items[i][1], Rect2(x + w + 24, r.position.y + line * 0.60 - ns, Fit.wide(n, items[i][1], ns), ns), Rect2(Vector2.ZERO, size))
			draw_string(n, Vector2(x + w + 24, r.position.y + line * 0.60), items[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, ns, Color(Game.ORANGE if on else Game.CREAM, 0.9 if on else 0.42))

func _columns(x: float, y: float, room: float, f: Font, n: Font) -> void:
	var rows := ceili(items.size() / float(cols))
	var h := minf(self.line, room / rows)
	var fs := int(minf(size_, h * 0.42))
	var w := (size.x - x * 2.0) / cols
	for i in items.size():
		var r := Rect2(x - 18 + (i / rows) * w, y + (i % rows) * h, w - 10, h - 6)
		rects.append(r)
		var on := i == focus
		if on:
			draw_rect(Rect2(r.position.x, r.position.y + 6, 5, r.size.y - 12), Game.ORANGE)
		var note := String(items[i][1])
		var base := r.position.y + r.size.y * (0.46 if note != "" else 0.62)
		var ts := Fit.size(f, items[i][0], fs, r.size.x - 30)
		draw_string(f, Vector2(r.position.x + 18, base), items[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, ts, Game.CREAM if on else Color(Game.CREAM, 0.80))
		Fit.mark(items[i][0], Rect2(r.position.x + 18, base - ts, Fit.wide(f, items[i][0], ts), ts), Rect2(Vector2.ZERO, size))
		if note != "":
			var ns := Fit.size(n, note, 19, r.size.x - 30)
			draw_string(n, Vector2(r.position.x + 18, base + ns * 1.35), note, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, Color(Game.ORANGE if on else Game.CREAM, 0.95 if on else 0.62))
			Fit.mark(note, Rect2(r.position.x + 18, base + ns * 0.35, Fit.wide(n, note, ns), ns), Rect2(Vector2.ZERO, size))
