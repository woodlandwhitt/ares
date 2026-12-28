extends Level
## Chapter 7, "Interesting Bones". You're Reg, and there's air in the cargo hall, and nobody's flown in it for thirty years.
## Then there's what's under the floor. Then you're Gary, and it's two hundred and forty feet, and nobody says a word.

# the first crew, taking turns: [line, whose helmet]
const TALK := [["ring1", "marsh"], ["ring2", "delacroix"], ["ring3", "pruitt"], ["ring4", "delacroix"], ["ring5", "human"], ["ring6", "okafor"], ["ring11", "human"], ["ring12", "pruitt"], ["ring7", "okafor"], ["ring8", "crewman"], ["ring9", "marsh"], ["ring10", "crewman"]]
const TAPES := {"crewman": "six1", "marsh": "six2", "pruitt": "six3", "delacroix": "six4", "okafor": "six5", "human": "six6"}
const NAMES := {"crewman": "Hale", "marsh": "Marsh", "pruitt": "Pruitt", "delacroix": "Delacroix", "okafor": "Okafor", "human": "Lindqvist"}
# and what it's put in the new places
const OURS := {"ares": "ring13", "zebra": "ring14", "kepler": "x9", "nibs": "x15", "buttons": "ring15", "reg": "ring16"}
const ORDER := [0, 5, 2, 7, 3, 1, 6, 8, 4]
const GARY := 0.355                        # metres a second, with a spool

var hall: Hall
var tube: Tube
var stage := 0                            # 0 helmets together, 1 the door, 2 the hall, 3 the tube, 4 the call, 5 the way up, 6 round the hatch, 7 Gary, 8 the wire's across
var crew := {}
var things := {}
var flight: Flight
var wings: Wings
var hosts: Array[Host] = []
var heard := {}
var told := 0
var calls := 0
var got := 0
var said_back := false
var lost := false                         # Reg
var gone := []                            # who isn't here, from before
var _loops := {}
var _busy := false
var _talking := false                     # the horns
var _gen := 0                             # which time round
var _turn := 0
var _horn := 0
var _echo: Echo
var _hand: Node3D
var _spool: Node3D
var roof: Roof                            # what's up there
var trams: Trams                          # how he gets about
var snags: Array[Vector3] = [Vector3(7.14, 24, 0.32), Vector3(11.11, 29, 0.4), Vector3(0.48, 34, 0.35), Vector3(8.95, 39, 0.2), Vector3(5.78, 48, 0.35), Vector3(7.22, 50, 0.35), Vector3(4.93, 55, 0.45)]
var _walked := 0.0
var _in_hall := 0.0
var _wire: MeshInstance3D
var _wire_im: ImmediateMesh
var _laid: Array[Vector3] = []
var _clips: Array[Vector3] = []
var _hurry := 0.0                         # Gary Time
var _still := 0.0
var _bump: Host
var _bump_t := 0.0
var _bumps := 0
var _wind_db := -60.0
var _dive := false
var _silence := 0.0
var _call_t := 0.0
var _speaking := false                    # Reg's on the air
var _told_at := 0.0
var _start := 0
var _lamp: SpotLight3D

func _ready() -> void:
	chapter = "bones"
	base("reg")
	process_priority = 5
	for k in ["kepler", "nibs"]:
		if bool(Game.progress.done.get("lost_" + k, false)):
			gone.append(k)
	Voice.started.connect(_mouths)
	var cp := Game.checkpoint
	hud.claims = {}
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[3] = false
	if cp == 0:
		for k in ["bird", "rocks", "said_night"]:
			Game.progress.done.erase(k)
	match cp:
		0: _together()
		1:
			_build_hall()
			_enter()
		2, 3:
			_build_tube()
			_below(cp)
		4:
			lost = bool(Game.progress.done.get("lost_reg", false))
			told = int(Game.progress.done.get("bones_told", 0))
			_round_the_hatch()
		_:
			lost = bool(Game.progress.done.get("lost_reg", false))
			_across()

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	Voice.thin_air(false)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if crew.has(l.who) and is_instance_valid(crew[l.who]):
		crew[l.who].say(id)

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

func _here(k: String) -> bool:
	return not k in gone and not (k == "reg" and lost)

func _headlamp(energy: float, reach := 14.0) -> void:
	if _lamp and is_instance_valid(_lamp):
		_lamp.queue_free()
	_lamp = SpotLight3D.new()
	_lamp.light_color = Color(1.0, 0.93, 0.80)
	_lamp.light_energy = energy
	_lamp.spot_range = reach
	_lamp.spot_angle = 34.0
	_lamp.spot_attenuation = 0.8
	_lamp.light_specular = 2.0                 # tells the ship's walls this one lights them properly
	_lamp.position = Vector3(0.12, 0.10, -0.05)
	player.cam.add_child(_lamp)

func _model(n: String, flip := false) -> MeshInstance3D:
	var s := (load("res://models/hand_%s.glb" % n) as PackedScene).instantiate()
	var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	m.owner = null
	m.get_parent().remove_child(m)
	s.free()
	m.material_override = Arms._mat(n)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if flip:
		m.scale.x = -1.0
	return m

func _become(id: String) -> void:
	if String(player.who.id) != id:
		var old := player
		player = Player.new()
		add_child(player)
		player.setup(id)
		hud.player = player
		old.remove_from_group("player")
		old.queue_free()
		_lamp = null
		_hand = null
	places[id] = player

func _clear_things() -> void:
	for k in things:
		if is_instance_valid(things[k]):
			things[k].queue_free()
	things.clear()

func _clear_crew() -> void:
	for k in crew:
		crew[k].queue_free()
	crew.clear()

# ---- the two places ---------------------------------------------------------------------------------------------------

func _build_hall() -> void:
	if tube:
		tube.queue_free()
		tube = null
	for h in hosts:
		h.queue_free()
	hosts.clear()
	hall = Hall.new()
	add_child(hall)
	player.surface = "hull"
	air_of("air_hall")
	Voice.thin_air(false)

func _build_tube() -> void:
	if hall:
		hall.queue_free()
		hall = null
	tube = Tube.new()
	add_child(tube)
	player.surface = "dust"
	air_of("air_tube")
	Voice.thin_air(false)
	for k: String in gone:
		tube.fill(k)
	if lost:
		tube.fill("reg")
	var at := [[23, 0.3], [31, -0.45], [38, 0.62], [48, -0.5], [54, 0.3], [67, -0.1]]
	for i in 6:
		_host("h%d" % i, tube.at(at[i][0], at[i][1]), i * 1.1)

func _host(id: String, at: Vector3, yaw: float) -> void:
	var h := Host.new()
	h.level = self
	h.id = id
	h.hears = 110.0
	h.pace = 0.50
	h.rotation.y = yaw
	add_child(h)
	h.position = at
	h._turn = yaw
	var b := HostBody.new()
	h.add_child(b)
	h.body = b
	hosts.append(h)

