class_name Hud
extends CanvasLayer
## Everything between the player's eyes and the world: the visor and what it claims, subtitles, the radio's choices.
## Ares's visor rounds everything up to good news.

signal picked(i: int)
const Subtitle := preload("res://scripts/ui/subtitle.gd")

var bearing := Vector2.ZERO
var history: Array[String] = []
var playing := false
var player: Player
var touch: TouchControls
var visor: ColorRect
var draw_: Control
var bars := 0.0                          # 0 none, 1 the full cinema frame
var choices: Array = []                  # [text, ...]
var picked_text := ""                     # the one you touched, in its own words
var choice_rects: Array[Rect2] = []
var choice_at := 0.5                       # how far across: to one side when what you're choosing between is in front of you
var display := 1.0                       # how bright the visor's own display is
var claims := {"AIR": "NOMINAL", "SUIT": "NOMINAL", "MORALE": "HIGH"}
var prompt := ""
var low_prompt := false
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
var fuel := -1.0                          # the jetpack: how much push is left
var dial := -1.0                          # 0 to 1 while a radio is being tuned
var dial_lock := 0.0
var _bars := 0.0
var _t := 0.0
var _safe := Rect2()
var _skip_id := ""                        # a line you've heard before, that a tap would end
var _skip_at := Rect2()
var point_at: Variant = null              # somewhere worth going, while somebody's giving you a hand
var point_t := 0.0
var dread := 0.0                          # something's coming: 0 no, 1 it's here
var _low := 9999.0                        # the top of whatever's being said
var _side := 0.0                          # the bottom of the left-hand column
var caps: Array = []                       # sounds, written down: {text, n, left, at}
var _things: Array = []                   # what could be used from about here: [Thing, how near]
var _look_t := 0.0
var _tags: Array[Rect2] = []              # labels already up, so the next one goes beside them

func _ready() -> void:
	layer = 10
	_glass.set_corner_radius_all(10)
	_glass.border_width_left = 3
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
	Voice.skipped.connect(func(id: String): for q in subs: if q.id == id: q.left = minf(q.left, 0.12))
	Voice.shushed.connect(func(id: String): for q in subs: if q.id == id: q.left = minf(q.left, 0.45))
	Sfx.heard.connect(_cap)
	Voice.silenced.connect(func(): for q in subs: q.left = minf(q.left, 0.2))

func _sub(l: Dictionary, id: String, at: Variant) -> void:
	if id in unwritten:
		return
	history.push_front(id)
	if history.size() > 40:
		history.pop_back()
	# A short pause between lines by one actor should not produce two labels.
	for old in subs:
		if old.name==l.name or old.left<=0.7:
			old.left = 0.0
	var secs := Voice.length(id)
	subs.append({"duration":secs, "name": l.name, "color": Game.WHO.get(l.who, Game.CREAM), "text": l.text, "left": secs + 0.7, "at": at, "click": l.click, "suit": l.ch == "suit", "id": id, "again": Voice.again.get(id, false)})
	if subs.size() > 3:
		subs.pop_front()

func _cap(what: String, where: Variant) -> void:
	if where is Vector3 and player and is_instance_valid(player) and player.global_position.distance_to(where) > 26.0:
		return
	for c in caps:
		if c.text == what:                         # still going, or once more
			c.n += 1
			c.left = 2.4
			c.at = where
			return
	caps.append({"text": what, "n": 1, "left": 2.4, "at": where})
	if caps.size() > 2:
		caps.pop_front()

func chapter_title(key: String, secs := 3.6) -> void:
	var c := Passage.Chapters.card(key)
	await title(c[0],c[1],secs)

func title(top: String, big: String, secs := 3.6) -> void:
	if Game.passage.waiting:                   # it's already up
		await Game.passage.arrive(secs)
		return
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
	if _skip_id != "" and choices.is_empty() and _skip_at.grow(26).has_point(p):
		Controls.buzz(10, 0.3)
		Voice.skip(_skip_id)
		_skip_id = ""
		return true
	if choices.is_empty():
		return false
	for i in choice_rects.size():
		if choice_rects[i].grow(8).has_point(p):
			_pick(i)
			return true
	return false

