class_name Binder
extends Node3D
## Zebra's binder. Real pages, printed as you turn to them, held up in front of you.

const W := 1240
const H := 860
const INK := Color("241d19")
const PAPER := Color("efe6d0")
const RED := Color("a8301c")
const LAST := 8                           # the last spread
const FORTY := 6
const VENT := 4

var up := 0.0                             # 0 on the lap, 1 in front of your nose
var want := 0.0
var spread := 0
var order: Array = [4, 1, 6]              # which breakers, and in what order
var read := 0.0                           # how much of page 40 has been read, 0 to 1
var slip := Vector2.ZERO                  # how far it's been shaken out of place
var view: SubViewport
var face: Control
var page: MeshInstance3D
var hand: MeshInstance3D
var lamp: OmniLight3D
var _turn := 0.0
var _dir := 1
var _next := 0
var _drawn := -1.0

func _ready() -> void:
	view = SubViewport.new()
	view.size = Vector2i(W, H)
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	face = Control.new()
	face.size = Vector2(W, H)
	face.draw.connect(_print)
	view.add_child(face)
	var cover := StandardMaterial3D.new()
	cover.albedo_color = Color("c4541f")
	cover.roughness = 0.5
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("9a9a98")
	steel.metallic = 0.9
	steel.roughness = 0.35
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color("d9cfb6")
	edge.roughness = 0.9
	_box(Vector3(0.468, 0.324, 0.008), Vector3(0, 0, -0.018), cover)
	_box(Vector3(0.05, 0.324, 0.012), Vector3(0, 0, -0.020), cover)
	for s in [-1, 1]:
		_box(Vector3(0.212, 0.302, 0.012), Vector3(s * 0.112, 0, -0.008), edge)
	for y in [-0.10, 0.0, 0.10]:
		var r := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.0125
		t.outer_radius = 0.0155
		t.rings = 20
		t.ring_segments = 8
		r.mesh = t
		r.material_override = steel
		r.position = Vector3(0, y, -0.004)
		add_child(r)
	var q := QuadMesh.new()
	q.size = Vector2(0.430, 0.2982)
	page = MeshInstance3D.new()
	page.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = view.get_texture()
	m.roughness = 0.9
	m.emission_enabled = true
	m.emission_texture = view.get_texture()
	m.emission_energy_multiplier = 0.16
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	page.material_override = m
	page.position.z = -0.0012
	add_child(page)
	_leaf = MeshInstance3D.new()
	var lq := QuadMesh.new()
	lq.size = Vector2(0.212, 0.298)
	lq.center_offset = Vector3(0.106, 0, 0)
	_leaf.mesh = lq
	var lm := edge.duplicate() as StandardMaterial3D
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.albedo_color = PAPER
	_leaf.material_override = lm
	_leaf.visible = false
	add_child(_leaf)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.88, 0.70)
	lamp.omni_range = 0.8
	lamp.light_energy = 0.0
	lamp.position = Vector3(0, 0.20, 0.16)
	add_child(lamp)
	for c in get_children():
		if c is MeshInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var _leaf: MeshInstance3D

func _box(s: Vector3, at: Vector3, m: Material) -> void:
	var i := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	i.mesh = b
	i.material_override = m
	i.position = at
	add_child(i)

func open_at(s: int) -> void:
	spread = clampi(s, 0, LAST)
	reprint()

func reprint() -> void:
	face.queue_redraw()
	view.render_target_update_mode = SubViewport.UPDATE_ONCE

func turn(d: int) -> void:
	var n := clampi(spread + d, 0, LAST)
	if n == spread or _turn > 0.0:
		return
	_dir = d
	_next = n
	_turn = 1.0
	Sfx.ui("page_%d" % (randi() % 3), -8.0, randf_range(0.92, 1.08))
	Controls.buzz(8, 0.25)

func _process(dt: float) -> void:
	up = lerpf(up, want, 1.0 - exp(-dt * 7.0))
	visible = up > 0.03
	position = Vector3(0.0, -0.52, -0.42).lerp(Vector3(0.088 if spread == FORTY else (0.075 if spread == VENT else 0.0), -0.022, -0.262 if spread in [FORTY, VENT] else -0.29), up) + Vector3(slip.x, slip.y, 0)
	rotation = Vector3(lerpf(-1.1, -0.14, up), 0, slip.x * -1.2)
	if _turn > 0.0:
		var was := _turn
		_turn = maxf(0.0, _turn - dt / 0.26)
		var a := (1.0 - _turn) * PI
		_leaf.visible = true
		_leaf.rotation.y = -a if _dir > 0 else -(PI - a)
		_leaf.position.z = 0.002 + sin(a) * 0.004
		if was > 0.5 and _turn <= 0.5:
			spread = _next
			reprint()
	else:
		_leaf.visible = false
	if spread == FORTY and absf(read - _drawn) > 0.01:
		_drawn = read
		reprint()

# ---- printing ---------------------------------------------------------------------------------------------------------

func _t(f: Font, x: float, y: float, s: String, n: int, c := INK, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	face.draw_string(f, Vector2(x, y), s, al, w, n, c)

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
	face.draw_rect(Rect2(0, 0, W, H), PAPER)
	for i in 30:
		face.draw_rect(Rect2(W * 0.5 - 30 + i, 0, 1, H), Color(0, 0, 0, 0.010 * i))
		face.draw_rect(Rect2(W * 0.5 + 30 - i, 0, 1, H), Color(0, 0, 0, 0.010 * i))
	var l := 48.0
	var r := 672.0
	var b := Game.font("bold")
	var mono := Game.font("mono")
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
