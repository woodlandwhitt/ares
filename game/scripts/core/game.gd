extends Node
## Game: settings, progress, and moving between scenes. Everything a scene needs to remember outlives it here.

signal settings_changed

const INK := Color("14100e")
const CREAM := Color("efe3c8")
const ORANGE := Color("e2682a")
const TEAL := Color("4fb3a5")
const GREEN := Color("9fe08a")
const RED := Color("ff5a3c")
const LISTENING := Color("c9b8ff")       # the Repeater's color. Nothing else in the game may use it.
const WHO := {"ares": Color("ffb45e"), "zebra": Color("f2efe6"), "nibs": Color("e8c990"), "kepler": Color("ffd98a"), "reg": Color("e59a8c"),
	"buttons": Color("a9c7d6"), "gary": Color("b7c98f"), "human": Color("d8d2c4"), "ship": Color("8fd0c4"), "zebra_copy": Color("f2efe6"),
	"ares_copy": Color("ffb45e"), "kepler_copy": Color("ffd98a"), "nibs_copy": Color("e8c990"), "okafor": Color("d8d2c4"), "okafor_copy": Color("d8d2c4"), "crewman": Color("d8d2c4"), "marsh": Color("e3c8a8"), "pruitt": Color("c4cdd2"), "delacroix": Color("d6d8b4"), "reg_copy": Color("e59a8c"), "gary_copy": Color("b7c98f"), "buttons_copy": Color("a9c7d6"), "spokes": Color("ff9a5c"), "ian": Color("9fd0c4"), "shelby": Color("ffb3a0"), "ballgame": Color("d8d2c4"), "spokes_copy": Color("ff9a5c"), "reporter": Color("d8d2c4"), "control": Color("9fd0ff"), "wmrd": Color("f0b46a"), "operator": Color("e7b3c8"), "dj": Color("c3d46a"), "addie": Color("ffd98a"), "mica": Color("e4a167"), "sedge": Color("edf0f4"), "brass": Color("ff9a5c"), "pip": Color("e6d3b0")}

var settings := {"frame_cap": 1, "warning_arc": false, "dialogue_focus": true, "sensitivity": 1.0, "invert_y": false, "subtitles": true, "text_size": 1.0, "bob": 1.0, "vibration": true, "left_handed": false,
	"button_size": 1.0, "stick_size": 1.0, "help": true, "difficulty": 1, "quality": 1, "volume": 1.0, "music": 0.8, "reduced_flash": false, "gyro": false, "show_fps": false,
	"fov": 1.0, "sway": 1.0, "outlines": false, "captions": false, "latch": false, "raise": 0.0, "fur": true, "dev": false, "dev_button": true}
var progress := {"chapter": "", "checkpoint": 0, "done": {}, "heard": [], "bones": 0, "back": {}}
var crew := {}
var last_said := ""                      # the last thing the player said aloud: what you hear when you're caught
var checkpoint := 0                      # where a level should pick up
var returning := false                   # true when a level is starting again after being caught
var testing := false
var _fonts := {}
var _cap := 1.0                          # the sharpest this setting allows
var _slow := 0.0
var _fast := 0.0
var _fade: ColorRect
var soft_until := 0                       # while the way in is still clearing, nothing else gets to go black
var passage: Passage
var _patch_card: PatchCard
var _layer: CanvasLayer
var dev: DevMenu

func _ready() -> void:
	DevMenu.listen()
	process_mode = Node.PROCESS_MODE_ALWAYS
	testing = DisplayServer.get_name() == "headless"
	Fit.checking = OS.has_environment("ARES_TEXT")
	_load()
	if Fit.checking and OS.has_environment("ARES_TEXT_SIZE"):
		settings.text_size = float(OS.get_environment("ARES_TEXT_SIZE"))
	for id in ["ares", "kepler", "zebra", "buttons", "reg", "nibs", "gary", "cub"]:
		crew[id] = read_json("res://data/crew/%s.json" % id)
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)
	var over_ := CanvasLayer.new()
	over_.layer = 84
	add_child(over_)
	_patch_card = PatchCard.new()
	over_.add_child(_patch_card)
	passage = Passage.new()
	add_child(passage)
	get_tree().node_added.connect(_arrived)
	apply()
	dev = DevMenu.new()
	add_child(dev)

static func read_json(p: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(p))