func _pick(i: int) -> void:
	if i < 0 or i >= choices.size():
		return
	picked_text = str(choices[i])
	choices = []
	choice_rects = []
	Controls.buzz(14, 0.4)
	Sfx.ui("tick", -8.0)
	picked.emit(i)

func _layout() -> void:
	choice_rects = []
	var s := draw_.size
	var f := Game.font("bold")
	var h := 56.0
	var w := 330.0
	for c in choices:
		w = maxf(w, Fit.wide(f, str(c), 21) + 70.0)
	w = minf(w, s.x * 0.50)
	var all := choices.size() * (h + 10.0) - 10.0
	var y := clampf(s.y * 0.40, 60.0, maxf(60.0, minf(_low, s.y * 0.92) - all - 16.0))
	for i in choices.size():
		choice_rects.append(Rect2(clampf(s.x * choice_at - w * 0.5, 40.0, s.x - w - 40.0), y + i * (h + 10.0), w, h))

func _process(dt: float) -> void:
	_t += dt
	_bars = lerpf(_bars, bars, 1.0 - exp(-dt * 3.0))
	note_t = maxf(0.0, note_t - dt)
	_note_y = lerpf(_note_y, Game.patch_room(), 1.0 - exp(-dt * 9.0))
	point_t = maxf(0.0, point_t - dt)
	for s in subs.duplicate():
		s.left -= dt
		if s.left <= 0.0:
			subs.erase(s)
	for c in caps.duplicate():
		c.left -= dt
		if c.left <= 0.0:
			caps.erase(c)
	_look_t -= dt
	if _look_t <= 0.0:
		_look_t = 0.2
		_around()
	if card:
		card.t += dt
	if not choices.is_empty():
		for i in choices.size():
			if Controls.tapped("pick%d" % (i + 1)):
				_pick(i)
				break
	var m := visor.material as ShaderMaterial
	if player:
		m.set_shader_parameter("strain", maxf(player.strain, dread))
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

## Every word on the visor goes through here, so none of them can leave the screen.
func _text(f: Font, p: Vector2, s: String, size: int, c: Color, center := false, outline := 0) -> void:
	if s == "" or c.a <= 0.004:
		return
	var by := _at
	size = Fit.size(f, s, size, _safe.size.x)
	var w := Fit.wide(f, s, size)
	if center:
		p.x -= w * 0.5
	p.x = clampf(p.x + by.x, _safe.position.x, maxf(_safe.position.x, _safe.end.x - w)) - by.x
	p.y = clampf(p.y + by.y, _safe.position.y + size * 0.8, _safe.end.y - size * 0.25) - by.y
	Fit.mark(s, Rect2(p + by - Vector2(0, size * 0.76), Vector2(w, size * 0.95)), _safe)
	if outline > 0:
		draw_.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0, 0, 0, c.a * 0.75))
	draw_.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)

var _at := Vector2.ZERO                   # where the pen's been moved to

## A label out in the world finds itself a clear place, or goes without.
func _tag(p: Vector2, half: Vector2, up := true) -> Vector2:
	p.x = clampf(p.x, _safe.position.x + half.x, _safe.end.x - half.x)
	p.y = clampf(p.y, _safe.position.y + half.y, _safe.end.y - half.y)
	for n in 6:
		var r := Rect2(p - half, half * 2.0)
		var hit := false
		for q in _tags:
			if q.intersects(r):
				hit = true
				p.y = (q.position.y - half.y - 1.0) if up else (q.end.y + half.y + 1.0)
				break
		if p.y < _safe.position.y + half.y or p.y > _safe.end.y - half.y:
			return Vector2.INF
		if not hit:
			_tags.append(r)
			return p
	return Vector2.INF

## There's a page in front of you.
func reading() -> bool:
	return holding != null and is_instance_valid(holding) and holding.up > 0.5

var _glass := StyleBoxFlat.new()
var _note_y := 0.0
var _listed := Rect2()                    # where the checklist is

