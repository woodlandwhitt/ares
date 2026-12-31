extends Level
## Chapter 3, "Somebody Else's Ship". You're Nibs, because you're small enough. Then you're Reg, because you're calm enough.

const DROP := "vx"
const TRACES := {
	"suits": [["Read the names", Vector3(4.0, 1.95, -5.75), ["u55"]], ["Look at the locks", Vector3(5.6, 1.05, -5.5), ["u56"]], ["Look at the dust", Vector3(4.5, 0.25, -1.9), ["u57"]]],
	"galley": [["Look at the kettle", Vector3(10.4, 1.1, -6.5), ["u62"]], ["Look at the game", Vector3(13.0, 0.88, -3.7), ["u63"]], ["Read the page", Vector3(14.75, 1.42, -0.7), ["u64", "u65", "u66", "u67", "u68"]]],
	"bunks": [["Look at the weld", Vector3(12.0, 1.2, 3.3), ["u72"]], ["Look at the floor", Vector3(12.2, 0.15, 6.3), ["u73"]], ["Read the wall", Vector3(12.2, 2.0, 8.8), ["u74"]]]}
const ASK := {
	"suits": ["Where did the suits go?", [["The crew wore them out", false], ["Somebody stole them", false], ["They let themselves out", true]], "u58", ["u59", "u60", "u61"]],
	"galley": ["Why did they stop talking?", [["They'd had an argument", false], ["They'd run out of things to say", false], ["Something was answering", true]], "u69", ["u70", "u71"]],
	"bunks": ["How many of them were outside?", [["One", false], ["Three", false], ["None", true]], "u75", ["u76", "u77", "u78"]]}

var ship: Quarters
var night: MarsLook
var crew := {}
var stage := 0                            # 0 outside, 1 to the first latch, 2 to the second, 3 to the third, 5 Reg, 6 the last door, 7 the voice
var things := {}
var hand: MeshInstance3D
var lamp: SpotLight3D
var suit: HostBody
var echoes := {}
var rooms := {}                           # room -> how many traces found
var asking := ""                          # the room there's a question about
var ruled := {}                           # answers already got wrong
var told := -1
var bot := false
var _hand_y := -0.5
var _show_hand := 0.0
var _safe := ["", ""]                     # which lane holds, at each fork
var _spot := Vector3.ZERO                 # where a fall puts you back
var _falling := false
var _dropping := false
var _pack := ""                           # what went into the fan
var _wriggle := 0.0
var _caught_in := false
var _real := "AIR: FINE SO FAR"
var _loops := {}
var _busy := false
var _aloft_ := false
var _step := Vector3.ZERO
var _count_t := 0.0
var _sparks: GPUParticles3D

func _ready() -> void:
	chapter = "wreck"
	Game.returning = false
	var cp := Game.checkpoint
	base("nibs" if cp < 4 else "reg")
	hud.helmet = true
	hud.display = 0.02
	hud.claims = {}
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[3] = false
	Voice.started.connect(_mouths)
	if cp == 0:
		_night()
	else:
		_enter(cp)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if crew.has(l.who):
		crew[l.who].say(id)

func loop_(k: String, n: String, db: float, bus := "World", on: Node = null) -> void:
	if not Game.testing:
		_loops[k] = Sfx.loop(n, on if on else self, db, bus, 2.5)

func hush_(k: String, secs := 0.8) -> void:
	if _loops.has(k) and is_instance_valid(_loops[k]):
		var p: Node = _loops[k]
		var t := create_tween()
		t.tween_property(p, "volume_db", -60.0, secs)
		t.tween_callback(p.queue_free)
	_loops.erase(k)

func _hands(n: String) -> void:
	if hand:
		hand.queue_free()
	var s := (load("res://models/hand_%s.glb" % n) as PackedScene).instantiate()
	hand = s.find_children("*", "MeshInstance3D", true, false)[0]
	hand.owner = null
	hand.get_parent().remove_child(hand)
	s.free()
	hand.material_override = Arms._mat(n)
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.cam.add_child(hand)

func _headlamp(energy := 2.6, reach := 14.0) -> void:
	lamp = SpotLight3D.new()
	lamp.light_color = Color(1.0, 0.93, 0.80)
	lamp.light_energy = energy
	lamp.spot_range = reach
	lamp.spot_angle = 33.0
	lamp.spot_angle_attenuation = 1.3
	lamp.light_specular = 1.0
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.05
	lamp.position = Vector3(0.12, 0.12, 0.03)
	player.cam.add_child(lamp)

func _body(k: String, at: Vector3, yaw: float, a := "Idle", sp := 1.0) -> CrewBody:
	var b: CrewBody = crew.get(k)
	if b == null:
		b = CrewBody.make(k)
		add_child(b)
		crew[k] = b
		places[k] = b
	b.position = at
	b.rotation.y = yaw
	b.play(a, sp)
	return b

# ---- outside ----------------------------------------------------------------------------------------------------------

