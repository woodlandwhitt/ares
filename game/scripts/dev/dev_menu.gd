class_name DevMenu
extends CanvasLayer
## The back room. Everything in the game, on switches. Settings > Developer turns it on; after that there's a small DEV button at the top of the
## screen, or F1. It's in every build, it costs nothing until it's opened, and it keeps a copy of your save from before you touched anything.

const TABS := ["Go", "Me", "World", "Story", "Things", "Sound", "Show", "Picture", "Saves", "Log"]
const Chapters := preload("res://scripts/ui/chapters.gd")
const POINTS := {"backyard":0,"opening":1,"launch":4,"mars":3,"wreck":5,"arrival":4,"climb":6,"hush":5,"bones":5,"actual":6,"aboard":1,"morning":0,"road":0,"street":0,"bird":0,"dream":0,"dish":0,"lodger":0,"wake":0,"sender":0,"coast":0,"double":0,"homeward":0,"deck":3}
const CREW := ["ares", "zebra", "nibs", "kepler", "reg", "buttons", "gary", "cub"]
const FLAGS := {"lost_kepler": "Kepler was lost in the storm", "lost_nibs": "Nibs was lost in the quiet", "lost_reg": "Reg was lost in the roof", "told_door": "Reg told them about the door", "told_odds": "Zebra told Ares the number",
	"bird": "Reg found the bird", "answered": "Somebody answered", "said_night": "Gary said good night", "asked_who": "Asked who", "asked_many": "Asked how many", "asked_why": "Asked why"}
const COUNTS := {"cyl": "Cylinders of oxygen", "rocks": "Rocks Reg picked up", "pretty": "Times the view was mentioned", "awake": "Times Buttons stayed awake", "dozed": "Times Buttons dozed", "bones_told": "How much Ares confessed", "words": "Words said", "visits": "Visits", "rooms": "Rooms"}
const VIEWS := [["Normal", Viewport.DEBUG_DRAW_DISABLED], ["No lighting", Viewport.DEBUG_DRAW_UNSHADED], ["Only lighting", Viewport.DEBUG_DRAW_LIGHTING], ["Overdraw", Viewport.DEBUG_DRAW_OVERDRAW], ["Wireframe", Viewport.DEBUG_DRAW_WIREFRAME], ["Shadow map", Viewport.DEBUG_DRAW_DIRECTIONAL_SHADOW_ATLAS]]

## Everything the engine complains about, kept so it can be read on the phone it happened on.
class Catcher extends Logger:
	var lines: Array[String] = []
	var bad := 0
	var _m := Mutex.new()
	func _put(s: String) -> void:
		_m.lock()
		lines.append(s)
		if lines.size() > 300:
			lines.pop_front()
		_m.unlock()
	func _log_message(message: String, error: bool) -> void:
		_put(("! " if error else "  ") + message.strip_edges())
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, traces: Array[ScriptBacktrace]) -> void:
		bad += 1
		var s := "%s %s  (%s:%d %s)" % [["ERROR", "WARNING", "SCRIPT", "SHADER"][clampi(error_type, 0, 3)], rationale if rationale != "" else code, file.get_file(), line, function]
		for t in traces:
			if t and t.get_frame_count() > 0:
				s += "\n      at %s:%d %s" % [t.get_frame_file(0).get_file(), t.get_frame_line(0), t.get_frame_function(0)]
		_put(s)

static var log_: Catcher

var open := false
var on := {}                               # what's switched on: "stats", "graph", "where", "suits", "things", "shapes", "nohud", "sounds" ...
var time := 1.0
var freed := false                         # the camera's left your head
var _tab := 0
var _root: Control
var _list: VBoxContainer
var _scroll: ScrollContainer
var _tabs: VBoxContainer
var _top: Label
var _face: Control                         # what's drawn over the game while it's shut
var _btn: Button
var _th: Theme
var _cam: Camera3D
var _yaw := 0.0
var _pitch := 0.0
var _was_paused := false
var _mouse := Input.MOUSE_MODE_VISIBLE
var _frames: PackedFloat32Array = []
var _spk: AudioStreamPlayer
var _who := "everyone"
var _find := ""
var _sure := ""
var _cage: Node3D
var _step := 0
var _mine: Array[Node] = []                # suits put there by hand
var _t := 0.0
var _quiet_until := 0.0                    # everything hidden for a moment, for a photograph

static func listen() -> void:
	if log_ == null:
		log_ = Catcher.new()
		OS.add_logger(log_)

func _ready() -> void:
	layer = 96
	process_mode = Node.PROCESS_MODE_ALWAYS
	_face = Control.new()
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_paint)
	add_child(_face)
	_btn = Button.new()
	_btn.text = "DEV"
	_btn.focus_mode = Control.FOCUS_NONE
	_btn.custom_minimum_size = Vector2(76, 40)
	_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_btn.position += Vector2(150, 6)
	_btn.modulate.a = 0.55
	_btn.pressed.connect(show_)
	_btn.theme = _theme()
	add_child(_btn)
	_spk = AudioStreamPlayer.new()
	add_child(_spk)
	Game.settings_changed.connect(_wake)
	_wake()

func _wake() -> void:
	_btn.visible = bool(Game.settings.dev) and bool(Game.settings.dev_button) and not open
	set_process(bool(Game.settings.dev) or not on.is_empty())
	set_physics_process(bool(Game.settings.dev))
	if not bool(Game.settings.dev):
		off()

## Everything back the way it was.
func off() -> void:
	on = {}
	time = 1.0
	_step = 0
	Engine.time_scale = 1.0
	Player.cheat = {"speed": 1.0, "jump": 1.0, "fall": 1.0, "fly": false, "pack": false}
	for k in ["safe", "no_hosts"]:
		if Game.has_meta(k):
			Game.remove_meta(k)
	_free_cam(false)
	_shapes(false)
	if is_inside_tree():
		get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED

