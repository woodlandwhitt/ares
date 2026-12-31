class_name Binder
extends CanvasLayer
## Zebra's binder. You hold it: drag it wherever you like, pinch it bigger or smaller, tap a tab or a corner to turn the pages.
## It's drawn flat, at the screen's full sharpness, because it's for reading.

const W := 1240
const H := 860
const INK := Color("241d19")
const PAPER := Color("efe6d0")
const RED := Color("a8301c")
const FORTY := 6
const VENT := 4
var last := 8                             # the last spread
var tabs := [["CREW", 1, Color("2f7f7a")], ["MEALS", 2, Color("b88a3e")], ["VENT", 4, Color("a8301c")], ["COFFEE", 5, Color("7a5233")], ["PAGE 40", 6, Color("28324a")], ["DOORS", 7, Color("4f6b4a")]]
const METRE := 2884.0                     # how many of the page's pixels make a metre

var up := 0.0                             # 0 put away, 1 in front of you
var want := 0.0
var spread := 0
var order: Array = [4, 1, 6]              # which breakers, and in what order
var read := 0.0                           # how much of page 40 has been read, 0 to 1
var slip := Vector2.ZERO                  # how far it's been shaken out of place, in metres
var held := true                          # false while the ship has hold of it: no dragging, no tabs
var light := Color.WHITE                  # what the room's doing to the paper
var at := Vector2.ZERO                    # where you've put it: from the middle, in screen pixels
var zoom := 1.0
var opened := 0.0                         # seconds this page has been in front of you
var sheet: Control
var face: Control
var _thumb: TextureRect
var _hand_view: SubViewport
var _fingers := {}                        # finger -> where it is
var _moved := 0.0
var _pinch := 0.0
var _turn := 0.0
var _dir := 1
var _next := 0
var _drawn := -1.0
var _crisp := 0.0

func _ready() -> void:
	add_to_group("paper")
	layer = 9                             # behind the buttons and the subtitles, in front of the world
	sheet = Control.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	face = Control.new()
	face.size = Vector2(W, H)
	face.position = Vector2(-W * 0.5, -H * 0.5)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(_print)
	sheet.add_child(face)
	visible = false

## The hand is photographed once, then it's a picture of a hand.
func hand_from(m: MeshInstance3D) -> void:
	_hand_view = SubViewport.new()
	_hand_view.size = Vector2i(700, 700)
	_hand_view.transparent_bg = true
	_hand_view.own_world_3d = true
	_hand_view.msaa_3d = Viewport.MSAA_4X
	_hand_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_hand_view)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 0.36
	c.near = 0.01
	c.position = Vector3(-0.26, -0.24, 0.5)
	_hand_view.add_child(c)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0, 0, 0, 0)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.9, 0.88, 0.85)
	e.environment.ambient_light_energy = 0.7
	e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	_hand_view.add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-45, 25, 0)
	l.light_energy = 1.7
	_hand_view.add_child(l)
	_hand_view.add_child(m)
	m.position = Vector3(-0.022, -0.02, 0.44)
	_thumb = TextureRect.new()
	_thumb.texture = _hand_view.get_texture()
	_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thumb.size = Vector2(700, 700)
	var k := 0.36 * METRE / 700.0
	_thumb.scale = Vector2.ONE * k
	_thumb.position = Vector2(-0.26 - 0.18, 0.24 - 0.18) * METRE
	sheet.add_child(_thumb)

func open_at(s: int) -> void:
	spread = clampi(s, 0, last)
	opened = 0.0
	reprint()

func reprint() -> void:
	face.queue_redraw()

func turn(d: int) -> void:
	go(spread + d)

func go(n: int) -> void:
	n = clampi(n, 0, last)
	if n == spread or _turn > 0.0:
		return
	_dir = signi(n - spread)
	_next = n
	_turn = 1.0
	opened = 0.0
	Sfx.ui("page_%d" % (randi() % 3), -8.0, randf_range(0.92, 1.08))
	Controls.buzz(8, 0.25)

