class_name Hud
extends CanvasLayer
## Everything between the player's eyes and the world: the visor and what it claims, subtitles, the radio's choices.
## Ares's visor rounds everything up to good news.

signal picked(i: int)

var playing := false
var player: Player
var touch: TouchControls
var visor: ColorRect
var draw_: Control
var bars := 0.0                          # 0 none, 1 the full cinema frame
var choices: Array = []                  # [text, ...]
var choice_rects: Array[Rect2] = []
var display := 1.0                       # how bright the visor's own display is
var claims := {"AIR": "NOMINAL", "SUIT": "NOMINAL", "MORALE": "HIGH"}
var prompt := ""
var subs: Array = []                     # {name, color, text, left, dir, click}
var card := {}                           # a full-screen title: {top, big, t}
var note := ""
var note_t := 0.0
var lids := 0.0                           # 1 = eyes shut
var helmet := true                        # false: no rim, no glass, just eyes
var list: Array = []                      # [[label, value, done], ...]: a checklist, for the crew who keep one
var holding: Object                       # something in your hands that takes fingers before anything else does
var action := ""                          # what the USE button does when there's nothing to use
var warnings: Array = []                  # Nibs: [[text, seconds a blink takes, or 0 for the real one], ...]
var vitals: Array = []                    # Reg: [[Node3D or place, name, beats a minute, how high], ...]
var lovely: Array = []                    # Kepler: [[place, seen, how far through looking at it, 0 to 1], ...]
var wave: PackedFloat32Array = []         # Buttons: the last few seconds of the radio, loudest = 1
var tread := false                        # and something's moving, out in the sand
var wave_live := false                    # somebody's on the air right now
var words := ""                           # Nibs: what's about to come out
var words_calm := false                   # they've stopped pushing
var words_k := 0.0                        # and how much of it's already in your mouth
var unwritten := []                       # lines that have been read once already, and are only going round again
var scent := 0.0                          # Buttons: how much of a smell there is
var scent_from := Vector2(0.5, 0.6)       # and where on the screen it's coming from
var chute := 0.0                          # 1 = under a parachute
var chute_pull := Vector2.ZERO
var _cloth: ColorRect
var ring := -1.0                          # 0 to 1: how far along something held is
var dial := -1.0                          # 0 to 1 while a radio is being tuned
var dial_lock := 0.0
var _bars := 0.0
var _t := 0.0

func _ready() -> void:
	layer = 10
	visor = ColorRect.new()
	visor.set_anchors_preset(Control.PRESET_FULL_RECT)
	visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/visor.gdshader")
	visor.material = m
	add_child(visor)
	_cloth = ColorRect.new()
	_cloth.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/chute.gdshader")
	_cloth.material = cm
	_cloth.visible = false
	add_child(_cloth)
	move_child(_cloth, 0)
	draw_ = Control.new()
	draw_.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw_.draw.connect(_paint)
	add_child(draw_)
	touch = TouchControls.new()
	touch.hud = self
	add_child(touch)
	Voice.started.connect(_sub)
	Voice.silenced.connect(func(): for q in subs: q.left = minf(q.left, 0.2))

func _sub(l: Dictionary, id: String, at: Variant) -> void:
	if id in unwritten:
		return
	subs.append({"name": l.name, "color": Game.WHO.get(l.who, Game.CREAM), "text": l.text, "left": Voice.length(id) + 0.7, "at": at, "click": l.click, "suit": l.ch == "suit"})
	if subs.size() > 3:
		subs.pop_front()

func title(top: String, big: String, secs := 3.6) -> void:
	card = {"top": top, "big": big, "t": 0.0, "secs": secs}
	Sfx.ui("title_hit", -4.0, 1.0, "Music")
	await get_tree().create_timer(secs, false).timeout
	card = {}

func tell(text: String, secs := 4.0) -> void:
	note = text
	note_t = secs

func choose(list: Array) -> void:
	choices = list
	_layout()

func touch_choice(p: Vector2) -> bool:
	if choices.is_empty():
		return false
	for i in choice_rects.size():
		if choice_rects[i].grow(8).has_point(p):
			_pick(i)
			return true
	return false