func font(kind := "text") -> Font:
	if not _fonts.has(kind):
		var p: String = {"title": "res://fonts/title.ttf", "text": "res://fonts/text.ttf", "bold": "res://fonts/text_bold.ttf", "mono": "res://fonts/mono.ttf"}[kind]
		_fonts[kind] = load(p) if ResourceLoader.exists(p) else ThemeDB.fallback_font
	return _fonts[kind]

func _load() -> void:
	var f := ConfigFile.new()
	if f.load("user://settings.cfg") == OK:
		for k in settings:
			settings[k] = f.get_value("settings", k, settings[k])
	# the newest one that's whole
	for p: String in [SAVE, SAVE + ".new", SAVE + ".old"]:
		if FileAccess.file_exists(p):
			var j := JSON.new()
			if j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary and (j.data as Dictionary).has("chapter"):
				for k in j.data:
					progress[k] = j.data[k]
				if not progress.has("at"):                 # from before it was written down
					progress.at = int(FileAccess.get_modified_time(p))
				return

const SAVE := "user://save.json"

## Written beside the old one, and only then put in its place, so there's never a moment without a whole one.
var measuring := false                    # the speed test: nothing it does counts

func save() -> void:
	if testing or measuring:
		return
	if get_tree() and get_tree().current_scene and get_tree().current_scene.has_method("pause_now"):       # standing at the title isn't playing
		progress.at = int(Time.get_unix_time_from_system())
	var f := FileAccess.open(SAVE + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(progress))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return
	if FileAccess.file_exists(SAVE):
		DirAccess.rename_absolute(SAVE, SAVE + ".old")
	DirAccess.rename_absolute(SAVE + ".new", SAVE)

## Something to sew on. See patches.gd.
func patched(id: String) -> void:
	if _patch_card:
		_patch_card.push(id)

func patch_room() -> float:
	return _patch_card.room() if _patch_card else 0.0

## Patches wait until the picture's over.
func sewing(on: bool) -> void:
	if _patch_card:
		_patch_card.visible = on
		_patch_card.set_process(on)

func set_setting(k: String, v: Variant) -> void:
	settings[k] = v
	if testing:
		apply()
		settings_changed.emit()
		return
	var f := ConfigFile.new()
	for s in settings:
		f.set_value("settings", s, settings[s])
	if f.save("user://settings.new") == OK:
		DirAccess.rename_absolute("user://settings.new", "user://settings.cfg")
	apply()
	settings_changed.emit()

