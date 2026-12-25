extends Node3D
## The title: Mars going blue behind the letters, seven of them standing about in front of it, and one of them walking.

var look: MarsLook
var cam: Camera3D
var ui: CanvasLayer
var menu: Menu
var set_: Settings
var face: Control
var crew: Array[CrewBody] = []
var _t := 0.0
var _leaving := false
var _intro := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	look = MarsLook.new()
	add_child(look)
	look.setup()
	look.set_dusk(0.80)
	cam = Camera3D.new()
	cam.fov = 40
	cam.far = 6000
	add_child(cam)
	cam.current = true
	var base := look.on_ground(-13.0, -146.0)
	var spots := [["ares", 0.3, -4.3, 0.45, "Idle"], ["nibs", -0.95, -3.6, 0.2, "Idle_Talking"], ["zebra", 1.55, -4.9, 0.2, "Idle_Lantern"], ["buttons", 2.35, -3.9, 0.7, "Idle"], ["reg", 3.3, -5.1, 0.35, "Idle_FoldArms"], ["kepler", 4.2, -6.3, 0.35, "Idle"], ["gary", 5.9, -4.6, 0.9, "Walk"]]
	for s: Array in spots:
		var b := CrewBody.make(s[0])
		add_child(b)
		b.position = look.on_ground(base.x + s[1], base.z + s[2])
		b.rotation.y = PI + s[3]
		b.play(s[4], 0.22 if s[0] == "gary" else (1.4 if s[0] == "nibs" else 0.8))
		crew.append(b)
	cam.position = base + Vector3(0.4, 1.25, 1.4)
	ui = CanvasLayer.new()
	add_child(ui)
	face = Control.new()
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(_letters)
	ui.add_child(face)
	menu = Menu.new()
	menu.at = Vector2(0.07, 0.48)
	ui.add_child(menu)
	menu.chosen.connect(_chosen)
	_items()
	set_ = Settings.new()
	set_.visible = false
	set_.speed = true
	ui.add_child(set_)
	set_.closed.connect(func():
		set_.visible = false
		menu.visible = true)
	Sfx.loop("music_title", self, -8.0, "Music")
	Sfx.loop("wind", self, -26.0, "World")
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 1.6)

const CHAPTERS := {"opening": "The press conference", "launch": "Chapter 1", "mars": "Chapter 2", "wreck": "Chapter 3", "arrival": "Chapter 4", "climb": "Chapter 5", "hush": "Chapter 6", "bones": "Chapter 7", "actual": "Chapter 8", "aboard": "Chapter 8, aboard the ship", "deck": "Deck C"}
const ENDS := {"launch": ["Go for Launch", "Shut the line. Then don't say it."], "goodwill": ["Goodwill Ambassadors", "Do what they asked you to."], "dead": ["Dead Air", "Turn it all off, and stay."], "neighbors": ["Good Neighbors", ""]}
var _listing := false
var _do: Array = []

func _items() -> void:
	var p := Game.progress
	_listing = false
	menu.line = 62.0
	menu.size_ = 34
	menu.items = []
	menu.focus = 0
	_do = []
	var ends: Array = p.get("ends", [])
	if not ends.is_empty() and p.chapter == "aboard":
		_add("Choose again", "Three switches, and a door", func(): _go("aboard", 1))
	elif p.chapter in CHAPTERS and (int(p.checkpoint) > 0 or p.chapter != "opening"):
		_add("Continue", CHAPTERS[p.chapter], func(): _go(p.chapter, int(p.checkpoint)))
	var back: Dictionary = p.get("back", {})
	if back.get("chapter", "") in CHAPTERS:
		_add("Go on replaying", CHAPTERS[back.chapter], func(): _go(back.chapter, int(back.checkpoint)))
	_add("Play the pilot", "From the press conference", func(): _go("opening"))
	_add("Chapters", "", _chapters)
	if not ends.is_empty():
		_add("Endings", "%d of 4" % ends.size(), _endings)
	_add("Settings", "", func():
		menu.visible = false
		set_.visible = true)

func _chapters() -> void:
	_listing = true
	menu.line = 35.0
	menu.size_ = 23
	menu.items = []
	_do = []
	_add("Next Question", "Stay awake. You're on television.", func(): _go("opening"))
	_add("1: Go for What Now", "Launch. Leaves. Hour seven.", func(): _go("launch"))
	_add("2: That's a Win", "Crash. Get up. Look confident.", func():
		Game.progress.done.erase("cyl")
		_go("mars"))
	_add("3: Somebody Else's Ship", "Ducts. Dust. A voice.", func():
		Game.progress.done.erase("rooms")
		_go("wreck"))
	_add("4: Open on Arrival", "A box. A letter. Look again.", func():
		Game.progress.done.erase("visits")
		_go("arrival"))
	_add("5: Has Anyone Looked Left", "A ridge, a star, a storm.", func(): _go("climb"))
	_add("6: The Good Kind of Quiet", "One lamp, seven friends, no talking.", func(): _go("hush"))
	_add("7: Interesting Bones", "Wings. Then two hundred and forty feet.", func(): _go("bones"))
	_add("8: Ares Actual", "Power, a crew, and one voice on the radio.", func(): _go("actual"))
	_add("Deck C", "The radio, and what it brings", func(): _go("deck"))
	_add("Back", "", _items)
	menu.focus = 0
	# how many of the first crew's recordings you've stopped for, once there's been one to stop for
	var t := Game.tapes()
	var any := false
	for k: String in t:
		any = any or t[k][0] > 0
	if any:
		for q: Array in [["wreck", 3], ["climb", 5], ["bones", 7], ["actual", 8], ["deck", 9]]:
			var c: Array = t[q[0]].duplicate()
			if q[0] == "actual":
				c = [c[0] + t.aboard[0], c[1] + t.aboard[1]]
			menu.items[q[1]][1] = "%s   Recordings: %d of %d" % [menu.items[q[1]][1], c[0], c[1]]

