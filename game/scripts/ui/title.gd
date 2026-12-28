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
var _music: Node
var recap: Recap                          # previously, on ARES
var _intro := 0.0
var _page := ""                           # a page of its own, with nobody standing behind the words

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
	Game.sew_up()
	_music = Sfx.loop("music_title", self, -8.0, "Music")
	Sfx.loop("wind", self, -26.0, "World")
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 1.6)

const CHAPTERS := {"backyard": "Past your bedtime", "opening": "The press conference", "launch": "Chapter 1", "mars": "Chapter 2", "wreck": "Chapter 3", "arrival": "Chapter 4", "climb": "Chapter 5", "hush": "Chapter 6", "bones": "Chapter 7", "actual": "Chapter 8", "aboard": "Chapter 8, aboard the ship", "deck": "Deck C"}
const ENDS := {"launch": ["Go for Launch", "Shut the line. Then don't say it."], "goodwill": ["Goodwill Ambassadors", "Do what they asked you to."], "dead": ["Dead Air", "Turn it all off, and stay."], "neighbors": ["Good Neighbors", ""]}
var _listing := false
var _kit: Kit
var _do: Array = []

func _items() -> void:
	menu.chapters = null
	menu.rects = []
	var p := Game.progress
	_listing = false
	_page = ""
	menu.cols = 1
	menu.at = Vector2(0.07, 0.46)
	menu.foot = 62.0                                # who made it goes there
	menu.line = 62.0
	menu.size_ = 34
	menu.items = []
	menu.focus = 0
	_do = []
	var ends: Array = p.get("ends", [])
	var active := String(p.get("walkabout_current", ""))
	if not p.get(active, {}).has("run"):
		active = ""
		for key in ["dream", "bird", "street", "road", "walk"]:
			if p.get(key, {}).has("run"):
				active = key
				break
	if _dream_open() and active in ["","dream"]:
		var nap: Dictionary = p.get("dream",{})
		var action := "Continue" if nap.has("run") else ("Replay" if nap.has("answer") else "Start")
		var detail := "Five More Minutes"
		if nap.has("run"):
			detail = preload("res://scripts/levels/dream.gd").STEPS[int(nap.run.step)]
		elif nap.has("answer"):
			detail = "%d / 3 replies   •   Fewest blinks %d" % [nap.replies.size(),int(nap.best)]
		_add(action+" Chapter 13", detail, func(): _go("dream"))
	elif _bird_open() and active in ["","bird"]:
		var case_: Dictionary = p.get("bird",{})
		var action := "Continue" if case_.has("run") else ("Replay" if case_.has("answer") else "Start")
		var detail := "Pretty Bird"
		if case_.has("run"):
			detail = preload("res://scripts/levels/bird.gd").STEPS[int(case_.run.step)]
		elif case_.has("answer"):
			detail = "%d / 3 replies   •   Best %ds" % [case_.replies.size(),int(case_.best)]
		_add(action+" Chapter 12", detail, func(): _go("bird"))
	elif _street_open() and active in ["", "street"]:
		var town: Dictionary = p.get("street",{})
		var action := "Continue" if town.has("run") else ("Replay" if town.has("answer") else "Start")
		var detail := "Main Street, Mars"
		if town.has("run"):
			detail = "%d / 3 streets lit" % int(town.run.step)
		elif town.has("answer"):
			detail = "%d / 3 replies   •   Best %ds" % [town.replies.size(),int(town.best)]
		_add(action+" Chapter 11", detail, func(): _go("street"))
	elif _road_open() and active in ["","road"]:
		var trip: Dictionary = p.get("road",{})
		var action := "Continue" if trip.has("run") else ("Replay" if trip.has("answer") else "Start")
		var text := "Are We There Yet"
		if trip.has("run"):
			text = "Stop %d of 3" % (int(trip.run.leg)+1)
		elif trip.has("best"):
			text = "Best %d / 15 signals   •   %d / 3 endings" % [int(trip.best), trip.replies.size()]
		_add(action+" Chapter 10", text, func(): _go("road"))
	elif not ends.is_empty():
		var logbook: Dictionary = p.get("walk", {})
		var label := "Continue Chapter 9" if logbook.has("run") else "Start Chapter 9"
		var detail := "Good Morning, Probably"
		if logbook.has("best") and not logbook.has("run"):
			label = "Replay Chapter 9"
			detail = "New route   /   Best %ds   /   Replies %d of 3" % [int(logbook.best), (logbook.replies as Array).size()]
		_add(label, detail, _patrol)
	elif p.chapter in CHAPTERS and (int(p.checkpoint) > 0 or p.chapter != "backyard"):
		_add("Continue", CHAPTERS[p.chapter], func(): _go(p.chapter, int(p.checkpoint), Game.away()))
	var back: Dictionary = p.get("back", {})
	if back.get("chapter", "") in CHAPTERS:
		_add("Go on replaying", CHAPTERS[back.chapter], func(): _go(back.chapter, int(back.checkpoint)))
	if menu.items.is_empty():
		_add("Play the pilot", "From the very beginning", func(): _go("backyard"))
	if Recap.any(p):
		_add("The story so far", "Previously, on ARES", _previously)
	var far := Game.ORDER.find(String(p.chapter))
	if far >= Game.ORDER.find("wreck") or not (p.get("basin", {}) as Dictionary).is_empty() or bool(Game.settings.dev):
		var got: int = (Kit.save().bag as Array).size()
		_add("The Basin", "%d of 32 things found" % got if got > 0 else "Go outside. There's a jetpack", func(): _go("basin"))
	_add("Chapters", "", _chapters)
	if far > 0:
		_add("Patches", "%d of %d" % [Patches.count(), Patches.ALL.size()], _patches)
	if not ends.is_empty():
		_add("Endings", "%d of 4" % ends.size(), _endings)
	_add("Settings", "", func():
		menu.visible = false
		set_.visible = true)
	if menu.items.size() > 6:                          # room for a thumb on every one of them
		menu.at.y = 0.435
		menu.foot = 50.0