func _night() -> void:
	night = MarsLook.new()
	add_child(night)
	night.setup()
	night.set_night()
	hud.playing = false
	Game.reach("wreck", 0)
	player.surface = "dust"
	# find the side of the ship, and put a hole in it
	var from := night.on_ground(-30.0, -212.0, 0.75)
	var hit := _hull(from, Vector3(0, 0.0, -1))
	var at: Vector3 = hit[0]
	var out: Vector3 = hit[1]
	out = Vector3(out.x, 0, out.z).normalized()
	var ground := night.on_ground(at.x + out.x * 0.5, at.z + out.z * 0.5)
	_gap(Vector3(at.x, ground.y + 0.42, at.z) + out * 0.10, out)
	var side := out.cross(Vector3.UP)
	var me := at + out * 3.6
	player.global_position = night.on_ground(me.x, me.z, 0.05)
	player.face(atan2(out.x, out.z) + PI, 0.30)            # looking back at all of them
	player.free = false
	_headlamp(4.0, 20.0)
	lamp.shadow_enabled = false
	var yaw := func(p: Vector3) -> float: return atan2(p.x - me.x, p.z - me.z)
	for a: Array in [["ares", 1.9, -0.25, "Idle"], ["zebra", 2.1, 0.95, "Idle_Lantern"], ["reg", 2.0, -1.45, "Idle_FoldArms"], ["kepler", 3.4, 0.35, "Idle"], ["buttons", 2.2, 1.95, "Idle"], ["gary", 3.6, -0.95, "Idle"]]:
		var p: Vector3 = me + out * a[1] + side * a[2]
		var b := _body(a[0], night.on_ground(p.x, p.z), 0.0, a[3], 0.8)
		b.rotation.y = yaw.call(p)
		b.gaze = player.cam
	crew.kepler.gaze = me + out * 20.0 + Vector3(0, 30, 0)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.80, 0.55)
	glow.light_energy = 1.4
	glow.omni_range = 7.0
	add_child(glow)
	glow.position = night.on_ground(me.x, me.z, 2.2) + side * 1.2
	Game.fade(0.0, 0.0)
	if not Game.testing:
		loop_("breath", "breath", -24.0, "Suit")
		air_of("air_night")
		await hud.chapter_title("wreck", 3.6)
	var out_ := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	if await crane(me + out_ * 23.0 + side * 6.0 + Vector3.UP * 9.0, me + Vector3.UP * 1.2, 7.5, me + out_ * 9.5 + side * 1.5 + Vector3.UP * 3.0, true, 34.0, 0.66):
		Game.fade(1.0, 0.0)
		Game.fade(0.0, 1.2)
	hud.playing = true
	hud.display = 1.0
	_warnings()
	player.limit = Vector2(1.5, 0.9)
	player.limit_at = player.yaw
	await wait(0.6)
	await say("u01")
	crew.ares.play("Idle_Talking", 1.0)
	await say("u02")
	await say("u03")
	await say("u04")
	await wait(0.4)
	await say("u05")
	await wait(0.5)
	await say("u06")
	await say("u07")
	player.free = true
	player.limit = Vector2.ZERO
	await wait(0.5)
	crew.kepler.gaze = player.cam
	await say("u08")
	await say("u09")
	await say("u10")
	await say("u11")
	await say("u12")
	if stage == 0 and not _busy:
		hud.tell("The hole's behind you.", 4.0)

func _hull(from: Vector3, dir: Vector3) -> Array:
	var best := [from + dir * 14.0, -dir]
	var bd := 60.0
	for m: MeshInstance3D in night.providence.find_children("*", "MeshInstance3D", true, false):
		var inv := m.global_transform.affine_inverse()
		var t := m.mesh.generate_triangle_mesh()
		var h: Dictionary = t.intersect_ray(inv * from, (inv.basis * dir).normalized())
		if h:
			var p: Vector3 = m.global_transform * (h.position as Vector3)
			if from.distance_to(p) < bd:
				bd = from.distance_to(p)
				var n: Vector3 = (m.global_transform.basis * (h.normal as Vector3)).normalized()
				best = [p, n if n.dot(dir) < 0 else -n]
	return best

## Forty-one centimetres of nothing, with sharp bits round it.
func _gap(at: Vector3, out: Vector3) -> void:
	var g := Node3D.new()
	add_child(g)
	g.look_at_from_position(at, at - out, Vector3.UP)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.004, 0.004, 0.005)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sh := SurfaceTool.new()
	sh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var pts: Array[Vector3] = []
	for i in 14:
		var a := TAU * i / 14.0
		pts.append(Vector3(cos(a) * r.randf_range(0.34, 0.46), sin(a) * r.randf_range(0.30, 0.44), 0.02))
	for i in 14:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % 14]
		for p in [Vector3(0, 0, 0.02), b, a]:
			st.add_vertex(p)
		var o := (a + b) * 0.5
		var tip := o * r.randf_range(1.25, 1.7) + Vector3(0, 0, r.randf_range(0.10, 0.28))
		for p in [a, b, tip, b, a, tip]:
			sh.set_normal(Vector3(o.x, o.y, 0.6).normalized())
			sh.set_uv(Vector2(p.x, p.y) * 3.0)
			sh.add_vertex(p)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = black
	g.add_child(m)
	var s := MeshInstance3D.new()
	s.mesh = sh.commit()
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.42, 0.36, 0.30)
	sm.metallic = 0.6
	sm.roughness = 0.5
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.material_override = sm
	g.add_child(s)
	things.gap = Thing.put(self, at + out * 0.2, "Squeeze in", _squeeze, 1.6)

func _squeeze() -> void:
	if stage != 0 or _busy:
		return
	_busy = true
	silence()
	_q.clear()
	player.free = false
	Sfx.ui("suit_move", -4.0, 0.8)
	Controls.buzz(60, 0.5)
	await Game.fade(1.0, 0.7)
	for k in crew:
		crew[k].queue_free()
	crew.clear()
	night.queue_free()
	night = null
	for c in get_children():
		if c is OmniLight3D or c is Thing:
			c.queue_free()
	lamp.queue_free()
	await get_tree().process_frame
	_busy = false
	_enter(1)

# ---- in the ducts -----------------------------------------------------------------------------------------------------

