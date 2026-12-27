class_name Kit
extends Control
## The bag, the map, the list of jobs, and the patches. Everything you've got, on four pages.

signal closed
const TABS := ["Map", "Bag", "Errands", "Patches"]
const JOBS := {"nice": ["Kepler", "Look at five lovely things", 5], "hide": ["Nibs", "Put up three shelters", 3], "rock": ["Reg", "Find the best rock", 1], "signs": ["Zebra", "Read all six signs", 6], "leaves": ["Buttons", "Bring the leaves home", 20], "lunch": ["Gary", "Take Gary some beans", 1], "flags": ["Ares", "Put up six flags", 6]}
const PARTS := {"cell": "Cells", "valve": "Valves", "coil": "Wire", "tape_part": "Tape"}
const FITS := [["tank", "A bigger push", "The jetpack lasts longer.", {"cell": 1, "valve": 1}], ["lamp", "A brighter lamp", "You can see further after dark.", {"cell": 1, "coil": 1}], ["ears", "Better ears", "LOOK FOR finds things from further off.", {"coil": 1, "tape_part": 1}]]
const BLANK := Color(0.86, 0.80, 0.70)

var page := 0
var level: Node                            # the Basin, if that's where you are
var _tabs: Array[Rect2] = []
var _cells: Array[Rect2] = []
var _back := Rect2()
var _pick := -1
var _scroll := 0.0
var _drag := -1.0
var _things: Array = []
var _fit: Array[Rect2] = []
var _map: Texture2D
var _mapm: ShaderMaterial
var _sheet: ColorRect

static func save() -> Dictionary:
	var b: Dictionary = Game.progress.get_or_add("basin", {})
	for k: String in ["bag", "seen", "flags", "signs", "leaves", "crates", "hides", "nice", "whos"]:
		if not b.has(k):
			b[k] = []
	if not b.has("parts"):
		b.parts = {}
	if not b.has("fits"):
		b.fits = {}
	if not b.has("done"):
		b.done = []
	return b

static func things() -> Array:
	return Game.read_json("res://data/basin_things.json").things

static func far(job: String) -> int:
	var b := save()
	match job:
		"nice", "signs", "leaves", "flags":
			return mini((b[job] as Array).size(), int(JOBS[job][2]))
		"hide":
			return (b.hides as Array).size()
	return 1 if job in b.done else 0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_things = things()
	_map = load("res://textures/basin_map.png")
	_sheet = ColorRect.new()
	_sheet.mouse_filter = MOUSE_FILTER_IGNORE
	_mapm = ShaderMaterial.new()
	_mapm.shader = load("res://shaders/paper_map.gdshader")
	_mapm.set_shader_parameter("map", _map)
	_mapm.set_shader_parameter("blank", load("res://textures/basin_blank.jpg"))
	_sheet.material = _mapm
	_sheet.show_behind_parent = false
	add_child(_sheet)
	var top := Control.new()
	top.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	top.mouse_filter = MOUSE_FILTER_IGNORE
	top.draw.connect(_over.bind(top))
	add_child(top)
	set_meta("top", top)

func _process(_dt: float) -> void:
	if not visible:
		return
	if Controls.tapped("kit") or Input.is_action_just_pressed("pause"):
		_close()
		return
	if Input.is_action_just_pressed("right"):
		_turn((page + 1) % TABS.size())
	elif Input.is_action_just_pressed("left"):
		_turn((page + TABS.size() - 1) % TABS.size())
	queue_redraw()
	(get_meta("top") as Control).queue_redraw()

func _close() -> void:
	Sfx.ui("button", -8.0)
	closed.emit()

func _turn(i: int) -> void:
	page = i
	_pick = -1
	_scroll = 0.0
	Sfx.ui("paper", -8.0, randf_range(0.95, 1.08))

