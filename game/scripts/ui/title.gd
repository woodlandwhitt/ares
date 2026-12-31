extends Node3D
## Three silhouettes at blue hour. Keep their eyelines on the clear side of the title.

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
var _wind: Node
var recap: Recap                          # previously, on ARES
var _binder := ""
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
	var spots := [["ares",0.0,-3.75,-0.44],["nibs",-0.63,-3.18,0.45],["kepler",1.86,-6.1,-0.88]]
	for s: Array in spots:
		var actor := CrewBody.make(s[0])
		add_child(actor)
		actor.position = look.on_ground(base.x+s[1],base.z+s[2])
		actor.rotation.y = PI+s[3]
		actor.play("Idle",0.79)
		crew.append(actor)
	crew[0].reflector = crew[1]
	crew[1].reflector = crew[0]
	crew[2].reflector = crew[0]
	crew[0].gaze = cam
	crew[1].gaze = crew[0].position+Vector3.UP*1.65
	crew[2].gaze = base + Vector3(-5,3,3)
	var key := OmniLight3D.new()
	key.light_color = Color("ffbd86")
	key.light_energy = 3.7
	key.omni_range = 5.6
	key.position = base+Vector3(-1.68,1.9,-2.0)
	add_child(key)
	_frame()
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
	_wind = Sfx.loop("wind", self, -26.0, "World")
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 1.6)

const CHAPTERS := {"backyard": "Past your bedtime", "opening": "The press conference", "launch": "Chapter 1", "mars": "Chapter 2", "wreck": "Chapter 3", "arrival": "Chapter 4", "climb": "Chapter 5", "hush": "Chapter 6", "bones": "Chapter 7", "actual": "Chapter 8", "aboard": "Chapter 8, aboard the ship", "deck": "Deck C"}
const ENDS := {"launch": ["Go for Launch", "Shut the line. Then don't say it."], "goodwill": ["Goodwill Ambassadors", "Do what they asked you to."], "dead": ["Dead Air", "Turn it all off, and stay."], "neighbors": ["Good Neighbors", ""]}
var _listing := false
var _kit: Kit
var _do: Array = []

const RETURN := ["sender","coast","double","homeward"]

func _return_open(i: int) -> bool:
	var prior: String = "wake" if i==0 else RETURN[i-1]
	return Game.progress.get(prior,{}).has("answer") or Game.progress.has(RETURN[i])

func _items() -> void:
	menu.home = Menu.Home.new()
	_binder = Game.log_line("ended" if not (Game.progress.get("ends",[]) as Array).is_empty() else str(Game.progress.chapter))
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
		for key in ["homeward","double","coast","sender","wake", "lodger", "dish", "dream", "bird", "street", "road", "walk"]:
			if p.get(key, {}).has("run"):
				active = key
				break
	var leg := -1
	for i in RETURN.size():
		if _return_open(i) and active in ["",RETURN[i]]: leg = i
	if leg>=0:
		var scene: String = RETURN[leg]
		var logbook: Dictionary = p.get(scene,{})
		var verb := "Continue" if logbook.has("run") else ("Replay" if logbook.has("answer") else "Start")
		var description: String = Menu.Chapters.BOOK[scene][1]
		if logbook.has("run"):
			description = logbook.run.get("task",description)
		elif logbook.has("best"):
			description += "   •   Best %ds"%int(logbook.best)
		_add(verb+" Chapter "+str(17+leg),description,func(): _go(scene))
	elif _wake_open() and active in ["","wake"]:
		var line: Dictionary = p.get("wake",{})
		var action := "Continue" if line.has("run") else ("Replay" if line.has("answer") else "Start")
		var detail := "Wake-Up Call"
		if line.has("run"):
			detail = preload("res://scripts/levels/wake.gd").STEPS[int(line.run.step)]
		elif line.has("answer"):
			detail = "%d / 3 replies   •   Best %ds" % [line.get("replies",[]).size(),int(line.get("best",0))]
		_add(action+" Chapter 16",detail,func(): _go("wake"))
	elif _lodger_open() and active in ["","lodger"]:
		var stay: Dictionary = p.get("lodger",{})
		var action := "Continue" if stay.has("run") else ("Replay" if stay.has("answer") else "Start")
		var detail := "The Lodger"
		if stay.has("run"):
			detail = preload("res://scripts/levels/lodger.gd").STEPS[int(stay.run.step)]
		elif stay.has("answer"):
			detail = "%d / 3 replies   •   Best %ds" % [stay.replies.size(),int(stay.best)]
		_add(action+" Chapter 15",detail,func(): _go("lodger"))
	elif _dish_open() and active in ["","dish"]:
		var scan: Dictionary = p.get("dish",{})
		var action := "Continue" if scan.has("run") else ("Replay" if scan.has("answer") else "Start")
		var detail := "It's Only Us"
		if scan.has("run"):
			detail = preload("res://scripts/levels/dish.gd").STEPS[int(scan.run.step)]
		elif scan.has("answer"):
			detail = "%d / 3 replies   •   Best %ds" % [scan.replies.size(),int(scan.best)]
		_add(action+" Chapter 14",detail,func(): _go("dish"))
	elif _dream_open() and active in ["","dream"]:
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
	if menu.items.is_empty():
		if back.get("chapter","") in CHAPTERS:
			_add("Go on replaying", CHAPTERS[back.chapter], func(): _go(back.chapter,int(back.checkpoint)))
		else:
			_add("Play the pilot", "From the very beginning", func(): _go("backyard"))
	_add("Chapters","",_chapters)
	var far := Game.ORDER.find(String(p.chapter))
	if far >= Game.ORDER.find("wreck") or not (p.get("basin",{}) as Dictionary).is_empty() or bool(Game.settings.dev):
		_add("The Basin","",func(): _go("basin"))
	_add("Archive","",_archive)
	_add("Settings","",func():
		menu.visible = false
		set_.visible = true)

