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
	"ares_copy": Color("ffb45e"), "kepler_copy": Color("ffd98a"), "nibs_copy": Color("e8c990"), "okafor": Color("d8d2c4"), "okafor_copy": Color("d8d2c4"), "crewman": Color("d8d2c4"), "marsh": Color("e3c8a8"), "pruitt": Color("c4cdd2"), "delacroix": Color("d6d8b4"), "reg_copy": Color("e59a8c"), "gary_copy": Color("b7c98f"), "buttons_copy": Color("a9c7d6"), "spokes": Color("ff9a5c"), "reporter": Color("d8d2c4"), "control": Color("9fd0ff")}

var settings := {"sensitivity": 1.0, "invert_y": false, "subtitles": true, "text_size": 1.0, "bob": 1.0, "vibration": true, "left_handed": false,
	"button_size": 1.0, "difficulty": 1, "quality": 1, "volume": 1.0, "music": 0.8, "reduced_flash": false, "gyro": false, "show_fps": false}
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
var _layer: CanvasLayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	testing = DisplayServer.get_name() == "headless"
	Fit.checking = OS.has_environment("ARES_TEXT")
	_load()
	if Fit.checking and OS.has_environment("ARES_TEXT_SIZE"):
		settings.text_size = float(OS.get_environment("ARES_TEXT_SIZE"))
	for id in ["ares", "kepler", "zebra", "buttons", "reg", "nibs", "gary"]:
		crew[id] = read_json("res://data/crew/%s.json" % id)
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)
	passage = Passage.new()
	add_child(passage)
	apply()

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
				return

const SAVE := "user://save.json"

## Written beside the old one, and only then put in its place, so there's never a moment without a whole one.
func save() -> void:
	if testing:
		return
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

func set_setting(k: String, v: Variant) -> void:
	settings[k] = v
	var f := ConfigFile.new()
	for s in settings:
		f.set_value("settings", s, settings[s])
	if f.save("user://settings.new") == OK:
		DirAccess.rename_absolute("user://settings.new", "user://settings.cfg")
	apply()
	settings_changed.emit()

func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, float(settings.volume))))
	var q := int(settings.quality)
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	_cap = [0.70, 0.85, 1.0][q]
	vp.scaling_3d_scale = _cap
	vp.mesh_lod_threshold = [5.0, 3.0, 1.5][q]
	RenderingServer.directional_shadow_atlas_set_size([1536, 2560, 4096][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	Engine.max_fps = 30 if q == 0 else 60

## Sharpness gives way before smoothness does: a phone that's struggling draws fewer pixels until it isn't.
func _process(dt: float) -> void:
	if testing or not OS.has_feature("mobile") or get_tree().paused:
		return
	var goal := float(Engine.max_fps)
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

## Hosts are slower in Story, and much quicker in Page 40.
func difficulty() -> Dictionary:
	return [{"name": "Story", "host": 1.05, "hush": 60.0, "air": 0.0, "wake": 0.8}, {"name": "Crew", "host": 1.75, "hush": 26.0, "air": 1.0, "wake": 0.45},
		{"name": "Page 40", "host": 1.95, "hush": 15.0, "air": 1.5, "wake": 0.35}][int(settings.difficulty)]

func heard(id: String) -> void:
	if not id in progress.heard:
		progress.heard.append(id)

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
	_place(chapter, checkpoint)
	if checkpoint >= int(Passage.LAST.get(chapter, 99)):
		passage.prepare(Passage.NEXT[chapter])

const ORDER := ["opening", "launch", "mars", "wreck", "arrival", "climb", "hush", "bones"]

## Going back to an old chapter never moves your place in the story. It gets a bookmark of its own.
func _place(chapter: String, point: int) -> void:
	var now := ORDER.find(chapter) * 100 + point
	var far := ORDER.find(String(progress.chapter)) * 100 + int(progress.checkpoint)
	if chapter in ORDER and now >= far:
		progress.chapter = chapter
		progress.checkpoint = point
		progress.back = {}
	else:
		progress.back = {"chapter": chapter, "checkpoint": point}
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

## On to the next chapter, without letting go of the player's hand.
func on_to(chapter: String, line := "", word := "") -> void:
	_place(chapter, 0)
	passage.cross(chapter, line, word)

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
