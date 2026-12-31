class_name PatchCard
extends Control
## A patch, sewn on in the corner of the screen, for as long as it takes to read it.
var _q: Array[String] = []
var _id := ""
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS

func push(id: String) -> void:
	_q.append(id)

## How much of the top of the screen it's using.
func room() -> float:
	return 0.0 if _id == "" else 78.0 * smoothstep(0.0, 0.3, _t) * (1.0 - smoothstep(4.7, 5.2, _t))

func _process(dt: float) -> void:
	if _id == "":
		if _q.is_empty():
			return
		_id = _q.pop_front()
		_t = 0.0
		if not Game.testing:
			Sfx.ui("patch", -7.0)
		Controls.buzz(30, 0.4)
	_t += dt
	if _t > 5.2:
		_id = ""
	queue_redraw()

## One patch, drawn: a round of cloth with a stitched edge and a picture made of what it's about.
static func sew(c: CanvasItem, at: Vector2, r: float, id: String, got := true, a := 1.0) -> void:
	var col := Color(String(Patches.ALL[id][2])) if got else Color(0.20, 0.17, 0.15)
	c.draw_circle(at + Vector2(0, r * 0.06), r * 1.03, Color(0, 0, 0, 0.35 * a), true, -1.0, true)
	c.draw_circle(at, r, Color(col.lightened(0.35) if got else col, a), true, -1.0, true)
	c.draw_circle(at, r * 0.88, Color(col, a), true, -1.0, true)
	var n := 34
	for i in n:                                            # the stitching
		var q := TAU * i / n
		c.draw_line(at + Vector2.from_angle(q) * r * 0.90, at + Vector2.from_angle(q + 0.05) * r * 0.985, Color(col.darkened(0.35), 0.8 * a), maxf(1.0, r * 0.03), true)
	var seed_ := hash(id)
	var ink := Color(Game.CREAM if col.get_luminance() < 0.55 else Game.INK, (0.95 if got else 0.35) * a)
	if not got:
		c.draw_string(Game.font("bold"), at + Vector2(-r * 0.24, r * 0.32), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.95), ink)
		return
	match seed_ % 5:                                       # five sorts of picture, turned and sized by the name
		0:                                                 # a star going up
			var p := PackedVector2Array()
			for i in 10:
				p.append(at + Vector2(0, -r * 0.12) + Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * r * (0.42 if i % 2 == 0 else 0.18))
			c.draw_colored_polygon(p, ink)
			c.draw_arc(at + Vector2(0, r * 0.95), r * 0.62, PI * 1.2, PI * 1.8, 20, ink, r * 0.05, true)
		1:                                                 # hills, and something over them
			c.draw_circle(at + Vector2(r * 0.22, -r * 0.24), r * 0.20, ink, true, -1.0, true)
			c.draw_polyline(PackedVector2Array([at + Vector2(-r * 0.62, r * 0.32), at + Vector2(-r * 0.24, -r * 0.14), at + Vector2(r * 0.04, r * 0.20), at + Vector2(r * 0.30, -r * 0.02), at + Vector2(r * 0.62, r * 0.32)]), ink, r * 0.08, true)
		2:                                                 # a thumb
			c.draw_rect(Rect2(at + Vector2(-r * 0.30, -r * 0.02), Vector2(r * 0.52, r * 0.44)), ink)
			c.draw_line(at + Vector2(-r * 0.10, r * 0.04), at + Vector2(r * 0.02, -r * 0.42), ink, r * 0.22, true)
			c.draw_circle(at + Vector2(r * 0.02, -r * 0.42), r * 0.11, ink, true, -1.0, true)
			c.draw_rect(Rect2(at + Vector2(-r * 0.52, -r * 0.02), Vector2(r * 0.15, r * 0.44)), ink)
		3:                                                 # a leaf
			var l := PackedVector2Array()
			for i in 17:
				var t := i / 16.0
				l.append(at + Vector2(lerpf(-0.5, 0.5, t), -sin(PI * t) * 0.24).rotated(-0.7) * r)
			for i in 17:
				var t := 1.0 - i / 16.0
				l.append(at + Vector2(lerpf(-0.5, 0.5, t), sin(PI * t) * 0.24).rotated(-0.7) * r)
			c.draw_colored_polygon(l, ink)
			c.draw_line(at + Vector2(-0.6, 0).rotated(-0.7) * r, at + Vector2(0.5, 0).rotated(-0.7) * r, col, r * 0.05, true)
		4:                                                 # a planet with a ring round it
			c.draw_circle(at, r * 0.30, ink, true, -1.0, true)
			var e := PackedVector2Array()
			for i in 41:
				e.append(at + (Vector2.from_angle(TAU * i / 40.0) * Vector2(0.62, 0.18)).rotated(-0.35) * r)
			c.draw_polyline(e, ink, r * 0.055, true)

func _draw() -> void:
	if _id == "":
		return
	var in_ := Fit.safe(self)
	var k := smoothstep(0.0, 0.35, _t) * (1.0 - smoothstep(4.6, 5.1, _t))
	var r := 46.0
	var f := Game.font("bold")
	var t := Game.font("text")
	var name_: String = Patches.ALL[_id][0]
	var why: String = Patches.ALL[_id][1]
	var w := maxf(Fit.wide(f, name_, 27), Fit.wide(t, why, 19))
	w = minf(w, size.x * 0.5)
	var x := size.x * 0.5 - (w + r * 2.0 + 26.0) * 0.5
	var y := in_.position.y + lerpf(-90.0, 66.0, k)
	draw_style_box(_plate(), Rect2(x - 12, y - 56, w + r * 2.0 + 60.0, 112))
	sew(self, Vector2(x + r + 4, y), r * (1.0 + 0.12 * (1.0 - smoothstep(0.2, 0.6, _t))), _id)
	draw_string(f, Vector2(x + r * 2 + 26, y - 4), name_, HORIZONTAL_ALIGNMENT_LEFT, w + 8, Fit.size(f, name_, 27, w), Game.CREAM)
	draw_string(t, Vector2(x + r * 2 + 26, y + 24), why, HORIZONTAL_ALIGNMENT_LEFT, w + 8, Fit.size(t, why, 19, w), Color(Game.CREAM, 0.75))
	if k > 0.98: Fit.mark(why, Rect2(x + r * 2 + 26, y + 6, w, 22), Rect2(Vector2.ZERO, size))

func _plate() -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(0.05, 0.038, 0.034, 0.88)
	b.set_corner_radius_all(56)
	b.border_color = Color(Game.ORANGE, 0.7)
	b.set_border_width_all(2)
	return b