## They go straight to it, except that nobody walks through the ring.
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	return tube.path(from, to, _speaking) if tube else PackedVector3Array([from, to])

func open_at(p: Vector3) -> bool:
	if tube == null:
		return true
	return absf(p.x - tube._mid(p.z)) < tube.wide(p.z) * 0.86 and p.z > 9.0 and p.z < 82.0

func _physics_process(_dt: float) -> void:
	if tube:
		for h in hosts:
			h.position.y = tube.height(h.position.x, h.position.z)
		var p := player.global_position
		if stage in [3, 4, 5, 7] and player.free:
			var z := clampf(p.z, 1.0, 83.4 if stage == 7 else 76.0)
			var w := tube.wide(z) * 0.90
			var x := clampf(p.x, tube._mid(z) - w, tube._mid(z) + w)
			if x != p.x or z != p.z:
				player.global_position = Vector3(x, p.y, z)

# ---- helmets together --------------------------------------------------------------------------------------------------

func _together() -> void:
	stage = 0
	Game.reach("bones", 0)
	_build_hall()
	hud.playing = false
	hud.helmet = true
	hud.display = 0.0
	player.free = false
	player.global_position = Vector3(0, 0.03, -1.35)
	player.limit = Vector2(0.9, 0.5)
	player.limit_at = 0.0
	player.face(0.0, 0.06)
	_headlamp(0.0)
	# everybody, as close as helmets go
	var ring := ["buttons", "ares", "zebra", "nibs", "kepler", "gary"].filter(_here)
	var mid := Vector3(0, 0, -2.02)
	for i in ring.size():
		var k: String = ring[i]
		var a := lerpf(-2.05, 2.05, i / float(ring.size() - 1))
		var b := CrewBody.make(k)
		add_child(b)
		var r: float = 0.50 + 0.06 * float(CrewBody.BODY[k][1])
		b.position = mid + Vector3(sin(a) * r, {"nibs": 0.62, "buttons": 0.30, "gary": 0.10}.get(k, 0.0), -cos(a) * r)
		b.rotation.y = atan2(b.position.x - mid.x, b.position.z - mid.z)
		b.play("Idle", 0.6)
		b.gaze = player.cam
		if b.position.y > 0.01:                    # some of them are standing on things
			var wide: float = {"nibs": 0.26, "gary": 0.52}.get(k, 0.34)       # narrow, or the next one along is standing in it
			var box := hall._part(self, hall._cube(Vector3(wide, b.position.y, wide)), hall._mat(Color("8a5a34"), 0.7), Vector3(b.position.x, b.position.y * 0.5, b.position.z), Vector3(0, a, 0))
			var body := StaticBody3D.new()
			var c := CollisionShape3D.new()
			var q := BoxShape3D.new()
			q.size = Vector3(wide, b.position.y, wide)
			c.shape = q
			body.add_child(c)
			box.add_child(body)
		crew[k] = b
		places[k] = b
	if crew.has("kepler"):
		crew.kepler.neck = 0.75
	if crew.has("buttons"):
		crew.buttons.droop = 0.6
	if crew.has("nibs"):
		crew.nibs.shiver = 0.004
	var l := OmniLight3D.new()                     # all those faces, lit by one another
	l.light_color = Color(1.0, 0.86, 0.68)
	l.omni_range = 2.2
	l.light_energy = 0.8
	add_child(l)
	l.position = mid + Vector3(0, 1.35, 0)
	if not Game.testing:
		loop_("breath", "breath", -26.0, "Suit")
		Game.fade(0.0, 0.0)
		await hud.chapter_title("bones", 3.8)
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 1.6)
	await wait(0.9)
	Sfx.ui("knock", -14.0, 1.6)
	await say("q01")
	await wait(0.3)
	await say("q02")
	await wait(0.4)
	if crew.has("nibs"):
		await say("q05")
		await wait(0.2)
	if crew.has("kepler"):
		await say("q06")
		await wait(0.2)
	await say("q07")
	await wait(0.4)
	await say("q09")
	await wait(0.3)
	crew.ares.gaze = player.cam
	await say("q03")
	await wait(0.4)
	await say("q04")
	await wait(0.3)
	await say("q08")
	l.queue_free()
	await wait(0.4)
	player.limit = Vector2.ZERO
	player.watch(Vector3(0, 1.3, 3.0), 1.2)
	for k in crew:
		crew[k].gaze = null
	await wait(1.1)
	Sfx.ui("door", -2.0, 0.8, "Ship")
	Controls.buzz(240, 0.5)
	hall.open_door(3.2)
	await wait(1.4)
	Sfx.ui("air_in", -8.0, 0.8)
	await wait(1.6)
	player.let_go()
	_enter()

# ---- the hall ----------------------------------------------------------------------------------------------------------

func _enter() -> void:
	stage = 2
	Game.reach("bones", 1)
	if Game.checkpoint >= 1 and crew.is_empty():
		player.global_position = Vector3(0, 0.03, -0.9)
		player.face(PI, 0.05)
		Game.fade(1.0, 0.0)
		Game.fade(0.0, 1.0)
		hall.open_door(0.05)
	_headlamp(0.7, 10.0)
	hud.playing = true
	hud.display = 1.0
	hud.note = "REG"
	hud.note_t = 2.2
	hud.claims = {"AIR OUTSIDE": "0.00 BAR", "HEARTBEATS": "1"}
	player.free = true
	wings = Wings.new()
	player.cam.add_child(wings)
	flight = Flight.new()
	flight.start(player, wings)
	roof = Roof.new()
	hall.add_child(roof)
	roof.setup(self)
	things.bed = roof._bed_thing
	for a: Array in hall.data.heat:
		flight.heat.append(Vector3(a[0], 0, a[1]))
	loop_("gust", "wind", -60.0, "Suit")
	_first_air()

func _first_air() -> void:
	while player.global_position.z < 1.2 and not over:
		await get_tree().process_frame
	hud.claims["AIR OUTSIDE"] = "0.71 BAR"
	await say("q10")
	await wait(0.3)
	await say("q11")
	await wait(0.5)
	await say("q12")
	await wait(0.4)
	if not flight.on and flight.flapped == 0:
		await say("q13")
	_said.wings = true
	hud.touch.buttons.jump[0] = "WINGS"
	hud.tell("Tap WINGS. Then go wherever you look." if Controls.on_phone() else "Space opens your wings. Then go wherever you look.", 6.0)