func _archive() -> void:
	_listing = true
	_page = "ARCHIVE"
	menu.home = null
	menu.items = []
	menu.rects = []
	menu.focus = 0
	menu.at = Vector2(0.07,0.245)
	menu.size_ = 30
	menu.wide = minf(face.size.x*0.5,600)
	menu.line = 74
	_do = []
	var p := Game.progress
	var back: Dictionary = p.get("back",{})
	if back.get("chapter","") in CHAPTERS:
		_add("Go on replaying", CHAPTERS[back.chapter], func(): _go(back.chapter, int(back.checkpoint)))
	if Recap.any(p):
		_add("The story so far","",_previously)
	_add("Patches","%d of %d" % [Patches.count(), Patches.ALL.size()], _patches)
	var ends: Array = p.get("ends",[])
	if not ends.is_empty():
		_add("Endings","%d of 4" % ends.size(), _endings)
	if p.get("sender",{}).has("answer"):
		menu.line = 60
		_add("Free flight","%d / 6 recorders"%p.get("flight_log",[]).size(),func(): _go("free_orbit"))
	_add("Night shift","Four desk recordings",_night_shift)
	_add("Mission Control","Intercept 14",_intercept)
	_add("Back","",_items)

func _night_shift() -> void:
	_page = "NIGHT SHIFT"
	menu.items = []
	menu.rects = []
	menu.focus = 0
	menu.line = 82
	_do = []
	var files := preload("res://scripts/world/night_shift.gd").FILES
	for i in files.size():
		var took: String = Game.progress.get("night_desk",{}).get(str(i),"")
		var label: String = {"send":"Sent help","file":"Filed","":"Preview"}[took]
		_add(files[i],label,_intercept.bind(i))
	_add("Back","Archive",_archive)

func _intercept(episode := -1) -> void:
	_leaving = true
	menu.visible = false
	face.visible = false
	var film: Node
	if episode<0:
		film = preload("res://scripts/world/intercept.gd").new()
	else:
		film = preload("res://scripts/world/night_shift.gd").new()
		film.episode = episode
	film.preview = true
	for track in [_music,_wind]:
		if is_instance_valid(track):
			track.stream_paused = true
	add_child(film)
	look.visible = false
	for actor in crew:
		actor.visible = false
	await film.finished
	for track in [_music,_wind]:
		if is_instance_valid(track):
			track.stream_paused = false
	cam.current = true
	film.queue_free()
	await get_tree().process_frame
	look.visible = true
	for actor in crew:
		actor.visible = true
	menu.visible = true
	_leaving = false

func _wake_open() -> bool:
	return (Game.progress.get("lodger",{}) as Dictionary).has("answer") or Game.progress.has("wake")

func _lodger_open() -> bool:
	return (Game.progress.get("dish",{}) as Dictionary).has("answer") or Game.progress.has("lodger")

func _dish_open() -> bool:
	return (Game.progress.get("dream",{}) as Dictionary).has("answer") or Game.progress.has("dish")

