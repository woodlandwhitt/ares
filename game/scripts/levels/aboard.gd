extends Level
## Chapter 8, the last of it. Six seats, and seven of them. A plate on the wall, a voice from home, and three switches.

const Cutaway := preload("res://scripts/world/flight_reel.gd")
const Belt := preload("res://scripts/world/flight_harness.gd")
var belts := {}
var pod: Pod
var below: Below
var space: Space
var env: Environment
var arms: Arms
var stage := 0                            # 0 they've let you in, 1 the call, 2 it's up to you, 3 going, 4 staying
var crew := {}
var things := {}
var gone := []
var asked := []
var shut := false
var ending := ""
var thumbs := false
var alt := 0.0                            # how far up
var _fly := -1.0                          # seconds since the engine lit
var _loops := {}
var _busy := false
var _sheet: MeshInstance3D
var _drift: Array = []                    # things that come loose: [node, how it turns, how it goes]
var _t := 0.0

func _ready() -> void:
	chapter = "aboard"
	base("ares")
	process_priority = 5
	places.ares = player
	for k in ["kepler", "nibs", "reg"]:
		if bool(Game.progress.done.get("lost_" + k, false)):
			gone.append(k)
	Voice.started.connect(_mouths)
	arms = Arms.new()
	arms.player = player
	player.cam.add_child(arms)
	for b in ["radio", "ability", "thumb", "jump"]:
		hud.touch.buttons[b][3] = false
	hud.helmet = false
	hud.display = 0.0
	hud.claims = {}
	pod = Pod.new()
	add_child(pod)
	below = Below.new()
	add_child(below)
	below.setup()
	_light()
	_people()
	_strap()
	player.surface = "metal"
	air_of("air_capsule")
	loop_("hum", "hum", -26.0, "Ship")
	Voice.thin_air(false)
	match Game.checkpoint:
		0: _let_in()
		_:
			_torn()
			_call()

func _exit_tree() -> void:
	Voice.thin_air(false)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if crew.has(l.who) and is_instance_valid(crew[l.who]):
		crew[l.who].say(id)

func _here(k: String) -> bool:
	return not k in gone

func loop_(k: String, n: String, db: float, bus := "World", on: Node = null) -> void:
	if Game.testing:
		return
	if not _loops.has(k) or not is_instance_valid(_loops[k]):
		_loops[k] = Sfx.loop(n, on if on else self, db, bus)

func hush_(k: String, secs := 0.8) -> void:
	if _loops.has(k) and is_instance_valid(_loops[k]):
		var p: Node = _loops[k]
		var t := create_tween()
		t.tween_property(p, "volume_db", -60.0, secs)
		t.tween_callback(p.queue_free)
	_loops.erase(k)

func _light() -> void:
	var we := WorldEnvironment.new()
	we.name = "Morning"
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.6, 0.4, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.82, 0.66)
	env.ambient_light_energy = 0.30
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.2
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.06
	we.environment = env
	add_child(we)
	# the sun belongs outside
	for m in pod.set_.parts.values():
		m.layers = 2
	for l: DirectionalLight3D in below.find_children("*", "DirectionalLight3D", true, false):
		l.light_cull_mask = 4
	for m: MeshInstance3D in below.find_children("*", "MeshInstance3D", true, false):
		m.layers = 4
	for l: OmniLight3D in pod.set_.find_children("*", "OmniLight3D", true, false):
		l.light_cull_mask = 0xFFFFD
	for a: Array in [[Vector3(0, 2.0, 0.0), Color(1.0, 0.84, 0.64), 1.5, 3.2], [Vector3(0.0, 1.35, -1.55), Color(1.0, 0.68, 0.44), 0.9, 2.6]]:
		var o := OmniLight3D.new()
		o.light_color = a[1]
		o.light_energy = a[2]
		o.omni_range = a[3]
		o.light_specular = 0.3
		o.light_cull_mask = 0xFFFFD
		o.name = "Fill"
		add_child(o)
		o.position = a[0]