func _enter(cp: int) -> void:
	ship = Quarters.new()
	add_child(ship)
	Game.reach("wreck", cp)
	_sparkler()
	loop_("breath", "breath", -24.0, "Suit")
	loop_("hum", "drone", -25.0, "Ship")
	air_of("air_ship" if cp >= 4 else "air_duct")
	loop_("music", "music_quarters", -10.0, "Music")
	for k in ["ares", "zebra", "reg", "kepler", "buttons", "gary"]:
		places[k] = Vector3(-5, 1.2, 1.2)
	places.nibs = Vector3(-4, 0.6, 1.0)
	if cp >= 4:
		_reg(cp)
		return
	suit = HostBody.new()
	ship.add_child(suit)
	_place_suit(Vector3(2.5, 0, 0.42), -PI * 0.5)
	player.surface = "duct"
	player.free = true
	player.limit = Vector2.ZERO
	hud.playing = true
	hud.display = 1.0
	_hands("paw")
	_headlamp()
	loop_("fan", "fan", -4.0, "World", ship.fan)
	var lanes := [["a0", "a1", "a2"], ["b0", "b1", "b2"]]
	for i in 2:
		_safe[i] = lanes[i][randi() % 3]
	for k: String in ship.levers:
		var l: Dictionary = ship.levers[k]
		things[k] = Thing.put(self, l.node.global_position + l.node.global_basis.z * 0.12, "Pull the latch", _latch.bind(k), 0.42)
	for k: String in ["suits_out", "galley_out"]:
		var c: Array = ship.data.drops[k]
		things[k] = Thing.put(self, Vector3(c[0] + 0.5, 2.75, c[1] + 0.5), "Climb into the vent", _climb.bind(k), 1.25)
		things[k].on = false
	things.pack = Thing.put(self, ship.fan.global_position + Vector3(-0.35, -0.1, 0), "Open the pack", _open_pack, 1.3)
	things.tape1 = _recording(Vector3(3.0, 0.48, -3.28), "y1")
	things.tape2 = _recording(Vector3(15.6, 1.12, 4.62), "y2")
	stage = cp
	if cp >= 2:
		ship.pull("suits", true)
		things.suits.on = false
	if cp >= 3:
		ship.pull("galley", true)
		things.galley.on = false
		things.pack.on = false
		ship.jam_fan()
		_pack = "will"
	var at: Array = {1: [2.5, 3.02, 12.2, 0.0], 2: [5.4, 0.05, -2.6, 0.3], 3: [11.2, 0.05, -4.6, -0.8]}[cp]
	player.global_position = Vector3(at[0], at[1], at[2])
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.face(at[3], -0.05)
	_spot = player.global_position
	if cp >= 2:
		things.suits_out.on = cp == 2
		things.galley_out.on = cp == 3
	_warnings()
	Game.fade(0.0, 1.4)
	if cp == 1:
		await wait(1.6)
		chat(["u13", "u14", "u15", "u16"])
		await wait(9.0)
		hud.tell("Thirteen warnings are blinking. One isn't. That one's real.", 6.0)

func _place_suit(at: Vector3, yaw: float) -> void:
	suit.global_position = at
	suit.rotation.y = yaw
	suit.freeze()

func _recording(at: Vector3, id: String) -> Thing:
	# The west bench and bunk cabinet have different top surfaces.
	at.y = 0.455 if id=="y1" else 1.10
	var recorder := Props.place_base(Props.put(ship,"tape",at,randf()*TAU,1.0,9.0),at)
	var t := Thing.put(self, Props.center(recorder), "Play the recording", func(): pass, 1.1)
	t.used = func():
		t.on = false
		Sfx.ui("button", -6.0)
		await Radio.say(id, t, {"world": true, "tape": false})
		if not over:
			t.on = true
	return t

const WORRIES := ["DARK: YES", "SPIDERS: POSSIBLE", "SNACKS: 61%", "WILL: UNSIGNED", "HEART: FAST", "HEART: LOUD", "BEHIND YOU: UNKNOWN", "SMELL: OLD", "PARACHUTES: NOT ENOUGH", "BAD FEELING: GENERAL", "SHOES: BOTH", "NOISE: YOU", "NOISE: NOT YOU", "SLEEP: NONE SINCE MARCH", "CEILING: CLOSE", "WALLS: ALSO CLOSE", "TOO QUIET", "HANDS: SMALL", "EXIT: FAR", "SCREAM: READY"]

## Thirteen that blink and one that doesn't.
func _warnings(extra: Array = []) -> void:
	var a := WORRIES.duplicate()
	a.shuffle()
	a = extra + a.slice(0, 13 - extra.size())
	var out := []
	for i in 13:
		out.append([a[i], randf_range(0.7, 1.7)])
	out.insert(randi() % 14, [_real, 0.0])
	hud.warnings = out
	Sfx.ui("tick", -16.0, 1.4)

func _warn(real: String, extra: Array = []) -> void:
	if _real == real:
		return
	_real = real
	_warnings(extra)
	Controls.buzz(18, 0.35)