func _hall(dt: float) -> void:
	if not _said.has("wings") or _busy:
		return
	roof.tick(dt)
	if roof.lying:
		pass
	elif not flight.on:
		if player.free and Controls.tapped("jump"):
			_wings_out()
		elif player.velocity.y < -2.4 and flight.flapped > 0:
			flight.take_off(3.0)                       # walked off something. It doesn't matter
	else:
		_soar(dt)
	_wind_db = lerpf(_wind_db, lerpf(-34.0, -9.0, clampf((flight.speed - 2.5) / 12.0, 0.0, 1.0)) if flight.on else -60.0, 1.0 - exp(-dt * 3.0))
	if _loops.has("gust") and is_instance_valid(_loops.gust):
		_loops.gust.volume_db = _wind_db
		_loops.gust.pitch_scale = 0.9 + flight.speed * 0.05
	_pick_up()
	_in_hall += dt
	if flight.up_time + maxf(0.0, _in_hall - flight.up_time) * 0.6 > 85.0 and not roof.lying and once("under"):       # a good long go at it, even if he'd rather walk
		_under()
	if player.global_position.z > 52.0 and player.global_position.y > 8.5 and once("window"):
		chat(["q25"])

func _wings_out() -> void:
	flight.take_off()
	hud.touch.buttons.jump[0] = "FLAP"
	if once("first"):
		# the only time the game lets go of you completely: nothing on the glass, nothing to do
		Sfx.ui("feathers", -4.0)
		if not Game.testing:
			_loops.music = Sfx.ui("music_flight", -5.0, 1.0, "Music")
		create_tween().tween_property(hud, "display", 0.0, 1.6)
		hud.claims = {}
		_joy()

func _joy() -> void:
	await wait(1.6)
	await say("q14")
	await wait(2.6)
	await say("q15")
	await wait(16.0)
	if stage == 2 and quiet():
		await say("q16")

func _soar(_dt: float) -> void:
	if flight.speed > 12.5 and not _dive and quiet() and once("ha"):
		_dive = true
		chat(["q17"])

func _pick_up() -> void:
	for b: Dictionary in hall.bones:
		if b.got or player.global_position.distance_to(b.at) > 2.1:
			continue
		b.got = true
		got += 1
		Sfx.ui("pick", -5.0, 0.9 + got * 0.03)
		Controls.buzz(18, 0.5)
		Game.progress.bones = maxi(int(Game.progress.get("bones", 0)), got)
		var n: Node3D = b.node
		var t := create_tween().set_parallel()
		t.tween_property(n, "scale", Vector3.ONE * 0.05, 0.3)
		t.tween_property(n, "global_position", player.cam.global_position - player.cam.global_basis.z * 0.4 - Vector3.UP * 0.3, 0.3)
		t.chain().tween_callback(n.queue_free)
		if b.real:
			_bird()
			continue
		var rocks: int = hall.bones.filter(func(q): return q.got and not q.real).size()
		Game.progress.done.rocks = rocks
		hud.note = "%d" % rocks
		hud.note_t = 1.6
		if quiet():
			match rocks:
				1: chat(["q18"])
				3: chat(["q19"])
				5: chat(["q20"])
				8: chat(["q21"])
				11: chat(["q22"])

func _bird() -> void:
	Game.progress.done.bird = true
	Game.save()
	await settled()
	chat(["q23", "q24"])
	await settled()
	if stage == 2 and not over:
		hud.tell("A tiny leg band. WARD 07. Someone has engraved a spoon on the inside.", 6)

## Somebody's talking, down there. It was there the whole time.
func _under() -> void:
	loop_("murmur", "murmur", -14.0, "Ship", hall.lid)
	hall.lid.light_energy = 3.0
	await settled()
	await say("q26")
	things.hatch = Thing.put(self, Vector3(hall.data.hatch[0], 0.3, hall.data.hatch[1]), "Climb down", _down, 3.6)
	hud.touch.buttons.ability[3] = false
	if flight.on:
		hud.tell("There's no hurry.", 4.0)

func _down() -> void:
	if _busy:
		return
	_busy = true
	things.hatch.on = false
	if roof.lying:
		roof.up()
	if flight.on:
		flight.land()
	player.free = false
	hud.touch.buttons.jump[0] = "JUMP"
	player.watch(Vector3(hall.data.hatch[0], -1.0, hall.data.hatch[1]), 0.8)
	await wait(0.8)
	for i in 3:
		Sfx.ui("knock", -3.0, 0.9, "Ship")
		Controls.buzz(20, 0.4)
		await wait(0.32)
	await say("q51")
	if _loops.has("music") and is_instance_valid(_loops.music):
		create_tween().tween_property(_loops.music, "volume_db", -60.0, 2.5)
	await say("q27")
	await Game.fade(1.0, 1.0)
	if over:
		return
	for k in _loops.keys():
		hush_(k, 0.2)
	roof = null
	_clear_things()
	_clear_crew()
	wings.queue_free()
	wings = null
	flight = null
	player.pilot = null
	player.cam.fov = player.who.fov
	player.let_go()
	_build_tube()
	_busy = false
	_below(2)

# ---- under the floor --------------------------------------------------------------------------------------------------

func _below(cp: int) -> void:
	stage = 3
	Game.reach("bones", cp)
	player.velocity = Vector3.ZERO
	player.global_position = tube.at(1.7) + Vector3.UP * 0.05
	player.face(PI, -0.06)
	player.free = true
	_headlamp(1.5, 13.0)
	hud.playing = true
	hud.helmet = true
	hud.display = 1.0
	hud.claims = {"AIR": "SUIT ONLY", "HEARTBEATS": "1"}
	hud.vitals = []
	for i in tube.heads.size():
		hud.vitals.append([tube.heads[i].node, String(NAMES[tube.heads[i].who]).to_upper(), 0, 0.42])
	for h in hosts:
		hud.vitals.append([h, "SUIT", 0, 2.1])
	for h: Dictionary in tube.heads:
		things["head_" + String(h.who)] = Thing.put(self, h.node.global_position, "Listen to %s" % NAMES[h.who], _listen.bind(h.who), 2.0)
	for s: Dictionary in tube.stands:
		things["new_" + String(s.who)] = Thing.put(self, s.at, "Listen", _new.bind(s.who), 1.7)
		things["new_" + String(s.who)].on = false
	things.ladder = Thing.put(self, tube.at(0.7) + Vector3.UP * 1.2, "Climb up", _climb, 2.2)
	things.ladder.on = false
	loop_("breath", "breath", -25.0, "Suit")
	loop_("tube", "drone", -27.0, "Ship")
	_horns(true)
	_keep_off(true)
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 1.6)
	if cp >= 3:
		for k in TAPES:
			heard[k] = true
		player.global_position = tube.at(44.0, 0.30) + Vector3.UP * 0.05
		player.face(0.6, 0.0)
		_said.why = true
		_the_call()
		return
	await wait(1.6)
	await say("q28")
	await wait(0.6)
	await say("q76")
	hud.tell("Keep out of their way. They're only listening to the horns.", 5.0)
	while player.global_position.distance_to(tube.ring) > 15.0 and not over:
		await get_tree().process_frame
	await say("q29")
	await wait(0.5)
	await say("q30")

## The horns: one after another, for ever, and always from somewhere else.
## Nobody walks through the ring of helmets. Not even them. So it's somewhere you can stand and listen, until the call comes.
func _keep_off(on: bool) -> void:
	var r := Vector3(tube.ring.x, tube.ring.z, 1.75)
	snags.erase(r)
	if on:
		snags.append(r)