## What's being told: the lines, how big, and how far down. Under a patch, while one's being sewn on.
func _told(s: Vector2, f: Font) -> Array:
	var ns := int(23 * clampf(float(Game.settings.text_size), 1.0, 1.5))
	var lines := Fit.lines(f, note, ns, s.x * 0.50)
	return [lines, ns, maxf(s.y * 0.155, _safe.position.y + ns * 1.6) + _note_y]

func _paint() -> void:
	var s := draw_.size
	var mono := Game.font("mono")
	var bold := Game.font("bold")
	var text := Game.font("text")
	_safe = Fit.safe(draw_)
	_at = Vector2.ZERO
	_tags.clear()
	var bottom := _safe.end.y-4 if reading() else Subtitle.baseline(_safe)
	var column := _safe.size.x*0.64
	if playing and Controls.on_phone():
		for key: String in touch.buttons:
			var b: Array = touch.buttons[key]
			if b[3] and touch._center(key).y>s.y*0.54:
				var edge := absf(touch._center(key).x-_safe.get_center().x)-float(b[2])*float(Game.settings.button_size)-14
				column = minf(column,maxf(340,edge*2))
	_low = bottom
	var showing: Array = []
	if Game.settings.subtitles:
		for i in range(subs.size()-1,-1,-1):
			var l: Dictionary = subs[i]
			if l.left<=0:
				continue
			var layout := Subtitle.wrap(l,_safe,column)
			if showing.size()>0 and (_low-layout.size.y<s.y*0.52 or not choices.is_empty() or reading()):
				break
			showing.append([l,layout,_low])
			_low -= layout.size.y+6
	if not showing.is_empty():
		_tags.append(Rect2(_safe.get_center().x-column*0.5,_low,column,bottom-_low))
	if note_t > 0.0 and note != "":
		var told := _told(s, text)
		_tags.append(Rect2(s.x * 0.23, told[2] - told[1] * 1.12, s.x * 0.54, told[0].size() * told[1] * 1.28 + told[1] * 0.52))
	if display > 0.01 and playing and helmet and not claims.is_empty():
		_tags.append(Rect2(0, 0, s.x * 0.17 + 40.0, _side + 8.0))
	for r in choice_rects:
		_tags.append(r)
	if not choices.is_empty() and not choice_rects.is_empty() and not showing.is_empty() and choice_rects[-1].end.y > _low - 6.0 and choice_rects[0].position.y > 66.0:
		_layout()                                        # somebody's started talking: out of their way
	_side = 0.0
	# what the visor claims
	if playing and not list.is_empty() and not _papered(Vector2(s.x * 0.10, s.y * 0.13)):
		_list(s, mono, bold)
	else:
		_listed = Rect2()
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
	if display > 0.01 and playing and helmet and not claims.is_empty() and not _papered(Vector2(s.x * 0.10, s.y * 0.13)):
		var g := Color(Color("ffc46b"), 0.86 * display)
		var ts := clampf(float(Game.settings.text_size), 1.0, 1.4)
		var n := int(15 * ts)
		var x := maxf(s.x * 0.045, _safe.position.x + 12.0)
		var y := _side + 34.0 if _side > 0.0 else maxf(s.y * 0.105, _safe.position.y + 26.0)      # under the checklist, if there's one
		var keyw := 0.0
		var valw := 0.0
		for k in claims:
			keyw = maxf(keyw, Fit.wide(mono, k, n))
			valw = maxf(valw, Fit.wide(mono, str(claims[k]), n))
		var row := 23.0 * ts
		# something behind it, or it's only readable against the sky
		draw_.draw_rect(Rect2(x - 12, y - 21 * ts, keyw + valw + 44, claims.size() * row + 8), Color(Game.INK, 0.42 * display))
		var i := 0
		for k in claims:
			_text(mono, Vector2(x + 6, y + i * row), k, n, Color(g, g.a * 0.62))
			_text(mono, Vector2(x + 6 + keyw + 16, y + i * row), str(claims[k]), n, g)
			i += 1
		# a pennant, because of course there is
		var p := Vector2(x - 12, y - 21 * ts)
		draw_.draw_line(p, p + Vector2(0, claims.size() * row + 8), g, 2.0)
		draw_.draw_colored_polygon(PackedVector2Array([p, p + Vector2(11, 5), p + Vector2(0, 10)]), g)
		_side = y + claims.size() * row - 8.0
	if not _things.is_empty() and playing and choices.is_empty() and not reading():
		_outline(bold)
	# the middle of the view
	if playing and choices.is_empty() and not (reading() and holding.covers(s * 0.5)):
		var c := s * 0.5
		if prompt!="" and low_prompt:
			var at := c+Vector2(0,s.y*.253)
			var w := Fit.wide(bold,prompt,21)+38.
			draw_.draw_rect(Rect2(at-Vector2(.5*w,23.),Vector2(w,43.)),Color(Game.INK,.82))
			_text(bold,at+Vector2(0,6.),prompt,21,Game.CREAM,true,3)
		elif prompt != "":
			draw_.draw_circle(c, 9.0, Color(Game.CREAM, 0.9), false, 2.0, true)
			_text(bold, c + Vector2(0, 40), prompt, Fit.size(bold, prompt, 20, s.x * 0.5), Game.CREAM, true, 6)
		else:
			draw_.draw_circle(c, 2.0, Color(Game.CREAM, 0.55), true, -1.0, true)
		if player and player.can_evade():
			var ready := player.slip_recovery<=0
			var label := ("JUMP   /   EVADE" if Controls.on_phone() else "SPACE   /   EVADE") if ready else "EVADE   %ds"%ceili(player.slip_recovery)
			_text(mono,c-Vector2(0,46),label,roundi(17*minf(float(Game.settings.text_size),1.5)),Game.ORANGE if ready else Game.CREAM,true,6)
	if playing and not bearing.is_zero_approx() and choices.is_empty() and not reading():
		var a := bearing.angle()
		var c := Game.ORANGE.lerp(Game.RED,bearing.length())
		var radius := s.y*0.153
		draw_.draw_arc(s*0.5,radius,a-0.34,a+0.34,24,Color(Game.INK,0.77),9,true)
		draw_.draw_arc(s*0.5,radius,a-0.33,a+0.33,24,Color(c,0.55+0.45*bearing.length()),5,true)
	if fuel >= 0.0 and playing:
		_bottles(s)
	if ring >= 0.0:
		var rc := s * 0.5
		draw_.draw_arc(rc, 26.0, 0, TAU, 48, Color(Game.CREAM, 0.25), 4.0, true)
		draw_.draw_arc(rc, 26.0, -PI * 0.5, -PI * 0.5 + TAU * ring, 48, Game.ORANGE, 4.0, true)
	for i in choices.size():
		if i < choice_rects.size():
			var r := choice_rects[i]
			draw_.draw_rect(r, Color(Game.INK, 0.72))
			draw_.draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Game.ORANGE)
			_text(bold, r.position + Vector2(22, 36), choices[i], Fit.size(bold, str(choices[i]), 21, r.size.x - 40.0), Game.CREAM)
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
		_text(mono, Vector2(s.x * 0.5, s.y * 0.40), card.top, Fit.size(mono, card.top, 20, s.x * 0.8), Color(Game.ORANGE, a), true)
		var tf := Game.font("title")
		var fs := 86
		fs = Fit.size(tf, card.big, fs, s.x * 0.84)
		_text(tf, Vector2(s.x * 0.5, s.y * 0.40 + fs * 1.15), card.big, fs, Color(Game.CREAM, a), true)
	# what's being said
	_skip_id = ""
	for item: Array in showing:
		_line(item[0],item[1],item[2])
	if not caps.is_empty():
		_captions(s, text)
	if point_t > 0.0 and playing and not reading() and not card:
		_point(s, mono)
	if note_t > 0.0 and note != "":
		var na := clampf(note_t, 0, 1)
		var box := _told(s, text)
		var nl: PackedStringArray = box[0]
		var ns: int = box[1]
		var top: float = box[2]
		if reading():
			top = 30.0
		var wide := 0.0
		for q in nl.size():
			wide = maxf(wide, Fit.wide(text, nl[q], ns))
		# a strip of smoked glass behind it: Mars is bright, and signs have words of their own
		var mid := s.x * 0.5
		var r := Rect2(mid - wide * 0.5 - 26.0, top - ns * 1.12, wide + 52.0, nl.size() * ns * 1.28 + ns * 0.52)
		if playing and not list.is_empty() and r.intersects(_listed):              # over a bit, or down a bit
			if _listed.end.x + 12.0 + r.size.x < _safe.end.x - 70.0:
				mid = _listed.end.x + 12.0 + r.size.x * 0.5
				r.position.x = _listed.end.x + 12.0
			else:
				top += _listed.end.y + 10.0 - r.position.y
				r.position.y = _listed.end.y + 10.0
		_glass.bg_color = Color(0.035, 0.028, 0.03, (0.90 if reading() else 0.66) * na)
		_glass.border_color = Color(Game.ORANGE, 0.75 * na)
		draw_.draw_style_box(_glass, r)
		for q in nl.size():
			_text(text, Vector2(mid, top + q * ns * 1.28), nl[q], ns, Color(Game.CREAM, na), true, 3)
	if bool(Game.settings.show_fps):
		_text(mono, Vector2(10, s.y - 10), "%d fps  %d draws  %dk tris" % [Engine.get_frames_per_second(), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)], 14, Game.GREEN)