func _input(e: InputEvent) -> void:
	if not bool(Game.settings.dev):
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match (e as InputEventKey).physical_keycode:
			KEY_F1:
				get_viewport().set_input_as_handled()
				hide_() if open else show_()
			KEY_F2: _flip("fly")
			KEY_F3: _flip("stats")
			KEY_ESCAPE:
				if open:
					get_viewport().set_input_as_handled()
					hide_()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and open:
		hide_()

func level() -> Node:
	return get_tree().current_scene

func player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

# ---- the window -------------------------------------------------------------------------------------------------------

func _theme() -> Theme:
	if _th:
		return _th
	_th = Theme.new()
	_th.default_font = Game.font("text")
	_th.default_font_size = 21
	for q: Array in [["normal", 0.09, Game.CREAM], ["hover", 0.14, Game.CREAM], ["pressed", 0.0, Game.ORANGE], ["focus", 0.0, Game.CREAM], ["disabled", 0.03, Game.CREAM], ["hover_pressed", 0.0, Game.ORANGE]]:
		var b := StyleBoxFlat.new()
		b.bg_color = Color(Game.CREAM, q[1]) if q[0] != "pressed" and q[0] != "hover_pressed" else Color(Game.ORANGE, 0.85)
		if q[0] == "focus":
			b.draw_center = false
			b.border_color = Color(Game.CREAM, 0.6)
			b.set_border_width_all(2)
		b.set_corner_radius_all(6)
		b.content_margin_left = 14
		b.content_margin_right = 14
		b.content_margin_top = 8
		b.content_margin_bottom = 8
		_th.set_stylebox(q[0], "Button", b)
	var ed := StyleBoxFlat.new()
	ed.bg_color = Color(Game.CREAM, 0.08)
	ed.set_content_margin_all(10)
	_th.set_stylebox("normal", "LineEdit", ed)
	for k in ["font_color", "font_hover_color", "font_focus_color"]:
		_th.set_color(k, "Button", Game.CREAM)
	for k in ["font_pressed_color", "font_hover_pressed_color"]:
		_th.set_color(k, "Button", Game.INK)
	_th.set_color("font_color", "Label", Game.CREAM)
	return _th

func show_() -> void:
	if open or not is_inside_tree():
		return
	open = true
	if not FileAccess.file_exists("user://dev_before.json"):
		_write("user://dev_before.json", Game.progress)
	_was_paused = get_tree().paused
	_mouse = Input.mouse_mode
	get_tree().paused = true
	Controls.release_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_btn.visible = false
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = _theme()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var back := ColorRect.new()
	back.color = Color(0.035, 0.03, 0.032, 0.94)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(back)
	var in_ := Fit.safe(_root)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for q: Array in [["left", maxf(20.0, in_.position.x + 12.0)], ["right", 20.0], ["top", 12.0], ["bottom", 12.0]]:
		m.add_theme_constant_override("margin_" + String(q[0]), int(q[1]))
	_root.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	v.add_child(bar)
	var t := Label.new()
	t.text = "Developer"
	t.add_theme_font_override("font", Game.font("title"))
	t.add_theme_font_size_override("font_size", 32)
	bar.add_child(t)
	_top = Label.new()
	_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.clip_text = true
	_top.add_theme_font_size_override("font_size", 18)
	_top.modulate.a = 0.7
	bar.add_child(_top)
	var x := _button("Back to the game", hide_)
	bar.add_child(x)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	_tabs = VBoxContainer.new()
	_tabs.custom_minimum_size.x = 150
	_tabs.add_theme_constant_override("separation", 6)
	h.add_child(_tabs)
	for i in TABS.size():
		var b := _button(TABS[i], _turn.bind(i), true)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_tabs.add_child(b)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 12
	h.add_child(_scroll)
	_turn(_tab)

func hide_() -> void:
	if not open:
		return
	open = false
	_spk.stop()
	_root.queue_free()
	_root = null
	_list = null
	get_tree().paused = _was_paused
	Input.mouse_mode = _mouse
	Controls.release_all()
	_wake()

func _turn(i: int) -> void:
	_tab = i
	_scroll.scroll_vertical = 0
	_fill()

## Put up the page again, where it was.
func _fill() -> void:
	if not open:
		return
	var at := _scroll.scroll_vertical
	for i in _tabs.get_child_count():
		(_tabs.get_child(i) as Button).set_pressed_no_signal(i == _tab)
	if _list:
		_list.queue_free()
		_scroll.remove_child(_list)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)
	_status()
	call("_p_" + String(TABS[_tab]).to_lower())
	await get_tree().process_frame
	if open and is_instance_valid(_scroll):
		_scroll.scroll_vertical = at

func _status() -> void:
	var l := level()
	var p := player()
	_top.text = "build %s   %s %s   %d fps%s%s" % [_build(), l.get("chapter") if l and l.get("chapter") else (l.name if l else ""), "at %d" % Game.checkpoint, Engine.get_frames_per_second(),
		"   %s" % p.global_position.snapped(Vector3.ONE * 0.1) if p else "", "   %d errors" % log_.bad if log_ and log_.bad > 0 else ""]

static func _build() -> String:
	var d: Variant = Game.read_json("res://data/build.json")
	return str(int(d.build)) if d is Dictionary else "?"

func _button(text: String, fn: Callable, toggle := false) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = toggle
	b.custom_minimum_size.y = 46
	b.mouse_filter = Control.MOUSE_FILTER_PASS          # so a thumb that starts on a button can still scroll
	b.pressed.connect(fn)
	return b

func _head(text: String, note := "") -> void:
	var l := Label.new()
	l.text = text.to_upper() + ("" if note == "" else "   ")
	l.add_theme_font_override("font", Game.font("bold"))
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", Game.ORANGE)
	_list.add_child(l)
	if note != "":
		_note(note)

func _note(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 18)
	l.modulate.a = 0.75
	_list.add_child(l)
	return l

func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	_list.add_child(f)
	return f