## The size at which all of it fits, both pages, corner to corner.
func fit() -> float:
	var s := get_viewport().get_visible_rect().size
	return minf((s.y - 62.0) / (H + 34.0), (s.x - 400.0) / W)

## Is there paper over this bit of the screen?
func covers(p: Vector2) -> bool:
	return up > 0.5 and Rect2(-W * 0.5 - 20, -H * 0.5 - 20, W + 120, H + 40).has_point(_over(p))

## Off to one side, small enough to work beside.
func aside() -> void:
	var s := get_viewport().get_visible_rect().size
	zoom = 0.66
	# up and to the left: there's still room under it for a thumb to walk with
	at = Vector2(-s.x * 0.5 + W * 0.5 * fit() * zoom + 26.0, -s.y * 0.5 + H * 0.5 * fit() * zoom + 30.0)

func home() -> void:
	at = Vector2.ZERO
	zoom = 1.0

func _process(dt: float) -> void:
	up = lerpf(up, want, 1.0 - exp(-dt * 9.0))
	visible = up > 0.02
	if want < 0.5 and not _fingers.is_empty():
		_fingers.clear()
	if not visible:
		return
	if want > 0.5 and _turn <= 0.0:
		opened += dt
	var s := get_viewport().get_visible_rect().size
	var k := fit() * zoom
	if held:
		# never so far that you can't get hold of it again
		var half := Vector2(W, H) * 0.5 * k
		var room := s * 0.5 + half - Vector2(150, 110)
		at = at.clamp(-room, room)
	sheet.scale = Vector2.ONE * k
	sheet.position = s * 0.5 + Vector2(0, 14.0 if held else 0.0) + at + slip * Vector2(1, -1) * METRE * k + Vector2(0, (1.0 - up) * s.y * 1.05)
	sheet.rotation = (1.0 - up) * 0.16 - slip.x * 0.9
	sheet.modulate = light
	if _turn > 0.0:
		var was := _turn
		_turn = maxf(0.0, _turn - dt / 0.24)
		if was > 0.5 and _turn <= 0.5:
			spread = _next
		reprint()
	if spread == FORTY and absf(read - _drawn) > 0.01:
		_drawn = read
		reprint()
	if absf(k - _crisp) > _crisp * 0.12 and _fingers.size() < 2:
		_crisp = k
		reprint()
	if Controls.on_phone() == false and held and want > 0.5:
		if Input.is_action_just_pressed("pick1"): turn(-1)
		if Input.is_action_just_pressed("pick3"): turn(1)

# ---- holding it -------------------------------------------------------------------------------------------------------

func _over(p: Vector2) -> Vector2:
	return sheet.get_transform().affine_inverse() * p

## Fingers come here first. True means the binder's taken this one.
func touch(e: InputEvent) -> bool:
	if want < 0.5 or not held:
		return false
	if e is InputEventScreenTouch:
		if e.pressed:
			var q := _over(e.position)
			var on := Rect2(-W * 0.5 - 30, -H * 0.5 - 30, W + 170, H + 60).has_point(q)
			if not on and _fingers.is_empty():
				return false
			_fingers[e.index] = e.position
			if _fingers.size() == 1:
				_moved = 0.0
			_pinch = _apart()
			return true
		if _fingers.has(e.index):
			if _fingers.size() == 1 and _moved < 14.0:
				_tap(_over(e.position))
			_fingers.erase(e.index)
			_pinch = _apart()
			return true
	elif e is InputEventScreenDrag and _fingers.has(e.index):
		var was := _middle()
		_fingers[e.index] = e.position
		_moved += e.relative.length()
		var now := _middle()
		at += now - was
		var a := _apart()
		if _fingers.size() >= 2 and _pinch > 20.0 and a > 20.0:
			# grow about the fingers, not about the middle
			var z := clampf(zoom * a / _pinch, 0.42, 2.8)
			var s := get_viewport().get_visible_rect().size
			var c := now - s * 0.5
			at = c + (at - c) * (z / zoom)
			zoom = z
		_pinch = a
		return true
	return false