func _line(l: Dictionary, layout: Dictionary, y: float) -> void:
	var dir := Vector2.ZERO
	if player and is_instance_valid(player) and (l.at is Vector3 or is_instance_valid(l.at)):
		var d := player.to_local(l.at if l.at is Vector3 else l.at.global_position)
		dir = Vector2(d.x,d.z).normalized()
	var can_skip: bool = l.get("again",false) and l.left>1.1 and playing and not reading() and l==subs[-1]
	var hint := "[click]" if l.click and l.left<0.75 else ("TAP TO SKIP" if can_skip and Controls.on_phone() else "")
	var progress := 1.0-(float(l.left)-0.7)/maxf(0.1,float(l.get("duration",2.4)))
	var box := Subtitle.paint(draw_,_safe,l,layout,y,progress,clampf(l.left/0.35,0,1),dir,hint)
	if can_skip:
		_skip_id = l.id
		_skip_at = box

## Sounds, in square brackets, above whatever's being said, each with an arrow to where it came from.
func _captions(s: Vector2, f: Font) -> void:
	var ts := float(Game.settings.text_size)
	var fs := int(18 * ts)
	var y := _low - 10.0 * ts       # nobody's words are up if subtitles are off
	for i in range(caps.size() - 1, -1, -1):
		var c: Dictionary = caps[i]
		var a := clampf(c.left / 0.4, 0.0, 1.0)
		var w: String = c.text
		if w == "knock":
			w = ", ".join(PackedStringArray(range(mini(c.n, 5)).map(func(_n): return "knock")))
		w = "[ %s ]" % w
		var n := Fit.size(f, w, fs, s.x * 0.5)
		var hw := Fit.wide(f, w, n) * 0.5
		draw_.draw_rect(Rect2(s.x * 0.5 - hw - 34.0 * ts, y - n * 1.05, hw * 2.0 + 46.0 * ts, n * 1.42), Color(Game.INK, 0.62 * a))
		_text(f, Vector2(s.x * 0.5, y), w, n, Color(0.98, 0.90, 0.66, a), true, 4)
		if c.at is Vector3 and player and is_instance_valid(player):
			var d := player.to_local(c.at)
			var ang := atan2(d.x, -d.z)
			var u := Vector2(sin(ang), -cos(ang))
			var p := Vector2(s.x * 0.5 - hw - 18.0 * ts, y - n * 0.35)
			draw_.draw_colored_polygon(PackedVector2Array([p + u * 9.0 * ts, p + u.rotated(2.5) * 7.0 * ts, p + u.rotated(-2.5) * 7.0 * ts]), Color(0.98, 0.90, 0.66, a))
		y -= n * 1.6
	_low = minf(_low, y)