## A name on the left, and choices on the right with the one it's on lit up.
func _pick(name_: String, options: Array, now: Variant, fn: Callable) -> void:
	var f := _flow()
	var l := Label.new()
	l.text = name_
	l.custom_minimum_size = Vector2(230, 46)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	f.add_child(l)
	for o: Variant in options:
		var v: Variant = o[1] if o is Array else o
		var b := _button(str(o[0]) if o is Array else ("On" if o is bool and o else ("Off" if o is bool else str(o))), func():
			fn.call(v)
			_fill(), true)
		b.set_pressed_no_signal(str(v) == str(now))
		f.add_child(b)

func _switches(list: Array) -> void:
	var f := _flow()
	for q: Array in list:                                # [words, is it on, what to do]
		var b := _button(q[0], func():
			q[2].call()
			_fill(), true)
		b.set_pressed_no_signal(q[1])
		f.add_child(b)

func _do(list: Array) -> void:
	var f := _flow()
	for q: Array in list:
		f.add_child(_button(q[0], q[1]))

func _say(s: String) -> void:
	_top.text = s

func _flip(k: String) -> void:
	match k:
		"fly": Player.cheat.fly = not Player.cheat.fly
		_:
			if on.has(k): on.erase(k)
			else: on[k] = true
	_wake()

func _meta(k: String) -> void:
	if Game.has_meta(k): Game.remove_meta(k)
	else: Game.set_meta(k, true)

# ---- go ---------------------------------------------------------------------------------------------------------------

func _jump(ch: String, cp: int) -> void:
	hide_()
	get_tree().paused = false
	var d: Dictionary = Game.progress.done
	if cp == 0:
		d.erase({"mars": "cyl", "wreck": "rooms", "arrival": "visits"}.get(ch, ""))
	Game.returning = false
	Game.go("res://scenes/%s.tscn" % ch, cp, 0.3)

func _p_go() -> void:
	_head("Any chapter, from any checkpoint")
	for key: String in POINTS:
		var f := _flow()
		var l := Label.new()
		var entry: Array = Chapters.BOOK.get(key,["08","Aboard the ship"])
		l.text = entry[0]+"  "+entry[1]
		l.custom_minimum_size = Vector2(330, 46)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		f.add_child(l)
		for i in int(POINTS[key]) + 1:
			var b := _button("Start" if i == 0 else str(i), _jump.bind(key, i), true)
			b.custom_minimum_size.x = 60
			b.set_pressed_no_signal(level() and level().get("chapter") == key and Game.checkpoint == i)
			f.add_child(b)
	_head("Everywhere else")
	_do([["The Basin", _jump.bind("basin", 0)], ["Press conference, again", _jump.bind("press", 0)], ["Speed test", _jump.bind("speed", 0)], ["Title", _jump.bind("title", 0)],
		["This checkpoint again", func():
			hide_()
			get_tree().paused = false
			Game.again()]])
	_head("Endings")
	var e := []
	for k: String in ["launch", "goodwill", "dead", "neighbors"]:
		e.append([{"launch": "Go for Launch", "goodwill": "Goodwill Ambassadors", "dead": "Dead Air", "neighbors": "Good Neighbors"}[k], func():
			Game.progress.done.ending = k
			_jump("after", 0)])
	_do(e)
	var p := player()
	if p == null:
		return
	_head("In this place")
	_do([["Where the story wants me", _to_goal], ["The last safe ground", func(): _put(p._safe)], ["Up ten metres", func(): _put(p.global_position + Vector3.UP * 10.0)], ["Turn round", func(): p.yaw += PI]])
	if level().has_method("showpieces"):
		_note("Films and set pieces:")
		_do((level().call("showpieces") as Array).map(func(q: Array): return [q[0], func():
			hide_()
			get_tree().paused = false
			(q[1] as Callable).call()]))
	var near: Array = get_tree().get_nodes_in_group("things").filter(func(t): return is_instance_valid(t) and t is Thing)
	near.sort_custom(func(a, b): return a.global_position.distance_to(p.global_position) < b.global_position.distance_to(p.global_position))
	if not near.is_empty():
		_note("Anything that can be used, nearest first:")
		var f := _flow()
		for t: Thing in near.slice(0, 40):
			f.add_child(_button("%s  %dm%s" % [t.label, int(t.global_position.distance_to(p.global_position)), "" if t.on else " (off)"], func(): _put(t.global_position + (p.global_position - t.global_position).normalized() * Vector3(1, 0, 1) * 1.2 + Vector3.UP * 0.4)))
	if level().get("chapter") == "basin":
		var d: Dictionary = Game.read_json("res://data/basin_things.json")
		_note("Things lying about in the Basin:")
		var f := _flow()
		for q: Dictionary in d.things:
			f.add_child(_button(q.name, func(): _drop(q.x, q.z)))
		for q: Array in d.flags:
			f.add_child(_button("Flag: " + String(q[3]), func(): _drop(q[1], q[2])))
		for q: Array in d.nice:
			f.add_child(_button("View: " + String(q[0]), func(): _drop(q[1], q[2])))
		for q: Array in d.hides:
			f.add_child(_button("Shelter: " + String(q[0]), func(): _drop(q[1], q[2])))

func _put(at: Vector3) -> void:
	var p := player()
	if p == null or not at.is_finite():
		return
	hide_()
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()

## Onto whatever's there, from a long way up.
func _drop(x: float, z: float) -> void:
	var p := player()
	hide_()
	await get_tree().physics_frame
	var r := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x + 1.5, 200, z + 1.5), Vector3(x + 1.5, -60, z + 1.5), 1))
	_put((r.position if r else Vector3(x, p.global_position.y, z)) + Vector3.UP * 0.2)

func _to_goal() -> void:
	var g: Variant = level().goal() if level().has_method("goal") else null
	if g is Node3D:
		g = g.global_position
	if g == null:
		_say("It doesn't want you anywhere in particular.")
		return
	_put(g)

# ---- me ---------------------------------------------------------------------------------------------------------------