func _middle() -> Vector2:
	var m := Vector2.ZERO
	for k in _fingers:
		m += _fingers[k] / float(_fingers.size())
	return m

func _apart() -> float:
	if _fingers.size() < 2:
		return 0.0
	var v: Array = _fingers.values()
	return (v[0] as Vector2).distance_to(v[1])

func _tab(i: int) -> Rect2:
	return Rect2(W * 0.5 + 4, -H * 0.5 + 44 + i * 116, 96, 104)

func _flat() -> bool:
	return false

## A touch on the page itself, in the page's own measure. True if it did something.
func _poke(_q: Vector2) -> bool:
	return false

func _tap(q: Vector2) -> void:
	if absf(q.x) <= W * 0.5 and absf(q.y) <= H * 0.5 and _poke(q + Vector2(W, H) * 0.5):
		return
	for i in tabs.size():
		if _tab(i).grow(10).has_point(q):
			go(tabs[i][1])
			return
	if absf(q.y) > H * 0.5 + 20 or absf(q.x) > W * 0.5 + 20:
		return
	if _flat():
		pass
	elif q.x > W * 0.5 - 190 and q.y > H * 0.5 - 170:
		turn(1)
	elif q.x < -W * 0.5 + 190 and q.y > H * 0.5 - 170:
		turn(-1)
	elif Time.get_ticks_msec() - _last_tap < 380:
		# twice: closer, or back to all of it
		if zoom > 1.15 or zoom < 0.9 or at.length() > 60.0:
			home()
		else:
			zoom = 1.75
			at = -q * fit() * zoom + Vector2(0, 0)
		Controls.buzz(10, 0.3)
	_last_tap = Time.get_ticks_msec()

var _last_tap := 0

# ---- printing ---------------------------------------------------------------------------------------------------------