func _horns(on: bool) -> void:
	if on == _talking:
		return
	_talking = on
	_gen += 1
	if on:
		_round()
		_murmur()

func _round() -> void:
	var mine := _gen
	while _talking and mine == _gen and not over and tube:
		if _silence > 0.0:
			await get_tree().process_frame
			continue
		var t: Array = TALK[_turn % TALK.size()]
		_turn += 1
		var id: String = t[0]
		tube.glow(t[1], true)
		_horn += 1
		await Radio.say(id, _next_horn(), {"world": true, "bus": "Ship", "copy": true, "tape": false})
		if tube == null or over or mine != _gen:
			return
		tube.glow(t[1], false)
		if id == "ring10":                          # and nobody ever has
			if said_back:
				await wait(0.5)
				if _silence <= 0.0:
					await Radio.say("ring18", _next_horn(), {"world": true, "bus": "Ship", "copy": true, "tape": false})
				await wait(0.6)
			else:
				if once("last") and stage == 3 and heard.size() >= 1:
					chat(["q32"])
				await wait(1.9)
		else:
			await wait(randf_range(0.15, 0.55))

func _next_horn() -> Vector3:
	var h: Variant = trams.horn() if trams else null
	return h if h != null else tube.horns[ORDER[_horn % ORDER.size()]]

## Under that, the new ones: things we've said.
func _murmur() -> void:
	var mine := _gen
	while _talking and mine == _gen and not over and tube:
		await wait(randf_range(2.5, 5.5))
		if tube == null or over or not _talking or mine != _gen or _silence > 0.0 or (trams and trams.stop >= 0):
			continue
		var k: String = OURS.keys()[randi() % OURS.size()]
		var id: String = OURS[k]
		if k == "reg" and lost:
			id = "ring17"
		await Radio.say(id, tube.horns[randi() % tube.horns.size()], {"world": true, "bus": "Ship", "copy": true, "tape": false})

func _listen(k: String) -> void:
	if _busy or stage == 4:
		return
	if stage == 7:
		_say_it_back()
		return
	_busy = true
	things["head_" + k].on = false
	heard[k] = true
	var h: Dictionary = tube.heads.filter(func(q): return q.who == k)[0]
	player.watch(h.node.global_position, 0.6)
	player.free = false
	Sfx.ui("knock", -16.0, 1.7)
	await wait(0.35)
	hud.note = NAMES[k].to_upper()
	hud.note_t = 2.0
	# glass against glass, so it's only yours
	await Voice.speak(TAPES[k], null, "Suit")
	player.free = true
	player.let_go()
	_busy = false
	Controls.buzz(12, 0.3)
	if k == "human":
		chat(["q33"])
	elif heard.size() == 2:
		chat(["q31"])
	if heard.size() >= 4 and once("rounds"):
		await settled()
		hud.touch.buttons.ability[0] = "LAST ROUNDS"
		hud.touch.buttons.ability[3] = true
		hud.tell("Use LAST ROUNDS by the ring." if Controls.on_phone() else "Press F by the ring.", 5.0)

func ability() -> void:
	if stage == 3 and _said.has("rounds") and not _said.has("why") and not _busy and player.global_position.distance_to(tube.ring) < 7.0:
		_why()

## What the dust remembers: six of them, sitting in a ring.
func _why() -> void:
	_said.why = true
	_busy = true
	hud.touch.buttons.ability[3] = false
	Sfx.ui("rounds", -3.0)
	Controls.buzz(200, 0.3)
	tube.dim = 0.22
	_echo = Echo.new()
	add_child(_echo)
	var l := []
	var pose := ["listen", "stand", "low", "listen", "hold", "stand"]
	for i in 6:
		var a := i * TAU / 6.0 + 0.55
		var p := Vector3(tube.ring.x + sin(a) * 1.7, 0, tube.ring.z + cos(a) * 1.7)
		p.y = tube.height(p.x, p.z)
		l.append([pose[i], p, a + PI])
	_echo.setup(l)
	await _echo.rise()
	await say("q34")
	await wait(0.6)
	await say("q35")
	await wait(0.6)
	await say("q36")
	await _echo.settle()
	tube.dim = 1.0
	await wait(0.5)
	await say("q37")
	_busy = false
	await wait(0.6)
	for s: Dictionary in tube.stands:
		things["new_" + String(s.who)].on = true
	await say("q38")
	await wait(0.4)
	await say("q39")
	await wait(1.4)
	await say("q40")
	await wait(2.4)
	if stage == 3 and not over:
		_the_call()

func _new(k: String) -> void:
	things["new_" + k].on = false
	await Voice.speak(OURS[k] if not (k == "reg" and lost) else "ring17", null, "Suit")

# ---- the call ----------------------------------------------------------------------------------------------------------

func _the_call() -> void:
	stage = 4
	_keep_off(false)
	Game.reach("bones", 3)
	told = 0
	for k in things:
		if k.begins_with("head_") or k.begins_with("new_"):
			things[k].on = false
	hud.touch.buttons.ability[3] = false
	await wait(0.5)
	_call_t = 0.0
	_ares_calls()

## He's at the top of the ladder, and he's on the air, and they can all hear him.
func _ares_calls() -> void:
	calls += 1
	_horns(false)
	Radio.cut()
	Voice.stop_all()
	hush_("tube", 0.4)
	for h in hosts:
		h.pace = 1.05                                # that's a voice they haven't got
	await wait(0.7)
	var up := tube.at(1.0) + Vector3.UP * 7.0
	places.ares = up
	await say("q41" if calls % 2 else "ring19", {"at": up})
	if over or stage != 4:
		return
	if once("faced"):
		await wait(0.5)
		await say("q42")
		hud.touch.buttons.radio[3] = true
		hud.tell("If you answer, they'll come to you instead. Pick your spot, then use RADIO.", 7.0)
	_call_t = 2.2                                 # he's not going to stop. The horns have, to listen

func radio_choices() -> Array:
	if stage == 7:
		return trams.menu if trams else []
	if stage != 4 or _speaking or not _said.has("faced"):
		return []
	match told:
		0: return [["Tell him what it is", _tell.bind(1)], ["\"It's only rocks.\"", _tell.bind(0)]]
		1: return [["Tell him what it did", _tell.bind(2)], ["Say you're coming up", _tell.bind(9)]]
		2: return [["Say you're coming up", _tell.bind(9)], ["One more thing", _tell.bind(3)]]
	return []