func _latch(k: String) -> void:
	if ship.levers[k].done or _busy:
		return
	_busy = true
	things[k].on = false
	# hang off it until it gives
	var l: Dictionary = ship.levers[k]
	player.free = false
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	_show_hand = 1.0
	Sfx.ui("strain", -10.0, 1.5)
	var from := player.global_position
	var grab: Vector3 = l.node.global_position + l.node.global_basis.z * 0.42 - Vector3(0, 0.50, 0)
	player.watch(l.node.global_position, 0.25)
	var t := create_tween()
	t.tween_property(player, "global_position", grab, 0.35).set_trans(Tween.TRANS_SINE)
	await t.finished
	await wait(0.55)
	ship.pull(k)
	Sfx.ui("latch", 0.0, 1.0, "Ship")
	Controls.buzz(160, 1.0)
	player.shake = 0.35
	t = create_tween()
	t.tween_property(player, "global_position:y", grab.y - 0.62, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	player.global_position = Vector3(grab.x, grab.y - 0.62, grab.z).lerp(from, 0.0)
	player.set_physics_process(true)
	player.let_go()
	player.free = true
	_show_hand = 0.0
	_busy = false
	match k:
		"suits":
			stage = 2
			Game.reach("wreck", 2)
			things.suits_out.on = true
			_warn("AIR: FINE SO FAR")
			chat(["u31"])
		"galley":
			stage = 3
			Game.reach("wreck", 3)
			things.galley_out.on = true
			_warn("AIR: FINE SO FAR")
			chat(["u41"])
		"bunks":
			_third()

func _climb(k: String) -> void:
	if _busy:
		return
	_busy = true
	things[k].on = false
	player.free = false
	player.set_physics_process(false)
	Sfx.ui("grille", -6.0)
	Controls.buzz(40, 0.5)
	var c: Array = ship.data.drops[k]
	var p := Vector3(c[0] + 0.5, 0, c[1] + 0.5)
	var on := Vector3(0, 0, 1.0) if k == "suits_out" else Vector3(1.0, 0, 0)
	var t := create_tween()
	t.tween_property(player, "global_position", Vector3(p.x, 2.45, p.z), 0.55).set_trans(Tween.TRANS_SINE)
	t.tween_property(player, "global_position", Vector3(p.x, 3.04, p.z), 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(player, "global_position", p + on + Vector3(0, 3.03, 0), 0.45)
	player.watch(p + on * 6.0 + Vector3(0, 3.6, 0), 0.9)
	await t.finished
	player.let_go()
	player.set_physics_process(true)
	player.velocity = Vector3.ZERO
	player.free = true
	player.surface = "duct"
	_spot = player.global_position
	_busy = false

# ---- the pack ---------------------------------------------------------------------------------------------------------

func _open_pack() -> void:
	if stage != 2 or not things.pack.on:
		return
	things.pack.on = false
	await _hush_then("u34")
	if stage == 2 and _pack == "":
		hud.choose(_packed().map(func(x): return x[0]))

func _hush_then(id: String) -> void:
	_q.clear()
	while Radio.busy():
		await get_tree().process_frame
	await say(id)

func _packed() -> Array:
	var a := []
	if not _said.has("umbrella"):
		a.append(["The umbrella", _throw.bind("umbrella")])
	a.append(["The will", _throw.bind("will")])
	a.append(["A parachute", _throw.bind("parachute")])
	return a

func radio_choices() -> Array:
	if asking != "":
		var o := []
		for c: Array in ASK[asking][1]:
			if not ruled.has(c[0]):
				o.append([c[0], _answer.bind(c[1], c[0])])
		return o
	if stage == 7 and told < 0:
		return [["Tell them about the door", _tell.bind(1)], ["Let them have this", _tell.bind(0)]]
	if stage == 2 and _pack == "" and not things.pack.on:
		return _packed()
	return []

func _throw(what: String) -> void:
	_show_hand = 1.0
	Sfx.ui("throw", -4.0)
	await wait(0.35)
	_show_hand = 0.0
	if what == "umbrella":
		_said.umbrella = true
		Sfx.at("shred", ship.fan.global_position, 4.0)
		_bits(Color(0.20, 0.32, 0.55))
		Controls.buzz(300, 0.7)
		await wait(1.3)
		await say("u35")
		things.pack.on = true
		return
	_pack = what
	Sfx.at("fan_jam", ship.fan.global_position, 5.0)
	_bits(Color(0.9, 0.87, 0.78) if what == "will" else Color(0.86, 0.36, 0.13))
	Controls.buzz(500, 0.8)
	ship.jam_fan()
	hush_("fan", 1.2)
	_stuff(what)
	await wait(1.5)
	_warn("AIR: FINE SO FAR")
	await say("u36" if what == "will" else "u37")

func _bits(c: Color) -> void:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 1.8
	p.one_shot = true
	p.explosiveness = 0.55
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(-1, 0.3, 0)
	m.spread = 50.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 3.0
	m.gravity = Vector3(0, -1.6, 0)
	m.angular_velocity_min = -300.0
	m.angular_velocity_max = 300.0
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.06)
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = s
	p.draw_pass_1 = q
	add_child(p)
	p.global_position = ship.fan.global_position + Vector3(-0.15, 0, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)

## Whatever stopped it is still in there.
func _stuff(what: String) -> void:
	for i in (7 if what == "will" else 5):
		var b := BoxMesh.new()
		b.size = Vector3(0.012, 0.26, 0.19) if what == "will" else Vector3(0.16, 0.30, 0.20)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.82, 0.70) if what == "will" else (Color(0.80, 0.33, 0.12) if i % 2 else Color(0.88, 0.82, 0.70))
		m.roughness = 0.9
		var n := MeshInstance3D.new()
		n.mesh = b
		n.material_override = m
		add_child(n)
		n.global_position = ship.fan.global_position + Vector3(randf_range(-0.10, 0.04), randf_range(-0.40, -0.10), randf_range(-0.40, 0.40))
		n.rotation = Vector3(randf() * TAU, randf_range(-0.6, 0.6), randf_range(-0.7, 0.7))
		if n.global_position.y < 3.1:
			n.global_position.y = 3.1

# ---- the last drop, and the last latch ----------------------------------------------------------------------------------

func _deploy() -> void:
	_said.drop = true
	_q.clear()
	Radio.cut()
	Voice.stop_all()
	if _pack == "parachute":
		player.fall_cap = 2.6
		Sfx.ui("chute", -8.0, 1.8)
		await say("u46")
		player.fall_cap = 99.0
	else:
		player.fall_cap = 0.85
		Sfx.ui("chute", -1.0)
		Controls.buzz(90, 0.8)
		say("u44")
		while not player.is_on_floor():
			await get_tree().process_frame
		player.fall_cap = 99.0
		_caught_in = true
		player.free = false
		Sfx.ui("cloth_0", -2.0)
		create_tween().tween_property(hud, "chute", 1.0, 0.5)
		await wait(1.0)
		chat(["u45"])
		hud.action = "WRIGGLE"
		while _wriggle < 1.0 and not over:
			await get_tree().process_frame
			if Controls.tapped("use") or bot:
				_wriggle += 0.14 if not bot else 0.02
				Sfx.ui("cloth_%d" % (randi() % 3), -5.0, randf_range(0.9, 1.15))
				Controls.buzz(14, 0.4)
				hud.chute_pull += Vector2(randf_range(-0.5, 0.5), randf_range(-0.2, 0.5))
				hud.chute = 1.0 - _wriggle * 0.45
		hud.action = ""
		create_tween().tween_property(hud, "chute", 0.0, 0.5)
		Sfx.ui("cloth_2", -3.0)
		_caught_in = false
		player.free = true
	player.surface = "metal"
	_warn("DOOR: WELDED")
	chat(["u47", "u48"])

func _third() -> void:
	stage = 4
	_q.clear()
	await wait(0.4)
	Sfx.ui("door", 0.0, 0.7, "Ship")
	Controls.buzz(500, 0.6)
	player.shake = 0.3
	ship.outside.visible = true
	ship.open_outer(4.0)
	await _hush_then("u49")
	await say("u50")
	await wait(0.4)
	await say("u51")
	await wait(0.6)
	await Game.fade(1.0, 1.0)
	if over:
		return
	Game.reach("wreck", 4)
	var old := player
	player = Player.new()
	add_child(player)
	player.setup("reg")
	hud.player = player
	old.remove_from_group("player")
	old.queue_free()
	hand = null
	hud.warnings = []
	hush_("fan", 0.1)
	air_of("air_ship")
	if suit:
		suit.queue_free()
		suit = null
	for k in things:
		if is_instance_valid(things[k]):
			things[k].queue_free()
	things.clear()
	await wait(0.6)
	_reg(4)

# ---- Reg --------------------------------------------------------------------------------------------------------------