func _p_me() -> void:
	var c := Player.cheat
	_head("Cheating")
	_switches([["Can't be caught", Game.has_meta("safe"), _meta.bind("safe")], ["Air never runs out", on.has("air"), _flip.bind("air")], ["Fly through walls", c.fly, _flip.bind("fly")],
		["Jetpack, anywhere", c.pack, func(): c.pack = not c.pack], ["Jetpack never runs dry", on.has("fuel"), _flip.bind("fuel")]])
	if c.fly:
		_note("The stick goes where you're looking. JUMP goes up, and you can walk through anything.")
	_pick("Speed", [["Half", 0.5], ["Normal", 1.0], ["x2", 2.0], ["x4", 4.0], ["x10", 10.0]], c.speed, func(v): c.speed = v)
	_pick("Jump", [["Normal", 1.0], ["x1.5", 1.5], ["x2.5", 2.5], ["x5", 5.0]], c.jump, func(v): c.jump = v)
	_pick("Gravity", [["None", 0.02], ["Moon", 0.44], ["Mars", 1.0], ["Earth", 2.64], ["Jupiter", 6.7]], c.fall, func(v): c.fall = v)
	_head("Camera")
	_switches([["Leave my head", freed, func(): _free_cam(not freed)], ["Hide the visor and words", on.has("nohud"), _flip.bind("nohud")], ["Hide the buttons", on.has("nobuttons"), _flip.bind("nobuttons")]])
	_do([["Hide everything for 6 seconds", func():
		_quiet_until = _t + 6.0
		hide_()], ["Save a picture", _shot]])
	_note("Six seconds with nothing on the screen is for taking your phone's own screenshot. \"Save a picture\" keeps one inside the game's folder, and copies its place.")
	var p := player()
	if p == null:
		return
	_pick("Field of view", [40, 55, 70, 85, 100, 120], int(p.cam.fov), func(v):
		p.cam.fov = v
		p.who.fov = float(v))
	_head("Be somebody else", "Chapters expect a certain somebody. Anything might happen, and nothing's broken for good.")
	var f := _flow()
	for w: String in CREW:
		var b := _button(w.capitalize(), _be.bind(w), true)
		b.set_pressed_no_signal(String(p.who.get("id", "")) == w)
		f.add_child(b)

func _be(w: String) -> void:
	var l := level()
	var p := player()
	var at := p.global_position
	var yaw := p.yaw
	hide_()
	if String(p.who.get("id", "")) == w:
		return
	if l.has_method("_become"):
		l._become(w)
	elif l.has_method("_swap") and l.crew.has(w):
		l._swap(w)
	else:
		p.turn_into(w)
	p = player()
	p.global_position = at + Vector3.UP * 0.1
	p.face(yaw)

func _free_cam(yes: bool) -> void:
	var p := player() if is_inside_tree() else null
	if yes == freed:
		return
	freed = yes
	if yes and p:
		_cam = Camera3D.new()
		_cam.far = 6000.0
		_cam.near = 0.05
		_cam.fov = 70.0
		_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_cam)
		_cam.global_transform = p.cam.global_transform
		_yaw = p.yaw
		_pitch = p.pitch
		_cam.make_current()
		p.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		freed = false
		if is_instance_valid(_cam):
			_cam.queue_free()
		if p:
			p.process_mode = Node.PROCESS_MODE_INHERIT
			p.cam.make_current()

func _shot() -> void:
	hide_()
	_quiet_until = _t + 1.0
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://pictures")
	var f := "user://pictures/ares_%d.png" % int(Time.get_unix_time_from_system())
	get_viewport().get_texture().get_image().save_png(f)
	DisplayServer.clipboard_set(ProjectSettings.globalize_path(f))
	_quiet_until = 0.0

# ---- the world --------------------------------------------------------------------------------------------------------

func _hosts() -> Array:
	return get_tree().get_nodes_in_group("hosts")

func _p_world() -> void:
	_head("Time")
	_pick("How fast it goes", [["Stopped", 0.0], ["x0.1", 0.1], ["x0.25", 0.25], ["x0.5", 0.5], ["Normal", 1.0], ["x2", 2.0], ["x4", 4.0], ["x8", 8.0]], time, func(v):
		time = v
		Engine.time_scale = v if v > 0.0 else 0.0001)
	_do([["One frame", _tick.bind(1)], ["Ten frames", _tick.bind(10)], ["A second", _tick.bind(60)]])
	var l := level()
	_head("Suits", "%d here." % _hosts().size())
	_switches([["Switched off", Game.has_meta("no_hosts"), _meta.bind("no_hosts")], ["Seen through walls", on.has("suits"), _flip.bind("suits")]])
	_do([["Bring the nearest one here", _bring], ["Put a new one in front of me", _suit], ["Take mine away", func():
		for h in _mine:
			if is_instance_valid(h): h.queue_free()
		_mine.clear()
		_fill()], ["Wake them all", func(): _hosts().map(func(h): h.awake = true)], ["Make a noise where I am", _noise]])
	if l and l.get("look") != null:
		_head("Weather")
		if l.look.has_method("set_dusk"):
			_pick("Time of day", [["Noon", 0.0], ["Afternoon", 0.3], ["Late", 0.6], ["Dusk", 0.85], ["Dark", 1.0]], -1, func(v): l.look.set_dusk(v))
		if l.look.has_method("set_night"):
			_do([["Night", func(): l.look.set_night()]])
		if l.look.has_method("set_storm") and player():
			_pick("Storm", [["None", 0.0], ["Some", 0.4], ["All of it", 1.0]], -1, func(v): l.look.set_storm(v, v, player().global_position))
	if l and l.has_method("_dark"):
		_do([["Make it day", func(): l._dark(false)], ["Make it night", func(): l._dark(true)]])
	_head("Light and air")
	var env: Environment = null
	for w: WorldEnvironment in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		env = w.environment
	if env:
		_switches([["Fog", env.fog_enabled, func(): env.fog_enabled = not env.fog_enabled], ["Glow", env.glow_enabled, func(): env.glow_enabled = not env.glow_enabled],
			["Shadows", not on.has("noshadow"), _shadows], ["Dust and sparks", not on.has("nodust"), _dust], ["Only the sky light", on.has("nolamps"), _lamps]])
		_pick("Exposure", [["-2", 0.25], ["-1", 0.5], ["As made", 1.0], ["+1", 2.0], ["+2", 4.0]], -1, func(v):
			if not env.has_meta("was"): env.set_meta("was", env.tonemap_exposure)
			env.tonemap_exposure = float(env.get_meta("was")) * float(v))