func _tell(n: int) -> void:
	if stage != 4 or _speaking or over:
		return
	_speaking = true
	_horns(false)
	Radio.cut()
	Voice.stop_all()
	_told_at = Time.get_ticks_msec()
	for h in hosts:
		h.pace = 0.55
	match n:
		0:
			await say("q48")
			_done_talking()
		1:
			await say("q43")
			await wait(0.3)
			await say("q44")
			told = 1
		2:
			await say("q45")
			told = 2
			_speaking = false
			await wait(0.4)
			if stage == 4 and not over:
				await say("q46", {"at": tube.at(1.0) + Vector3.UP * 7.0})
		3:
			for h in hosts:
				h.pace = 0.95
			await say("q47")
			told = 3
			if not over:
				var near := hosts.any(func(h): return h.global_position.distance_to(player.global_position) < 4.2)
				if near:
					_taken()
				else:
					_done_talking()
		9:
			await say("q49")
			_done_talking()
	_speaking = false

func _done_talking() -> void:
	if stage != 4 or over:
		return
	stage = 5
	hud.touch.buttons.radio[3] = false
	things.ladder.on = true
	for h in hosts:
		h.pace = 0.62
	_horns(true)
	loop_("tube", "drone", -26.0, "Ship")
	hud.tell("Back to the ladder. Quietly.", 4.0)
	await wait(1.2)
	if stage == 5 and quiet():
		await say("q75")

func _climb() -> void:
	if stage != 5 or _busy:
		return
	_busy = true
	things.ladder.on = false
	player.free = false
	stage = 6
	player.watch(tube.at(0.6) + Vector3.UP * 5.0, 0.7)
	Sfx.ui("step_metal_1", -4.0)
	var t := create_tween()
	t.tween_property(player, "global_position:y", player.global_position.y + 2.6, 2.4)
	for i in 5:
		await wait(0.42)
		Sfx.ui("step_metal_%d" % (i % 4), -5.0)
		Controls.buzz(10, 0.3)
	await Game.fade(1.0, 0.7)
	if over:
		return
	_to_hatch()

## He stayed to finish.
func _taken() -> void:
	if over:
		return
	_busy = true
	stage = 6
	lost = true
	player.free = false
	hud.touch.buttons.radio[3] = false
	hud.choices = []
	hud.vitals = []
	_horns(false)
	for h in hosts:
		h.awake = false
	hush_("tube", 0.5)
	var by: Host = hosts[0]
	for h in hosts:
		if h.global_position.distance_to(player.global_position) < by.global_position.distance_to(player.global_position):
			by = h
	player.watch(by.global_position + Vector3.UP * 1.6, 1.4)
	for h in hosts:
		(h.body as HostBody).listen(player.global_position, 1.0)
		h.glow = 1.0
		h.speaking = true
	await wait(1.4)
	await Voice.speak("q50", null, "Suit")
	await Game.fade(1.0, 3.2)
	await wait(1.0)
	await Voice.speak("ring17", null, "Radio")
	await wait(1.6)
	Game.progress.done.lost_reg = true
	_to_hatch()

## Anybody else would start again from the last safe place. If he was telling them the last of it, he doesn't.
func caught(by: Node) -> void:
	if over or Game.has_meta("safe") and stage != 7:
		return
	if stage == 7:
		_met(by as Host)
		return
	if stage == 4 and _speaking and told == 2:
		return                                        # _taken() will have him
	if stage == 6:
		return
	super(by)

func _to_hatch() -> void:
	Game.progress.done.bones_told = told
	Game.progress.done.lost_reg = lost
	Game.save()
	for k in _loops.keys():
		hush_(k, 0.1)
	hud.vitals = []
	hud.claims = {}
	_horns(false)
	_clear_things()
	_busy = false
	_round_the_hatch()

# ---- round the hatch ---------------------------------------------------------------------------------------------------

func _round_the_hatch() -> void:
	stage = 6
	Game.reach("bones", 4)
	_become("gary")
	_build_hall()
	hall.open_door(0.05)
	hud.playing = false
	hud.helmet = false
	hud.display = 0.0
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[3] = false
	player.free = false
	player.look_scale = 0.62
	var mid := Vector3(hall.data.hatch[0], 0, hall.data.hatch[1])
	var spots := {"ares": [0.26, 2.3], "zebra": [0.84, 2.62], "buttons": [-0.24, 2.1], "reg": [1.42, 2.1], "kepler": [-0.70, 3.3], "nibs": [-1.40, 2.0]}
	for k: String in spots:
		if not _here(k):
			continue
		var a: float = spots[k][0]
		var b := CrewBody.make(k, true)               # there's air. They've all got their helmets off
		add_child(b)
		b.position = mid + Vector3(sin(a), 0.0, cos(a)) * float(spots[k][1])
		b.rotation.y = atan2(b.position.x - mid.x, b.position.z - mid.z)
		b.play({"zebra": "Idle_Lantern", "reg": "Idle_FoldArms"}.get(k, "Idle"), 0.8)
		b.gaze = player.cam if k == "ares" else null
		crew[k] = b
		places[k] = b
	if crew.has("nibs"):
		crew.nibs.shiver = 0.005
	crew.buttons.droop = 0.2
	_findings(mid)
	player.global_position = mid + Vector3(0.15, 0.03, -2.35)
	player.face(PI, 0.08)
	player.cam.fov = 60.0                              # close, the way it is when everybody's in one ring
	player.limit = Vector2(1.5, 0.7)
	player.limit_at = PI
	loop_("murmur", "murmur", -20.0, "Ship", hall.lid)
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 1.8)
	await wait(1.6)
	if lost:
		await wait(1.4)
	elif told == 0:
		await say("q77")
		await wait(0.4)
		await say("q78")
		await wait(0.5)
		if bool(Game.progress.done.get("bird", false)):
			for k in crew:
				crew[k].gaze = _keepsake
			await say("v29")
			if _here("kepler"):
				await wait(0.3)
				await say("v30")
				await wait(0.6)
				await say("v31")
		elif int(Game.progress.done.get("rocks", 0)) > 0:
			await say("v32")
		await wait(1.2)
	for k in crew:
		crew[k].gaze = crew.zebra if k != "zebra" else mid + Vector3(0, -1.0, 0)
	await say("q52")
	await wait(0.4)
	await say("q53")
	await wait(0.5)
	for k in crew:
		if k != "ares":
			crew[k].gaze = crew.ares
	await say("q54")
	await wait(0.5)
	await say("q56" if lost else "q55")
	await wait(1.6)
	await say("q57")
	for k in crew:
		crew[k].gaze = player.cam
	await wait(0.3)
	await say("q58")
	await wait(0.4)
	await say("q59")
	await wait(1.8)
	await say("q60")
	await wait(0.5)
	await say("q61" if _here("kepler") else "q62")
	await wait(0.3)
	await say("q63")
	await wait(1.0)
	# so they do the other thing
	for k: String in crew:
		var b: CrewBody = crew[k]
		create_tween().tween_method(func(v: float): b.aims.r = [Vector3(0.35, -0.55, -0.75), Vector3(0.0, 0.62, -0.78), v], 0.0, 1.0, 0.8 + randf() * 0.5)
	await wait(2.2)
	await say("q64")
	await wait(0.5)
	await Game.fade(1.0, 1.4)
	if over:
		return
	for k in _loops.keys():
		hush_(k, 0.2)
	player.limit = Vector2.ZERO
	player.cam.fov = player.who.fov
	_clear_crew()
	_across()