## With "Clear outlines" on: everything here that a tap would do something to, as long as you could see it.
func _around() -> void:
	_things.clear()
	if not bool(Game.settings.outlines) or player == null or not is_instance_valid(player) or not player.is_inside_tree() or not player.free or not playing:
		return
	var e := player.cam.global_position
	var sp := player.get_world_3d().direct_space_state
	for t: Thing in get_tree().get_nodes_in_group("things"):
		if not t.on or not t.is_visible_in_tree():
			continue
		var l := t.global_position.distance_to(e)
		if l > t.reach + 6.0:
			continue
		var q := PhysicsRayQueryParameters3D.create(e, t.global_position, 1)
		q.exclude = [player.get_rid()]
		var hit := sp.intersect_ray(q)
		if hit and (hit.position as Vector3).distance_to(t.global_position) > 0.75:
			continue
		_things.append([t, l])
	_things.sort_custom(func(a, b): return a[1] < b[1])
	_things.resize(mini(_things.size(), 6))

## Black, then white, then the four corners of a box: it shows up on anything, whatever colors you see.
func _outline(bold: Font) -> void:
	var cam := player.cam
	for q: Array in _things:
		if not is_instance_valid(q[0]) or not (q[0] as Thing).on or cam.is_position_behind(q[0].global_position):
			continue
		var t: Thing = q[0]
		var l := t.global_position.distance_to(cam.global_position)
		var c := cam.unproject_position(t.global_position)
		var r := clampf((cam.unproject_position(t.global_position + cam.global_basis.x * 0.24) - c).length(), 16.0, 74.0)
		if not _safe.grow(-r - 4.0).has_point(c):
			continue
		var now := t == player.target
		var m := 0.42 if not now else 0.62
		for pass_: Array in [[Color(0, 0, 0, 0.85), 8.0 if now else 6.0], [Color("ffe14a") if now else Color.WHITE, 4.0 if now else 2.5]]:
			for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p: Vector2 = c + k * r
				draw_.draw_polyline(PackedVector2Array([p - Vector2(k.x * r * m, 0), p, p - Vector2(0, k.y * r * m)]), pass_[0], pass_[1], true)
		if not now and l < t.reach + 2.5:
			var fs := int(15 * clampf(float(Game.settings.text_size), 1.0, 1.4))
			var tp := _tag(c + Vector2(0, -r - fs * 0.8), Vector2(Fit.wide(bold, t.label, fs) * 0.5 + 4.0, fs * 0.6))
			if tp != Vector2.INF:
				_text(bold, tp + Vector2(0, fs * 0.35), t.label, fs, Color(1, 1, 1, 0.95), true, 6)