func _reg(cp: int) -> void:
	stage = 5
	hud.display = 1.0
	hud.warnings = []
	player.surface = "metal"
	_hands("wing")
	_headlamp(2.0, 13.0)
	ship.set_power(1.0)
	ship.outside.visible = true
	ship.open_outer(0.01)
	ship.jam_fan()
	for k in ship.levers:
		ship.pull(k, true)
	for k in ["suits", "galley", "bunks"]:
		ship.open(k)
	_cast()
	var had: Array = Game.progress.done.get("rooms", [])
	for r: String in TRACES:
		rooms[r] = 0
		if r in had:
			rooms[r] = 9
			continue
		for i in 3:
			var t: Array = TRACES[r][i]
			var th := Thing.put(self, t[1], t[0], _trace.bind(r, i), 2.0)
			things["%s%d" % [r, i]] = th
	things.tape1 = _recording(Vector3(3.0, 0.48, -3.28), "y1")
	things.tape2 = _recording(Vector3(15.6, 1.12, 4.62), "y2")
	hud.touch.buttons.ability[0] = "LAST ROUNDS"
	player.global_position = Vector3(1.0, 0.03, 1.2)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.face(-PI * 0.5, 0.0)
	player.free = true
	hud.playing = true
	hud.note = "REG"
	hud.note_t = 2.6
	Game.fade(0.0, 1.4)
	if cp >= 5:
		_last_door()
		return
	await wait(1.4)
	await say("u52")
	await say("u53")
	await wait(0.3)
	await say("u54")
	if had.is_empty():
		hud.tell("Three rooms. Find three things in each, then use LAST ROUNDS." if Controls.on_phone() else "Three rooms. Find three things in each, then press F.", 7.0)

func _cast() -> void:
	_body("ares", Vector3(3.3, 0, 0.75), -2.0, "Idle_Talking", 0.8)
	_body("zebra", Vector3(12.0, 0, 1.75), PI, "Idle_Lantern", 0.8)
	_body("kepler", Vector3(8.0, 0, 1.0), -PI * 0.5, "Idle", 0.7)
	_body("nibs", Vector3(2.2, 0, 1.8), -PI * 0.5, "Idle_Talking", 1.4)
	_body("gary", Vector3(-1.6, -0.08, 1.2), -PI * 0.5, "Walk", 0.22)
	var b := _body("buttons", Vector3(9.4, 0.0, 8.45), 0.0, "Idle", 0.2)
	b.rotation = Vector3(-PI * 0.5, PI * 0.5, 0)               # found a bed
	b.position = Vector3(10.05, 0.72, 8.45)
	b.droop = 1.0
	crew.kepler.neck = 1.02
	for k in ["ares", "zebra", "kepler", "nibs"]:
		crew[k].gaze = player.cam
	hud.vitals = [[crew.ares, "ARES", 118, 1.95], [crew.zebra, "ZEBRA", 82, 1.9], [crew.kepler, "KEPLER", 60, 1.6], [crew.nibs, "NIBS", 310, 0.85], [crew.gary, "GARY", 11, 1.5], [crew.buttons, "BUTTONS", 34, 0.5],
		[Vector3(13.0, 1.1, -3.7), "CHESS", 0], [Vector3(4.0, 1.9, -5.9), "LOCKER", 0], [Vector3(12.2, 1.9, 3.6), "BED", 0], [Vector3(10.4, 1.35, -6.6), "KETTLE", 0], [Vector3(6.95, 1.62, -4.75), "DUCK", 0]]

func _trace(r: String, i: int) -> void:
	var th: Thing = things["%s%d" % [r, i]]
	if not th.on or asking != "" or _busy:
		return
	th.on = false
	rooms[r] += 1
	Sfx.ui("count", -8.0, 0.8)
	Controls.buzz(14, 0.4)
	_show_hand = 1.0
	if r == "galley" and i == 2:
		Game.progress.done.words = maxi(1, int(Game.progress.done.get("words", 0)))
	await _hush_then(TRACES[r][i][2][0])
	_show_hand = 0.0
	chat(TRACES[r][i][2].slice(1))
	if rooms[r] == 3:
		while not quiet():
			await get_tree().process_frame
		if not _said.has("ready"):
			_said.ready = true
			hud.tell("The dust remembers. Use LAST ROUNDS." if Controls.on_phone() else "The dust remembers. Press F.", 5.0)

const STAND := {"suits": [["hang", 0], ["hang", 1], ["hang", 2], ["hang", 3], ["hang", 4], ["hang", 5]], "galley": [], "bunks": []}

func _figures(r: String) -> Array:
	var o := []
	match r:
		"suits":
			for x: float in ship.data.racks:
				o.append(["hang", Vector3(x, 0, -5.28), PI + randf_range(-0.12, 0.12)])
		"galley":
			for s: Array in ship.data.stools:
				o.append(["hold", Vector3(s[0], 0, s[1]), 0.0 if s[1] < -3.7 else PI])
		"bunks":
			o = [["push", Vector3(11.68, 0, 3.86), PI + 0.06], ["push", Vector3(12.42, 0, 3.90), PI - 0.08], ["low", Vector3(12.05, 0, 3.78), PI], ["listen", Vector3(13.0, 0, 3.72), PI], ["cover", Vector3(10.2, 0, 6.4), 1.0], ["cover", Vector3(14.3, 0, 6.2), -2.0]]
		"hall":
			o = [["weld", Vector3(23.15, 0, 1.2), PI * 0.5], ["stand", Vector3(21.6, 0, 0.75), PI * 0.5 + 0.1], ["stand", Vector3(21.3, 0, 1.75), PI * 0.5 - 0.15], ["stand", Vector3(20.2, 0, 1.6), PI * 0.5 + 0.2], ["cover", Vector3(19.7, 0, 0.9), PI * 0.5], ["stand", Vector3(22.2, 0, 1.95), PI * 0.5 - 0.35]]
	return o

func ability() -> void:
	if stage == 5 and asking == "" and not _busy:
		var r := ship.room_at(player.global_position)
		if rooms.get(r, 0) == 3 and quiet():
			_rounds(r)
	elif stage == 6 and not _busy and _said.has("door") and not _said.has("weld") and player.global_position.x > 17.0:
		_rounds("hall")