func _gui_input(e: InputEvent) -> void:
	var p := Vector2.INF
	if e is InputEventScreenTouch:
		_drag = e.position.y if e.pressed else -1.0
		if e.pressed: p = e.position
	elif e is InputEventMouseButton and not Controls.on_phone():
		if e.button_index == MOUSE_BUTTON_LEFT and e.pressed: p = e.position
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _scroll += 40.0
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: _scroll -= 40.0
	elif e is InputEventScreenDrag:
		_scroll -= e.relative.y
	accept_event()
	if p == Vector2.INF:
		return
	if _back.grow(10).has_point(p):
		_close()
		return
	for i in _tabs.size():
		if _tabs[i].has_point(p):
			_turn(i)
			return
	for i in _fit.size():
		if page == 2 and _fit[i].has_point(p):
			_make(i)
			return
	for i in _cells.size():
		if _cells[i].has_point(p):
			_pick = i
			Sfx.ui("tick", -8.0)

func _can(i: int) -> bool:
	var b := save()
	if int(b.fits.get(FITS[i][0], 0)) >= 3:
		return false
	for k: String in FITS[i][3]:
		if int(b.parts.get(k, 0)) < int(FITS[i][3][k]):
			return false
	return true

func _make(i: int) -> void:
	if not _can(i):
		Sfx.ui("tick", -4.0, 0.6)
		return
	var b := save()
	for k: String in FITS[i][3]:
		b.parts[k] = int(b.parts[k]) - int(FITS[i][3][k])
	b.fits[FITS[i][0]] = int(b.fits.get(FITS[i][0], 0)) + 1
	Sfx.ui("ratchet", -4.0) if ResourceLoader.exists("res://audio/ratchet.ogg") else Sfx.ui("button", -2.0)
	Controls.buzz(40, 0.6)
	if int(b.fits[FITS[i][0]]) >= 3 and FITS[i][0] == "tank":
		Patches.give("tank")
	Game.save()
	if level and level.has_method("refit"):
		level.refit()

func _draw() -> void:
	var in_ := Fit.safe(self)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.045, 0.034, 0.03, 0.96))
	var b := Game.font("bold")
	var x := maxf(in_.position.x + 16.0, size.x * 0.045)
	_tabs = []
	for i in TABS.size():
		var r := Rect2(x + i * 184.0, 22, 172, 54)
		_tabs.append(r)
		draw_rect(r, Color(1, 0.95, 0.85, 0.15 if i == page else 0.05))
		if i == page:
			draw_rect(Rect2(r.position + Vector2(0, r.size.y - 4), Vector2(r.size.x, 4)), Game.ORANGE)
		draw_string(b, r.position + Vector2(20, 36), TABS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(b, TABS[i], 25, 136), Game.CREAM if i == page else Color(Game.CREAM, 0.65))
	_back = Rect2(in_.end.x - 158, 22, 144, 54)
	draw_rect(_back, Color(Game.ORANGE, 0.95))
	draw_string(b, _back.position + Vector2(38, 36), "Close", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Game.INK)
	_cells = []
	_fit = []
	var area := Rect2(x, 92, in_.end.x - 14.0 - x, in_.end.y - 100.0)
	_sheet.visible = page == 0
	match page:
		0: _page_map(area)
		1: _page_bag(area)
		2: _page_jobs(area)
		3: _page_patches(area)

func _page_map(r: Rect2) -> void:
	var s := minf(r.size.y, r.size.x * 0.62)
	_sheet.position = Vector2(r.position.x, r.position.y)
	_sheet.size = Vector2(r.size.x * 0.66, s)
	var wide := _sheet.size.x / s
	var mid := Vector2(0.5, 0.5)
	if level and level.get("player"):
		mid = BasinLook.on_map(level.player.global_position)
	var zoom := 1.0 / 0.86                                       # the whole of it, near enough, sliding about to keep you on the page
	var view := Vector2(wide, 1.0) / (maxf(wide, 1.0) * zoom)
	mid = mid.clamp(view * 0.5, Vector2.ONE - view * 0.5)
	_mapm.set_shader_parameter("mid", mid)
	_mapm.set_shader_parameter("view", view)
	set_meta("view", [mid, view])
	var sp := PackedVector3Array()
	for q: Array in save().seen:
		var m := BasinLook.on_map(Vector3(q[0], 0, q[1]))
		sp.append(Vector3(m.x, m.y, float(q[2]) / 512.0))
	while sp.size() < 24:
		sp.append(Vector3(-9, -9, 0.01))
	_mapm.set_shader_parameter("seen", sp)