## A way to go, for a few seconds: a small arrow on the thing, or at the edge of the glass if it's behind you.
func _point(s: Vector2, mono: Font) -> void:
	if point_at == null or player == null or (point_at is Object and not is_instance_valid(point_at)):
		return
	var to: Vector3 = point_at if point_at is Vector3 else (point_at as Node3D).global_position
	var a := clampf(point_t, 0.0, 1.0) * (0.72 + 0.28 * sin(_t * 5.0))
	var cam := player.cam
	var p := cam.unproject_position(to)
	var room := _safe.grow(-46.0)
	var far := cam.global_position.distance_to(to)
	var c := Color(Color("ffc46b"), a)
	if cam.is_position_behind(to) or not room.has_point(p):
		var l := cam.global_transform.affine_inverse() * to
		var u := Vector2(l.x, -l.y * 0.5 if l.z < 0.0 else absf(l.y) * 0.2 + 0.3).normalized()
		if absf(u.x) < 0.2 and l.z > 0.0:
			u = Vector2(signf(l.x) if absf(l.x) > 0.01 else 1.0, 0.1).normalized()
		var m := s * 0.5
		p = m + u * minf((room.size.x * 0.5) / maxf(0.001, absf(u.x)), (room.size.y * 0.5) / maxf(0.001, absf(u.y)))
		draw_.draw_colored_polygon(PackedVector2Array([p + u * 20, p + u.rotated(2.45) * 15, p + u.rotated(-2.45) * 15]), c)
	else:
		p.y -= 14.0 + sin(_t * 4.0) * 4.0
		draw_.draw_colored_polygon(PackedVector2Array([p, p + Vector2(-10, -16), p + Vector2(10, -16)]), c)
		if far > 4.0:
			var tp := _tag(p + Vector2(0, -29), Vector2(26, 9))
			if tp != Vector2.INF and tp.y > p.y - 70.0:
				_text(mono, tp + Vector2(0, 5), "%d m" % int(round(far)), 15, c, true, 5)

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
		var next := 9999.0                       # up to whatever's beside it
		for j in SLOTS.size():
			if j != i and j < warnings.size() and SLOTS[j][0] > SLOTS[i][0] and absf(SLOTS[j][1] - SLOTS[i][1]) * s.y < 18.0:
				next = minf(next, s.x * SLOTS[j][0])
		_text(mono, p + Vector2(18, 0), w[0], Fit.size(mono, str(w[0]), 15, minf(next, s.x * 0.93) - p.x - 34.0), c, false, 4)