func _tick(n: int) -> void:
	hide_()
	get_tree().paused = false
	Engine.time_scale = 1.0
	_step = n

func _bring() -> void:
	var p := player()
	var best: Node3D = null
	for h: Node3D in _hosts():
		if best == null or h.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position):
			best = h
	if best and p:
		best.global_position = p.global_position - p.cam.global_basis.z * Vector3(1, 0, 1) * 4.0
	hide_()

func _suit() -> void:
	var p := player()
	var l := level()
	if p == null or not l.has_method("path") or not l.has_method("open_at"):
		_say("This chapter doesn't know how to walk one about.")
		return
	var h := Host.new()
	h.level = l
	h.id = "dev"
	l.add_child(h)
	h.global_position = p.global_position - p.cam.global_basis.z * Vector3(1, 0, 1) * 4.0
	var b := HostBody.new()
	h.add_child(b)
	h.body = b
	_mine.append(h)
	hide_()

func _noise() -> void:
	var p := player()
	hide_()
	if p:
		Radio.say("a01" if Voice.lines.has("a01") else Voice.lines.keys()[0], p)

func _shadows() -> void:
	_flip("noshadow")
	for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
		if on.has("noshadow"):
			l.set_meta("sh", l.shadow_enabled)
			l.shadow_enabled = false
		elif l.has_meta("sh"):
			l.shadow_enabled = l.get_meta("sh")

func _dust() -> void:
	_flip("nodust")
	for g: GPUParticles3D in get_tree().root.find_children("*", "GPUParticles3D", true, false):
		g.visible = not on.has("nodust")

func _lamps() -> void:
	_flip("nolamps")
	for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
		if not l is DirectionalLight3D:
			l.visible = not on.has("nolamps")

# ---- the story --------------------------------------------------------------------------------------------------------

func _p_story() -> void:
	var d: Dictionary = Game.progress.done
	_head("What happened", "Lit means yes. It takes effect the next time a chapter starts.")
	var sw := []
	for k: String in FLAGS:
		sw.append([FLAGS[k], bool(d.get(k, false)), func(): d[k] = not bool(d.get(k, false))])
	_switches(sw)
	_head("How many")
	for k: String in COUNTS:
		if d.get(k, 0) is float or d.get(k, 0) is int:
			_pick(COUNTS[k], [["-", -1], [str(int(d.get(k, 0))), 0], ["+", 1]], 0, func(v): d[k] = maxi(0, int(d.get(k, 0)) + int(v)))
	_head("How far")
	var p := Game.progress
	_pick("Chapter reached", Game.ORDER.map(func(key): return [Chapters.BOOK.get(key,["08","Aboard the ship"])[1],key]), p.chapter, func(v):
		p.chapter = v
		p.checkpoint = 0
		p.back = {})
	_do([["Unlock everything", func():
		p.chapter = "aboard"
		p.checkpoint = 1
		p.ends = ["launch", "goodwill", "dead", "neighbors"]
		Game.sew_up()
		Game.save()
		_fill()], ["Forget the endings", func():
		p.ends = []
		Game.save()
		_fill()], ["Forget what I've been taught", func():
		p.taught = []
		_fill()]])
	_head("What it's learned to say", "%d lines so far. This is what the suits can say back to you." % (p.heard as Array).size())
	_do([["Read it", func(): _note(", ".join(PackedStringArray((p.heard as Array).slice(-80).map(func(i): return "\"%s\"" % Voice.lines[i].text if Voice.lines.has(i) else str(i)))))], ["Forget it all", func():
		p.heard = []
		_fill()], ["Teach it everything Ares ever said", func():
		for i: String in Voice.lines:
			if Voice.lines[i].who == "ares": Game.heard(i)
		_fill()]])
	_head("Everything else that's written down")
	for k: String in d:
		if not FLAGS.has(k) and not COUNTS.has(k):
			var f := _flow()
			var l := Label.new()
			l.text = "%s = %s" % [k, str(d[k]).left(60)]
			l.custom_minimum_size = Vector2(520, 46)
			l.clip_text = true
			f.add_child(l)
			if d[k] is bool:
				f.add_child(_button("Flip", func():
					d[k] = not d[k]
					_fill()))
			f.add_child(_button("Rub out", func():
				d.erase(k)
				_fill()))

# ---- things -----------------------------------------------------------------------------------------------------------

func _p_things() -> void:
	var b := Kit.save()
	var data: Dictionary = Game.read_json("res://data/basin_things.json")
	_head("The bag", "%d of %d things, %d leaves, %d crates, %d flags" % [b.bag.size(), data.things.size(), b.leaves.size(), b.crates.size(), b.flags.size()])
	var after := func():
		Game.save()
		if level() and level().has_method("refit"): level().refit()
		_fill()
	_do([["Everything", func():
		b.bag = data.things.map(func(t): return t.id)
		b.leaves = range(data.leaves.size())
		b.crates = range(data.crates.size())
		for k: String in Kit.PARTS: b.parts[k] = 99
		after.call()], ["99 of every part", func():
		for k: String in Kit.PARTS: b.parts[k] = 99
		after.call()], ["Jetpack all the way up", func():
		for q: Array in Kit.FITS: b.fits[q[0]] = 3
		after.call()], ["Every job done", func():
		b.done = Kit.JOBS.keys()
		b.nice = data.nice.map(func(q): return q[0])
		b.signs = range(data.signs.size())
		b.flags = data.flags.map(func(q): return q[0])
		b.hides = data.hides.map(func(q): return q[0])
		after.call()], ["Empty it all out", func():
		Game.progress.basin = {}
		after.call()]])
	_note("The Basin reads this when it starts. If you're standing in it, start it again from Go.")
	var sw := []
	for t: Dictionary in data.things:
		sw.append([t.name, t.id in b.bag, func():
			if t.id in b.bag: b.bag.erase(t.id)
			else: b.bag.append(t.id)])
	_switches(sw)
	var have: Array = Game.progress.get_or_add("patches", [])
	_head("Patches", "%d of %d" % [have.size(), Patches.ALL.size()])
	_do([["Sew on all of them", func():
		Game.progress.patches = Patches.ALL.keys()
		_fill()], ["Unpick all of them", func():
		Game.progress.patches = []
		_fill()], ["Show me the card", func():
		hide_()
		Game.patched(Patches.ALL.keys().pick_random())]])
	sw = []
	for k: String in Patches.ALL:
		sw.append([Patches.ALL[k][0], k in have, func():
			if k in have: have.erase(k)
			else: have.append(k)])
	_switches(sw)