func _rounds(r: String) -> void:
	_busy = true
	asking = ""
	ship.dim = 0.16
	_show_hand = 1.0
	Sfx.ui("rounds", -3.0)
	Controls.buzz(200, 0.3)
	var e := Echo.new()
	add_child(e)
	e.setup(_figures(r))
	echoes[r] = e
	_real = r
	await e.rise()
	_show_hand = 0.0
	hud.tell("Count them. Look at each one." if not _said.has("count") else "", 4.0)
	_said.count = true
	while e.counted < e.figures.size() and not over:
		await get_tree().process_frame
	await wait(1.1)
	if over:
		return
	if r == "hall":
		_said.weld = true
		await say("u80")
		await wait(0.7)
		ship.dim = 1.0
		await e.settle()
		_busy = false
		_open_last()
		return
	asking = r
	_ask()

func _ask() -> void:
	hud.note = ASK[asking][0]
	hud.note_t = 60.0
	hud.choose(radio_choices().map(func(x): return x[0]))

func _answer(right: bool, text: String) -> void:
	var r := asking
	hud.note_t = 0.3
	if not right:
		ruled[text] = true
		await say(ASK[r][2])
		await wait(0.4)
		_ask()
		return
	Sfx.ui("count", -4.0)
	asking = ""
	for id: String in ASK[r][3]:
		await say(id)
		await wait(0.5)
	ship.dim = 1.0
	Sfx.ui("dust_fall", -6.0)
	await echoes[r].settle()
	rooms[r] = 9
	var had: Array = Game.progress.done.get("rooms", [])
	had.append(r)
	Game.progress.done.rooms = had
	Game.save()
	_busy = false
	if had.size() >= 3:
		_last_door()

# ---- the last door ----------------------------------------------------------------------------------------------------

func _last_door() -> void:
	stage = 6
	Game.reach("wreck", 5)
	await wait(1.6)
	var b := crew.zebra as CrewBody
	b.position = Vector3(21.95, 0, 0.62)            # beside the oxygen tank, not in it
	b.rotation.y = -PI * 0.5 + 0.5
	crew.kepler.position = Vector3(18.0, 0, 1.5)
	crew.gary.position = Vector3(2.6, 0, 1.2)
	places.zebra = b
	await say("u79")
	_said.door = true
	var t := 0.0
	while player.global_position.x < 17.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 25.0:
			t = 0.0
			hud.tell("The end of the hall. Past the last lamp.", 4.0)
	hud.tell("Use LAST ROUNDS." if Controls.on_phone() else "Press F.", 5.0)
	crew.ares.position = Vector3(16.6, 0, 0.7)
	crew.ares.rotation.y = -PI * 0.5
	crew.ares.play("Idle", 0.9)
	crew.nibs.position = Vector3(16.2, 0, 1.7)
	crew.nibs.rotation.y = -PI * 0.5
	var bt := crew.buttons as CrewBody
	bt.rotation = Vector3(0, -PI * 0.5, 0)
	bt.position = Vector3(15.6, 0, 1.2)
	bt.droop = 0.2
	bt.play("Idle", 0.5)
	hud.vitals = hud.vitals.filter(func(v): return not String(v[1]) in ["CHESS", "LOCKER", "BED", "KETTLE", "DUCK", "BUTTONS"]) + [[bt, "BUTTONS", 41, 1.2]]

func _sparkler() -> void:
	_sparks = GPUParticles3D.new()
	_sparks.amount = 70
	_sparks.lifetime = 0.8
	_sparks.emitting = false
	_sparks.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(-1, 0.4, 0)
	m.spread = 38.0
	m.initial_velocity_min = 1.0
	m.initial_velocity_max = 4.2
	m.gravity = Vector3(0, -3.7, 0)
	_sparks.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.014, 0.014)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.albedo_color = Color(6.0, 3.6, 1.4)
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = s
	_sparks.draw_pass_1 = q
	add_child(_sparks)
	var l := OmniLight3D.new()
	l.name = "Glare"
	l.light_color = Color(0.7, 0.85, 1.0)
	l.omni_range = 5.0
	l.light_energy = 0.0
	_sparks.add_child(l)

func _open_last() -> void:
	stage = 7
	await say("u81")
	crew.zebra.position = Vector3(23.1, 0, 0.75)
	crew.zebra.rotation.y = -PI * 0.5
	loop_("torch", "torch", -4.0, "World", _sparks)
	_sparks.emitting = true
	var glare := _sparks.get_node("Glare") as OmniLight3D
	var path := [Vector3(23.95, 0.1, 0.66), Vector3(23.95, 2.08, 0.66), Vector3(23.95, 2.08, 1.74), Vector3(23.95, 0.1, 1.74)]
	for i in 3:
		var t := 0.0
		while t < 1.0:
			t += get_process_delta_time() / 1.5
			_sparks.global_position = (path[i] as Vector3).lerp(path[i + 1], minf(t, 1.0))
			glare.light_energy = 1.9 + 0.35 * sin((i + t) * 1.5 * 11.0) if not bool(Game.settings.reduced_flash) else 1.4      # it's the sparks that dance. A light that did would be more than three flashes a second
			await get_tree().process_frame
	_sparks.emitting = false
	glare.light_energy = 0.0
	hush_("torch", 0.1)
	await wait(0.5)
	Sfx.ui("slam", -2.0, 0.9, "Ship")
	Controls.buzz(120, 0.8)
	ship.open("radio")
	hush_("music", 1.5)
	await wait(1.0)
	await say("u82")
	var dial := OmniLight3D.new()
	dial.light_color = Color(1.0, 0.62, 0.25)
	dial.omni_range = 4.0
	dial.light_energy = 0.55
	dial.omni_attenuation = 0.6
	dial.light_specular = 0.3
	add_child(dial)
	dial.position = Vector3(27.3, 1.55, 1.5)
	await wait(1.6)
	var at := Vector3(28.1, 1.15, 1.5)
	loop_("static", "static", -20.0, "Ship")
	Sfx.at("listen", at, -4.0)
	await wait(1.2)
	hud.vitals.append([at + Vector3(0, 0.22, 0), "VOICE", 0])
	await Radio.say("p01", at, {"world": true, "bus": "Ship"})
	await wait(1.5)
	Sfx.ui("music_survivors", -5.0, 1.0, "Music")
	# everybody at once
	_run("ares", Vector3(25.6, 0, 1.0), 2.0)
	_run("nibs", Vector3(26.2, 0, 2.0), 1.4)
	_run("kepler", Vector3(22.6, 0, 1.2), 2.6)
	_run("buttons", Vector3(25.2, 0, 2.6), 3.2)
	_run("zebra", Vector3(25.4, 0, -0.1), 2.4)
	crew.gary.position = Vector3(20.6, 0, 1.6)
	await say("u83")
	await say("u84")
	await say("u85")
	crew.nibs.play("Idle_Talking", 1.8)
	await say("u87")
	await wait(0.4)
	await say("u86")
	await Radio.say("p02", at, {"world": true, "bus": "Ship"})
	# and behind you, a long way down the hall, if you turn round
	suit = HostBody.new()
	ship.add_child(suit)
	suit.position = Vector3(1.6, 0, 1.2)
	suit.rotation.y = -PI * 0.5
	suit.freeze()
	suit.glow = 0.5
	hud.vitals.append([suit, "?", 0, 1.9])
	await wait(1.0)
	hud.choose(radio_choices().map(func(x): return x[0]))