## Everything has a pulse, as far as Reg's concerned. Some of them are nought.
func _beats(s: Vector2, mono: Font) -> void:
	var cam := player.cam
	var near := vitals.filter(func(q): return not (q[0] is Object) or is_instance_valid(q[0]))
	var where := func(q: Array) -> float: return cam.global_position.distance_squared_to(q[0] if q[0] is Vector3 else (q[0] as Node3D).global_position)
	near.sort_custom(func(a, b): return where.call(a) < where.call(b))
	for v: Array in near:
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
		var tagged := "%s  %d" % [v[1], int(bpm)]
		p = _tag(p + Vector2(0, 5), Vector2(maxf(37.0, Fit.wide(mono, tagged, 15) * 0.5 + 3.0), 19.0))
		if p == Vector2.INF:
			continue
		p.y -= 5.0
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
		_text(mono, p + Vector2(0, 20), tagged, 15, c, true, 4)

## Two little bottles, side by side, going down.
func _bottles(s: Vector2) -> void:
	var c := Vector2(s.x * 0.5, s.y * 0.5 + 58.0)
	for k in 2:
		var r := Rect2(c + Vector2(-13.0 + k * 15.0, 0), Vector2(11, 38))
		draw_.draw_rect(r, Color(0, 0, 0, 0.35))
		var h := (r.size.y - 4.0) * clampf(fuel, 0.0, 1.0)
		draw_.draw_rect(Rect2(r.position + Vector2(2, r.size.y - 2.0 - h), Vector2(r.size.x - 4.0, h)), Color("ff5a3c") if fuel < 0.25 else Color(Game.CREAM, 0.9))
		draw_.draw_rect(r, Color(Game.CREAM, 0.7), false, 1.5)
		draw_.draw_rect(Rect2(r.position + Vector2(3, -5), Vector2(5, 5)), Color(Game.CREAM, 0.7))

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
			var lp := _tag(p + Vector2(0, r + 15), Vector2(30, 8), false)
			if lp != Vector2.INF:
				_text(mono, lp + Vector2(0, 5), "LOVELY", 14, c, true, 4)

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
		_text(mono, Vector2(x0 - Fit.wide(mono, "SAND SHIFTING", 14) - 16.0, y + 5), "SAND SHIFTING", 14, Color(0.93, 0.66, 0.42, 0.6 + 0.35 * sin(_t * 5.0)), false, 4)
	if wave_live:
		draw_.draw_circle(Vector2(x0 + w + 20, y), 6.0, Color(1.0, 0.24, 0.12, 0.65 + 0.35 * sin(_t * 9.0)), true, -1.0, true)
		_text(mono, Vector2(x0 + w + 34, y + 5), "ON AIR", 14, Color(1.0, 0.55, 0.42, 0.95), false, 4)