func _pick(i: int) -> void:
	choices = []
	choice_rects = []
	Controls.buzz(14, 0.4)
	Sfx.ui("tick", -8.0)
	picked.emit(i)

func _layout() -> void:
	choice_rects = []
	var s := draw_.size
	var h := 56.0
	var w := 330.0
	var x := s.x * 0.5 - w * 0.5
	for i in choices.size():
		choice_rects.append(Rect2(x, s.y * 0.40 + i * (h + 10.0), w, h))

func _process(dt: float) -> void:
	_t += dt
	_bars = lerpf(_bars, bars, 1.0 - exp(-dt * 3.0))
	note_t = maxf(0.0, note_t - dt)
	for s in subs.duplicate():
		s.left -= dt
		if s.left <= 0.0:
			subs.erase(s)
	if card:
		card.t += dt
	if not choices.is_empty():
		for i in choices.size():
			if Controls.tapped("pick%d" % (i + 1)):
				_pick(i)
				break
	var m := visor.material as ShaderMaterial
	if player:
		m.set_shader_parameter("strain", player.strain)
		m.set_shader_parameter("air", player.air)
		touch.buttons.use[0] = action if action != "" and player.target == null else "USE"
		touch.buttons.use[3] = (player.target != null or action != "") and choices.is_empty()
		prompt = player.target.label if player.target else ""
		if holding and is_instance_valid(holding):
			var open: bool = holding.want > 0.5 and holding.held
			touch.buttons.ability[1] = Vector2(0.925, 0.30) if open else Vector2(0.815, 0.90)
	m.set_shader_parameter("lids", lids)
	_cloth.visible = chute > 0.01
	(_cloth.material as ShaderMaterial).set_shader_parameter("amount", chute)
	(_cloth.material as ShaderMaterial).set_shader_parameter("pull", chute_pull)
	m.set_shader_parameter("frame", 1.0 if helmet and display > 0.01 else 0.0)
	draw_.queue_redraw()

func _text(f: Font, p: Vector2, s: String, size: int, c: Color, center := false, outline := 0) -> void:
	if center:
		p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	if outline > 0:
		draw_.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0, 0, 0, c.a * 0.75))
	draw_.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)

## There's a page in front of you.
func reading() -> bool:
	return holding != null and is_instance_valid(holding) and holding.up > 0.5

func _plate(f: Font, p: Vector2, s: String, size: int, a: float) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_.draw_rect(Rect2(p.x - w * 0.5 - 18, p.y - size - 2, w + 36, size + 14), Color(Game.INK, 0.86 * a))