func _road_open() -> bool:
	return (Game.progress.get("walk",{}) as Dictionary).has("best") or Patches.have("morning") or Game.progress.has("road")

func _dream_open() -> bool:
	return (Game.progress.get("bird",{}) as Dictionary).has("answer") or Game.progress.has("dream")

func _bird_open() -> bool:
	return (Game.progress.get("street",{}) as Dictionary).has("answer") or Game.progress.has("bird")

func _street_open() -> bool:
	return (Game.progress.get("road",{}) as Dictionary).has("answer") or Game.progress.has("street")

func _patrol() -> void:
	menu.chapters = null
	menu.rects = []
	_listing = true
	_page = "WHO'S ON WATCH?"
	menu.cols = 2
	menu.at = Vector2(0.07, 0.22)
	menu.foot = 44.0
	menu.line = 100.0
	menu.size_ = 34
	menu.items = []
	menu.focus = 0
	_do = []
	var perks := preload("res://scripts/levels/morning.gd").PERKS
	for id: String in perks:
		_add(id.capitalize(), perks[id], _watch.bind(id))
	_add("Back", "Return to the title", _items)

func _watch(id: String) -> void:
	Kit.save().who = id
	_go("morning")

func _patches() -> void:
	menu.visible = false
	_kit = Kit.new()
	_kit.page = 3
	ui.add_child(_kit)
	Sfx.ui("paper", -8.0)
	_kit.closed.connect(func():
		_kit.queue_free()
		_kit = null
		menu.visible = true
		_items())

func _chapters() -> void:
	_listing = true
	_page = "CHAPTERS"
	menu.items = []
	menu.rects = []
	menu.chapters = Menu.Chapters.new()
	_do = []
	var tapes := Game.tapes()
	var scraps: Array = Game.progress.get("scraps",[])
	var gates := {"morning": not (Game.progress.get("ends",[]) as Array).is_empty(), "road": _road_open(), "street": _street_open(), "bird": _bird_open(), "dream": _dream_open()}
	for key: String in Menu.Chapters.BOOK:
		var entry: Array = Menu.Chapters.BOOK[key]
		var locked: bool = not gates.get(key,true) and not Game.settings.dev
		var note: String = "Finish Chapter %d to unlock." % (int(entry[0])-1) if locked else entry[2]
		var tag := "LOCKED" if locked else Menu.Chapters.progress(key,tapes,scraps)
		if key == "deck":
			tag = "BONUS  ·  "+tag
		menu.items.append([entry[1],note,entry[0],tag,locked])
		_do.append(_select_chapter.bind(key,locked))
	_add("Back", "", _items)
	menu.focus = 0