func _run(k: String, to: Vector3, secs: float) -> void:
	var b: CrewBody = crew[k]
	var d := to - b.position
	b.rotation.y = atan2(-d.x, -d.z)
	b.gaze = null
	b.play("Jog_Fwd" if k == "nibs" else "Walk", 1.5)
	var t := create_tween()
	t.tween_property(b, "position", to, secs)
	await t.finished
	b.play("Idle", 1.0)
	var r := Vector3(28.1, 1.2, 1.5) - to
	b.rotation.y = atan2(-r.x, -r.z)
	b.gaze = Vector3(28.1, 1.2, 1.5)

func _tell(v: int) -> void:
	told = v
	Game.progress.done.told_door = v == 1
	if v == 1:
		await say("u88")
		crew.ares.gaze = player.cam
		await wait(1.0)
		await say("u89")
	else:
		await say("u90")
		crew.nibs.gaze = player.cam
		await wait(0.9)
		await say("u91")
	await wait(1.6)
	over = true
	hud.playing = false
	hud.vitals = []
	Game.fade(1.0, 0.0)
	Game.progress.done.wreck = true
	Game.progress.done.erase("rooms")
	Game.place("arrival", 0)
	Game.save()
	if Game.testing:
		return
	hush_("static", 3.0)
	await wait(1.8)
	await Voice.speak("p03", null, "Ship")
	await wait(2.0)
	Game.on_to("arrival", "...ALL PERSONNEL ARE CONSIDERED", "TO")

# ---- every frame ------------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	super(dt)
	if over or player == null:
		return
	if hand and is_instance_valid(hand):
		_hand_y = lerpf(_hand_y, 0.0 if _show_hand > 0.5 else -0.46, 1.0 - exp(-dt * 8.0))
		hand.visible = _hand_y > -0.44
		hand.position = Vector3(0, _hand_y, 0)
	if ship == null:
		return
	if stage in [1, 2, 3] and not _busy and not _falling and not _dropping:
		_crawl()
	if stage in [5, 6]:
		_rounds_button()
		_company(dt)
	for r in echoes:
		if echoes[r].count(player.cam):
			Sfx.ui("count", -8.0, 0.8 + 0.08 * echoes[r].counted)
			Controls.buzz(16, 0.4)
			hud.note = str(echoes[r].counted)
			hud.note_t = 1.2

func _rounds_button() -> void:
	var r := ship.room_at(player.global_position)
	hud.touch.buttons.ability[3] = not _busy and ((stage == 5 and rooms.get(r, 0) == 3 and quiet()) or (stage == 6 and _said.has("door") and not _said.has("weld") and player.global_position.x > 17.0))

## Nibs stays close. Gary's on his way.
func _company(dt: float) -> void:
	if stage != 5 or not crew.has("nibs"):
		return
	crew.gary.position.x = minf(crew.gary.position.x + dt * 0.05, 14.0)
	crew.gary.position.y = -0.08 if crew.gary.position.x < 0.0 else 0.0
	var n: CrewBody = crew.nibs
	var d := player.global_position - n.position
	d.y = 0
	if ship.room_at(player.global_position) == "hall" and ship.room_at(n.position) == "hall" and d.length() > 1.5:
		n.position += d.normalized() * dt * minf(3.2, d.length() * 1.2)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, dt * 8.0))
		n.play("Jog_Fwd", 1.2)
	else:
		n.play("Idle_Talking", 1.4)

func _crawl() -> void:
	var p := player.global_position
	var up := p.y > 2.9
	if up != _aloft_:
		_aloft_ = up
		air_of("air_duct" if up else "air_ship", 0.0, 0.8)
	if up:
		player.surface = "duct"
	elif player.is_on_floor():
		player.surface = "metal"
	if up and stage == 1:
		if Vector2(p.x - 2.5, p.z - 1.5).length() < 0.9 and once("suit"):
			_warn("MOVEMENT: BELOW")
			Controls.buzz(300, 0.4)
			chat(["u20", "u21", "u22"])
		elif p.z < -2.3 and once("hole"):
			_warn("FLOOR: GONE")
	if stage == 1 and ship.room_at(p) == "suits" and once("suits"):
		Sfx.ui("land_duct", -4.0)
		_warn("LATCH: HIGH")
		chat(["u28", "u29", "u30"])
	if stage == 2 and up:
		if p.x > 6.0 and p.x < 9.2 and p.z > -0.5 and _pack == "":
			if once("fan"):
				_warn("FAN: ON. WHY.")
				chat(["u32", "u33"])
		if p.x > 10.3 and p.x < 12.5 and once("looking"):
			_place_suit(Vector3(11.95, 0, 1.45), PI * 0.5)
			suit.rotation.x = 0.42                    # as far back as a neck ring lets it
			suit.listen(player.global_position + Vector3(0, 3, 0), 1.0)
			_warn("MOVEMENT: BELOW. AGAIN.")
			Controls.buzz(500, 0.5)
			Sfx.at("listen", Vector3(11.5, 1.7, 1.5), -2.0)
			chat(["u23", "u24", "u25"])
		if p.x > 11.9 and p.x < 16.2 and p.z > -1.6 and once("forkA"):
			_fork(0)
		if p.z < -1.8 and p.x > 15.8 and once("past"):
			_warn("AIR: FINE SO FAR")
			chat(["u18", "u19"])
	if stage == 2 and ship.room_at(p) == "galley" and once("galley"):
		Sfx.ui("land_duct", -4.0)
		_warn("LATCH: ALSO HIGH")
		chat(["u38", "u39", "u40"])
	if stage == 3 and up:
		if p.x > 17.0 and p.z < -5.0 and once("natter"):
			chat(["u17"])
		if p.z > -5.3 and p.z < -1.0 and p.x > 17.5 and once("forkB"):
			_fork(1)
		if p.z > 0.5 and once("past2"):
			_warn("AIR: FINE SO FAR")
		if p.z > 6.0 and p.x < 18.6 and once("edge"):
			_warn("FLOOR: GONE. FAR.")
			chat(["u42", "u43"])
	if stage == 3 and p.x < 16.05 and p.x > 14.5 and p.z > 6.0 and p.y < 2.95 and once("jumped"):
		_deploy()
	# panels that don't hold
	if player.is_on_floor():
		for k: String in ship.weak:
			var w: Dictionary = ship.weak[k]
			if not w.gone and k != _safe[0] and k != _safe[1] and Vector2(p.x - w.at.x, p.z - w.at.z).length() < 0.42 and up:
				_give_way(k)