func _road_open() -> bool:
	return (Game.progress.get("walk",{}) as Dictionary).has("best") or Patches.have("morning") or Game.progress.has("road")

func _dream_open() -> bool:
	return (Game.progress.get("bird",{}) as Dictionary).has("answer") or Game.progress.has("dream")

func _bird_open() -> bool:
	return (Game.progress.get("street",{}) as Dictionary).has("answer") or Game.progress.has("bird")

func _street_open() -> bool:
	return (Game.progress.get("road",{}) as Dictionary).has("answer") or Game.progress.has("street")

func _patrol() -> void:
	menu.home = null
	menu.chapters = null
	menu.rects = []
	_listing = true
	_page = "WHO'S ON WATCH?"
	menu.cols = 2
	menu.at = Vector2(0.07, 0.22)
	menu.foot = 44.0
	menu.wide = 620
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
	menu.home = null
	_listing = true
	_page = "CHAPTERS"
	menu.items = []
	menu.rects = []
	menu.chapters = Menu.Chapters.new()
	_do = []
	var tapes := Game.tapes()
	var scraps: Array = Game.progress.get("scraps",[])
	var gates := {"morning": not (Game.progress.get("ends",[]) as Array).is_empty(), "road": _road_open(), "street": _street_open(), "bird": _bird_open(), "dream": _dream_open(), "dish": _dish_open(), "lodger": _lodger_open(), "wake": _wake_open()}
	for i in RETURN.size():
		gates[RETURN[i]] = _return_open(i)
	for key: String in Menu.Chapters.BOOK:
		var entry: Array = Menu.Chapters.BOOK[key]
		var locked: bool = not gates.get(key,true) and not Game.settings.dev
		var note: String = "Finish Chapter %d to unlock." % (int(entry[0])-1) if locked else entry[2]
		var tag := "LOCKED" if locked else Menu.Chapters.progress(key,tapes,scraps)
		if key == "deck":
			tag = "BONUS  ·  "+tag
		elif key == "meridian":
			var ends: int = (Game.progress.get("meridian", {}).get("ends", []) as Array).size()
			tag = "CROSSOVER" + ("  ·  %d/3 SIGN-OFFS" % ends if ends > 0 else "")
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
	_page = "ENDINGS"
	menu.rects = []
	menu.wide = 700
	menu.home = null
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
	remind = remind or (scene in Game.WALK and Game.away())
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
		if _leaving and not recap:
			return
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

func _frame() -> void:
	var screen := get_viewport().get_visible_rect().size
	var distance := maxf(4.18,6.14*screen.y/screen.x)
	var shift := distance*0.162*screen.x/screen.y
	var sway := float(Game.settings.sway)
	cam.position = crew[0].position + Vector3(-shift+0.065*sin(_t*0.16)*sway,1.29+0.025*sin(_t*0.21)*sway,distance)
	cam.rotation.x = -0.025

func _process(dt: float) -> void:
	_t += dt
	_frame()
	face.visible = menu.visible and _page!=""
	if face.visible:
		face.queue_redraw()
	if not _leaving and not Game.dev.open and Input.is_action_just_pressed("pause"):
		if set_.visible:
			set_.visible = false
			menu.visible = true
		elif _listing and not _kit:
			_items()

func _letters() -> void:
	var s := face.size
	var f := Game.font("title")
	face.draw_rect(Rect2(Vector2.ZERO,s),Color(0.02,0.014,0.014,0.87))
	if menu.chapters:
		return
	face.draw_string(f,Vector2(s.x*0.069,s.y*0.135),_page,HORIZONTAL_ALIGNMENT_LEFT,-1,int(s.y*0.075),Game.CREAM)
	face.draw_rect(Rect2(s.x*0.070,s.y*0.165,s.x*0.86,4),Game.ORANGE)
	if _page=="ARCHIVE":
		var note := _binder if _binder!="" else "Seven names. Seven emergency contacts. Gary has put down the number of the bus depot."
		var pos := Vector2(s.x*0.59,s.y*0.31)
		face.draw_string(Game.font("mono"),pos,"FROM ZEBRA'S BINDER",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Menu.Home.GOLD)
		var fs := int(22*minf(1.4,Game.settings.text_size))
		for line in Fit.lines(Game.font("text"),note,fs,s.x*0.32):
			pos.y += fs*1.45
			face.draw_string(Game.font("text"),pos,line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Game.CREAM)