## What Kepler's written on it, over the top of the paper.
func _over(c: Control) -> void:
	if page != 0 or not visible or not has_meta("view"):
		return
	var v: Array = get_meta("view")
	var to := func(p: Vector3) -> Vector2: return _sheet.position + ((BasinLook.on_map(p) - (v[0] as Vector2)) / (v[1] as Vector2) + Vector2(0.5, 0.5)) * _sheet.size
	var f := Game.font("text")
	var ink := Color(0.20, 0.16, 0.13, 0.92)
	var box := Rect2(_sheet.position, _sheet.size)
	var known := func(x: float, z: float) -> bool:
		for q: Array in save().seen:
			if Vector2(x - float(q[0]), z - float(q[1])).length() < float(q[2]) * 0.92: return true
		return false
	var said: Array[Rect2] = []
	var mark := func(x: float, z: float, words: String, col: Color, size_ := 19) -> void:
		var p: Vector2 = to.call(Vector3(x, 0, z))
		if not box.grow(-12).has_point(p):
			return
		c.draw_circle(p, 5.0, col, true, -1.0, true)
		var w := Fit.wide(f, words, size_)
		var at := p + Vector2(10, 6)
		if at.x + w > box.end.x - 8.0: at.x = p.x - 10 - w
		for k in 6:
			var rr := Rect2(at - Vector2(0, size_), Vector2(w, size_ + 5))
			if said.any(func(o): return o.intersects(rr)): at.y += size_ + 3
			else: break
		said.append(Rect2(at - Vector2(0, size_), Vector2(w, size_ + 5)))
		c.draw_string_outline(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 5, Color(BLANK, 0.8))
		c.draw_string(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, ink)
	if level and level.has_method("route_mark"):
		var stop: Array = level.route_mark()
		if not stop.is_empty():
			mark.call(stop[0].x, stop[0].z, stop[1], Game.ORANGE, 22)
	for q: Array in [[0, 0, "us"], [-22, -238, "them"], [128, -42, "old friends"], [-128, 66, "not a lake"], [-8, 118, "ball field???"], [138, -188, "nobody talking"], [172, 74, "Susan"], [78, 96, "LOVELY"], [-176, -206, "a hole (nice)"], [14, -126, "good for looking"], [-158, 126, "holiday"], [-130, -74, "narrow"]]:
		if known.call(q[0], q[1]):
			mark.call(q[0], q[1], q[2], Color(0.62, 0.22, 0.12))
	if level and level.get("player"):
		var p: Vector2 = to.call(level.player.global_position)
		var d := Vector2.from_angle(-level.player.yaw - PI / 2)
		c.draw_colored_polygon(PackedVector2Array([p + d * 15, p + d.rotated(2.5) * 11, p - d * 3, p + d.rotated(-2.5) * 11]), Color(Game.ORANGE))
	for id: String in (level.look.flags if level and level.get("look") else {}):
		if id in save().flags:
			var p2: Vector2 = to.call((level.look.flags[id].pole as Node3D).position)
			c.draw_line(p2, p2 - Vector2(0, 20), ink, 2.0, true)
			c.draw_rect(Rect2(p2 - Vector2(0, 20), Vector2(13, 9)), Game.ORANGE)
	# down the side: what he thought of it
	var x := box.end.x + 26.0
	var w2 := size.x * 0.97 - x
	var b := Game.font("bold")
	c.draw_string(b, Vector2(x, box.position.y + 28), "The Basin", HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(b, "The Basin", 30, w2), Game.CREAM)
	c.draw_string(f, Vector2(x, box.position.y + 56), "Drawn by Kepler", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(Game.CREAM, 0.6))
	var y := box.position.y + 100.0
	for l: String in ["Put a flag on a high place and the country round it gets drawn in.", "Flags: %d of 6" % far("flags"), "Things picked up: %d of %d" % [(save().bag as Array).size(), _things.size()], "Leaves: %d of 20" % far("leaves")]:
		for s: String in Fit.lines(f, l, 20, w2):
			c.draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(Game.CREAM, 0.82))
			y += 26.0
		y += 10.0