## Everybody's got their helmets off, and everybody can see everybody.
func _people() -> void:
	for k: String in ["zebra", "kepler", "nibs", "reg", "buttons"]:
		if not _here(k):
			continue
		var b := CrewBody.make(k, true)
		b.treads = false
		add_child(b)
		_buckle(b)
		b.gaze = player.cam
		crew[k] = b
		places[k] = b
	var g := CrewBody.make("gary", true)
	add_child(g)
	g.position = Vector3(-0.74, 0, -1.02)
	g.rotation.y = PI + 0.5
	g.play("Idle", 0.3)
	g.gaze = player.cam
	crew.gary = g
	places.gary = g
	if crew.has("nibs"):
		crew.nibs.shiver = 0.004
	crew.buttons.droop = 0.0
	if crew.has("kepler"):
		crew.kepler.neck = 0.98
		crew.kepler.neck_yaw = 0.70  # turn the long neck, keep her knees between the armrests
	places.spokes = pod.panel + Vector3(-0.27, 0.1, 0.1)

func _buckle(b: CrewBody) -> void:
	var seat := pod.seat(b.who)
	var belt := Belt.new()
	add_child(belt)
	belt.mount(b,seat.at,seat.yaw,seat.size_,true)
	belts[b.who] = belt

func _strap() -> void:
	if belts.has("ares"):
		belts.ares.queue_free()
	var actor := CrewBody.make("ares",true)
	add_child(actor)
	_buckle(actor)
	belts.ares.first_person(player.cam)
	var eye: Vector3 = belts.ares.eye_position()
	var s := pod.seat("ares")
	player.global_position = Vector3(eye.x,0.0,eye.z)
	player.duck = float(player.who.eye)-eye.y
	player.reset_physics_interpolation()
	hud.touch.stick = false
	player.seated = true
	player.free = false
	player.limit = Vector2(1.75, 1.38)
	player.seat_lean = .15
	player.limit_at = s.yaw
	player.face(s.yaw, -0.06)