const LANES := {"a0": "LEFT", "a1": "MIDDLE", "a2": "RIGHT", "b2": "LEFT", "b1": "MIDDLE", "b0": "RIGHT"}

func _fork(i: int) -> void:
	var good: String = LANES[_safe[i]]
	var others := ["LEFT", "MIDDLE", "RIGHT"].filter(func(x): return x != good)
	_spot = Vector3(12.5, 3.03, 1.5) if i == 0 else Vector3(20.5, 3.03, -4.6)
	_warn("ONLY THE %s ONE HOLDS" % good, ["ONLY THE %s ONE HOLDS" % others[0], "%s: SPIDERS" % good, "%s: SEEMS NICE" % others[1]] if i == 0 else ["ONLY THE %s ONE HOLDS" % others[0], "ONLY THE %s ONE HOLDS" % others[1], "%s: VERY BAD FEELING" % good])

func _give_way(k: String) -> void:
	ship.drop_panel(k)
	_dropping = true
	Sfx.ui("creak", -4.0, 1.7)
	Controls.buzz(250, 1.0)
	player.shake = 0.6
	# One hand on the rim. The panel stays gone even if Nibs gets back up.
	player.free = false
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	var from := player.global_position
	var c: Vector3 = ship.weak[k].at
	var ledge := c+(Vector3.LEFT if k.begins_with("a") else Vector3.FORWARD)
	var window := float([1.65,1.15,0.83][int(Game.settings.difficulty)])
	var elapsed := 0.0
	var caught_edge := false
	hud.touch.buttons.jump[0] = "GRAB"
	hud.note = "Tap GRAB to catch the rim" if Controls.on_phone() else "SPACE   /   Grab the rim"
	hud.note_t = window
	while elapsed<window and not over:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		elapsed += get_process_delta_time()
		var t := minf(1,elapsed/window)
		hud.ring = 1.0-t
		player.global_position = from.lerp(c,minf(1.0,t*4.0))-Vector3.UP*(0.77*t*t)
		if Controls.tapped("jump"):
			caught_edge = true
			break
	hud.ring = -1
	hud.note_t = 0
	hud.touch.buttons.jump[0] = "JUMP"
	if caught_edge:
		_show_hand = 1
		Sfx.ui("strain",-5,1.5)
		Controls.buzz(65,0.65)
		var haul := create_tween()
		haul.tween_property(player,"global_position",c+Vector3.UP*0.05,0.27).set_trans(Tween.TRANS_SINE)
		haul.tween_property(player,"global_position",ledge+Vector3.UP*0.03,0.34).set_trans(Tween.TRANS_SINE)
		await haul.finished
		_show_hand = 0
		_dropping = false
		player.set_physics_process(true)
		player.free = true
		Controls.release("jump")
		Sfx.ui("land_duct",-6,1.35)
		return
	_dropping = false
	_fell()

func _fell() -> void:
	if _falling:
		return
	_falling = true
	player.free = false
	Sfx.ui("land_duct", 0.0, 0.8)
	_q.clear()
	Radio.cut()
	Voice.stop_all()
	await Game.fade(1.0, 0.12)
	player.velocity = Vector3.ZERO
	player.global_position = _spot
	player.reset_physics_interpolation()
	player.set_physics_process(true)
	await say("u26")
	Game.fade(0.0, 0.7)
	player.free = true
	_falling = false
	if once("reminded"):
		chat(["u27"])

func goal() -> Variant:
	var low := player.global_position.y < 2.0
	match stage:
		0: return things.gap
		1: return things.suits
		2: return things.suits_out if low and things.suits_out.on else (things.pack if _pack == "" else things.galley)
		3: return things.galley_out if low and things.galley_out.on else things.bunks
		5:
			var best: Thing = null
			for r: String in TRACES:
				for i in 3:
					var t: Thing = things.get("%s%d" % [r, i])
					if is_instance_valid(t) and t.on and (best == null or t.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
						best = t
			return best
		6: return Vector3(20.6, 1.4, 1.2)
	return null

func advice() -> Array:
	return ["Thirteen of the warnings are blinking. One isn't. That one's true.", "Hold still for a second at each fork, and read before you crawl."]

func hint() -> void:
	match stage:
		0: hud.tell("The hole's behind you. It's Nibs-shaped.", 4.0)
		1: hud.tell("Follow the duct. Drop into the first room. The latch is on the wall: climb the box beside it." , 5.0)
		2: hud.tell("Climb the boxes to the vent." if player.global_position.y < 2.0 and player.global_position.x < 9.0 else ("Pull something out of the pack." if _pack == "" else ("The latch is on the left wall. Climb the locker under it." if player.global_position.y < 2.0 else "Read the warning that isn't blinking.")), 5.0)
		3: hud.tell("Up on the fridge, and into the vent." if player.global_position.y < 2.0 and player.global_position.z < 0.0 else ("Read the warning that isn't blinking." if player.global_position.y > 2.0 else "The last latch is on the far wall, above the red box."), 5.0)
		5:
			var left := ["suits", "galley", "bunks"].filter(func(r): return rooms[r] < 9).map(func(r): return {"suits": "the suit room", "galley": "the galley", "bunks": "the bunks"}[r])
			hud.tell("Still to read: %s." % ", ".join(PackedStringArray(left)), 5.0)
		6: hud.tell("The end of the hall.", 4.0)
		_: hud.tell("Listen.", 3.0)