func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, float(settings.volume))))
	var q := clampi(int(settings.quality), 0, 2)
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	_cap = [0.75, 0.88, 1.0][q]
	vp.scaling_3d_scale = _cap
	# Preserve line work on plates and cloth at the mobile resolution caps.
	vp.texture_mipmap_bias = [0.0,-0.12,-0.21][q]
	vp.mesh_lod_threshold = [5.0, 2.5, 1.0][q]
	vp.positional_shadow_atlas_size = [1024, 2048, 4096][q]
	RenderingServer.global_shader_parameter_set("fine", float(q))
	RenderingServer.global_shader_parameter_set("gfx_detail", float(q))          # Meridian's brick and stone: flat on Low
	RenderingServer.directional_shadow_atlas_set_size([1024, 2560, 4096][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	Engine.max_fps = [30, 60, 90, 120][clampi(int(settings.frame_cap), 0, 3)]
	_fast = 0.0
	_slow = 0.0
	for n in get_tree().get_nodes_in_group("costly"):
		_trim(n)

## Lights, air and dust all cost something. Each one turns itself down to suit the setting when it arrives, and again if the setting changes.
func _arrived(n: Node) -> void:
	if n is DirectionalLight3D or n is WorldEnvironment or n is GPUParticles3D or n is SpotLight3D:
		n.add_to_group("costly")
		_trim.call_deferred(n)

func _trim(n: Variant) -> void:
	if not is_instance_valid(n):
		return
	var q := clampi(int(settings.quality), 0, 2)
	if n is DirectionalLight3D:
		if not n.has_meta("was"):
			n.set_meta("was", [n.directional_shadow_mode, n.directional_shadow_max_distance])
		var w: Array = n.get_meta("was")
		n.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q == 0 else w[0]
		n.directional_shadow_max_distance = float(w[1]) * [0.42, 0.85, 1.2][q]
	elif n is SpotLight3D:
		if q == 0 and n.shadow_enabled:
			n.shadow_enabled = false
			n.set_meta("cut", true)
		elif q > 0 and n.has_meta("cut"):
			n.shadow_enabled = true
			n.remove_meta("cut")
	elif n is WorldEnvironment and n.environment:
		if q == 0 and n.environment.glow_enabled:
			n.environment.glow_enabled = false
			n.set_meta("cut", true)
		elif q > 0 and n.has_meta("cut"):
			n.environment.glow_enabled = true
			n.remove_meta("cut")
	elif n is GPUParticles3D:
		n.amount_ratio = [0.45, 0.85, 1.0][q]

## Sharpness gives way before smoothness does: a phone that's struggling draws fewer pixels until it isn't.
func _process(dt: float) -> void:
	if testing or measuring or not OS.has_feature("mobile") or get_tree().paused:
		return
	var goal := float(Engine.max_fps)
	var refresh := DisplayServer.screen_get_refresh_rate()
	if refresh > 1:
		goal = minf(goal, refresh)
	if goal <= 0:
		return
	var fps := Engine.get_frames_per_second()
	_slow = _slow + dt if fps < goal * 0.86 else 0.0
	_fast = _fast + dt if fps > goal * 0.96 else 0.0
	var vp := get_viewport()
	if _slow > 1.6:
		_slow = 0.0
		vp.scaling_3d_scale = maxf(0.5, vp.scaling_3d_scale - 0.08)
	elif _fast > 7.0 and vp.scaling_3d_scale < _cap:
		_fast = 0.0
		vp.scaling_3d_scale = minf(_cap, vp.scaling_3d_scale + 0.04)

## What Zebra wrote down before each chapter. It's whatever you did.
func log_line(to: String) -> String:
	var d: Dictionary = progress.done
	match to:
		"mars":
			if d.has("awake"):
				return "Buttons stayed awake on television. Nobody can explain it." if int(d.awake) > int(d.get("dozed", 0)) else "Buttons slept through the speech. The speech went well."
		"wreck":
			return "We have three cylinders of oxygen. The Commander says that's a win. I've written down that he said it."
		"arrival":
			if d.has("told_door"):
				return "Reg says the last door was welded from our side. I believe him." if d.told_door else "Reg says he's left something out. He didn't say what. I've left a space for it."
		"climb":
			if d.has("told_odds"):
				return "I told the Commander the number. He thanked me." if d.told_odds else "I didn't tell the Commander the number. He thanked me anyway."
		"hush":
			if bool(d.get("lost_kepler", false)):
				return "Seven bowls. Six of us. I put out seven."
			var n := int(d.get("pretty", 0))
			return "Kepler came back. The view was mentioned %s. I've written them all down." % ("%d times" % n if n > 1 else "once") if n > 0 else "Kepler came back, and never once mentioned the view. I checked for a fever."
		"bones":
			if d.has("lost_nibs"):
				return "It's very quiet without Nibs. I used to want that." if d.lost_nibs else "Nibs came home, and slept. I've written down the time."
		"aboard":
			return "The Commander's afraid. I've written it down, so that it's allowed."
		"ended":
			var current := String(progress.get("walkabout_current",""))
			var logbook: Dictionary = progress.get(current,{})
			if not logbook.has("run"):
				if current in ["lodger","wake","sender","coast","double","homeward"] and logbook.has("answer"):
					return logbook.evidence[-1] if not logbook.get("evidence",[]).is_empty() else ""
				if current=="dish" and logbook.has("answer"):
					return {"dark":"We turned out the light. The knocking went on.","open":"Kepler gave the stars names. Something outside knows them all.","wire":"A line for two. I drew it in the margin. It stops at Nibs."}.get(logbook.answer,"")
				if current=="dream" and logbook.has("answer"):
					return {"stay":"Nibs took the next watch. Buttons slept right through the kettle.","call":"I woke the ship. Six people answered me in six different ways.","ask":"It asked a question and waited for an answer. Kepler wants a bigger dish."}.get(logbook.answer,"")
				if current=="bird" and logbook.has("answer"):
					return {"send":"Reg sent us a whistle. The spoons answered.","keep":"The tape came home blank. I've filed it under Private.","free":"A bird sang in the air pipes. For once nobody interrupted."}.get(logbook.answer,"")
				if current=="street" and logbook.has("answer"):
					return "The recycler's running. Reg says the tunnel can whistle. He refuses to say who taught it."
				if current=="road" and logbook.has("answer"):
					return {"ride":"Two left camp. Three went down in the lift.","lock":"Gary locked the cab. Someone knocked from inside.","knock":"Two taps. One back. Gary says that's a conversation."}.get(logbook.answer,"")
				if current=="walk" and logbook.has("best"):
					return "Twelve days of air left. Gary has a driving licence. The date on it is a little alarming."
			match String(d.get("ending", "")):
				"launch": return "Leaving: done. Nobody said a word, the whole way. I was so proud I nearly mentioned it."
				"goodwill": return "We left the line open, as asked. The Commander says things now that he doesn't remember saying."
				"dead": return "The beans are up. Nobody's asked us how it's going. It's going well."
				"neighbors": return "New page: How To Ask. It's one line long. It learned it before some of us did."
		"title", "actual":
			if bool(d.get("lost_reg", false)):
				return "Gary's across. Reg isn't back. I've left his page open."
			return "Gary's across. He says one of them wanted a good night, so he said it." if bool(d.get("said_night", false)) else "Gary's across. He says one of them kept asking for something. He didn't like to interrupt."
	return ""

## More than a day since you were last here?
func away() -> bool:
	return progress.has("at") and Time.get_unix_time_from_system() - float(progress.at) > 86400.0

var fails := {}                           # "chapter:checkpoint" -> how many times it's gone wrong there since the game was opened

func failed() -> int:
	return int(fails.get("%s:%d" % [get_tree().current_scene.get("chapter") if get_tree().current_scene else "", checkpoint], 0))

## After a few goes at the same place they lose a step, and nobody mentions it. Not on Page 40.
func mercy() -> float:
	return 1.0 if int(settings.difficulty) == 2 or not bool(settings.help) else clampf(1.0 - 0.09 * (failed() - 1), 0.64, 1.0)

## Hosts are slower in Story, and much quicker in Page 40.
func difficulty() -> Dictionary:
	return [{"name": "Story", "host": 1.05, "hush": 60.0, "air": 0.0, "wake": 0.8}, {"name": "Crew", "host": 1.75, "hush": 26.0, "air": 1.0, "wake": 0.45},
		{"name": "Page 40", "host": 1.95, "hush": 15.0, "air": 1.5, "wake": 0.35}][int(settings.difficulty)]

## The first crew's recordings, and where each one is.
const TAPES := {"wreck": ["y1", "y2"], "deck": ["L1", "L2", "L3"], "climb": ["j30", "j31", "j32", "j33"], "bones": ["six1", "six2", "six3", "six4", "six5", "six6"], "actual": ["tp1", "tp2", "tp3", "tp4"], "aboard": ["tp5"]}

## Where -> [how many have been listened to, how many there are].
func tapes() -> Dictionary:
	var r := {}
	var said: Array = progress.get("said", [])
	for k: String in TAPES:
		r[k] = [TAPES[k].filter(func(t): return t in progress.heard or t in said).size(), TAPES[k].size()]
	return r

func heard(id: String) -> void:
	if not id in progress.heard:
		progress.heard.append(id)
		if id.length() <= 4 and not Patches.have("tapes") and tapes().values().all(func(t): return t[0] >= t[1]):
			Patches.give("tapes")

func fade(to: float, secs := 0.6, color := Color.BLACK) -> void:
	if Time.get_ticks_msec() < soft_until:
		_fade.color.a = 0.0
		return
	var c := Color(color, _fade.color.a)
	_fade.color = c
	if secs <= 0.0:
		_fade.color.a = to
		return
	var t := create_tween()
	t.tween_property(_fade, "color:a", to, secs)
	await t.finished

func reach(chapter: String, point: int) -> void:
	checkpoint = maxi(point, checkpoint)
	place(chapter, checkpoint)
	if checkpoint >= int(Passage.LAST.get(chapter, 99)):
		passage.prepare(Passage.NEXT[chapter])

const ORDER := ["backyard", "opening", "launch", "mars", "wreck", "arrival", "climb", "hush", "bones", "actual", "aboard"]

const WALK := ["morning", "road", "street", "bird", "dream", "dish", "lodger", "wake", "sender", "coast", "double", "homeward"]

static func log_key(chapter: String) -> String:
	return "walk" if chapter == "morning" else chapter

## Going back to an old chapter never moves your place in the story. It gets a bookmark of its own.
const SEWN := {"opening": "late", "launch": "awake", "mars": "seven", "wreck": "landing", "arrival": "smallest", "climb": "letter", "hush": "left", "bones": "quiet", "actual": "bones"}      # getting to here means you did that

## Anything done before there were patches for it.
func sew_up() -> void:
	var p: Array = progress.get_or_add("patches", [])
	var far := ORDER.find(String(progress.chapter))
	for k: String in SEWN:
		if ORDER.find(k) <= far and not SEWN[k] in p:
			p.append(SEWN[k])
	for e: String in progress.get("ends", []):
		if not "end_" + e in p:
			p.append("end_" + e)
	if (progress.get("ends", []) as Array).size() >= 4 and not "four" in p:
		p.append("four")

func place(chapter: String, point: int) -> void:
	var now := ORDER.find(chapter) * 100 + point
	var far := ORDER.find(String(progress.chapter)) * 100 + int(progress.checkpoint)
	if chapter in ORDER and now >= far:
		progress.chapter = chapter
		progress.checkpoint = point
		progress.back = {}
	else:
		progress.back = {"chapter": chapter, "checkpoint": point}
	if point == 0 and SEWN.has(chapter):
		Patches.give(SEWN[chapter])
	save()

func go(scene: String, at := 0, secs := 0.7) -> void:
	checkpoint = at
	passage.prepare(scene.get_file().get_basename())
	await fade(1.0, secs)
	var t := 0.0
	while not passage.ready_() and t < 25.0:                   # it's black, and it's coming off the disk: the screen isn't frozen
		await get_tree().process_frame
		t += get_process_delta_time()
	swap(scene)

func swap(scene: String) -> void:
	Radio.clear()
	Voice.stop_all()
	Controls.release_all()
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)

const FieldNotes := preload("res://scripts/ui/field_notes.gd")

func field_note(id: String) -> void:
	var sheet := FieldNotes.new()
	add_child(sheet)
	sheet.open(id)
	await sheet.closed

func dispatched(episode: int) -> bool:
	return progress.get("night_desk",{}).get(str(episode),"")=="send"

func four_originals() -> bool:
	for i in 4:
		if progress.get("night_desk",{}).get(str(i),"")!="file":
			return false
	return true

## The chapter is already saved. Only the switch the operator throws can
## change the next one. These shots never broadcast into a live level.
func night_shift(episode: int) -> void:
	var level := get_tree().current_scene as Level
	if not level:
		return
	var old_mode := level.process_mode
	var mouse := Input.mouse_mode
	await fade(1,0.24)
	level.silence()
	Controls.release_all()
	level.process_mode = Node.PROCESS_MODE_DISABLED
	level.hud.visible = false
	level.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var film = load("res://scripts/world/night_shift.gd").new()
	film.episode = episode
	film.live = true
	add_child(film)
	fade(0,0.17)
	await film.finished
	fade(1,0)
	film.queue_free()
	await get_tree().process_frame
	Controls.release_all()
	Input.mouse_mode = mouse
	if is_instance_valid(level):
		level.visible = true
		level.process_mode = old_mode
		level.hud.visible = true

## On to the next chapter, without letting go of the player's hand.
func on_to(chapter: String, line := "", word := "") -> void:
	place(chapter, 0)
	var relays := {"mars":0,"climb":1,"actual":2}
	if not testing and relays.has(chapter):
		await night_shift(relays[chapter])
	if not testing and chapter in FieldNotes.BEFORE:
		await field_note(FieldNotes.BEFORE[chapter])
	passage.cross(chapter, line, word)

## The same, from Chapter 9 on. Those keep a logbook each, so there's no bookmark to move.
func carry_on(chapter: String, line := "", word := "", then := "") -> void:
	if testing:
		return
	save()
	passage.cross(chapter, line, word, then)

func again() -> void:
	returning = true
	Radio.clear()
	Voice.stop_all()
	Controls.release_all()
	get_tree().reload_current_scene()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and Fit.checking:
		print("text: %d words placed" % Fit.count)
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save()
		if not testing and get_tree() and get_tree().current_scene and get_tree().current_scene.has_method("pause_now") and OS.has_feature("mobile"):
			get_tree().current_scene.pause_now()
