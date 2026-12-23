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
	menu.at = Vector2(0.07, 0.50)
	ui.add_child(menu)
	menu.chosen.connect(_chosen)
	_items()
	set_ = Settings.new()
	set_.visible = false
	ui.add_child(set_)
	set_.closed.connect(func():
		set_.visible = false
		menu.visible = true)
	Sfx.loop("music_title", self, -8.0, "Music")
	Sfx.loop("wind", self, -26.0, "World")
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 1.6)

func _items() -> void:
	var p := Game.progress
	menu.items = []
	if int(p.checkpoint) > 0 and p.chapter in ["mars", "deck"]:
		menu.items.append(["Continue", "Chapter 2" if p.chapter == "mars" else "Deck C"])
	menu.items.append(["Chapter 2: That's a Win", "Crash. Get up. Look confident."])
	menu.items.append(["Deck C", "The radio, and what it brings"])
	menu.items.append(["Settings", ""])

func _chosen(i: int) -> void:
	if _leaving:
		return
	var k := i if menu.items[0][0] == "Continue" else i + 1
	match k:
		0:
			_leaving = true
			Game.go("res://scenes/%s.tscn" % Game.progress.chapter, int(Game.progress.checkpoint), 1.0)
		1:
			_leaving = true
			Game.progress.done.erase("cyl")
			Game.go("res://scenes/mars.tscn", 0, 1.0)
		2:
			_leaving = true
			Game.go("res://scenes/deck.tscn", 0, 1.0)
		3:
			menu.visible = false
			set_.visible = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if set_ and set_.visible:
			set_.visible = false
			menu.visible = true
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
	face.draw_string(Game.font("text"), Vector2(s.x * 0.070, s.y * 0.95), "Created by Ian Whittington     WhitCo Productions", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(Game.CREAM, 0.55 * a))
	face.draw_string(Game.font("mono"), Vector2(s.x * 0.90, s.y * 0.95), "build %d" % int(Game.read_json("res://data/build.json").build), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Game.CREAM, 0.4 * a))