# ---- sound ------------------------------------------------------------------------------------------------------------

func _play(s: AudioStream, bus: String) -> void:
	_spk.stop()
	_spk.stream = s
	_spk.bus = bus
	_spk.play()

func _p_sound() -> void:
	_head("Hear anything")
	_do([["Stop", _spk.stop]])
	_switches([["Words", not on.has("s_fx") and not on.has("s_music"), func():
		on.erase("s_fx")
		on.erase("s_music")], ["Sounds", on.has("s_fx"), func():
		on.erase("s_music")
		on["s_fx"] = true], ["Music", on.has("s_music"), func():
		on.erase("s_fx")
		on["s_music"] = true]])
	var ed := LineEdit.new()
	ed.placeholder_text = "Find"
	ed.text = _find
	ed.custom_minimum_size.y = 46
	ed.text_submitted.connect(func(s):
		_find = s
		_fill())
	_list.add_child(ed)
	var f: HFlowContainer
	if on.has("s_fx") or on.has("s_music"):
		f = _flow()
		var seen := {}
		for n: String in ResourceLoader.list_directory("res://audio"):
			var k := n.trim_suffix(".import").trim_suffix(".ogg")
			if seen.has(k) or k.begins_with("music") != on.has("s_music") or (_find != "" and not k.contains(_find.to_lower())):
				continue
			seen[k] = true
			f.add_child(_button(k.replace("_", " "), func(): _play(Sfx.get_stream(k), "Music" if on.has("s_music") else "Suit")))
		return
	var whos := {"everyone": 0}
	for i: String in Voice.lines:
		whos[Voice.lines[i].who] = int(whos.get(Voice.lines[i].who, 0)) + 1
	_pick("Who", whos.keys().map(func(w): return [String(w).replace("_", " "), w]), _who, func(v): _who = v)
	var n := 0
	for i: String in Voice.lines:
		var q: Dictionary = Voice.lines[i]
		if (_who != "everyone" and q.who != _who) or (_find != "" and not String(q.text).to_lower().contains(_find.to_lower()) and i != _find):
			continue
		n += 1
		if n > 90:
			continue
		var b := _button("%s   %s: %s" % [i, String(q.who).replace("_", " "), q.text], func(): _play(Voice.stream(i), {"suit": "Suit", "crew": "Radio"}.get(q.ch, "Ship")))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.clip_text = true
		_list.add_child(b)
	_note("%d lines%s" % [n, ". Showing the first 90: type something in Find to narrow it down." if n > 90 else "."])

# ---- show -------------------------------------------------------------------------------------------------------------

func _p_show() -> void:
	_head("Over the game, while you play")
	_switches([["Speed and memory", on.has("stats"), _flip.bind("stats")], ["Frame graph", on.has("graph"), _flip.bind("graph")], ["Where I am", on.has("where"), _flip.bind("where")], ["Suits", on.has("suits"), _flip.bind("suits")],
		["Things to use", on.has("things"), _flip.bind("things")], ["Where the story wants me", on.has("goal"), _flip.bind("goal")], ["Who's on the radio", on.has("radio"), _flip.bind("radio")], ["Thumbs", on.has("thumbs"), _flip.bind("thumbs")]])
	_head("Walls and floors", "The shapes you actually bump into, within 40 metres of you.")
	_switches([["Show them", on.has("shapes"), func():
		_flip("shapes")
		_shapes(on.has("shapes"))]])
	_head("How it's drawn")
	_pick("View", VIEWS, get_viewport().debug_draw, func(v):
		if v == Viewport.DEBUG_DRAW_WIREFRAME:
			RenderingServer.set_debug_generate_wireframes(true)
			_say("Wireframe: start this checkpoint again to see all of it.")
		get_viewport().debug_draw = v)
	_head("Words")
	_pick("Text size", [["100%", 1.0], ["125%", 1.25], ["150%", 1.5], ["200%", 2.0]], Game.settings.text_size, func(v): Game.set_setting("text_size", v))
	_switches([["Subtitles", Game.settings.subtitles, func(): Game.set_setting("subtitles", not Game.settings.subtitles)], ["Sound captions", Game.settings.captions, func(): Game.set_setting("captions", not Game.settings.captions)]])

func _shapes(yes: bool) -> void:
	if is_instance_valid(_cage):
		_cage.queue_free()
	_cage = null
	var p := player() if is_inside_tree() else null
	if not yes or p == null:
		return
	_cage = Node3D.new()
	level().add_child(_cage)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.3, 1.0, 0.6, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for c: CollisionShape3D in level().find_children("*", "CollisionShape3D", true, false):
		if c.disabled or c.shape == null or (c.global_position.distance_to(p.global_position) > 40.0 and not c.shape is ConcavePolygonShape3D and not c.shape is HeightMapShape3D):
			continue
		var i := MeshInstance3D.new()
		i.mesh = c.shape.get_debug_mesh()
		i.material_override = m
		_cage.add_child(i)
		i.global_transform = c.global_transform

# ---- the picture ------------------------------------------------------------------------------------------------------