var _keepsake: Node3D

## Everything Reg picked up, in a row by the hatch. Mostly rocks.
func _findings(mid: Vector3) -> void:
	var n := 0
	var most := int(Game.progress.done.get("rocks", 0))
	for b: Dictionary in hall.bones:
		var node: Node3D = b.node
		if b.real:
			if bool(Game.progress.done.get("bird", false)) and not lost:
				node.position = mid + Vector3(1.12, 0.03, -1.12)
				b.got = true
				b.light.light_energy = 0.18
				_keepsake = node
		elif n < most and not lost:
			node.position = mid + Vector3(1.10 + (n % 2) * 0.13, 0.0, -0.86 + (n / 2) * 0.17 + sin(n * 2.3) * 0.03)
			b.got = true
			b.light.visible = false
			n += 1

# ---- Gary --------------------------------------------------------------------------------------------------------------

func _across() -> void:
	stage = 7
	Game.reach("bones", 5)
	_become("gary")
	if tube == null:
		_build_tube()
	hud.playing = true
	hud.helmet = true
	hud.display = 0.0
	hud.claims = {}
	hud.vitals = []
	player.surface = "dust"
	player.free = true
	player.look_scale = 0.55
	player.speed_scale = GARY / float(player.who.walk)
	player.global_position = tube.at(1.7) + Vector3.UP * 0.05
	player.velocity = Vector3.ZERO
	player.face(PI, -0.04)
	_start = Time.get_ticks_msec()
	hud.touch.buttons.jump[3] = false
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[0] = "GARY TIME"
	hud.touch.buttons.ability[3] = true
	_headlamp(1.3, 12.0)
	_hand = _model("sloth", true)
	player.cam.add_child(_hand)
	_hand.position = Vector3(-0.25, -0.17, -0.42)
	_hand.rotation = Vector3(0.10, -0.45, 0.0)
	_make_wire()
	for z: float in [19.0, 34.0, 50.0, 66.0]:
		var p := tube.at(z, 0.0)
		for w in tube.way.size() - 1:
			if tube.way[w].z <= z and tube.way[w + 1].z > z:
				p = tube.way[w].lerp(tube.way[w + 1], (z - tube.way[w].z) / (tube.way[w + 1].z - tube.way[w].z))
		p.x += 0.75
		p.y = tube.height(p.x, p.z)
		_stake(p)
		things["clip%d" % int(z)] = Thing.put(self, p + Vector3.UP * 0.82, "Hang the wire", _hang.bind("clip%d" % int(z), p + Vector3.UP * 0.86), 1.7)
	var hale: Dictionary = tube.heads.filter(func(q): return q.who == "crewman")[0]
	things.head_crewman = Thing.put(self, hale.node.global_position, "Say it back", _listen.bind("crewman"), 3.1)
	things.head_crewman.on = false
	loop_("breath", "breath", -23.0, "Suit")
	if _loops.has("breath"):
		_loops.breath.pitch_scale = 0.72
	loop_("tube", "drone", -29.0, "Ship")
	trams = Trams.new()
	trams.level = self
	add_child(trams)
	trams.setup()
	_horns(true)
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 2.2)
	if not Game.testing:
		_loops.music = Sfx.ui("music_walk", -9.0, 1.0, "Music")
	hud.note = "GARY"
	hud.note_t = 2.6
	await wait(5.0)
	if stage == 7:
		await Voice.speak("gg01", null, "Suit")
		hud.tell("They can't notice Gary. Take hold of one, and it'll carry you.", 6.5)
		await wait(8.0)
		if stage == 7 and trams.riding == null and once("gt"):
			hud.tell("Hold GARY TIME and the world goes by a lot faster than he does." if Controls.on_phone() else "Hold F and the world goes by a lot faster than he does.", 6.0)