func _page_bag(r: Rect2) -> void:
	var b := Game.font("bold")
	var f := Game.font("text")
	var bag: Array = save().bag
	var cols := 5
	var w := r.size.x * 0.60 / cols
	var h := 62.0
	var rows := ceili(_things.size() / float(cols))
	_scroll = clampf(_scroll, 0.0, maxf(0.0, rows * h - r.size.y))
	for i in _things.size():
		var c := Rect2(r.position.x + (i % cols) * w, r.position.y + (i / cols) * h - _scroll, w - 8, h - 8)
		_cells.append(c if c.position.y > r.position.y - h * 0.6 and c.end.y < r.end.y + h * 0.6 else Rect2(-99, -99, 1, 1))
		if c.position.y < r.position.y - 2.0 or c.end.y > r.end.y + 4.0:
			continue
		var got: bool = _things[i].id in bag
		draw_rect(c, Color(1, 0.95, 0.85, 0.16 if i == _pick else (0.09 if got else 0.03)))
		if i == _pick:
			draw_rect(c, Game.ORANGE, false, 2.0)
		var nm: String = _things[i].name if got else "?"
		var ls := Fit.lines(b, nm, 17, c.size.x - 16)
		for k in mini(2, ls.size()):
			draw_string(b, Vector2(c.position.x + 8, c.position.y + (33.0 if ls.size() == 1 else 23.0) + k * 19.0), ls[k], HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(b, ls[k], 17, c.size.x - 14), Game.CREAM if got else Color(Game.CREAM, 0.25))
	var x := r.position.x + r.size.x * 0.60 + 26.0
	var w2 := r.end.x - x
	if _pick >= 0 and _pick < _things.size() and _things[_pick].id in bag:
		var t: Dictionary = _things[_pick]
		var y := r.position.y + 30.0
		for s: String in Fit.lines(b, t.name, 29, w2):
			draw_string(b, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Game.CREAM)
			y += 34.0
		y += 8.0
		for s: String in Fit.lines(f, t.note, 22, w2):
			draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Game.CREAM, 0.88))
			y += 29.0
		draw_string(b, Vector2(x, y + 14), String(t.by).capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Game.WHO.get(t.by, Game.CREAM))
	else:
		var words := "Nothing yet. It's out there." if bag.is_empty() else ("You haven't found that one." if _pick >= 0 else "%d of %d. Tap one to read what somebody's written about it." % [bag.size(), _things.size()])
		var y := r.position.y + 30.0
		for s: String in Fit.lines(f, words, 22, w2):
			draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Game.CREAM, 0.7))
			y += 29.0