func _paint() -> void:
	var s := draw_.size
	var mono := Game.font("mono")
	var bold := Game.font("bold")
	var text := Game.font("text")
	# what the visor claims
	if playing and not list.is_empty():
		_list(s, mono, bold)
	if playing and not warnings.is_empty():
		_warn(s, mono)
	if playing and not vitals.is_empty():
		_beats(s, mono)
	if playing and not lovely.is_empty():
		_beauty(s, mono)
	if scent > 0.01:
		_smell(s)
	if wave.size() > 2:
		_wave(s, mono)
	if words != "" and words_k > 0.0:
		_words(s, text)
	if display > 0.01 and playing and helmet and not claims.is_empty():
		var g := Color(Color("ffc46b"), 0.78 * display)
		var x := s.x * 0.055
		var y := s.y * 0.105 + (list.size() * 24.0 + 12.0 if not list.is_empty() else 0.0)       # under the checklist, if there's one
		var i := 0
		for k in claims:
			var a := 0.0
			draw_.draw_set_transform(Vector2(x + i * i * 2.0, y + i * 23.0), a)
			_text(mono, Vector2.ZERO, k, 15, Color(g, g.a * 0.6))
			_text(mono, Vector2(74, 0), str(claims[k]), 15, g)
			i += 1
		draw_.draw_set_transform(Vector2.ZERO)
		# a pennant, because of course there is
		var p := Vector2(x - 20, y - 12)
		draw_.draw_colored_polygon(PackedVector2Array([p, p + Vector2(13, 5), p + Vector2(0, 10)]), g)
		draw_.draw_line(p + Vector2(-1, -2), p + Vector2(-1, 24), g, 1.5)
	# the middle of the view
	if playing and choices.is_empty() and not (reading() and holding.covers(s * 0.5)):
		var c := s * 0.5
		if prompt != "":
			draw_.draw_circle(c, 9.0, Color(Game.CREAM, 0.9), false, 2.0, true)
			_text(bold, c + Vector2(0, 40), prompt, 20, Game.CREAM, true, 6)
		else:
			draw_.draw_circle(c, 2.0, Color(Game.CREAM, 0.55), true, -1.0, true)
	if ring >= 0.0:
		var rc := s * 0.5
		draw_.draw_arc(rc, 26.0, 0, TAU, 48, Color(Game.CREAM, 0.25), 4.0, true)
		draw_.draw_arc(rc, 26.0, -PI * 0.5, -PI * 0.5 + TAU * ring, 48, Game.ORANGE, 4.0, true)
	for i in choices.size():
		if i < choice_rects.size():
			var r := choice_rects[i]
			draw_.draw_rect(r, Color(Game.INK, 0.72))
			draw_.draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Game.ORANGE)
			_text(bold, r.position + Vector2(22, 36), choices[i], 21, Game.CREAM)
			if not Controls.on_phone():
				_text(mono, r.position + Vector2(r.size.x - 26, 35), str(i + 1), 16, Color(Game.CREAM, 0.5))
	if dial >= 0.0:
		_dial(s, mono)
	# the cinema frame
	if _bars > 0.003:
		var h := maxf(0.0, (s.y - s.x / 2.39) * 0.5) * _bars
		draw_.draw_rect(Rect2(0, 0, s.x, h), Color.BLACK)
		draw_.draw_rect(Rect2(0, s.y - h, s.x, h + 1), Color.BLACK)
	if card:
		var a := clampf(card.t / 0.12, 0, 1) * clampf((card.secs - card.t) / 0.5, 0, 1)
		draw_.draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.015, 0.015, a))
		_text(mono, Vector2(s.x * 0.5, s.y * 0.40), card.top, 20, Color(Game.ORANGE, a), true)
		var tf := Game.font("title")
		var fs := 86
		while tf.get_string_size(card.big, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > s.x * 0.86:
			fs -= 4
		_text(tf, Vector2(s.x * 0.5, s.y * 0.40 + fs * 1.15), card.big, fs, Color(Game.CREAM, a), true)
	# what's being said
	if bool(Game.settings.subtitles):
		var ts := float(Game.settings.text_size)
		var y := s.y * (0.985 if reading() else 0.86)
		for i in range(subs.size() - 1, -1, -1):
			y = _line(subs[i], y, ts, s, bold, text, mono)
	if note_t > 0.0:
		var ny := s.y * 0.2
		if reading():
			ny = 30.0
			_plate(text, Vector2(s.x * 0.5, ny), note, 22, clampf(note_t, 0, 1))
		_text(text, Vector2(s.x * 0.5, ny), note, 22, Color(Game.CREAM, clampf(note_t, 0, 1)), true, 6)
	if bool(Game.settings.show_fps):
		_text(mono, Vector2(10, s.y - 10), "%d fps  %d draws  %dk tris" % [Engine.get_frames_per_second(), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)], 14, Game.GREEN)