func _unstrap() -> void:
	belts.ares.release()
	Sfx.ui("latch",-6)
	await wait(.36)
	hud.touch.stick = true
	player.limit = Vector2.ZERO
	create_tween().tween_property(player, "duck", 0.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var t := create_tween()
	t.tween_property(player, "global_position", Vector3(0.12, 0.02, 0.35), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	player.seated = false
	player.free = true
	player.speed_scale = 0.62

func _look_at(k: String) -> void:
	for c: String in crew:
		crew[c].gaze = player.cam if k == "ares" or c == k else crew[k]

# ---- so that's everybody ----------------------------------------------------------------------------------------------

func _let_in() -> void:
	stage = 0
	Game.reach("aboard", 0)
	hud.playing = true
	Game.fade(1.0, 0.0, Color(1.0, 0.86, 0.66))
	Game.fade(0.0, 2.6, Color(1.0, 0.86, 0.66))
	Sfx.ui("latch", -6.0)
	await wait(3.0)
	await _tell("buttons", "a80", 0.8)
	await _tell("ares", "a81", 1.2)
	if _here("nibs"):
		await _tell("nibs", "a82", 0.6)
	if _here("kepler"):
		await _tell("kepler", "a83", 0.6)
	if _here("reg"):
		await _tell("reg", "a84", 0.7)
	await _tell("gary", "a85", 1.2)
	await _tell("zebra", "a86", 1.2)
	await _tell("ares", "a87", 1.4)
	if _here("nibs"):
		await _tell("nibs", "a88", 0.4)
		await _tell("ares", "a89", 0.4)
		await _tell("nibs", "a90", 1.5)
	if gone.is_empty():
		await _tell("nibs", "a91", 0.6)
		await _tell("gary", "a92", 0.4)
		await _tell("zebra", "a93", 0.6)
		await _tell("gary", "a94", .55)
		await Cutaway.new().play_in(self,"branch",crew,belts)
	else:
		await _tell("zebra", "a95", 1.8)
	# and then the thing on the wall
	for c: String in crew:
		crew[c].gaze = pod.plate
	if not Game.testing:
		player.watch(pod.plate, 1.2)
	await say("a96")
	await wait(0.6)
	await say("a97")
	await wait(1.4)
	player.let_go()
	await _tell("gary", "a98", 0.8)
	await _tell("buttons", "a99", 1.4)
	crew.zebra.gaze = null
	crew.zebra.aims.r = [Vector3(0.10, -0.50, -0.85), Vector3(-0.25, 0.10, -0.95), 0.9]
	Sfx.at("page_0", crew.zebra.global_position + Vector3.UP, 2.0, 0.8)
	await wait(0.7)
	Sfx.at("shred", crew.zebra.global_position + Vector3.UP, 0.0, 1.3)
	Controls.buzz(30, 0.4)
	_torn()
	await wait(1.2)
	await _tell("ares", "a100", 0.5)
	crew.zebra.aims = {}
	await _tell("zebra", "a101", 1.8)
	if not over:
		_call()

func _tell(k: String, id: String, gap := 0.4) -> void:
	if over:
		return
	if crew.has(k) or k == "ares":
		_look_at(k)
	_beat += 1
	var close := k != "ares" and (_beat % 4 != 1 or k in ["kepler", "nibs"]) and _close_on(k)
	await say(id)
	await wait(minf(gap, 0.35) if close else gap)
	if close:
		_back_to_me()
		await wait(maxf(0.0, gap - 0.35))

var _beat := 0
var _eye: Camera3D                        # across the cabin, for whoever's talking

## Cut to a face. From Ares's seat most of the view is Kepler.
func _close_on(k: String) -> bool:
	if (Game.testing and not Game.has_meta("films")) or not crew.has(k) or not player.seated:
		return false
	if not _eye:
		_eye = Camera3D.new()
		_eye.near = 0.03
		_eye.far = 60.0
		_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_eye)
	var b: CrewBody = crew[k]
	var h := b.skel.global_transform * b.skel.get_bone_global_pose(b.skel.find_bone("Head")).origin
	var from: Vector3
	match k:
		"kepler":
			from = Vector3(0.35, 1.45, -0.69)
			_eye.fov = 52.0
		"zebra":
			from = h + Vector3(0.39, 0.03, -0.84)
			_eye.fov = 42.0
		"buttons":
			from = h + Vector3(-0.76, 0.03, 0.32)
			_eye.fov = 42.0
		"gary":
			from = h + Vector3(0.45, 0.06, 0.79)
			_eye.fov = 42.0
		_:
			var in_ := Vector3(-h.x, 0.0, -h.z)
			from = h + in_.normalized().rotated(Vector3.UP, 0.30 if h.x > 0.0 else -0.30) * 0.74 + Vector3.UP * 0.04
			_eye.fov = 44.0
	_eye.look_at_from_position(from, h - Vector3.UP * 0.05)
	_eye.current = true
	player.visible = false
	hud.visor.visible = false
	return true

func _back_to_me() -> void:
	player.cam.current = true
	player.visible = true
	hud.visor.visible = true

## Page 40. It's on the floor now.
func _torn() -> void:
	if _sheet:
		return
	_sheet = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.19, 0.27)
	_sheet.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("ece2c8")
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sheet.material_override = m
	var l := Label3D.new()
	l.text = "40\n\nIN THE EVENT OF\nMISSION FAILURE,\nALL PERSONNEL ARE\nCONSIDERED TO HAVE\nNEVER BEEN LAUNCHED."
	l.font = Game.font("mono")
	l.font_size = 40
	l.pixel_size = 0.00042
	l.modulate = Color("2a211a")
	l.outline_size = 0
	l.shaded = true
	l.position.z = 0.001
	_sheet.add_child(l)
	add_child(_sheet)
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var from := Vector3(-0.35, 0.72, 0.95)
	var to := Vector3(0.10, 0.012, 0.10)
	if stage != 0 or Game.testing:
		_sheet.position = to
		_sheet.rotation = Vector3(-PI * 0.5, 0.4, 0)
		return
	_sheet.position = from
	_sheet.rotation = Vector3(-0.5, 0.2, 0)
	var t := create_tween().set_parallel()
	t.tween_property(_sheet, "position", to, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(_sheet, "rotation", Vector3(-PI * 0.5, 0.4, 0), 2.4).set_trans(Tween.TRANS_SINE)

# ---- Mission Control -----------------------------------------------------------------------------------------------------

func _call() -> void:
	stage = 1
	Game.reach("aboard", 1)
	hud.playing = true
	if Game.returning or player.global_position.z > 0.0 and _t < 0.2:
		Game.fade(1.0, 0.0)
		Game.fade(0.0, 1.4)
		await wait(1.6)
	for c: String in crew:
		crew[c].gaze = pod.panel
	Sfx.ui("static", -20.0)
	await wait(1.0)
	await _mc("f01")
	await wait(0.6)
	await _tell("buttons", "f02", 0.9)
	await _mc("f03")
	await wait(0.6)
	await _mc("f04")
	await wait(0.8)
	await _mc("f05")
	await wait(1.0)
	_look_at("ares")
	hud.touch.buttons.radio[3] = true
	hud.tell("They're listening. Is there anything you want to know?", 6.0)
	if Game.testing:
		return
	var t := 0.0
	while asked.is_empty() and t < 26.0 and not over:
		await get_tree().process_frame
		t += get_process_delta_time()
	if asked.is_empty() and not _choosing and not over:
		_enough()

## While they're talking, somebody's listening.
func _mc(id: String) -> void:
	var on: String = {"f03": "zebra", "f05": "gary", "f09": "buttons", "f07": "zebra", "f16": "gary"}.get(id, "")
	var close := on != "" and _close_on(on)
	await Radio.say(id, places.spokes, {"tape": false})
	if close:
		_back_to_me()

const ASK := {"f13": ["\"What happened to the first crew?\"", "f07"], "f14": ["\"Did you know?\"", "f16"], "f15": ["\"What if it follows us home?\"", "f06"]}

func radio_choices() -> Array:
	if stage != 1 or _busy or not hud.touch.buttons.radio[3]:
		return []
	var r := []
	for k: String in ASK:
		if not k in asked:
			r.append([ASK[k][0], _ask.bind(k)])
	if not asked.is_empty():
		r = r.slice(0, 2)
		r.append(["That's enough", _enough])
	return r

func _ask(k: String) -> void:
	_busy = true
	asked.append(k)
	hud.touch.buttons.radio[3] = false
	arms.talking = 1.0
	await say(k)
	arms.talking = 0.0
	await wait(1.2)
	await _mc(ASK[k][1])
	await wait(0.8)
	match asked.size():
		1: await _tell("ares", "f10", 0.6)
		2:
			if _here("reg"):
				await _tell("reg", "f11", 0.5)
		3: await _tell("gary", "f12", 0.6)
	_busy = false
	hud.touch.buttons.radio[3] = true
	if asked.size() == 3:
		_enough()

func _enough() -> void:
	if _busy or stage != 1:
		return
	_busy = true
	hud.touch.buttons.radio[3] = false
	hud.choices = []
	await _mc("f09")
	await wait(1.6)
	# nobody says anything to that. They say it to each other
	await _tell("zebra", "f20", 0.9)
	await _tell("kepler" if _here("kepler") else "buttons", "f22" if _here("kepler") else "f23", 0.8)
	await _tell("nibs" if _here("nibs") else "zebra", "f24" if _here("nibs") else "f25", 0.8)
	await _tell("gary", "f26", 1.2)
	await _tell("ares", "f27", 0.6)
	await _tell("zebra", "f28", 1.0)
	await _tell("ares", "f29", 0.6)
	_busy = false
	if not over:
		_up_to_you()

# ---- it's up to you ------------------------------------------------------------------------------------------------------

func _up_to_you() -> void:
	stage = 2
	await _unstrap()
	things.line = Thing.put(self, pod.line_.global_position + Vector3(0, 0.02, 0.05), "Shut the line", _line, 1.35)
	things.go = Thing.put(self, pod.go_.global_position + Vector3(0, 0, 0.08), "Tell them you're go", _go_aloud, 1.35)
	things.off = Thing.put(self, pod.off_.global_position + Vector3(0, 0, 0.04), "Lift the cover", _off, 1.35)
	var tape := Props.top(pod.set_.parts.pr_medkit_1)
	var player_ := Props.place_base(Props.put(self,"tape",tape,0.9,1.0,40.0),to_local(tape))
	things.tp5 = Thing.put(self, Props.center(player_), "Play the recording", func(): pass, 1.6)
	things.tp5.used = func():
		things.tp5.on = false
		Sfx.ui("button", -6.0)
		await Radio.say("tp5", things.tp5, {"world": true, "tape": false})
		if not over and is_instance_valid(things.tp5):
			things.tp5.on = true
	for c: String in crew:
		crew[c].gaze = player.cam
	hud.tell("LINE, GO, and ALL OFF. There's no hurry, and there's no wrong one.", 8.0)

func everything() -> bool:
	if not gone.is_empty():
		return false
	for c: Array in Game.tapes().values():
		if c[0] < c[1]:
			return false
	return true

## He was standing at the front.
func _wheres_gary() -> void:
	_busy = true
	for k in ["line", "go", "off"]:
		things[k].on = false
	hud.touch.buttons.thumb[3] = false
	await Game.fade(1.0, 0.25)
	crew.gary.queue_free()
	crew.erase("gary")
	await wait(0.4)
	Game.fade(0.0, 0.5)
	await wait(0.6)
	await _tell("nibs", "f30", 0.5)
	await _tell("reg", "f31", 0.6)
	things.gary = Thing.put(self, Vector3(0, 0.6, pod.data.door + 0.1), "Go and find Gary", func(): _end("neighbors"), 1.7)
	hud.tell("The door's still open.", 4.0)
	for k in ["line", "go", "off"]:
		things[k].on = true
	things.go.on = not shut
	hud.touch.buttons.thumb[3] = shut
	_busy = false

func _line() -> void:
	if _busy or over:
		return
	_busy = true
	if not shut:
		if once("plea"):
			# they'd rather you didn't. They get most of the way through saying so
			_mc("f40")
			await wait(minf(2.6, Voice.length("f40") * 0.55))
		Radio.cut()
		Voice.shush("f40")
		pod.shut_line(true)
		Controls.buzz(40, 0.7)
		shut = true
		things.line.label = "Open the line"
		things.go.on = false
		hud.touch.buttons.thumb[3] = true
		await wait(0.6)
		hud.tell("Nobody can hear you now. So you'll have to show them.", 5.0)
	else:
		pod.shut_line(false)
		shut = false
		things.line.label = "Shut the line"
		things.go.on = true
		hud.touch.buttons.thumb[3] = false
	_busy = false

func _off() -> void:
	if _busy or over:
		return
	if once("cover"):
		pod.open_cover()
		things.off.label = "Turn everything off"
		return
	_end("dead")

func _go_aloud() -> void:
	if not _busy and not shut:
		_end("goodwill")

func _end(which: String) -> void:
	if over or ending != "":
		return
	ending = which
	_busy = true
	hud.playing = false
	for k in things:
		if is_instance_valid(things[k]):
			things[k].on = false
	for b in ["radio", "thumb", "hint"]:
		hud.touch.buttons[b][3] = false
	Game.progress.done.ending = which
	Game.save()
	match which:
		"launch", "goodwill": _launch()
		"dead": _dark()
		"neighbors":
			player.free = false
			Sfx.ui("hatch", -4.0)
			await wait(0.8)
			_leave("after", 1.6)

func _leave(scene: String, secs := 1.4) -> void:
	over = true
	if Game.testing:
		return
	for k in _loops.keys():
		hush_(k, secs)
	air_of("", 0.0, secs)
	await Game.fade(1.0, secs)
	Game.go("res://scenes/%s.tscn" % scene, 0, 0.05)

# ---- go -----------------------------------------------------------------------------------------------------------------

func _launch() -> void:
	stage = 3
	player.free = false
	if shut:
		arms.show_thumb = 1.0
		Controls.buzz(16, 0.4)
	else:
		await say("f50")
	# round the ring, one at a time, and nobody says it
	for k: String in ["zebra", "buttons", "reg", "nibs", "kepler", "gary"]:
		if not crew.has(k):
			continue
		var b: CrewBody = crew[k]
		create_tween().tween_method(func(v: float): b.aims.r = [Vector3(0.30, -0.42, -0.85), Vector3(0.0, 0.75, -0.66), v], 0.0, 1.0, 0.5)
		await wait(0.42)
	await wait(1.4)
	arms.show_thumb = 0.0
	await Game.fade(1.0, 0.4)
	_strap()
	player.watch(Vector3(0, 1.25, -2.0), 0.3)
	for k: String in crew:
		crew[k].aims = {}
		crew[k].gaze = pod.panel
	crew.gary.position = Vector3(-0.60, 0, -1.12)
	crew.gary.rotation.y = 0.35
	Game.fade(0.0, 0.6)
	await wait(1.2)
	player.let_go()
	crew.gary.aims.r = [Vector3(0.55, -0.12, -0.80), Vector3(0.30, 0.0, -0.95), 1.0]
	await wait(1.6)
	pod.push_go(2.2)
	await wait(2.2)
	Sfx.ui("ignition", -4.0)
	Controls.buzz(400, 0.9)
	loop_("rumble", "rumble", -8.0, "Ship")
	_fly = 0.0
	crew.gary.aims = {}
	if not shut:
		if not Game.testing:
			_loops.music = Sfx.ui("music_go", -8.0, 1.0, "Music")
		await wait(3.0)
		if _here("nibs"):
			await say("f51")
		else:
			await say("f52")
		await wait(1.0)
		await _mc("f08")
	while _fly >= 0.0 and _fly < 34.0 and not over:
		await get_tree().process_frame
	_float()
	if shut:
		# all the way home, and not a word
		await wait(9.0)
		player.watch(pod.line_.global_position + Vector3(0, 0.1, 0), 2.6)
		await wait(4.0)
		Sfx.ui("click", -5.0)
		Controls.buzz(12, 0.3)
		pod.signal_as(Game.LISTENING)
		hud.subs.append({"name": "THE RADIO", "color": Game.LISTENING, "text": "[click]", "left": 2.4, "at": null, "click": false, "suit": false, "id": "", "again": false})
		await wait(0.7)
		for k: String in crew:
			crew[k].gaze = pod.line_.global_position
		await wait(2.6)
		ending = "launch"
		_leave("after", 0.06)
	else:
		await wait(5.0)
		pod.signal_as(Game.LISTENING)
		await Radio.say("ring13", pod.line_.global_position, {"world": true, "copy": true, "tape": false})
		_look_at("ares")
		await wait(1.6)
		await say("f53")
		await wait(2.4)
		_leave("press", 1.6)

func _flying(dt: float) -> void:
	_fly += dt
	var t := _fly
	if t < 34.0:
		player.shake = maxf(player.shake, 0.55 * smoothstep(0.0, 1.0, t) * (1.0 - 0.6 * smoothstep(12.0, 20.0, t)) * float(Game.settings.bob) * 0.6 * (1.0 - smoothstep(32.0, 34.0, t)))
	if space == null:
		alt = 1.3 * maxf(0.0, t - 0.8) * maxf(0.0, t - 0.8)
		below.position.y = -alt
		below.rotation.x = -0.10 * smoothstep(4.0, 14.0, t)
		# what the engine kicks up, and then what the wind left up here
		pod.haze(maxf(0.92 * smoothstep(0.2, 1.4, t) * (1.0 - smoothstep(2.6, 5.0, t)), smoothstep(10.5, 13.0, t)))
		if t > 13.2:
			below.queue_free()
			get_node("Morning").queue_free()
			space = Space.new()
			add_child(space)
			space.height = 1.0
			space.env.ambient_light_energy = 0.30
			space.env.ambient_light_color = Color(1.0, 0.82, 0.66)
			space.mars.visible = true
			space.mars.get_node("Ball").rotate_y(1.9)
			space.mars.position = Vector3(12, -99, -86)
			space.earth.visible = true
			space.earth.scale = Vector3.ONE * 0.022
			space.earth.position = Vector3(-80, 8, -160)
	else:
		pod.haze(1.0 - smoothstep(13.6, 17.0, t), Color(0.74, 0.44, 0.27).lerp(Color(0.25, 0.14, 0.12), smoothstep(13.4, 17.0, t)))
		space.mars.position = Vector3(12, -99 - 3.5 * smoothstep(14.0, 60.0, t), -86 - (t - 13.0) * 0.04)
	if t >= 34.0 and once("cut"):
		hush_("rumble", 0.25)
		Sfx.ui("cutoff", -6.0)

func _float() -> void:
	_drift.append([_sheet, Vector3(0.10, 0.16, 0.05), Vector3(0.004, 0.030, -0.012)])
	var ball := Props.put(self, "baseball", Vector3(0.55, 0.95, -0.2), 0.3, 1.0)
	_drift.append([ball, Vector3(0.4, 0.2, 0.3), Vector3(-0.012, 0.016, 0.004)])
	crew.gary.float_at(Vector3(-0.55, 1.25, -0.95), 0.4)

# ---- or don't ------------------------------------------------------------------------------------------------------------

func _dark() -> void:
	stage = 4
	player.free = false
	Radio.cut()
	Voice.stop_all()
	pod.press_off()
	Sfx.ui("breaker", 0.0, 0.8)
	Controls.buzz(80, 0.9)
	await wait(0.15)
	Sfx.ui("power_down", -2.0, 0.9)
	pod.shut_line(true)
	hush_("hum", 1.2)
	air_of("", 0.0, 1.5)
	var t := create_tween().set_parallel()
	t.tween_method(func(v: float): pod.set_.set_power(v, 1.0), 1.0, 0.0, 0.5)
	for l: OmniLight3D in find_children("Fill*", "OmniLight3D", false, false):
		if l.position.z > -1.0:
			t.tween_property(l, "light_energy", 0.0, 0.5)
	t.tween_property(env, "ambient_light_energy", 0.10, 0.5)
	await wait(3.4)
	_look_at("ares")
	await say("f41")
	await wait(2.4)
	_leave("press", 2.4)

# ---- every frame ------------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	super(dt)
	_t += dt
	if player == null:
		return
	if _fly >= 0.0:
		_flying(dt)
	for d: Array in _drift:
		var n: Node3D = d[0]
		n.rotate_object_local(Vector3.UP, d[1].y * dt)
		n.rotate_object_local(Vector3.RIGHT, d[1].x * dt)
		n.position += (d[2] as Vector3) * dt
		n.position.y = minf(n.position.y, 1.9)
	if over:
		return
	if stage == 2 and not _busy:
		if shut and Controls.tapped("thumb"):
			_end("launch")
		elif things.has("tp5") and everything() and once("gary"):
			_wheres_gary()

func goal() -> Variant:
	if stage == 2:
		return things.gary if things.has("gary") else pod.panel
	return null

func unhurried() -> bool:
	return true

func caught(_by: Node) -> void:
	pass

func hint() -> void:
	match stage:
		1: hud.tell("Use the radio, or don't.", 4.0)
		2: hud.tell("The panel's over the door. LINE, GO, ALL OFF.", 5.0)