func _page_jobs(r: Rect2) -> void:
	var b := Game.font("bold")
	var f := Game.font("text")
	var w := r.size.x * 0.52
	var h := minf(64.0, r.size.y / JOBS.size())
	var i := 0
	for k: String in JOBS:
		var c := Rect2(r.position.x, r.position.y + i * h, w, h - 8)
		var n := far(k)
		var of: int = JOBS[k][2]
		var done := n >= of
		draw_rect(c, Color(1, 0.95, 0.85, 0.10 if done else 0.05))
		draw_rect(Rect2(c.position + Vector2(0, c.size.y - 4), Vector2(c.size.x * n / of, 4)), Game.WHO.get(String(JOBS[k][0]).to_lower(), Game.ORANGE))
		draw_string(b, c.position + Vector2(14, c.size.y * 0.62), JOBS[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Game.WHO.get(String(JOBS[k][0]).to_lower(), Game.CREAM))
		draw_string(f, c.position + Vector2(116, c.size.y * 0.62), JOBS[k][1], HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(f, JOBS[k][1], 21, w - 220), Color(Game.CREAM, 0.9))
		var s := "Done" if done else "%d of %d" % [n, of]
		draw_string(b, Vector2(c.end.x - 14 - Fit.wide(b, s, 20), c.position.y + c.size.y * 0.62), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffb45e") if done else Color(Game.CREAM, 0.6))
		i += 1
	var x := r.position.x + w + 30.0
	var w2 := r.end.x - x
	draw_string(b, Vector2(x, r.position.y + 26), "The workbench", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Game.CREAM)
	var sv := save()
	var px := x
	for k: String in PARTS:
		var s := "%s %d" % [PARTS[k], int(sv.parts.get(k, 0))]
		draw_string(f, Vector2(px, r.position.y + 58), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(Game.CREAM, 0.75))
		px += maxf(w2 / 4.0, 60.0)
	for j in FITS.size():
		var c := Rect2(x, r.position.y + 80 + j * 98.0, w2, 88)
		_fit.append(c)
		var lv := int(sv.fits.get(FITS[j][0], 0))
		var can := _can(j)
		draw_rect(c, Color(1, 0.95, 0.85, 0.13 if can else 0.05))
		if can:
			draw_rect(c, Game.ORANGE, false, 2.0)
		draw_string(b, c.position + Vector2(14, 30), FITS[j][1], HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(b, FITS[j][1], 23, w2 - 100), Game.CREAM)
		for q in 3:
			draw_circle(Vector2(c.end.x - 64 + q * 20, c.position.y + 22), 6.0, Game.ORANGE if q < lv else Color(Game.CREAM, 0.18), true, -1.0, true)
		draw_string(f, c.position + Vector2(14, 54), FITS[j][2], HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(f, FITS[j][2], 18, w2 - 28), Color(Game.CREAM, 0.7))
		var need: Array[String] = []
		for k: String in FITS[j][3]:
			need.append("%d %s" % [int(FITS[j][3][k]), String(PARTS[k]).to_lower().trim_suffix("s")])
		var s := "All it'll take" if lv >= 3 else ("Tap to fit it" if can else "Needs " + " and ".join(PackedStringArray(need)))
		draw_string(b, c.position + Vector2(14, 77), s, HORIZONTAL_ALIGNMENT_LEFT, -1, Fit.size(b, s, 17, w2 - 28), Color("ffb45e") if can else Color(Game.CREAM, 0.5))

func _page_patches(r: Rect2) -> void:
	var b := Game.font("bold")
	var f := Game.font("text")
	var ids := Patches.ALL.keys()
	var cols := 8
	var w := r.size.x * 0.66 / cols
	var rows := ceili(ids.size() / float(cols))
	var h := maxf(w * 0.98, r.size.y / rows)
	h = minf(h, w * 1.04)
	_scroll = clampf(_scroll, 0.0, maxf(0.0, rows * h - r.size.y))
	for i in ids.size():
		var c := Rect2(r.position.x + (i % cols) * w, r.position.y + (i / cols) * h - _scroll, w, h)
		_cells.append(c)
		if c.position.y < r.position.y - 4.0 or c.end.y > r.end.y + 10.0:
			continue
		PatchCard.sew(self, c.get_center(), minf(w, h) * (0.43 if i == _pick else 0.39), ids[i], Patches.have(ids[i]))
	var x := r.position.x + r.size.x * 0.66 + 26.0
	var w2 := r.end.x - x
	var y := r.position.y + 30.0
	draw_string(b, Vector2(x, y), "%d of %d" % [Patches.count(), ids.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Game.CREAM)
	y += 50.0
	if _pick >= 0 and _pick < ids.size():
		var q: Array = Patches.ALL[ids[_pick]]
		var got := Patches.have(ids[_pick])
		var hid: bool = q[3] and not got
		for s: String in Fit.lines(b, "Somewhere" if hid else q[0], 26, w2):
			draw_string(b, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("ffb45e") if got else Color(Game.CREAM, 0.7))
			y += 32.0
		for s: String in Fit.lines(f, "You'll know it when it happens." if hid else q[1], 21, w2):
			draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(Game.CREAM, 0.85))
			y += 28.0
	else:
		for s: String in Fit.lines(f, "Given out by Ares, mostly for things that went wrong.", 21, w2):
			draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(Game.CREAM, 0.7))
			y += 28.0