## The ones you've had, and a word about the ones you haven't.
func _endings() -> void:
	_listing = true
	menu.line = 58.0
	menu.size_ = 27
	menu.items = []
	_do = []
	var ends: Array = Game.progress.get("ends", [])
	var found := 0
	var all := 0
	for c: Array in Game.tapes().values():
		found += c[0]
		all += c[1]
	for k: String in ENDS:
		var why: String = ENDS[k][1]
		if k == "neighbors":
			why = "Everybody home, and every recording heard: %d of %d." % [found, all]
		_add(ENDS[k][0] if k in ends else "?", why, func(): _go("aboard", 1))
	_add("Back", "", _items)
	menu.focus = 0

func _add(a: String, b: String, f: Callable) -> void:
	menu.items.append([a, b])
	_do.append(f)

func _go(scene: String, cp := 0) -> void:
	_leaving = true
	Game.go("res://scenes/%s.tscn" % scene, cp, 1.0)

func _chosen(i: int) -> void:
	if not _leaving and i < _do.size():
		_do[i].call()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if set_ and set_.visible:
			set_.visible = false
			menu.visible = true
		elif _listing:
			_items()
		else:
			get_tree().quit()

func _process(dt: float) -> void:
	_t += dt
	_intro = minf(1.0, _intro + dt / 2.4)
	var b := look.on_ground(-13.0, -146.0) + Vector3(0.4 + sin(_t * 0.05) * 0.35, 1.25 + sin(_t * 0.037) * 0.08, 1.4)
	cam.position = b
	cam.look_at(look.on_ground(-13.0, -146.0) + Vector3(0.55, 1.42, -6.0))
	face.visible = not set_.visible
	face.queue_redraw()

func _letters() -> void:
	var s := face.size
	var f := Game.font("title")
	var a := smoothstep(0.1, 0.8, _intro)
	# a dark side for the words to sit on
	var g := PackedColorArray([Color(0.02, 0.014, 0.014, 0.80), Color(0.02, 0.014, 0.014, 0.0), Color(0.02, 0.014, 0.014, 0.0), Color(0.02, 0.014, 0.014, 0.80)])
	face.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x * 0.62, 0), Vector2(s.x * 0.62, s.y), Vector2(0, s.y)]), g)
	var fs := int(s.y * 0.235)
	face.draw_string(f, Vector2(s.x * 0.066, s.y * 0.315), "ARES", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Game.CREAM, a))
	var w := f.get_string_size("ARES", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	face.draw_rect(Rect2(s.x * 0.070, s.y * 0.345, w * 0.985, 5), Color(Game.ORANGE, a))
	face.draw_string(Game.font("bold"), Vector2(s.x * 0.070, s.y * 0.418), "HOUR SEVEN", HORIZONTAL_ALIGNMENT_LEFT, -1, int(s.y * 0.062), Color(Game.ORANGE, a))
	if _listing:
		return
	var said := Game.log_line("ended" if not (Game.progress.get("ends", []) as Array).is_empty() and Game.progress.done.has("ending") else String(Game.progress.chapter))
	if said != "":
		var tx := Game.font("text")
		var ls := Fit.lines(tx, said, 20, s.x * 0.32)
		var y := s.y * 0.135          # up in the sky, where there's nobody standing
		var b := a * smoothstep(0.6, 1.0, _intro)
		face.draw_string_outline(Game.font("mono"), Vector2(s.x * 0.645, y - 26.0), "FROM ZEBRA'S BINDER", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 6, Color(0, 0, 0, 0.55 * b))
		face.draw_string(Game.font("mono"), Vector2(s.x * 0.645, y - 26.0), "FROM ZEBRA'S BINDER", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Game.ORANGE, 0.95 * b))
		for i in ls.size():
			face.draw_string_outline(tx, Vector2(s.x * 0.645, y + i * 27.0), ls[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, 0.5 * b))
			face.draw_string(tx, Vector2(s.x * 0.645, y + i * 27.0), ls[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(Game.CREAM, 0.95 * b))
	face.draw_string(Game.font("text"), Vector2(s.x * 0.070, s.y * 0.95), "Created by Ian Whittington     WhitCo Productions", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(Game.CREAM, 0.55 * a))
	face.draw_string(Game.font("mono"), Vector2(s.x * 0.90, s.y * 0.95), "build %d" % int(Game.read_json("res://data/build.json").build), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Game.CREAM, 0.4 * a))