func _p_picture() -> void:
	var vp := get_viewport()
	_head("Quality")
	_pick("Preset", [["Low", 0], ["Medium", 1], ["High", 2]], Game.settings.quality, func(v): Game.set_setting("quality", v))
	_note("Anything below this lasts until the preset changes, or the game restarts.")
	_pick("Sharpness", [["40%", 0.4], ["50%", 0.5], ["65%", 0.65], ["75%", 0.75], ["88%", 0.88], ["100%", 1.0]], snappedf(vp.scaling_3d_scale, 0.01), func(v):
		vp.scaling_3d_scale = v
		Game._cap = v)
	_pick("Smooth edges", [["Off", 0], ["x2", 1], ["x4", 2], ["x8", 3]], vp.msaa_3d, func(v): vp.msaa_3d = v)
	_pick("Shadow size", [512, 1024, 2560, 4096], -1, func(v): RenderingServer.directional_shadow_atlas_set_size(v, true))
	_pick("Detail far off", [["Everything", 0.0], ["Fine", 1.0], ["Normal", 2.5], ["Rough", 6.0], ["Awful", 20.0]], vp.mesh_lod_threshold, func(v): vp.mesh_lod_threshold = v)
	_pick("Frames a second", [["30", 30], ["60", 60], ["90", 90], ["120", 120], ["No limit", 0]], Engine.max_fps, func(v): Engine.max_fps = v)
	_pick("Fur", [["Off", false], ["On", true]], Game.settings.get("fur", true), func(v): Game.settings.fur = v)
	_do([["Run the speed test", _jump.bind("speed", 0)]])
	_head("This device")
	_note(_device())

static func _device() -> String:
	var mem := OS.get_memory_info()
	return "%s, %s %s\n%s, %s\nScreen %s at %d Hz, %d dpi   Memory %d MB, %d free\nGodot %s   Drawing with %s" % [OS.get_model_name(), OS.get_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(),
		DisplayServer.screen_get_size(), int(DisplayServer.screen_get_refresh_rate()), DisplayServer.screen_get_dpi(), int(mem.physical) / 1048576, int(mem.available) / 1048576, Engine.get_version_info().string, RenderingServer.get_current_rendering_method()]

# ---- saves ------------------------------------------------------------------------------------------------------------

func _write(p: String, d: Dictionary) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

func _read(p: String) -> bool:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else JSON.parse_string(p)
	if not j is Dictionary or not (j as Dictionary).has("chapter"):
		_say("That isn't a save.")
		return false
	Game.progress = j
	Game.save()
	return true

func _sure_of(what: String, fn: Callable) -> Array:
	return ["%s?  Tap again" % what if _sure == what else what, func():
		if _sure == what:
			_sure = ""
			fn.call()
		else:
			_sure = what
		_fill()]

func _p_saves() -> void:
	_head("Before you touched anything", "A copy was made the first time you opened this menu.")
	_do([_sure_of("Put my save back how it was", func(): _read("user://dev_before.json")), ["Make that copy again, now", func():
		_write("user://dev_before.json", Game.progress)
		_say("Copied.")]])
	_head("Five places to keep one")
	for i in range(1, 6):
		var p := "user://dev_slot_%d.json" % i
		var there := FileAccess.file_exists(p)
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if there else null
		var f := _flow()
		var l := Label.new()
		l.text = "%d   %s" % [i, "%s, at %d" % [j.chapter, int(j.checkpoint)] if j is Dictionary else "empty"]
		l.custom_minimum_size = Vector2(300, 46)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		f.add_child(l)
		f.add_child(_button("Keep this one here", func():
			_write(p, Game.progress)
			_fill()))
		if there:
			f.add_child(_button("Use it", func():
				if _read(p): _jump("title", 0)))
	_head("As words", "To send somebody, or bring back.")
	_do([["Copy my save", func():
		DisplayServer.clipboard_set(JSON.stringify(Game.progress))
		_say("Copied. Paste it anywhere.")], _sure_of("Paste one in", func(): _read(DisplayServer.clipboard_get()))])
	_head("Start again")
	_do([_sure_of("Rub out the whole save", func():
		Game.progress = {"chapter": "", "checkpoint": 0, "done": {}, "heard": [], "bones": 0, "back": {}, "at": int(Time.get_unix_time_from_system())}
		Game.save()
		_jump("title", 0)), _sure_of("All settings back to normal", func():
		DirAccess.remove_absolute("user://settings.cfg")
		_say("They'll be back to normal next time the game starts."))])
	_do([["Switch all of this off", func():
		off()
		_say("Everything's back to normal.")]])

# ---- the log ----------------------------------------------------------------------------------------------------------

func report() -> String:
	var l := level()
	var p := player()
	var s := "ARES build %s\n%s\n\n" % [_build(), _device()]
	s += "%s at %d%s\n" % [l.get("chapter") if l and l.get("chapter") else (l.name if l else "-"), Game.checkpoint, "  stage %s" % str(l.get("stage")) if l and l.get("stage") != null else ""]
	if p:
		s += "%s at %s, looking %d degrees, %s\n" % [p.who.get("id", ""), p.global_position.snapped(Vector3.ONE * 0.01), int(rad_to_deg(p.yaw)), p.underfoot()]
	s += _numbers() + "\nSettings %s\nStory %s\nCheats %s %s x%s\n\n" % [JSON.stringify(Game.settings), JSON.stringify(Game.progress.done), JSON.stringify(Player.cheat), ",".join(PackedStringArray(on.keys())), str(time)]
	return s + "\n".join(log_.lines.slice(-120) if log_ else [])

func _numbers() -> String:
	var worst := 0.0
	for f in _frames:
		worst = maxf(worst, f)
	return "%d fps, slowest frame %.0f ms, sharpness %d%%\n%d draws, %dk triangles, %d objects\n%d MB picture, %d MB memory, %d nodes" % [Engine.get_frames_per_second(), worst * 1000.0, int(get_viewport().scaling_3d_scale * 100.0),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]

func _p_log() -> void:
	_head("If something's gone wrong", "This copies the build, the phone, where you're standing, your settings and everything below. Paste it to Claude.")
	_do([["Copy a report", func():
		DisplayServer.clipboard_set(report())
		_say("Copied. Paste it to Claude.")], ["Rub this out", func():
		log_.lines.clear()
		log_.bad = 0
		_fill()]])
	_note(_numbers())
	_head("What the game's been muttering")
	var t := _note("\n".join(log_.lines.slice(-90)) if log_ and not log_.lines.is_empty() else "Nothing. It's fine.")
	t.add_theme_font_override("font", Game.font("mono"))
	t.add_theme_font_size_override("font_size", 15)

