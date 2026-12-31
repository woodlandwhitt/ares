class_name Passage
extends CanvasLayer
## What you see between one chapter and the next: a line of page 40, the next chapter's name, and dust going by.
## The next place is built behind it, and then it clears, and you're there. Nothing cuts, and nobody goes back to a menu.

const Chapters := preload("res://scripts/ui/chapters.gd")
const NEXT := {"backyard": "opening", "opening": "launch", "launch": "mars", "mars": "wreck", "wreck": "arrival", "arrival": "climb", "climb": "hush", "hush": "bones", "bones": "actual", "actual": "aboard",
	"morning": "road", "road": "street", "street": "bird", "bird": "dream", "dream": "dish", "dish": "lodger", "lodger": "wake", "wake": "sender", "sender": "coast", "coast": "double", "double": "homeward"}
const LAST := {"backyard": 0, "opening": 1, "launch": 3, "mars": 2, "wreck": 4, "arrival": 3, "climb": 5, "hush": 4, "bones": 5, "actual": 6}      # when to start getting the next one ready
# what the light's like where you're going: low, high
const HUES := {"launch": [Color("3a1a12"), Color("0a0c16")], "mars": [Color("6a2c14"), Color("150d0c")], "wreck": [Color("141a2c"), Color("06070d")], "arrival": [Color("5a2a17"), Color("120d10")],
	"climb": [Color("4a2a26"), Color("0d111f")], "hush": [Color("5a3214"), Color("0c0806")], "bones": [Color("3b2414"), Color("0b0a10")], "actual": [Color("7a3f1c"), Color("171122")],
	"road": [Color("7a4420"), Color("1c1518")], "street": [Color("3a1a20"), Color("07131a")], "bird": [Color("0f3a3e"), Color("070a14")], "dream": [Color("3c1c30"), Color("120a1c")],
	"dish": [Color("2a3550"), Color("0a0c18")], "lodger": [Color("4a1418"), Color("0a1212")], "wake": [Color("0c3038"), Color("05080f")], "sender": [Color("7a3a1c"), Color("180e14")],
	"coast": [Color("14505a"), Color("081226")], "double": [Color("2c1430"), Color("05060f")], "homeward": [Color("1c3a6a"), Color("06081a")]}

var face: Control
var on := 0.0                             # how much of it there is
var to := 0.0
var fade_ := 1.2
var showing := ""                         # the chapter that's on its way
var cards: Array = []                     # [top, big, how there it is, how there it should be]
var waiting := false                      # built, and hasn't said it's ready yet
var up_t := 0.0
var _t := 0.0
var head := ""
var note := ""                            # what Zebra wrote about the last one
var _note_a := 0.0
var _dust: Array = []
var _wind: Node
var _want: Array = []                     # still to load
var _asked: Array = []
var _kept: Array = []
var _for := ""
var _old: Array = []

func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	face = Control.new()
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(_paint)
	add_child(face)
	visible = false
	for i in 90:
		_dust.append([randf(), randf(), randf_range(0.3, 1.0), randf() * TAU])

## Start getting a chapter off the disk while there's still time to do it quietly.
func prepare(scene: String) -> void:
	if _for == scene or Game.testing:
		return
	_for = scene
	_old = _kept
	_kept = []
	_asked = []
	_want = []
	var all: Variant = Game.read_json("res://data/needs.json") if FileAccess.file_exists("res://data/needs.json") else {}
	var which := scene if scene != "after" else "after_%s" % Game.progress.done.get("ending", "")
	for p: String in (all as Dictionary).get(which, []):
		_want.append(p)
	_want.append("res://scenes/%s.tscn" % scene)

func ready_() -> bool:
	return _want.is_empty() and _asked.is_empty()

func _load_some() -> void:
	for p: String in _asked.duplicate():
		var s := ResourceLoader.load_threaded_get_status(p)
		if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if s == ResourceLoader.THREAD_LOAD_LOADED:
			_kept.append(ResourceLoader.load_threaded_get(p))
		_asked.erase(p)
	while _asked.size() < 2 and not _want.is_empty():
		var p: String = _want.pop_front()
		if ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			_asked.append(p)

## From here to there. `line` and `word` are as much of page 40 as anybody's got.
## `then` is where things stand, for the chapters that say so.
func cross(scene: String, line := "", word := "", then := "") -> void:
	prepare(scene)
	showing = scene
	_hurry = false
	note = then if then != "" else Game.log_line(scene)
	head = "MISSION LOG" if then != "" else "FROM ZEBRA'S BINDER"
	_note_a = 0.0
	cards.clear()
	visible = true
	on = 1.0
	to = 1.0
	up_t = 0.0
	Game.fade(0.0, 0.0)
	_wind = Sfx.loop("wind", self, -40.0, "Music")
	if _wind:
		create_tween().tween_property(_wind, "volume_db", -23.0, 2.5)
	if word != "":
		cards.append([line, word, 0.0, 1.0])
		Sfx.ui("title_hit", -4.0, 1.0, "Music")
		await _held(4.6)
		cards[-1][3] = 0.0
		await _held(0.9)
	var c: Array = Chapters.card(scene)
	cards.append([c[0], c[1], 0.0, 1.0])
	Sfx.ui("title_hit", -6.0, 0.94, "Music")
	up_t = 0.0 if note == "" else 3.4 - clampf(note.length() / 15.0, 5.0, 9.5)          # long enough to read it
	await _held(1.1)
	var t := 0.0
	while not ready_() and t < 25.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	waiting = true
	Game.checkpoint = 0
	Game.swap("res://scenes/%s.tscn" % scene)
	# if the chapter never says it's ready, or you've been there before and there's nothing to say, it doesn't get to keep you here
	var up := 0.0
	var going := 0.0
	while waiting and showing == scene and up < 14.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		up += dt
		var l := get_tree().current_scene as Level
		going = going + dt if l and l.hud and l.hud.playing and l.player else 0.0
		if going > 0.7:
			break
	if waiting and showing == scene:
		arrive(3.4 if going > 0.0 else 0.0)