func _line(l: Dictionary, y: float, ts: float, s: Vector2, bold: Font, text: Font, mono: Font) -> float:
	var fs := int(22 * ts)
	var a := clampf(l.left / 0.35, 0, 1)
	var wide := minf(s.x * 0.58, 860.0)
	var lines := []
	var cur := ""
	for w in String(l.text).split(" "):
		var tst: String = (cur + " " + w).strip_edges()
		if text.get_string_size(tst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > wide:
			lines.append(cur)
			cur = w
		else:
			cur = tst
	lines.append(cur)
	var h := lines.size() * fs * 1.24
	var top := y - h
	if reading():
		# over paper, words need something dark behind them
		var pw := 0.0
		for q in lines:
			pw = maxf(pw, text.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		draw_.draw_rect(Rect2(s.x * 0.5 - pw * 0.5 - 18, top - 22 * ts, pw + 36, h + 28 * ts), Color(Game.INK, 0.86 * a))
	for i in lines.size():
		_text(text, Vector2(s.x * 0.5, top + (i + 0.8) * fs * 1.24), lines[i], fs, Color(1, 0.98, 0.94, a), true, 7)
	var nm: String = l.name
	var ns := int(15 * ts)
	var nx := s.x * 0.5
	_text(bold, Vector2(nx, top - 2), nm, ns, Color(l.color, a), true, 6)
	var nw := bold.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x * 0.5
	# which way it came from
	if l.at != null and player and is_instance_valid(player):
		var p: Vector3 = l.at if l.at is Vector3 else (l.at.global_position if is_instance_valid(l.at) else Vector3.ZERO)
		var d := player.to_local(p)
		var ang := atan2(d.x, -d.z)
		var c := Vector2(nx - nw - 16, top - 2 - ns * 0.35)
		var u := Vector2(sin(ang), -cos(ang))
		draw_.draw_colored_polygon(PackedVector2Array([c + u * 8, c + u.rotated(2.5) * 6, c + u.rotated(-2.5) * 6]), Color(l.color, a))
	if l.click and l.left < 0.75:
		_text(mono, Vector2(nx + nw + 8, top - 2), "[click]", int(13 * ts), Color(Game.CREAM, 0.85 * a), false, 5)
	return top - ns * 1.7

const SLOTS := [[0.045, 0.10], [0.045, 0.155], [0.045, 0.21], [0.045, 0.265], [0.045, 0.32], [0.045, 0.375], [0.045, 0.43], [0.36, 0.065], [0.36, 0.115], [0.58, 0.065], [0.70, 0.175], [0.70, 0.23], [0.70, 0.285], [0.70, 0.34]]

## Fourteen warnings. One of them's real, and it isn't blinking.
func _warn(s: Vector2, mono: Font) -> void:
	for i in mini(warnings.size(), SLOTS.size()):
		var w: Array = warnings[i]
		var on := true if float(w[1]) <= 0.0 else fmod(_t / float(w[1]) + i * 0.37, 1.0) < 0.55
		if not on:
			continue
		var p := Vector2(s.x * SLOTS[i][0], s.y * SLOTS[i][1])
		var c := Color("ffb84a")
		c.a = 0.95 if float(w[1]) <= 0.0 else 0.78
		draw_.draw_colored_polygon(PackedVector2Array([p + Vector2(0, 0), p + Vector2(6, -11), p + Vector2(12, 0)]), c)
		_text(mono, p + Vector2(18, 0), w[0], 15, c, false, 4)

## Everything has a pulse, as far as Reg's concerned. Some of them are nought.
func _beats(s: Vector2, mono: Font) -> void:
	var cam := player.cam
	for v: Array in vitals:
		if v[0] is Node and not is_instance_valid(v[0]):
			continue
		var at: Vector3 = v[0] if v[0] is Vector3 else (v[0] as Node3D).global_position
		at.y += float(v[3]) if v.size() > 3 else 0.0
		var d := cam.global_position.distance_to(at)
		if d > 9.0 or cam.is_position_behind(at):
			continue
		var f := (-cam.global_basis.z).dot((at - cam.global_position).normalized())
		var a := smoothstep(0.62, 0.86, f) * smoothstep(9.0, 6.5, d)
		if a < 0.02:
			continue
		var p := cam.unproject_position(at) * (s / Vector2(cam.get_viewport().get_visible_rect().size))
		var bpm := float(v[2])
		var c := Color(0.62, 0.95, 0.78, a * 0.9) if bpm > 0.0 else Color(0.95, 0.42, 0.32, a * 0.9)
		var pts := PackedVector2Array()
		var beat := fmod(_t * bpm / 60.0, 1.0)
		for i in 25:
			var x := i / 24.0
			var h := 0.0
			if bpm > 0.0:
				var q := (x - beat) * 7.0
				h = exp(-q * q * 9.0) * 11.0 - exp(-(q - 0.5) * (q - 0.5) * 14.0) * 5.0
			pts.append(p + Vector2(-34 + x * 68, -h))
		draw_.draw_polyline(pts, c, 1.8, true)
		_text(mono, p + Vector2(0, 20), "%s  %d" % [v[1], int(bpm)], 15, c, true, 4)

## Kepler's visor doesn't do objectives. It does this.
func _beauty(s: Vector2, mono: Font) -> void:
	var cam := player.cam
	var v := Vector2(cam.get_viewport().get_visible_rect().size)
	for q: Array in lovely:
		if cam.is_position_behind(q[0]):
			continue
		var p := cam.unproject_position(q[0]) * (s / v)
		if not Rect2(Vector2.ZERO, s).grow(-20).has_point(p):
			continue
		var d := (p - s * 0.5).length() / s.y
		var a := 0.42 + 0.5 * smoothstep(0.55, 0.1, d)
		var c := Color(0.80, 0.90, 1.0, a) if not q[1] else Color(0.95, 0.80, 0.62, a * 0.5)
		var r := 15.0 + sin(_t * 1.6 + p.x * 0.01) * 1.5
		for i in 6:
			draw_.draw_arc(p, r, i * TAU / 6.0 + _t * 0.12, i * TAU / 6.0 + 0.62 + _t * 0.12, 8, c, 2.0, true)
		if q[2] > 0.02:
			draw_.draw_arc(p, r + 6.0, -PI * 0.5, -PI * 0.5 + TAU * float(q[2]), 40, Color(1, 1, 1, 0.95), 3.0, true)
		if not q[1]:
			_text(mono, p + Vector2(0, r + 20), "LOVELY", 14, c, true, 4)

## Buttons's display is what the radio's doing. That's the whole of it.
func _wave(s: Vector2, mono: Font) -> void:
	var w := s.x * 0.30
	var x0 := s.x * 0.5 - w * 0.5
	var y := s.y * 0.925
	var n := wave.size()
	var c := Color(0.72, 0.95, 0.80, 0.85)
	for i in n:
		var h := maxf(1.2, wave[i] * 26.0)
		var x := x0 + w * i / float(n - 1)
		draw_.draw_line(Vector2(x, y - h), Vector2(x, y + h), Color(c, (0.25 + 0.6 * float(i) / n) * c.a), 2.2)
	if tread:
		_text(mono, Vector2(x0 - 134, y + 5), "SAND SHIFTING", 14, Color(0.93, 0.66, 0.42, 0.6 + 0.35 * sin(_t * 5.0)), false, 4)
	if wave_live:
		draw_.draw_circle(Vector2(x0 + w + 20, y), 6.0, Color(1.0, 0.24, 0.12, 0.65 + 0.35 * sin(_t * 9.0)), true, -1.0, true)
		_text(mono, Vector2(x0 + w + 34, y + 5), "ON AIR", 14, Color(1.0, 0.55, 0.42, 0.95), false, 4)

## You can feel the whole sentence coming.
func _words(s: Vector2, f: Font) -> void:
	var fs := int(25 * float(Game.settings.text_size))
	var full := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := s.x * 0.5 - full * 0.5
	var y := s.y * (0.47 if words_calm else 0.36)
	var said := int(round(words.length() * clampf(words_k, 0.0, 1.0)))
	var c := Color("f0c98a") if words_calm else Color("f0c98a").lerp(Game.RED, smoothstep(0.6, 1.0, words_k))
	for i in words.length():
		var ch := words[i]
		var j := Vector2.ZERO
		if i < said and not words_calm:
			j = Vector2(sin(_t * 31.0 + i * 1.7), cos(_t * 27.0 + i * 2.3)) * 2.4 * smoothstep(0.35, 1.0, words_k)
		_text(f, Vector2(x, y) + j, ch, fs, Color(c, 0.95) if i < said else Color(1, 1, 1, 0.16), false, 6 if i < said else 0)
		x += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

## A smell, the way a nose sees it: green ribbons, and a few leaves going along with them.
func _smell(s: Vector2) -> void:
	var a := scent_from * s
	var b := Vector2(s.x * 0.5, s.y * 1.02)
	var side := (b - a).orthogonal().normalized()
	for k in 7:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for i in 29:
			var t := i / 28.0
			var q := a.lerp(b, t) + side * ((k - 3) * (14.0 + 34.0 * sin(t * PI)) + sin(t * 9.0 - _t * 2.6 + k * 1.9) * 16.0 * sin(t * PI))
			pts.append(q)
			cols.append(Color(0.60, 0.78, 0.50, scent * 0.34 * sin(t * PI) * (0.55 + 0.45 * sin(t * 7.0 - _t * 3.4 + k))))
		draw_.draw_polyline_colors(pts, cols, 5.0, true)
	for k in 6:
		var t := fmod(_t * 0.30 + k * 0.171, 1.0)
		var q := a.lerp(b, t) + side * sin(t * 8.0 + k * 2.1) * 52.0 * sin(t * PI)
		var u := Vector2.from_angle(_t * 1.3 + k * 1.7)
		var l := u * 13.0
		var h := u.orthogonal() * 4.2
		draw_.draw_colored_polygon(PackedVector2Array([q - l, q - l * 0.2 + h, q + l * 0.4 + h * 0.8, q + l, q + l * 0.4 - h * 0.8, q - l * 0.2 - h]), Color(0.50, 0.66, 0.42, scent * 0.8 * sin(t * PI)))

## What needs doing, in the order it was written down.
func _list(s: Vector2, mono: Font, bold: Font) -> void:
	var x := s.x * 0.045
	var y := s.y * 0.085
	draw_.draw_rect(Rect2(x - 12, y - 20, 236, 14 + list.size() * 24), Color(Game.INK, 0.42))
	draw_.draw_rect(Rect2(x - 12, y - 20, 3, 14 + list.size() * 24), Color(Game.TEAL, 0.9))
	for r: Array in list:
		var done: bool = r[2]
		draw_.draw_rect(Rect2(x, y - 10, 10, 10), Color(Game.CREAM, 0.8), done, -1.0 if done else 1.5)
		_text(mono, Vector2(x + 20, y), r[0], 15, Color(Game.CREAM, 0.45 if done else 0.75))
		_text(bold, Vector2(x + 128, y), str(r[1]), 15, Color(Game.CREAM, 0.45) if done else (Game.RED if r.size() > 3 and r[3] else Game.CREAM))
		y += 24

## The mast's tuning dial: a lit window with a needle in it.
func _dial(s: Vector2, mono: Font) -> void:
	var w := minf(620.0, s.x * 0.5)
	var r := Rect2(s.x * 0.5 - w * 0.5, s.y * 0.60, w, 84)
	draw_.draw_rect(r.grow(8), Color(Game.INK, 0.85))
	draw_.draw_rect(r, Color(0.96, 0.80, 0.50, 0.92))
	for i in 41:
		var x := r.position.x + 20 + (w - 40) * i / 40.0
		draw_.draw_line(Vector2(x, r.position.y + 14), Vector2(x, r.position.y + (38 if i % 5 == 0 else 27)), Color(Game.INK, 0.8), 2.0 if i % 5 == 0 else 1.0)
		if i % 10 == 0:
			_text(mono, Vector2(x, r.position.y + 62), str(88 + i), 17, Color(Game.INK, 0.85), true)
	var nx := r.position.x + 20 + (w - 40) * dial
	draw_.draw_line(Vector2(nx, r.position.y + 4), Vector2(nx, r.end.y - 4), Color("c9301c"), 3.0)
	draw_.draw_rect(Rect2(r.position.x, r.end.y - 5, w * dial_lock, 5), Color("2f7f7a"))
	_text(Game.font("bold"), Vector2(s.x * 0.5, r.position.y - 20), "Turn the dial. Listen for where the static goes quiet.", 18, Game.CREAM, true, 6)