## You can feel the whole sentence coming.
func _words(s: Vector2, f: Font) -> void:
	var fs := int(25 * float(Game.settings.text_size))
	var ls := Fit.lines(f, words, fs, s.x * (0.41 if float(Game.settings.text_size) > 1.25 else 0.60))
	var y := s.y * (0.47 if words_calm else 0.36) - (ls.size() - 1) * fs * 0.62
	var said := int(round(words.length() * clampf(words_k, 0.0, 1.0)))
	var c := Color("f0c98a") if words_calm else Color("f0c98a").lerp(Game.RED, smoothstep(0.6, 1.0, words_k))
	var i := 0
	for l in ls:
		var x := s.x * 0.5 - Fit.wide(f, l, fs) * 0.5
		Fit.mark(l, Rect2(x, y - fs * 0.76, Fit.wide(f, l, fs), fs), _safe)
		for q in l.length():
			var ch := l[q]
			var j := Vector2.ZERO
			if i < said and not words_calm:
				j = Vector2(sin(_t * 31.0 + i * 1.7), cos(_t * 27.0 + i * 2.3)) * 2.4 * smoothstep(0.35, 1.0, words_k)
			draw_.draw_string_outline(f, Vector2(x, y) + j, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6 if i < said else 0, Color(0, 0, 0, 0.7))
			draw_.draw_string(f, Vector2(x, y) + j, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(c, 0.95) if i < said else Color(1, 1, 1, 0.16))
			x += Fit.wide(f, ch, fs)
			i += 1
		i += 1                                       # the space it broke at
		y += fs * 1.24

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
## Is somebody holding the binder over this? What's written in it matters more.
func _papered(p: Vector2) -> bool:
	for b: Node in get_tree().get_nodes_in_group("paper"):
		if b.visible and b.covers(p):
			return true
	return false

func _list(s: Vector2, mono: Font, bold: Font) -> void:
	var ts := clampf(float(Game.settings.text_size), 1.0, 1.4)
	var n := int(18 * ts)
	var row := 28.0 * ts
	var x := maxf(s.x * 0.045, _safe.position.x + 12.0)
	var y := maxf(s.y * 0.085, _safe.position.y + 24.0 * ts)
	var keyw := 0.0
	var valw := 0.0
	for r: Array in list:
		keyw = maxf(keyw, Fit.wide(mono, r[0], n))
		valw = maxf(valw, Fit.wide(bold, str(r[1]), n))
	var w := minf(20.0 + keyw + 22.0 + valw + 26.0, s.x * 0.34)
	_listed = Rect2(x - 12, y - 23 * ts, w, 13 * ts + list.size() * row)
	draw_.draw_rect(_listed, Color(Game.INK, 0.62))
	draw_.draw_rect(Rect2(x - 12, y - 23 * ts, 3, 13 * ts + list.size() * row), Color(Game.TEAL, 0.9))
	for r: Array in list:
		var done: bool = r[2]
		draw_.draw_rect(Rect2(x, y - 12 * ts, 11 * ts, 11 * ts), Color(Game.TEAL if done else Game.CREAM, 0.8), done, -1.0 if done else 1.5)
		_text(mono, Vector2(x + 20, y), r[0], n, Color(Game.CREAM, 0.45 if done else 0.75))
		var vx := 20.0 + keyw + 22.0
		_text(bold, Vector2(x + vx, y), str(r[1]), Fit.size(bold, str(r[1]), n, w - vx - 18.0), Color(Game.CREAM, 0.45) if done else (Game.RED if r.size() > 3 and r[3] else Game.CREAM))
		y += row
	_side = y - 8.0 * ts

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
	_text(Game.font("bold"), Vector2(s.x * 0.5, r.position.y - 20), "Turn the dial. Listen for where the static goes quiet.", Fit.size(Game.font("bold"), "Turn the dial. Listen for where the static goes quiet.", 18, s.x * 0.56), Game.CREAM, true, 6)