func _stake(p: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("c89030")
	m.roughness = 0.6
	m.metallic = 0.3
	var c := CylinderMesh.new()
	c.top_radius = 0.018
	c.bottom_radius = 0.018
	c.height = 1.1
	var i := MeshInstance3D.new()
	i.mesh = c
	i.material_override = m
	add_child(i)
	i.position = p + Vector3.UP * 0.35
	var t := TorusMesh.new()
	t.inner_radius = 0.028
	t.outer_radius = 0.044
	t.rings = 18
	t.ring_segments = 8
	var j := MeshInstance3D.new()
	j.mesh = t
	j.material_override = m
	add_child(j)
	j.position = p + Vector3.UP * 0.93
	j.rotation.x = PI * 0.5

## The wire: from the ladder, through everywhere he's been, to the spool in his hand.
func _make_wire() -> void:
	_wire_im = ImmediateMesh.new()
	_wire = MeshInstance3D.new()
	_wire.mesh = _wire_im
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("d9622a")
	m.roughness = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wire.material_override = m
	_wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wire.custom_aabb = AABB(Vector3(-14, -2, -2), Vector3(28, 16, 90))
	add_child(_wire)
	_laid = [tube.at(0.6) + Vector3.UP * 3.0, tube.at(0.9) + Vector3.UP * 0.02]
	_spool = spool()
	player.cam.add_child(_spool)
	_spool.position = Vector3(-0.15, -0.285, -0.58)               # off his claws

## A drum of wire with a bar through it, hung off two claws.
static func spool() -> Node3D:
	var it := Node3D.new()
	var orange := StandardMaterial3D.new()
	orange.albedo_color = Color("c8541f")
	orange.roughness = 0.55
	orange.normal_enabled = true
	orange.normal_texture = _coils()
	orange.uv1_scale = Vector3(1, 2.2, 1)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("8a8378")
	steel.metallic = 0.7
	steel.roughness = 0.42
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("7d5a34")
	wood.roughness = 0.8
	var drum := Node3D.new()                              # the part that turns
	drum.name = "drum"
	drum.rotation.z = PI / 2
	it.add_child(drum)
	for a: Array in [[0.078, 0.010, -0.050, wood], [0.078, 0.010, 0.050, wood], [0.081, 0.004, -0.050, steel], [0.081, 0.004, 0.050, steel], [0.060, 0.092, 0.0, orange], [0.009, 0.165, 0.0, steel], [0.016, 0.118, 0.0, steel]]:
		var c := CylinderMesh.new()
		c.top_radius = a[0]
		c.bottom_radius = a[0]
		c.height = a[1]
		c.radial_segments = 40
		c.rings = 1
		var i := MeshInstance3D.new()
		i.mesh = c
		i.material_override = a[3]
		i.position.y = a[2]
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drum.add_child(i)
	for sx: float in [-0.050, 0.050]:                       # three holes in each cheek, so you can see it turn
		for q in 3:
			var c := CylinderMesh.new()
			c.top_radius = 0.013
			c.bottom_radius = 0.013
			c.height = 0.0125
			c.radial_segments = 16
			var i := MeshInstance3D.new()
			i.mesh = c
			i.material_override = steel
			i.position = Vector3(cos(q * TAU / 3) * 0.045, sx, sin(q * TAU / 3) * 0.045)
			i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			drum.add_child(i)
	# the wire handle, up over the top
	var r := 0.0032
	var pts := [Vector3(-0.080, 0, 0), Vector3(-0.080, 0.075, 0), Vector3(-0.060, 0.106, 0), Vector3(0.060, 0.106, 0), Vector3(0.080, 0.075, 0), Vector3(0.080, 0, 0)]
	for k in 5:
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = pts[k].distance_to(pts[k + 1]) + r
		c.radial_segments = 10
		var i := MeshInstance3D.new()
		i.mesh = c
		i.material_override = steel
		i.position = (pts[k] + pts[k + 1]) / 2.0
		i.rotation.z = -atan2(pts[k + 1].x - pts[k].x, pts[k + 1].y - pts[k].y)
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.add_child(i)
	return it

static func _coils() -> Texture2D:
	var im := Image.create(4, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		var v := cos(y / 256.0 * TAU * 12.0)
		for x in 4:
			im.set_pixel(x, y, Color(0.5, 0.5 + 0.42 * v, 0.5 + 0.5 * sqrt(maxf(0.0, 1.0 - v * v * 0.7))))
	return ImageTexture.create_from_image(im)

func _hang(k: String, at: Vector3) -> void:
	if _busy:
		return
	_busy = true
	things[k].on = false
	player.free = false
	player.watch(at, 1.2)
	await wait(1.1)
	Sfx.ui("latch", -9.0, 1.2)
	Controls.buzz(20, 0.4)
	_laid.append(at)
	_clips.append(at)
	await wait(0.9)
	player.let_go()
	player.free = true
	_busy = false

func _string() -> void:
	var foot := player.global_position
	foot.y = tube.height(foot.x, foot.z) + 0.02
	if foot.distance_to(_laid[-1]) > 0.55 and not _busy:
		_laid.append(foot)
	_wire_im.clear_surfaces()
	_wire_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var hand := _spool.global_position
	var pts: Array[Vector3] = []
	for i in _laid.size():
		pts.append(_laid[i])
		if i + 1 < _laid.size() and (_laid[i] in _clips or _laid[i + 1] in _clips):       # it hangs a little, off a hook
			for q in 5:
				var t := (q + 1) / 6.0
				var p := _laid[i].lerp(_laid[i + 1], t)
				p.y = maxf(p.y - sin(t * PI) * 0.14, tube.height(p.x, p.z) + 0.015)
				pts.append(p)
	for q in 8:
		var t := (q + 1) / 8.0
		var p := _laid[-1].lerp(hand, t)
		p.y -= sin(t * PI) * 0.16
		pts.append(p)
	var cam := player.cam.global_position
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		if a.distance_to(cam) > 34.0:
			continue
		var d := (b - a).normalized()
		var s1 := d.cross(Vector3.UP).normalized() * 0.006
		var s2 := d.cross(s1).normalized() * 0.006
		for s: Vector3 in [s1, s2]:
			for v: Array in [[a - s, s2], [a + s, s2], [b + s, s2], [a - s, s2], [b + s, s2], [b - s, s2]]:
				_wire_im.surface_set_normal(Vector3.UP)
				_wire_im.surface_add_vertex(v[0])
	_wire_im.surface_end()

## One of them's walked into him. It knows there's something there.
func _met(h: Host) -> void:
	if _bump or _bump_t > 0.0 or h == null or not h.awake or trams.riding or h == trams.patient or h.position.z > 68.0:
		return
	_bump = h
	_bumps += 1
	_still = 0.0
	h.awake = false
	h.walking = false
	(h.body as HostBody).freeze()
	Sfx.ui("listen", -7.0)
	Controls.buzz(90, 0.8)
	player.strain = 0.6
	if _bumps == 2:
		Voice.speak("q66", null, "Suit")

func _nose_to_nose(dt: float) -> void:
	_bump_t = maxf(0.0, _bump_t - dt)
	if _bump == null:
		return
	var h := _bump
	h.glow = 1.0
	h.speaking = true
	var d := player.global_position - h.global_position
	h.rotation.y = lerp_angle(h.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * 2.0))
	h._turn = h.rotation.y
	(h.body as HostBody).listen(player.cam.global_position, 1.0)
	_still = _still + dt if Vector2(player.velocity.x, player.velocity.z).length() < 0.05 else maxf(0.0, _still - dt * 2.0)
	if once("still"):
		hud.tell("Stand still. It'll lose interest. Everybody does.", 5.0)
	if _still > 4.2:
		h.awake = true
		h.speaking = false
		_bump = null
		_bump_t = 7.0

func _gary(dt: float) -> void:
	# Gary Time: he isn't slow. Everything else is in a hurry
	var want := 1.0 if Controls.held("ability") and not _busy else 0.0
	_hurry = move_toward(_hurry, want, dt / maxf(0.2, Engine.time_scale) * 1.6)
	trams.tick(dt)
	var ts := lerpf(1.0, trams.hurry(Vector2(player.velocity.x, player.velocity.z).length() < 0.02), _hurry * _hurry)
	Engine.time_scale = ts
	AudioServer.playback_speed_scale = lerpf(1.0, 1.7, _hurry)
	player.speed_scale = GARY / float(player.who.walk) / ts
	hud.touch.buttons.ability[0] = "GARY TIME"
	_string()
	_nose_to_nose(dt)
	if _spool:
		# it hangs, so it swings a bit as he goes
		var sw := sin(_walked * 3.1) * 0.10 * clampf(player.velocity.length(), 0.0, 1.0)
		_walked += player.velocity.length() * dt
		_spool.rotation = _spool.rotation.lerp(Vector3(sw - player.pitch * 0.6, 0.0, sw * 0.4), 1.0 - exp(-dt * 7.0))
		_spool.get_node("drum").rotate_object_local(Vector3.UP, player.velocity.length() * dt * 5.0)
	if _silence > 0.0:
		_silence -= dt
		if _silence <= 0.0:
			for h in hosts:
				if h != _bump:
					h.awake = true
	var p := player.global_position
	var by := p.distance_to(tube.ring)
	things.head_crewman.on = not said_back and by < 6.5 and not _busy
	if by < 5.0 and once("looked"):
		_places()
	if by < 9.0 and once("last_"):
		_turn = 7                                      # so that he'll be there to hear it asked
	if p.z > 58.0 and said_back:
		tube.one_more()
	if p.z > 81.6 and not _busy and once("out"):
		_out()

func _places() -> void:
	await wait(2.0)
	if not said_back and stage == 7:
		await Voice.speak("q67", null, "Suit")

## "Somebody say it back." So he does.
func _say_it_back() -> void:
	if _busy or said_back:
		return
	_busy = true
	said_back = true
	Game.progress.done.said_night = true
	things.head_crewman.on = false
	player.free = false
	var h: Dictionary = tube.heads.filter(func(q): return q.who == "crewman")[0]
	player.watch(h.node.global_position, 1.6)
	await wait(1.6)
	Sfx.ui("knock", -14.0, 1.4)
	await wait(1.2)
	_horns(false)
	Radio.cut()
	Voice.stop_all()
	tube.glow("crewman", true)
	await Voice.speak("q65", null, "Suit")
	if _loops.has("music") and is_instance_valid(_loops.music):
		create_tween().tween_property(_loops.music, "volume_db", -30.0, 0.8)
	hush_("tube", 0.6)
	await wait(0.9)
	# it goes in through the glass, and down the wire, and out of every horn there is
	for i in tube.horns.size():
		Voice.speak("ring18", tube.horns[(i * 2) % tube.horns.size()], "Ship", -3.0 - i * 0.6)
		await wait(0.42)
	_silence = 11.0
	for q in hosts:
		q.awake = false
		(q.body as HostBody).freeze()
	for q: Dictionary in tube.heads:
		q.want = 1.0
	tube.dim = 0.55
	await wait(5.6)
	# eleven seconds is a long time for nobody to want anything
	for q: Dictionary in tube.heads:
		q.want = 0.12
	tube.dim = 1.0
	player.let_go()
	player.free = true
	_busy = false
	await wait(3.0)
	_turn = 0
	_horns(true)
	loop_("tube", "drone", -26.0, "Ship")
	if _loops.has("music") and is_instance_valid(_loops.music):
		create_tween().tween_property(_loops.music, "volume_db", -9.0, 5.0)

# ---- out the other side ------------------------------------------------------------------------------------------------

func _out() -> void:
	trams.let_go()
	stage = 8
	_busy = true
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	hud.touch.buttons.ability[3] = false
	player.speed_scale = GARY / float(player.who.walk)
	player.free = false
	Game.progress.done.bones_secs = int((Time.get_ticks_msec() - _start) / 1000.0)
	for h in hosts:
		h.awake = false
	_horns(false)
	Radio.cut()
	Voice.stop_all()
	hush_("tube", 3.0)
	player.watch(tube.dawn.ship.global_position + Vector3.UP * 3.0, 3.5)
	await wait(4.2)
	Sfx.ui("latch", -4.0, 1.1)
	Controls.buzz(30, 0.6)
	await wait(1.4)
	# a wire has a sound of its own
	Sfx.ui("click_on", -8.0)
	places.ares = null
	await Voice.speak("q68", null, "Radio")
	await wait(3.6)
	await Voice.speak("q69", null, "Suit")
	await wait(0.25)
	await Voice.speak("q70", null, "Radio")
	await wait(0.5)
	if Game.progress.done.has("told_odds"):            # there was a number, once
		var knew := bool(Game.progress.done.told_odds)
		await Voice.speak("v24" if knew else "v26", null, "Radio")
		await wait(0.7)
		await Voice.speak("v25" if knew else "v27", null, "Radio")
		if not knew:
			await wait(0.4)
			await Voice.speak("v28", null, "Radio")
		await wait(1.1)
	if said_back and not lost:
		await Voice.speak("q73", null, "Radio")
		await wait(1.5)
		await Voice.speak("q74", null, "Suit")
		await wait(0.8)
	if _here("kepler"):
		await Voice.speak("q71", null, "Radio")
		await wait(0.8)
	await Voice.speak("q72", null, "Radio")
	await wait(2.6)
	_finish()

func _finish() -> void:
	over = true
	hud.playing = false
	Game.fade(1.0, 1.6)
	Game.progress.done.bones_ = true
	Game.progress.done.words = maxi(5, int(Game.progress.done.get("words", 0)))
	Game.save()
	if Game.testing:
		Game.place("actual", 0)
		return
	await wait(2.4)
	for k in _loops.keys():
		hush_(k, 1.0)
	Game.on_to("actual", "...ALL PERSONNEL ARE CONSIDERED TO HAVE NEVER BEEN", "LAUNCHED")

# ---- every frame ------------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	super(dt)
	if over or player == null:
		return
	match stage:
		2: _hall(dt)
		4:
			if not _speaking:
				_call_t -= dt
				if _call_t <= 0.0 and _said.has("faced") and told == 0:
					_call_t = 99.0
					_ares_calls()
			hud.touch.buttons.radio[3] = _said.has("faced") and not _speaking
		7: _gary(dt)

func floor_at(p: Vector3) -> String:
	if tube:                                   # dust down the middle, where everybody's walked. Stone at the sides
		return "dust" if Vector2(p.x - tube.at(p.z).x, 0).length() < 1.5 else "rock"
	return "hull"

func goal() -> Variant:
	match stage:
		0, 1: return things.hatch if is_instance_valid(things.get("hatch")) else null
		3:
			if heard.size() >= 4:
				return tube.ring + Vector3.UP * 0.6
			var best: Thing = null
			for k: String in things:
				if (k.begins_with("head_") or k.begins_with("new_")) and is_instance_valid(things[k]) and things[k].on:
					if best == null or things[k].global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
						best = things[k]
			return best
		4: return tube.at(49.0 if told==0 else 60.0,-0.5 if told==0 else 0.4) + Vector3.UP
		5: return things.ladder
		7:
			for g: Dictionary in trams.gates:
				if not g.open and player.global_position.z < float(g.z):
					return (g.at as Vector3) + Vector3.UP * 1.0
			return tube.at(minf(player.global_position.z + 9.0, 82.0)) + Vector3.UP * 1.2
	return null

func unhurried() -> bool:
	return stage in [2, 6, 8] or (stage == 7 and Vector2(player.velocity.x, player.velocity.z).length() > 0.1)

func advice() -> Array:
	match stage:
		4: return ["Say a bit, stop, move, and say the rest from somewhere else.", "Keep the ladder behind you. They all come the shortest way."]
		5: return ["Quiet all the way up the slope. They can't move if nobody talks."]
	return ["They only move while somebody's talking."]

func hint() -> void:
	match stage:
		2: hud.tell("Tap WINGS, then look where you want to go. Look down to go faster." if not flight.on else "There's nothing you have to do.", 5.0)
		3: hud.tell("Listen to four of the helmets. Then use LAST ROUNDS." if heard.size() < 4 else "Use LAST ROUNDS by the ring.", 5.0)
		4: hud.tell("Let the suits pass you on their way to the ladder. Answer from the far side of the ring." if told==0 else "Move away from where you spoke. Give yourself room before you answer again.", 6.5)
		5: hud.tell("The ladder's at the top of the slope, where you came in.", 4.0)
		7: hud.tell("Take hold of a suit and it'll carry you. The levers choose where they go." if trams.riding == null else "Let go when you're near enough.", 5.0)