func _select_chapter(key: String, locked: bool) -> void:
	if locked:
		Sfx.ui("knock",-12)
		return
	if key == "morning":
		_patrol()
		return
	var clear := {"mars":"cyl", "wreck":"rooms", "arrival":"visits"}
	if key in clear:
		Game.progress.done.erase(clear[key])
	_go(key)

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

## Twenty seconds of what you did, and then back to the menu, or on with it.
func _previously(then := Callable()) -> void:
	_leaving = true
	menu.visible = false
	await Game.fade(1.0, 0.5)
	if _music and is_instance_valid(_music):
		_music.volume_db = -80.0
	recap = Recap.new()
	add_child(recap)
	Game.fade(0.0, 0.4)
	await recap.over
	if then.is_valid():
		then.call()
		return
	await Game.fade(1.0, 0.4)
	recap.queue_free()
	recap = null
	if _music and is_instance_valid(_music):
		_music.volume_db = -8.0
	menu.visible = true
	_leaving = false
	Game.fade(0.0, 0.6)

func _go(scene: String, cp := 0, remind := false) -> void:
	if remind and Recap.any(Game.progress):
		Game.passage.prepare(scene)
		_previously(func(): Game.go("res://scenes/%s.tscn" % scene, cp, 0.5))
		return
	_leaving = true
	Game.go("res://scenes/%s.tscn" % scene, cp, 1.0)

func _chosen(i: int) -> void:
	if not _leaving and i < _do.size():
		_do[i].call()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not Game.dev.open:
		if recap and is_instance_valid(recap):
			recap.finish()
		elif _kit and is_instance_valid(_kit):
			_kit._close()
		elif set_ and set_.visible:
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
	face.visible = not set_.visible and recap == null and _kit == null
	face.queue_redraw()

func _letters() -> void:
	var s := face.size
	var f := Game.font("title")
	var a := smoothstep(0.1, 0.8, _intro)
	if _page != "":
		face.draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.014, 0.014, 0.80))
		if menu.chapters:
			return
		face.draw_string(f, Vector2(s.x * 0.069, s.y * 0.135), _page, HORIZONTAL_ALIGNMENT_LEFT, -1, int(s.y * 0.075), Game.CREAM)
		face.draw_rect(Rect2(s.x * 0.070, s.y * 0.165, s.x * 0.86, 4), Game.ORANGE)
		return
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
		var fs2 := int(20 * clampf(float(Game.settings.text_size), 1.0, 1.4))
		var ls := Fit.lines(tx, said, fs2, s.x * 0.32)
		var y := s.y * 0.135          # up in the sky, where there's nobody standing
		var b := a * smoothstep(0.6, 1.0, _intro)
		face.draw_string_outline(Game.font("mono"), Vector2(s.x * 0.645, y - 6.0 - fs2), "FROM ZEBRA'S BINDER", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.6 * b))
		face.draw_string(Game.font("mono"), Vector2(s.x * 0.645, y - 6.0 - fs2), "FROM ZEBRA'S BINDER", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Color("ffb27a"), b))
		for i in ls.size():
			face.draw_string_outline(tx, Vector2(s.x * 0.645, y + i * fs2 * 1.35), ls[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, 5, Color(0, 0, 0, 0.5 * b))
			face.draw_string(tx, Vector2(s.x * 0.645, y + i * fs2 * 1.35), ls[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(Game.CREAM, 0.95 * b))
	face.draw_string(Game.font("text"), Vector2(s.x * 0.070, s.y * 0.95), "Created by Ian Whittington     WhitCo Productions", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(Game.CREAM, 0.55 * a))
	face.draw_string(Game.font("mono"), Vector2(s.x * 0.90, s.y * 0.95), "build %d" % int(Game.read_json("res://data/build.json").build), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Game.CREAM, 0.4 * a))