func _t(f: Font, x: float, y: float, s: String, n: int, c := INK, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if w > 0.0:
		n = Fit.size(f, s, n, w)
	if Fit.checking and x >= 0.0 and x < W:
		var q := Fit.wide(f, s, n)
		var x0 := x + (((w - q) * 0.5) if al == HORIZONTAL_ALIGNMENT_CENTER and w > 0.0 else 0.0)
		Fit.mark("page: " + s, Rect2(x0, y - n * 0.74, q, n * 0.9), Rect2(12, 12, W * 0.5 - 16, H - 24) if x < W * 0.5 - 4 else Rect2(W * 0.5 + 4, 12, W * 0.5 - 16, H - 24))
	face.draw_string(f, Vector2(x, y), s, al, w, n, c, TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_WORD_BOUND, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, clampf(_crisp * get_viewport().get_screen_transform().get_scale().x, 0.5, 4.0))

func _para(x: float, y: float, w: float, s: String, n: int, c := INK, f: Font = null) -> float:
	if f == null:
		f = Game.font("text")
	for para in s.split("\n"):
		var line := ""
		for q in para.split(" "):
			var t := (line + " " + q).strip_edges()
			if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > w:
				_t(f, x, y, line, n, c)
				y += n * 1.28
				line = q
			else:
				line = t
		_t(f, x, y, line, n, c)
		y += n * 1.28
	return y

func _head(x: float, n: int, title: String) -> void:
	var b := Game.font("bold")
	var fs := 50
	while b.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 520:
		fs -= 2
	_t(b, x, 112, title, fs)
	face.draw_rect(Rect2(x, 130, 520, 5), Color("c4541f"))
	_t(Game.font("mono"), x, 824, "%d" % n, 24, Color(INK, 0.7), 520, HORIZONTAL_ALIGNMENT_CENTER)

func _print() -> void:
	# the binder itself: a shadow, an orange cover, tabs, a block of paper
	for i in 8:
		face.draw_rect(Rect2(-22 - i * 5, -18 - i * 3, W + 44 + i * 10, H + 44 + i * 9), Color(0, 0, 0, 0.055))
	if held:
		for i in tabs.size():
			var t := _tab(i)
			t.position += Vector2(W, H) * 0.5
			var here: bool = tabs[i][1] == (spread if _turn <= 0.5 else _next)
			if here:
				t.size.x += 10
			face.draw_rect(t, tabs[i][2])
			face.draw_rect(Rect2(t.position, Vector2(16, t.size.y)), Color(0, 0, 0, 0.25))
			var words := String(tabs[i][0]).split(" ")
			for j in words.size():
				_t(Game.font("bold"), t.position.x + 16, t.position.y + 62 + (j - (words.size() - 1) * 0.5) * 28, words[j], 25, Color("f4ead2"), t.size.x - 18, HORIZONTAL_ALIGNMENT_CENTER)
	face.draw_rect(Rect2(-18, -16, W + 36, H + 32), Color("a8451a"))
	face.draw_rect(Rect2(-18, -16, W + 36, H + 32), Color("d9682f"), false, 4.0)
	for i in 4:
		face.draw_rect(Rect2(-8 + i * 2, -6 + i * 2, W + 16 - i * 4, H + 12 - i * 4), Color("d9cfb6").darkened(0.16 - i * 0.04))
	face.draw_rect(Rect2(0, 0, W, H), PAPER)
	for i in 30:
		face.draw_rect(Rect2(W * 0.5 - 30 + i, 0, 1, H), Color(0, 0, 0, 0.010 * i))
		face.draw_rect(Rect2(W * 0.5 + 30 - i, 0, 1, H), Color(0, 0, 0, 0.010 * i))
	_content(48.0, 672.0, Game.font("bold"), Game.font("mono"))
	_corners()

## What's on the two pages that are open.
func _content(l: float, r: float, b: Font, mono: Font) -> void:
	match spread:
		0:
			_t(b, l, 330, "PROPERTY OF ZEBRA", 50, INK, 520, HORIZONTAL_ALIGNMENT_CENTER)
			_t(Game.font("text"), l, 392, "Safety Officer", 34, INK, 520, HORIZONTAL_ALIGNMENT_CENTER)
			_t(Game.font("text"), l, 470, "If found: how?", 34, RED, 520, HORIZONTAL_ALIGNMENT_CENTER)
			_t(Game.font("title"), r, 300, "CREW", 92, INK, 520, HORIZONTAL_ALIGNMENT_CENTER)
			_t(Game.font("title"), r, 392, "BINDER", 92, INK, 520, HORIZONTAL_ALIGNMENT_CENTER)
			_t(b, r, 470, "THE FIRST FRONTIER INITIATIVE", 34, Color("c4541f"), 520, HORIZONTAL_ALIGNMENT_CENTER)
			_t(Game.font("text"), r, 560, "188 pages. I counted twice.  -Z", 32, Color("2b4a8a"), 520, HORIZONTAL_ALIGNMENT_CENTER)
		1:
			_head(l, 2, "WELCOME, VOLUNTEER")
			_para(l, 190, 520, "By opening this binder you confirm that you volunteered.\n \nIf you do not remember volunteering, that is normal. Please see page 3.", 34)
			_head(r, 3, "YOUR CREW")
			var y := 190.0
			for k: String in ["ares", "zebra", "nibs", "kepler", "reg", "buttons", "gary"]:
				var c: Dictionary = Game.crew[k]
				_t(b, r, y, String(c.name), 34)
				_t(Game.font("text"), r + 170, y, String(c.role), 32)
				y += 54
			_para(r, y + 24, 520, "Seven seats. Please do not share.", 30, Color(INK, 0.7))
		2:
			_head(l, 8, "MEALS")
			_para(l, 190, 520, "Hour 1: Lunch.\nHour 3: Lunch.\nHour 6: Final lunch.\n \nThere is no menu after hour six. This is a printing matter.", 34)
			_head(r, 9, "SNACKS")
			_para(r, 190, 520, "Snacks are shared.", 34)
			_para(r, 270, 520, "They are NOT. I counted them. I counted them again. I moved them.  -N", 34, Color("2b4a8a"))
		3:
			_head(l, 14, "IN CASE OF TURBULENCE")
			_para(l, 190, 520, "Remain seated.\nRemain calm.\nIf you cannot remain calm, remain seated.", 34)
			_head(r, 15, "IN CASE OF GARY")
			_para(r, 190, 520, "Allow time.\n \n(This page was added by Zebra.)", 34)
		4:
			_head(l, 22, "VENT FAULT")
			var y := _para(l, 186, 520, "1. Clear the vent. Use your hands.\n2. Throw these breakers, in this order:", 32)
			for i in order.size():
				var x := l + i * 102.0
				face.draw_rect(Rect2(x, y - 14, 90, 104), RED, false, 5.0)
				_t(b, x, y + 66, str(order[i]), 74, RED, 90, HORIZONTAL_ALIGNMENT_CENTER)
				if i < order.size() - 1:
					_t(b, x + 90, y + 50, ">", 22, RED)
			_para(l, y + 140, 520, "3. The last one only holds if air can get through.\n4. The others are not for you.", 32)
			_head(r, 23, "VENT FAULT, CONTINUED")
			_para(r, 190, 520, "Common causes:\n   dust\n   lint\n   crew\n \nUncommon causes:", 34)
			_para(r, 470, 520, "eucalyptus. Forty-one kilograms of eucalyptus.  -Z", 34, Color("2b4a8a"))
		5:
			_head(l, 31, "COFFEE MAKER")
			_para(l, 190, 520, "The coffee maker has its own breaker, its own battery and its own backup.\n \nThe air does not.", 34)
			_head(r, 32, "OTHER COFFEE MAKER")
			_para(r, 190, 520, "See page 31.", 34)
		6:
			_forty(l)
			_head(r, 41, "")
			face.draw_rect(Rect2(r - 40, 0, 610, H), Color(PAPER.darkened(0.06)))
			_t(mono, r, 420, "This page was removed", 28, Color(INK, 0.6), 520, HORIZONTAL_ALIGNMENT_CENTER)
			_t(mono, r, 460, "for your comfort.", 28, Color(INK, 0.6), 520, HORIZONTAL_ALIGNMENT_CENTER)
		7:
			_head(l, 60, "DOORS, GENERALLY")
			_para(l, 190, 520, "A door is either open or closed.\nIf a door is both, do not go near it.", 34)
			_head(r, 61, "OUTER HATCH")
			_para(r, 190, 520, "PULL.", 60)
			_para(r, 300, 520, "Not push. We have had calls.", 34)
		8:
			_head(l, 62, "AN APOLOGY")
			_para(l, 190, 520, "The Initiative apologizes for page 61.\n \nPages 63 to 187 can be summarized as follows:", 34)
			_t(b, l, 540, "Good luck.", 50, INK, 520, HORIZONTAL_ALIGNMENT_CENTER)
			_head(r, 188, "AFTER HOUR SIX")
			_para(r, 190, 520, "This page left blank on purpose.", 34, Color(INK, 0.55))
			_para(r, 640, 520, "Last page. 188. There isn't another one.  -Z", 32, Color("2b4a8a"))

## Dog-ears to turn the page by, three rings, and a page on its way over.
func _corners() -> void:
	if held and not _flat():
		for s in ([1] if spread == 0 else ([-1] if spread == last else [-1, 1])):
			var c := Vector2(W if s > 0 else 0, H)
			face.draw_colored_polygon(PackedVector2Array([c, c + Vector2(-s * 118, 0), c + Vector2(0, -118)]), PAPER.darkened(0.13))
			face.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 118, 0), c + Vector2(0, -118), c + Vector2(-s * 104, -104)]), PAPER.lightened(0.25))
			face.draw_polyline(PackedVector2Array([c + Vector2(-s * 118, 0), c + Vector2(0, -118)]), Color(INK, 0.3), 2.0, true)
			var m := c + Vector2(-s * 36, -36)
			face.draw_colored_polygon(PackedVector2Array([m + Vector2(s * 17, 0), m + Vector2(-s * 10, -17), m + Vector2(-s * 10, 17)]), Color(INK, 0.75))
	for y in [H * 0.17, H * 0.5, H * 0.83]:
		face.draw_arc(Vector2(W * 0.5, y), 24, -PI * 0.92, -PI * 0.08, 20, Color("6f6d6a"), 9.0, true)
		face.draw_arc(Vector2(W * 0.5, y - 1), 24, -PI * 0.92, -PI * 0.08, 20, Color("c9c7c2"), 4.0, true)
	if _turn > 0.0:
		var a := (1.0 - _turn) * PI
		var x := cos(a) * W * 0.5 * _dir
		var lift := sin(a) * 34.0
		var mid := Vector2(W * 0.5, 0)
		face.draw_colored_polygon(PackedVector2Array([mid, mid + Vector2(x, -lift), mid + Vector2(x, H - lift), mid + Vector2(0, H)]), PAPER.darkened(0.10 + 0.14 * sin(a)))