# ---- all the time -----------------------------------------------------------------------------------------------------

func _physics_process(_dt: float) -> void:
	var p := player()
	if p == null or open:
		return
	if on.has("air"):
		p.air = 1.0
	if on.has("fuel"):
		p.fuel = 1.0

func _process(dt: float) -> void:
	_t += dt / maxf(Engine.time_scale, 0.0001)
	if open:
		return
	var real := dt / maxf(Engine.time_scale, 0.0001)
	_frames.append(real)
	if _frames.size() > 180:
		_frames = _frames.slice(_frames.size() - 180)
	if _step > 0:
		_step -= 1
		if _step == 0:
			show_()
			return
	elif time != 1.0:
		Engine.time_scale = time if time > 0.0 else 0.0001
	var quiet := _t < _quiet_until
	_btn.visible = bool(Game.settings.dev) and bool(Game.settings.dev_button) and not quiet
	_face.visible = not quiet
	var l := level()
	var h: Hud = l.get("hud") if l and l.get("hud") is Hud else null
	if h:
		h.visor.modulate.a = 0.0 if on.has("nohud") or quiet or freed else 1.0
		h.draw_.modulate.a = 0.0 if on.has("nohud") or quiet else 1.0
		h.touch.modulate.a = 0.0 if on.has("nobuttons") or quiet else 1.0
	if freed:
		if not is_instance_valid(_cam) or player() == null:
			_free_cam(false)
			return
		var k := Controls.look(real)
		_yaw -= k.x
		_pitch = clampf(_pitch - k.y, -1.55, 1.55)
		_cam.global_basis = Basis.from_euler(Vector3(_pitch, _yaw, 0))
		var m := Controls.move()
		var s := 5.0 * float(Player.cheat.speed) * (4.0 if Controls.held("run") else 1.0) * real
		_cam.global_position += (-_cam.global_basis.z * m.y + _cam.global_basis.x * m.x + Vector3.UP * (float(Controls.held("jump")) - float(Controls.held("ability")))) * s
		if not _cam.current:
			_cam.make_current()
	if not on.is_empty():
		_face.queue_redraw()

func _words(at: Vector2, s: String, c := Game.CREAM, n := 16) -> void:
	var f := Game.font("mono")
	for q in s.split("\n"):
		_face.draw_string_outline(f, at, q, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 5, Color(0, 0, 0, 0.8))
		_face.draw_string(f, at, q, HORIZONTAL_ALIGNMENT_LEFT, -1, n, c)
		at.y += n * 1.3

func _tag(at: Vector3, s: String, c: Color) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and not cam.is_position_behind(at):
		var p := cam.unproject_position(at)
		_face.draw_circle(p, 4.0, c)
		_words(p + Vector2(8, 5), s, c, 14)

func _paint() -> void:
	var s := _face.size
	var y := 90.0
	if on.has("stats"):
		_words(Vector2(20, y), _numbers())
		y += 70.0
	var p := player()
	if on.has("where") and p:
		_words(Vector2(20, y), "%s  %s  %d deg\n%s  %.1f m/s  %s%s" % [p.who.get("id", ""), p.global_position.snapped(Vector3.ONE * 0.01), int(rad_to_deg(wrapf(p.yaw, -PI, PI))), p.underfoot(), Vector2(p.velocity.x, p.velocity.z).length(), "standing" if p.is_on_floor() else "falling",
			"  stage %s" % str(level().get("stage")) if level().get("stage") != null else ""])
		y += 48.0
	if on.has("graph"):
		var r := Rect2(20, y, 360, 90)
		_face.draw_rect(r, Color(0, 0, 0, 0.5))
		for i in _frames.size():
			var h := clampf(_frames[i] / 0.05, 0.0, 1.0) * r.size.y
			_face.draw_rect(Rect2(r.position.x + i * 2.0, r.end.y - h, 2.0, h), Game.GREEN if _frames[i] < 0.0175 else (Game.ORANGE if _frames[i] < 0.034 else Game.RED))
		for q: Array in [[0.01667, "60"], [0.0333, "30"]]:
			var ly := r.end.y - float(q[0]) / 0.05 * r.size.y
			_face.draw_line(Vector2(r.position.x, ly), Vector2(r.end.x, ly), Color(1, 1, 1, 0.4))
			_words(Vector2(r.end.x + 4, ly + 5), q[1], Game.CREAM, 13)
		y += 110.0
	if on.has("radio"):
		_words(Vector2(20, y), "Somebody's talking" if Radio.busy() else "Quiet", Game.LISTENING if Radio.busy() else Game.CREAM)
	if on.has("suits") and p:
		for h: Host in _hosts():
			_tag(h.global_position + Vector3.UP * 1.9, "%s %dm %s" % [h.id, int(h.global_position.distance_to(p.global_position)), "walking" if h.walking else ("still" if h.awake else "asleep")], Game.RED if h.walking else Game.LISTENING)
	if on.has("things") and p:
		for t: Thing in get_tree().get_nodes_in_group("things"):
			if t.global_position.distance_to(p.global_position) < 40.0:
				_tag(t.global_position, t.label, Game.CREAM if t.on else Color(Game.CREAM, 0.4))
	if on.has("goal") and level().has_method("goal"):
		var g: Variant = level().goal()
		if g is Node3D and is_instance_valid(g):
			g = g.global_position
		if g is Vector3:
			_tag(g, "here", Game.GREEN)
	if on.has("thumbs"):
		var m := Controls.move()
		_face.draw_circle(Vector2(s.x * 0.5, s.y - 70), 40, Color(1, 1, 1, 0.3), false, 2.0)
		_face.draw_circle(Vector2(s.x * 0.5, s.y - 70) + Vector2(m.x, -m.y) * 40.0, 8, Game.ORANGE)