var _hurry := false                       # they've read it

func _input(e: InputEvent) -> void:
	if visible and to > 0.0 and (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey) and e.is_pressed() and not e.is_echo():
		_hurry = true

func _held(secs: float) -> void:
	await get_tree().create_timer(secs, true, false, true).timeout

## The new place is standing. Let it be seen.
func arrive(least := 3.4) -> void:
	for i in 6:
		await get_tree().process_frame
	while up_t < least and not (_hurry and up_t > -2.6):
		await get_tree().process_frame
	waiting = false
	showing = ""
	_old = []
	fade_ = 1.7
	to = 0.0
	Game.soft_until = Time.get_ticks_msec() + 2600
	if _wind and is_instance_valid(_wind):
		var w := _wind
		var tw := create_tween()
		tw.tween_property(w, "volume_db", -50.0, 3.0)
		tw.tween_callback(w.queue_free)

func _process(dt: float) -> void:
	if not _want.is_empty() or not _asked.is_empty():
		_load_some()
	if not visible:
		return
	dt = minf(dt, 0.05)
	_t += dt
	up_t += dt
	on = move_toward(on, to, dt / fade_)
	_note_a = move_toward(_note_a, 1.0 if cards.size() > 0 and cards[-1][1] == Chapters.card(showing)[1] and cards[-1][2] > 0.8 else (_note_a if showing == "" else 0.0), dt / 0.9)
	for c: Array in cards:
		c[2] = move_toward(c[2], c[3], dt / 0.7)
	if on <= 0.0:
		visible = false
		cards.clear()
	face.queue_redraw()

func _paint() -> void:
	var s := face.size
	var a := smoothstep(0.0, 1.0, on)
	var h: Array = HUES.get(showing if showing != "" else _for, HUES.mars)
	var hi := Color(h[1], a)
	var lo := Color(h[0], a)
	var hz := s.y * 0.80
	face.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, hz), Vector2(0, hz)]), PackedColorArray([hi, hi, lo, lo]))
	face.draw_polygon(PackedVector2Array([Vector2(0, hz), Vector2(s.x, hz), s, Vector2(0, s.y)]), PackedColorArray([Color(lo.darkened(0.45), a), Color(lo.darkened(0.45), a), Color(0.01, 0.008, 0.008, a), Color(0.01, 0.008, 0.008, a)]))
	for d: Array in _dust:
		var x := fposmod(d[0] + _t * 0.018 * d[2] + sin(_t * 0.3 + d[3]) * 0.004, 1.0)
		var y := fposmod(d[1] + sin(_t * 0.22 + d[3]) * 0.02 - _t * 0.002, 1.0)
		var k: float = d[2]
		face.draw_circle(Vector2(x, y) * s, 0.7 + k * 1.3, Color(1.0, 0.80, 0.60, 0.20 * k * a * (0.6 + 0.4 * sin(_t * 0.9 + d[3]))), true, -1.0, true)
	var mono := Game.font("mono")
	var tf := Game.font("title")
	if note != "" and _note_a > 0.0 and not cards.is_empty():
		var q := smoothstep(0.0, 1.0, _note_a) * a
		var text := Game.font("text")
		var ns := int(21 * clampf(float(Game.settings.text_size), 1.0, 1.5))
		var ls := Fit.lines(text, note, ns, s.x * 0.66)
		var y := s.y * 0.745 - (ls.size() - 1) * ns * 1.3
		face.draw_string(mono, Vector2(s.x * 0.5 - Fit.wide(mono, head, 15) * 0.5, y - ns * 1.35), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Game.ORANGE, q * 0.9))
		for i in ls.size():
			face.draw_string(text, Vector2(s.x * 0.5 - Fit.wide(text, ls[i], ns) * 0.5, y + i * ns * 1.3), ls[i], HORIZONTAL_ALIGNMENT_LEFT, -1, ns, Color(Game.CREAM, q * 0.92))
	for c: Array in cards:
		var q := smoothstep(0.0, 1.0, float(c[2])) * a
		if q <= 0.0:
			continue
		var n := Fit.size(mono, c[0], 20, s.x * 0.82)
		var fs := Fit.size(tf, c[1], 86, s.x * 0.84)
		var up := (1.0 - q) * 10.0
		face.draw_string(mono, Vector2(s.x * 0.5 - Fit.wide(mono, c[0], n) * 0.5, s.y * 0.40 + up), c[0], HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(Game.ORANGE, q))
		face.draw_string(tf, Vector2(s.x * 0.5 - Fit.wide(tf, c[1], fs) * 0.5, s.y * 0.40 + fs * 1.15 + up), c[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Game.CREAM, q))