## The contract. It comes into focus a word at a time, and never all the way.
func _forty(l: float) -> void:
	_head(l, 40, "TERMS OF VOLUNTEERING")
	var y := _para(l, 178, 520, "38. The Initiative is not a promise.\n39. Neither is this.", 27, Color(INK, 0.55))
	y += 28
	var words := "40. In the event of mission failure, all personnel are considered".split(" ")
	var f := Game.font("bold")
	var x := l
	var seen := read * words.size()
	for i in words.size():
		var w := f.get_string_size(words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
		if x + w > l + 524:
			x = l
			y += 66
		var a := clampf(seen - i, 0.0, 1.0)
		if a < 1.0:
			for k in 5:
				_t(f, x + sin(k * 2.4) * 7.0 * (1.0 - a), y + cos(k * 1.7) * 5.0 * (1.0 - a), words[i], 50, Color(INK, lerpf(0.09, 0.0, a)))
		if a > 0.0:
			_t(f, x, y, words[i], 50, Color(INK, a))
		x += w + 15
	# and then somebody put a mug down. What the crew have found out since is written over it
	var c := Vector2(l + 390, y + 26)
	for i in 60:
		var s := i / 59.0
		face.draw_circle(c + Vector2(cos(s * 9.0) * 74.0 * s, sin(s * 7.0) * 34.0), 34.0 + 9.0 * sin(i * 1.3), Color(0.30, 0.17, 0.08, 0.085))
	face.draw_arc(c + Vector2(-6, 10), 84, 0, TAU, 60, Color(0.25, 0.14, 0.07, 0.55), 8.0, true)
	face.draw_arc(c + Vector2(-4, 12), 76, 0.6, 4.0, 40, Color(0.25, 0.14, 0.07, 0.30), 5.0, true)
	var known := int(Game.progress.done.get("words", 0))
	if known > 0:
		var h := Vector2(l, y + 96)
		for i in 5:
			var t: String = REST[i] if i < known else "____"
			_t(Game.font("text"), h.x, h.y, t, 40, Color("2b4a8a") if i < known else Color("2b4a8a", 0.35))
			h.x += Game.font("text").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 14

## The end of the sentence. It's earned a word at a time, and the last one comes last.
const REST := ["to", "have", "never", "been", "launched"]
