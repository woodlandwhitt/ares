extends Level
## Chapter 6, "The Good Kind of Quiet". You're Buttons, and everything said in the cabin goes out on the radio. Then you're Nibs,
## who can't stop talking, so goes and does it somewhere else. Then you're Buttons again, at a door.

const DEN := Vector3(0, 0.46, 0.8)
const NEST := Vector3(-1.0, 0.03, 1.84)
const STOOL := Vector3(-0.08, 0.29, 1.26)
const POOL := {"ares": ["n43", "n48", "n44", "n45", "n46", "n47"], "zebra": ["n49", "n50", "n53", "n51", "n52", "n54"], "reg": ["n55", "n58", "n56", "n57", "n59"],
	"kepler": ["n60", "n61", "n62", "n63"], "nibs": ["n64", "n65", "n66", "n67", "n68", "n69"]}
const FIRST := {"a": [1.0, 36.0], "b": [21.5, 1.4], "c": [-1.5, 44.0], "d": [24.0, -14.0], "e": [-27.0, 6.0], "f": [10.0, -38.0]}
const SLOTS := {"a": [-0.65, 4.4], "b": [3.2, 1.05], "c": [0.75, 4.6], "d": [3.4, -1.7], "e": [-3.3, 0.6], "f": [0.86, -4.3]}
const ROUND_CAMP := {"a": [-3.6, -1.9], "b": [3.0, 1.05], "c": [2.9, -5.6], "d": [-1.9, -6.8], "e": [5.0, -2.6], "f": [-5.6, -5.0]}
const FAR := Vector2(-12.6, -61.0)
const STEP := Vector3(0.35, 0, -2.5)                  # just outside the hatch
const LIST := ["n81", "n82", "n83", "n84", "n85", "n86", "n87", "n88", "n89", "n90", "n91", "n93", "n94"]
const MORE := ["n95", "n96", "n97"]
const THOUGHTS := ["what if the tape runs out", "what if they've locked it", "what if one of them's behind me", "it's really dark it's really really dark", "I should have brought the other boots",
	"what if I sneeze", "is that a rock or is that a person", "what if they don't want me back in", "sorry sorry sorry sorry", "nobody's saying anything why is nobody saying anything", "what if I forget how to talk", "keep going keep going keep going"]

var look: MarsLook
var den: Den
var crew := {}
var hosts: Array[Host] = []
var things := {}
var stage := 0                            # 0 dinner, 1 eyes shut, 2 looking out, 3 the panel, 4 hushing them, 5 only Nibs, 6 leading them away, 7 walking home, 8 at the hatch, 9 the door, 10 the silence
var home := true                          # Kepler came back
var saved := false
var lids := 0.0
var lids_to := 0.0
var talkers: Array = []
var carrying := ""
var tries := 0
var told := 0                             # how far down the list
var talking := false                      # Nibs is saying the next thing on it
var tape: Node3D
var tape_on := false
var mouthful := 0.0
var shh := false
var bot_shh := false
var bot_hold := false
var opened := false
var followers := 0
var hands_ := {}
var _arms := {}
var _loops := {}
var _speaker := ""
var _token := 0
var _gap := 1.0
var _next := {}
var _last := ""
var din: Din                              # everything that isn't a voice
var _panes: Array = []
var _book: Node3D
var _pages: Array[Node3D] = []
var _hold_t := 0.0
var _hold_fn: Callable
var _hold_need := 1.0
var _hold_on: Thing
var _wave_t := 0.0
var _hand_up := {}
var _dozing := false
var _thought := 0
var _knocker := 0.0
var _shape_to := 0.0
var _speaking := 0.0
var _scent_to := 0.0
var _in_t := 0.0
var _stuck := 0.0
var _dawn := 0.0
var _inside := true
var _headlamp: SpotLight3D
var _moon := 0.0
var _boulders: Array = []
var _quiet_for := 0.0
var _visit := -1
var _circ: Node3D
var _sat := false
var _glance := {}
var _lamps: Array = []
var _used := 0.0                           # a hand comes up when you've just touched something

func _ready() -> void:
	chapter = "hush"
	base("buttons")
	home = not bool(Game.progress.done.get("lost_kepler", false))
	look = MarsLook.new()
	add_child(look)
	look.setup()
	look.set_night()
	look.sun.light_cull_mask = 1 | 4
	den = Den.new()
	add_child(den)
	_odds_note()
	den.position = DEN
	den.rotation.y = PI
	_layer(den, 2)
	for k: String in look.data.rocks:
		if k.begins_with("boulder") or k == "spire":
			for r: Array in look.data.rocks[k]:
				if absf(r[0]) < 45.0 and r[2] > -80.0 and r[2] < 60.0 and float(r[6]) > 0.55:
					_boulders.append(Vector3(r[0], r[2], float(r[6]) * 1.15 + 0.5))
	_window(Vector3(-2.62, 1.25, -0.2), Vector2(1.7, 1.5), -PI * 0.5)
	_window(Vector3(0, 1.52, -3.05), Vector2(3.6, 1.7), 0.0)
	Voice.started.connect(_mouths)
	Voice.thin_air(true)
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[3] = false
	hud.claims = {}
	if not Game.testing:
		_loops.sand = Sfx.loop("sandwalk", self, -60.0, "Suit")
		_loops.storm = Sfx.loop("storm", self, -30.0, "World")
		_loops.fan = Sfx.loop("fan", den, -36.0, "Room")
		air_of("air_den")
	var cp := Game.checkpoint
	if cp == 0:
		_dinner()
	else:
		_skip_to(cp)

func _exit_tree() -> void:
	Voice.thin_air(false)
	Voice.doze(0.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("World"), 0.0)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if crew.has(l.who):
		crew[l.who].say(id)

func _layer(n: Node, bit: int) -> void:
	for m: VisualInstance3D in n.find_children("*", "VisualInstance3D", true, false):
		m.layers = bit

func _d(x: float, y: float, z: float) -> Vector3:
	return den.to_global(Vector3(x, y, z))

func _window(at: Vector3, size: Vector2, turn: float) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/stormpane.gdshader")
	s.set_shader_parameter("macro", load("res://textures/macro.png"))
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	den.add_child(m)
	m.position = at
	m.rotation.y = turn
	_panes.append(s)

# ---- being somebody ---------------------------------------------------------------------------------------------------

func _hand(n: String, flip := false) -> MeshInstance3D:
	var s := (load("res://models/hand_%s.glb" % n) as PackedScene).instantiate()
	var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	m.owner = null
	m.get_parent().remove_child(m)
	s.free()
	m.material_override = Arms._mat(n, flip)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if flip:
		m.scale.x = -1.0
	player.cam.add_child(m)
	m.position.y = -0.6
	m.layers = 2 if _inside else 4            # the lamp on your helmet doesn't light your own hands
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
	hands_.clear()
	_hand_up.clear()
	if id == "buttons":
		hands_.palm = _hand("koala")
		(player._stand.shape as CapsuleShape3D).radius = 0.19
		hud.warnings = []
		hud.words = ""
	else:
		hands_.r = _hand("paw")
		hands_.l = _hand("paw", true)
		hud.wave = PackedFloat32Array()
		hud.wave_live = false
	for k in hands_:
		_hand_up[k] = -0.6
	places[id] = player

## Inside: the set, the crew, and as much of Mars as you can see through two windows. Outside: the rest of it.
func _indoors(on: bool) -> void:
	_inside = on
	den.visible = on
	den.solid(on)
	hud.helmet = not on
	hud.display = 0.0 if on else 1.0
	look.capsule.visible = not on
	look.mast.visible = not on
	look.providence.visible = not on
	for b: StaticBody3D in look.capsule.find_children("*", "StaticBody3D", true, false):
		b.collision_layer = 0 if on else 1
	look.hatch.rotation.y = 0.0
	look.lamp.light_energy = 0.0 if on else 1.2
	player.surface = "soft" if on else "dust"
	player.cam.far = 90.0 if on else 6000.0
	var e := look.env
	if on:
		e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		e.fog_light_color = Color(0.105, 0.094, 0.098)
		e.fog_density = 0.058
		e.fog_sky_affect = 1.0
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.62, 0.50, 0.44)
		e.ambient_light_energy = 0.34
		e.tonemap_exposure = 1.10
		look.sun.look_at_from_position(Vector3(-4.0, 5.0, -3.5), Vector3.ZERO)
		look.sun.light_energy = 0.55
		look.sun.shadow_enabled = false
	else:
		# the storm's blown itself out. What it was carrying hasn't come down yet
		e.fog_light_color = Color(0.082, 0.092, 0.122)
		e.fog_density = 0.0135
		e.fog_sky_affect = 0.35
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.40, 0.47, 0.66)
		e.ambient_light_energy = 0.42
		e.tonemap_exposure = 1.35
		look.sun.look_at_from_position(Vector3(5.0, 4.2, -3.0), Vector3.ZERO)
		look.sun.light_color = Color(0.62, 0.74, 1.0)
		look.sun.light_energy = 1.55
		look.sun.shadow_enabled = true
		look.sun.directional_shadow_max_distance = 46.0
	Voice.thin_air(true)

# ---- everyone ---------------------------------------------------------------------------------------------------------

func _cast(nibs := true) -> void:
	for k in ["ares", "gary", "zebra", "reg", "kepler"]:
		if k == "kepler" and not home:
			continue
		var b := CrewBody.make(k, true)
		den.add_child(b)
		var s := den.seat(k)
		var size_: float = s[2]
		var top: Vector3 = s[0]
		b.fit_seat(top,s[1],.28*size_+.05,top.y,size_)
		crew[k] = b
		places[k] = b
	if home:
		crew.kepler.neck = 0.70
	if nibs:
		_nibs_body(true)
	_book = Node3D.new()
	den.add_child(_book)
	var z := den.seat("zebra")
	_book.position = (z[0] as Vector3) + Basis(Vector3.UP, z[1]) * Vector3(0, 0.17, -0.44)
	_book.rotation = Vector3(0.45, float(z[1]), 0)
	for s in [-1, 1]:
		var half := Node3D.new()
		_book.add_child(half)
		den._part(half, den._brick(Vector3(0.21, 0.012, 0.28)), den._mat(Color("d9622a"), 0.6), Vector3(s * 0.107, 0, 0))
		den._part(half, den._brick(Vector3(0.195, 0.022, 0.265)), den._mat(Color("e9e0ca"), 0.9), Vector3(s * 0.102, 0.016, 0))
		half.rotation.z = s * 0.14
		_pages.append(half)
	for k in crew:
		_layer(crew[k], 2)
	_layer(_book, 2)
	_pose("reg", "r", Vector3(0.25, -0.75, -0.6), Vector3(-0.35, 0.1, -1.0), 0.8)

func _nibs_body(bare: bool) -> CrewBody:
	if crew.has("nibs"):
		crew.nibs.queue_free()
	var b := CrewBody.make("nibs", bare)
	den.add_child(b)
	b.fit_seat(Vector3(-0.08,0.288,1.30),0.07,.18,.288,.58,"Sitting_Idle",false)
	b.shiver = 0.004
	crew.nibs = b
	places.nibs = b
	_layer(b, 2)
	return b

## Arms go where they're told, in their own time.
func _pose(k: String, side: String, up: Vector3, low: Vector3, to := 1.0, rate := 2.2) -> void:
	if not crew.has(k):
		return
	var q: Array = crew[k].aims.get(side, [up, low, 0.0])
	q[0] = up
	q[1] = low
	crew[k].aims[side] = q
	_arms[k + side] = [k, side, to, rate]

func _posing(dt: float) -> void:
	for n: String in _arms:
		var a: Array = _arms[n]
		if crew.has(a[0]) and crew[a[0]].aims.has(a[1]):
			var q: Array = crew[a[0]].aims[a[1]]
			q[2] = move_toward(float(q[2]), float(a[2]), dt * float(a[3]))

func _everyone_looks(at: Variant, but := "") -> void:
	for k in crew:
		if k != but:
			crew[k].gaze = at

# ---- the suits --------------------------------------------------------------------------------------------------------

func _host(id: String, x: float, z: float, yaw := 0.0) -> Host:
	var at := look.on_ground(x, z)
	for h in hosts:
		if h.id == id:
			h.position = at
			h.rotation.y = yaw
			h._turn = yaw
			h._goal = Vector3.INF
			return h
	var h := Host.new()
	h.level = self
	h.id = id
	h.rotation.y = yaw
	add_child(h)
	h.position = at
	var b := HostBody.new()
	h.add_child(b)
	h.body = b
	hosts.append(h)
	return h

func _six(where: Dictionary, pace: float, hears: float) -> void:
	for k: String in where:
		var p: Array = where[k]
		var h := _host(k, p[0], p[1], atan2(float(p[0]), float(p[1]) - 0.4))
		h.pace = pace
		h.hears = hears
		h.awake = true

## They follow Nibs at the same speed whatever the difficulty is. It's a long list, and it ought to get finished.
func _stroll() -> float:
	return 0.42 * 1.75 / float(Game.difficulty().host)

func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if stage < 6:
		for h in hosts:
			if h.global_position.distance_squared_to(from) < 0.0001:
				var s: Array = SLOTS[h.id]
				return _round(from, look.on_ground(s[0], s[1]))
	return _round(from, to)

## Round anything it can't walk through.
func _round(from: Vector3, to: Vector3) -> PackedVector3Array:
	var pts := PackedVector3Array([from])
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var round_ := _boulders.duplicate()
	round_.append(Vector3(0.0, 0.5, 3.0))
	for step in 4:
		var hit := -1
		var near := 1e9
		for i in round_.size():
			var c := Vector2(round_[i].x, round_[i].y)
			var r: float = round_[i].z
			if a.distance_to(c) < r + 0.2 or b.distance_to(c) < r:
				continue
			var p := Geometry2D.get_closest_point_to_segment(c, a, b)
			if p.distance_to(c) < r and a.distance_to(p) < near:
				near = a.distance_to(p)
				hit = i
		if hit < 0:
			break
		var c := Vector2(round_[hit].x, round_[hit].y)
		var p := Geometry2D.get_closest_point_to_segment(c, a, b)
		var n := (p - c).normalized() if p.distance_to(c) > 0.05 else (b - a).orthogonal().normalized()
		var w: Vector2 = c + n * (float(round_[hit].z) + 0.5)
		pts.append(look.on_ground(w.x, w.y))
		a = w
		round_.remove_at(hit)
	pts.append(look.on_ground(to.x, to.z))
	return pts

func open_at(p: Vector3) -> bool:
	if absf(p.x) < 2.5 and p.z > -3.0 and p.z < 3.9:
		return false
	return true

func _walking() -> int:
	return hosts.filter(func(h): return h.walking).size()

# ---- dinner -----------------------------------------------------------------------------------------------------------

func _settle_in() -> void:
	_become("buttons")
	_indoors(true)
	player.global_position = _d(NEST.x, NEST.y, NEST.z)
	player.reset_physics_interpolation()

## The Commander's put the odds up on the wall. If anybody told him them.
func _odds_note() -> void:
	if not Game.progress.done.has("told_odds"):
		return
	var c := Node3D.new()
	den.add_child(c)
	c.position = Vector3(1.40, 2.20, -2.380)
	c.rotation.z = -0.05
	var told := bool(Game.progress.done.told_odds)
	var paper: StandardMaterial3D = den._mat(Color("f3ecd8"), 0.9).duplicate()
	paper.emission_enabled = true                  # the lantern doesn't get up here, and it's worth reading
	paper.emission = Color("f3ecd8") * 0.34
	den._part(c, den._brick(Vector3(0.60, 0.36, 0.004)), paper)
	den._words(c, "0.8 PERCENT!\nTHAT'S NOT\nZERO!" if told else "OUR ODDS:\nASK ZEBRA\n(NICELY)", Vector3(0, -0.01, 0.005), 0.060 if told else 0.074, Color("a5321a"), Vector3.ZERO, "title")
	den._part(c, den._brick(Vector3(0.13, 0.04, 0.002)), den._mat(Color("d8b24a"), 0.8), Vector3(0, 0.17, 0.004), Vector3(0, 0, 0.12))

func _dinner() -> void:
	Game.reach("hush", 0)
	_settle_in()
	_cast()
	_things()
	_six(FIRST, 0.2, 90.0)
	_of("f").pace = 0.10                      # the one that matters has the furthest to come
	for h in hosts:
		h.awake = false
	den.hour = 8.72
	den.lamp = 1.0
	stage = 0
	player.free = false
	player.duck = 0.30
	player.face(den.rotation.y + 0.50 - PI + 0.12, 0.02)
	player.face(_yaw_to(_d(0.1, 0.9, -0.3)), 0.04)
	hud.playing = false
	lids = 1.0
	lids_to = 1.0
	_pose("ares", "l", Vector3(-0.35, -0.8, -0.5), Vector3(0.2, 0.25, -1.0), 0.7)
	if not Game.testing:
		Game.fade(0.0, 0.0)
		await hud.chapter_title("hush", 4.0)
		_loops.music = Sfx.ui("music_den", -9.0, 1.0, "Music")
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 1.0)
	hud.playing = true
	hud.touch.stick = false
	hud.touch.buttons.jump[3] = false
	await wait(0.8)
	lids_to = 0.34
	await talk(["n01", "n02", "n03"], 0.25)
	lids_to = 0.12
	await wait(0.5)
	await talk(["n04", "n05"], 0.4)
	if not home:
		_everyone_looks(_d(-1.10, 0.7, -0.92))
		await wait(1.0)
		await say("n15")
		await wait(0.8)
		await say("n16")
		await wait(2.6)
		_everyone_looks(null)
	lids_to = 0.45
	await say("n21")
	lids_to = 0.10
	await say("n20")
	await wait(0.5)
	crew.nibs.gaze = _d(1.86, 1.4, -1.42)
	await say("n08")
	crew.nibs.gaze = null
	await say("n09")
	await say("n10")
	await wait(0.6)
	await say("n12")
	await wait(0.4)
	crew.reg.gaze = crew.ares
	await say("n11")
	crew.reg.gaze = null
	if home:
		await wait(0.3)
		await say("n13")
		await say("n14")
	lids_to = 0.42
	await say("n06")
	await say("n07")
	await wait(0.4)
	lids_to = 0.78
	_shut_eyes()

func _yaw_to(at: Vector3) -> float:
	var v := at - player.global_position
	return atan2(-v.x, -v.z)

## Eyes shut, the cabin goes a long way off, and you can hear what's under it.
func _shut_eyes() -> void:
	stage = 1
	for h in hosts:
		h.awake = true
	_loop_off("music", 5.0)
	await say("n17")
	lids_to = 1.0
	if once("shut"):
		say("n119")
	await say("n18")
	await say("n19")
	await wait(1.4)
	await say("n22")
	await wait(1.0)
	_chat_a_bit(["n47", "n52", "n55"])
	await wait(8.6)
	await say("n23")
	await wait(1.6)
	await say("n24")
	hud.tell("Open your eyes.", 5.0)
	hud.action = "Open your eyes"
	_dozing = true

func _chat_a_bit(ids: Array) -> void:
	await say(ids[1])
	await say(ids[2])

func _wide_awake() -> void:
	_dozing = false
	hud.action = ""
	hud.note_t = 0.0
	lids_to = 0.0
	stage = 2
	create_tween().tween_property(player, "duck", 0.0, 0.8)
	player.free = true
	hud.touch.stick = true
	hud.tell("Look outside.", 4.0)
	things.port.on = true

func _look_out() -> void:
	things.port.on = false
	stage = 3
	player.free = false
	player.velocity = Vector3.ZERO
	var at := _d(-1.42, 0.40, -0.18)
	var t := create_tween()
	t.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(player, "global_position", at, 0.7).set_trans(Tween.TRANS_SINE)
	Sfx.ui("suit_move", -12.0)
	var b := _of("b")
	player.watch(b.global_position + Vector3.UP * 1.5, 0.7)
	await wait(2.6)
	# somebody laughs, and it takes a step
	await say("n44")
	await wait(1.6)
	await say("n25")
	_everyone_looks(player.cam)
	await wait(0.3)
	await say("n26")
	await say("n27")
	player.let_go()
	await say("n28")
	await say("n29")
	await wait(0.6)
	player.watch(_d(0.76, 2.21, -2.38), 1.1)
	await wait(1.3)
	await say("n30")
	_everyone_looks(_d(0.76, 2.21, -2.38))
	await wait(1.0)
	await say("n31")
	await say("n32")
	await say("n33")
	await wait(0.5)
	player.let_go()
	await say("n34")
	await wait(0.4)
	await say("n35")
	_everyone_looks(null)
	player.free = true
	things.loop.on = true
	hud.tell("Find a way to turn it off.", 5.0)

func _of(id: String) -> Host:
	for h in hosts:
		if h.id == id:
			return h
	return null

func _panel() -> void:
	things.loop.on = false
	player.free = false
	player.watch(_d(2.05, 1.02, 0.08), 0.6)
	den.lift_lid()
	Sfx.ui("latch", -8.0)
	await wait(1.0)
	await say("n36")
	await wait(0.4)
	Sfx.ui("page_1", -8.0)
	await say("n37")
	Game.progress.done.words = maxi(4, int(Game.progress.done.get("words", 0)))
	await wait(0.6)
	player.let_go()
	await say("n38")
	await wait(0.8)
	player.watch(_d(0.0, 0.95, -0.1), 0.8)
	await say("n39")
	await wait(0.5)
	await say("n40")
	await say("n41")
	await say("n42")
	player.let_go()
	player.free = true
	_hushing()

# ---- asking them to stop, without saying anything ---------------------------------------------------------------------

func _things() -> void:
	things.port = _thing(Vector3(-1.62, 0.95, -0.18), "Climb up and look out", _look_out, 1.7)
	things.loop = _thing(Vector3(2.02, 1.0, 0.10), "Take the lid off", _panel, 1.7)
	things.lamp = _thing(Vector3(0.0, 0.62, 0.1), "Turn the lamp down", _lamp_down, 1.5)
	things.clock = _thing(Vector3(-1.42, 0.78, 1.42), "Wind it on to ten", _wind, 1.5)
	things.foam = _thing(Vector3(1.80, 1.25, -1.42), "Take the hand", _take_hand, 1.9)
	things.ares = _thing(Vector3(0.95, 0.95, -0.55), "Ares", _to_ares, 1.6)
	things.reg = _thing(Vector3(0.92, 0.85, 0.52), "Hold out your wrist", _to_reg, 1.6)
	things.nibs = _thing(Vector3(-0.08, 0.72, 1.18), "Shush Nibs", _to_nibs, 1.6)
	things.zebra = _thing(Vector3(-0.92, 0.95, 0.66), "Zebra", _to_zebra, 1.5)
	things.gary = _thing(Vector3(0.02, 0.9, -1.12), "Gary", _to_gary, 1.5)
	if home:
		things.kepler = _thing(Vector3(-0.98, 0.95, -0.85), "Kepler", _to_kepler, 1.5)
	things.lever = _thing(Vector3(0.84, 0.93, 2.50), "Hold: open the door", _lever, 1.5)
	things.sniff = _thing(Vector3(0.86, 0.56, 2.52), "Hold: breathe in", _sniff, 1.5)

func _thing(at: Vector3, words: String, fn: Callable, r: float) -> Thing:
	var t := Thing.put(self, den.to_global(at), words, func():
		_used = 0.7
		fn.call(), r)
	t.on = false
	return t

func _hushing() -> void:
	stage = 4
	Game.reach("hush", 1)
	talkers = ["ares", "zebra", "reg", "nibs"]
	if home:
		talkers.append("kepler")
	for k in ["lamp", "clock", "foam", "ares", "reg", "nibs", "zebra", "gary", "kepler"]:
		if things.has(k):
			things[k].on = true
	_gap = 1.6
	_stuck = 0.0
	hud.tell("Ask them to stop. Without saying anything.", 6.0)

## Whoever isn't quiet yet takes a turn, and the suits outside take a few steps.
func _chatter(dt: float) -> void:
	if _speaker != "" or talkers.is_empty():
		return
	_gap -= dt
	if _gap > 0.0:
		return
	var who: String = talkers.pick_random()
	if who == _last and talkers.size() > 1:
		who = talkers[(talkers.find(who) + 1) % talkers.size()]
	_last = who
	_one(who)

func _one(who: String) -> void:
	_speaker = who
	_token += 1
	var mine := _token
	var n: int = _next.get(who, 0)
	_next[who] = n + 1
	await say(POOL[who][n % POOL[who].size()])
	if mine == _token:
		_speaker = ""
		_gap = {5: 0.35, 4: 0.7, 3: 1.2, 2: 1.9, 1: 2.2}.get(talkers.size(), 1.5)

## Halfway through a word, if need be.
func _stop(who: String) -> void:
	talkers.erase(who)
	_stuck = 0.0
	if _speaker == who:
		_token += 1
		_speaker = ""
		Radio.cut()
		Voice.stop_all()
		if crew.has(who):
			crew[who]._track = ""
	_gap = maxf(_gap, 1.4)
	Controls.buzz(20, 0.3)
	_left()

func _lamp_down() -> void:
	things.lamp.on = false
	den.lamp = 0.24
	Sfx.ui("switch", -10.0, 0.8)
	Sfx.at("creak", _d(0, 0.6, 0.1), -14.0, 1.5)
	if not home:
		hud.tell("That's what Kepler wanted.", 3.0)
		return
	await wait(1.4)
	crew.kepler.gaze = _d(-0.4, 1.5, -3.4)
	things.kepler.on = false
	_stop("kepler")
	await wait(2.0)
	for k in crew:
		if k in ["gary", "reg"] or not k in talkers:
			crew[k].gaze = _d(-0.2, 1.5, -3.0)
	await wait(4.0)
	_everyone_looks(null, "kepler")

func _wind() -> void:
	things.clock.on = false
	var t := create_tween()
	t.tween_property(den, "hour", 10.0, 1.3).set_trans(Tween.TRANS_SINE)
	for i in 6:
		Sfx.ui("tick", -14.0, 1.0 + i * 0.05)
		await wait(0.2)
	await wait(0.2)
	Sfx.at("vital", _d(-1.48, 0.78, 1.44), -12.0, 1.4)
	crew.zebra.gaze = _d(-1.48, 0.78, 1.44)
	await wait(0.8)
	things.zebra.on = false
	_stop("zebra")
	for i in 2:
		create_tween().tween_property(_pages[i], "rotation:z", (1.5 if i == 0 else -1.5) * -1.0, 0.7).set_trans(Tween.TRANS_SINE)
	Sfx.at("page_2", _d(-1.1, 0.7, 0.7), -8.0)
	await wait(0.8)
	crew.zebra.gaze = player.cam

func _take_hand() -> void:
	things.foam.on = false
	carrying = "foam"
	Sfx.ui("suit_move", -10.0)
	den.foam.get_parent().remove_child(den.foam)
	player.cam.add_child(den.foam)
	den.foam.transform = Transform3D(Basis.from_euler(Vector3(0.25, 0.35, -0.25)).scaled(Vector3.ONE * 0.62), Vector3(0.27, -0.42, -0.52))
	things.ares.label = "Give Ares the hand"

func _to_ares() -> void:
	if carrying != "foam":
		if once("ares_no"):
			hud.tell("He's nodding. He's still talking.", 3.0)
		_nudge("ares")
		return
	carrying = ""
	things.ares.on = false
	_give_hand()
	Sfx.ui("suit_move", -8.0)
	_stop("ares")
	crew.ares.gaze = player.cam
	await wait(0.7)
	# you don't talk when you're wearing the hand
	_pose("ares", "r", Vector3(0.55, -0.35, -0.75), Vector3(0.10, 1.0, -0.30), 1.0, 3.0)
	crew.ares.play("Sitting_Idle", 1.0)
	await wait(2.6)
	_pose("ares", "r", Vector3(0.45, -0.75, -0.55), Vector3(-0.05, 0.75, -0.65), 1.0, 1.5)

func _give_hand() -> void:
	crew.ares.give(den.foam, "hand_r", Transform3D(Basis.from_euler(Vector3(0, PI * 0.5, 0)).scaled(Vector3.ONE * 1.0), Vector3(0, 0.02, 0)))
	_layer(den.foam, 2)

func _nudge(k: String) -> void:
	Controls.buzz(12, 0.3)
	Sfx.ui("suit_move", -18.0)
	crew[k].gaze = player.cam
	await wait(2.0)
	if crew.has(k) and stage == 4:
		crew[k].gaze = null

func _to_zebra() -> void:
	if once("zebra_no"):
		hud.tell("Zebra points at the clock.", 3.0)
	_pose("zebra", "l", Vector3(-0.7, -0.4, 0.3), Vector3(-0.8, 0.1, 0.5), 1.0, 3.0)
	_nudge("zebra")
	await wait(2.2)
	_pose("zebra", "l", Vector3(-0.7, -0.4, 0.3), Vector3(-0.8, 0.1, 0.5), 0.0, 2.0)

func _to_kepler() -> void:
	if once("kepler_no"):
		hud.tell("Kepler looks at the lamp, and then at the window.", 3.5)
	_nudge("kepler")

func _to_gary() -> void:
	if once("gary_no"):
		hud.tell("Gary hasn't said anything. He's been doing it right the whole time.", 4.0)
	_nudge("gary")

func _to_reg() -> void:
	_holding(things.reg, 3.0, func():
		things.reg.on = false
		_stop("reg")
		crew.reg.gaze = player.cam
		await wait(1.2)
		# and now he's counting everybody
		var i := 0
		var all: Array = crew.keys().filter(func(k): return k != "reg")
		while stage == 4 or stage == 5:
			await wait(2.6)
			if not crew.has("reg"):
				return
			crew.reg.gaze = crew.get(all[i % all.size()], null)
			i += 1)

## Every one of these works for about four seconds.
func _to_nibs() -> void:
	if not things.nibs.on:
		return
	things.nibs.on = false
	tries += 1
	if _speaker == "nibs":
		_token += 1
		_speaker = ""
		Radio.cut()
		Voice.stop_all()
	var was := talkers.has("nibs")
	talkers.erase("nibs")
	crew.nibs.gaze = player.cam
	match tries:
		1:
			Sfx.ui("tick", -18.0, 0.6)
			await wait(3.0)
			things.nibs.label = "Offer Nibs the tape"
		2:
			Sfx.at("cloth_1", _d(-0.08, 0.7, 1.2), -6.0, 1.3)
			_pose("nibs", "r", Vector3(0.4, -0.4, -0.8), Vector3(-0.5, 0.75, -0.2), 1.0, 5.0)
			await wait(1.6)
			await say("n71")
			await wait(0.6)
			await say("n72")
			_pose("nibs", "r", Vector3(0.4, -0.4, -0.8), Vector3(-0.5, 0.75, -0.2), 0.0, 5.0)
			things.nibs.label = "Offer Nibs a leaf"
		_:
			Sfx.at("leaves_1", _d(-0.08, 0.7, 1.2), -8.0, 1.2)
			await wait(2.6)
			await say("n73")
			things.nibs.label = "Shush Nibs"
	if stage == 4:
		crew.nibs.gaze = null
		if was and not talkers.has("nibs"):
			talkers.append("nibs")
		things.nibs.on = true
		_gap = 0.8
		_left()

## Whether it's down to one.
func _left() -> void:
	if talkers != ["nibs"] or stage != 4:
		return
	if tries >= 2:
		_only_nibs()
	else:
		_everyone_looks(crew.nibs, "nibs")
		hud.tell("Only Nibs now.", 3.0)

## A thing you do by keeping hold of it.
func _holding(t: Thing, secs: float, fn: Callable) -> void:
	_hold_on = t
	t.hold = true
	_hold_t = 0.0
	_hold_need = secs
	_hold_fn = fn

func _hold(dt: float) -> void:
	if _hold_on == null:
		return
	var still: bool = (Controls.held("use") or bot_hold) and player.target == _hold_on and _hold_on.on
	if not still:
		_hold_on.hold = false
		_hold_on = null
		hud.ring = -1.0
		return
	_hold_t += dt
	hud.ring = clampf(_hold_t / _hold_need, 0.0, 1.0)
	if _hold_t >= _hold_need:
		_hold_on.hold = false
		_hold_on = null
		hud.ring = -1.0
		_hold_fn.call()

# ---- only Nibs --------------------------------------------------------------------------------------------------------

func _only_nibs() -> void:
	if stage != 4:
		return
	stage = 5
	for k in things:
		things[k].on = false
	hud.note_t = 0.0
	talkers = []
	_token += 1
	if _speaker != "":
		Radio.cut()
		Voice.stop_all()
		_speaker = ""
	await wait(1.0)
	_everyone_looks(crew.nibs, "nibs")
	crew.nibs.gaze = player.cam
	await wait(5.4)
	# and somewhere in there, an answer arrives
	await say("n70")
	_everyone_looks(crew.gary, "gary")
	await wait(3.6)
	_everyone_looks(crew.nibs, "nibs")
	crew.nibs.shiver = 0.012
	await wait(1.4)
	await say("n74")
	await wait(1.6)
	crew.nibs.gaze = _d(0, 0.1, 0.6)
	await say("n75")
	await wait(1.2)
	# a hand goes flat on the glass
	var b0 := _host("b", SLOTS.b[0] - 0.28, SLOTS.b[1], PI * 0.5)
	(b0.body as HostBody).at_glass = true
	(b0.body as HostBody).suit.aims.l = [Vector3(-0.30, 0.55, -0.75), Vector3(-0.05, 0.75, -0.65), 1.0]
	(b0.body as HostBody).suit.play("Idle", 0.5, 0.0)
	(b0.body as HostBody).suit.gaze = player.cam
	(b0.body as HostBody).suit._process(0.2)
	Sfx.at("palm", _d(-2.2, 1.2, -0.2), 2.0, 1.0, 9.0)
	Controls.buzz(60, 0.6)
	_everyone_looks(_d(-2.4, 1.3, -0.2))
	player.free = false
	player.watch(_d(-2.4, 1.25, -0.2), 0.5)
	await wait(4.2)
	player.watch(crew.nibs.global_position + Vector3.UP * 0.55, 1.0)
	_everyone_looks(crew.nibs, "nibs")
	crew.nibs.gaze = player.cam
	await say("n76")
	# they can't tell Nibs not to
	_shake("ares")
	_shake("zebra")
	await wait(1.4)
	await Game.fade(1.0, 0.5)
	if over:
		return
	Sfx.ui("latch", -6.0, 1.2)
	Sfx.ui("air_in", -14.0)
	var b := _nibs_body(false)
	b.sit(Vector3(-0.55, 0.52, 1.42), -0.9)
	b.play("Idle", 1.0, 0.0)
	b.anim.advance(0.1)
	b.position = Vector3(-0.42, 0.02, 1.38)
	b.rotation.y = 2.2
	b.gaze = player.cam
	player.global_position = _d(-0.92, 0.03, 1.86)
	player.duck = 0.14
	player.watch(_d(-0.42, 0.60, 1.38), 0.05)
	hud.playing = false
	hud.bars = 1.0
	_everyone_looks(b, "nibs")
	await Game.fade(0.0, 0.6)
	await say("n77")
	await wait(1.4)
	_pose("nibs", "r", Vector3(0.3, -0.5, -0.8), Vector3(0.0, 0.1, -1.0), 1.0, 3.0)
	await say("n78")
	await wait(1.6)
	# into the glass, and out the other side as somebody else
	var t := create_tween()
	t.tween_property(player.cam, "fov", 16.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.8)
	await Game.fade(1.0, 0.7)
	if over:
		return
	_outside()

func _shake(k: String) -> void:
	for i in 6:
		if not crew.has(k):
			return
		var b: CrewBody = crew[k]
		b.gaze = b.global_position + b.global_basis * Vector3(0.9 if i % 2 else -0.9, 1.1, -1.6)
		await wait(0.28)
	if crew.has(k):
		crew[k].gaze = crew.get("nibs")

# ---- Nibs, outside ----------------------------------------------------------------------------------------------------

func _outside() -> void:
	stage = 6
	Game.reach("hush", 2)
	_loop_off("fan", 0.1)
	air_of("", 0.0, 0.2)
	hud.note_t = 0.0
	hud.bars = 0.0
	for k in ["lamp", "clock", "foam", "ares", "reg", "nibs", "zebra", "gary", "kepler", "port", "loop"]:
		if things.has(k):
			things[k].on = false
	_become("nibs")
	_indoors(false)
	player.global_position = look.on_ground(STEP.x, STEP.z, 0.05)
	player.reset_physics_interpolation()
	player.face(0.0, -0.02)
	_head_light()
	_six(ROUND_CAMP, _stroll(), 45.0)
	_of("b").awake = false                    # it's found something it likes better
	for h in hosts:
		var v := STEP - h.position
		h.rotation.y = atan2(-v.x, -v.z)
		h._turn = h.rotation.y
	_of("b").rotation.y = PI * 0.5
	told = 0
	talking = false
	player.free = true
	hud.playing = true
	hud.touch.stick = true
	hud.touch.buttons.jump[3] = true
	hud.touch.buttons.ability[3] = false
	_warnings("SUITS: ALL OF THEM")
	if not Game.testing:
		air_of("", 0.0, 0.1)
		_loops.breath = Sfx.loop("breath", self, -24.0, "Suit")
		_loops.wind = Sfx.loop("air_night", self, -17.0, "Air")
	Sfx.ui("hatch", -8.0)
	Game.fade(0.0, 1.2)
	await wait(1.4)
	await say("n79")
	await wait(0.8)
	hud.tell("Get past them first. Don't say anything.", 5.0)

func _head_light() -> void:
	_headlamp = SpotLight3D.new()
	_headlamp.light_color = Color(1.0, 0.90, 0.76)
	_headlamp.light_energy = 6.5
	_headlamp.spot_range = 24.0
	_headlamp.spot_angle = 36.0
	_headlamp.spot_angle_attenuation = 1.6
	_headlamp.spot_attenuation = 0.9
	_headlamp.light_cull_mask = 1
	((look.get_node("OldPrints") as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("age", 0.25)
	player.cam.add_child(_headlamp)
	_headlamp.position = Vector3(0.05, 0.12, 0.0)
	# and one lamp, turned down, at home
	for q: Array in [[Vector3(0.35, 2.0, -2.0), 2.3], [Vector3(2.35, 1.75, 0.9), 1.5]]:
		var m := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE
		m.mesh = qm
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/lamp.gdshader")
		sm.set_shader_parameter("tint", Color(1.0, 0.58, 0.24))
		sm.set_shader_parameter("reach", 95.0)
		m.material_override = sm
		m.scale = Vector3.ONE * float(q[1])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.position = q[0]
		_lamps.append(m)

const WORRIES := ["DARK: YES", "SPIDERS: POSSIBLE", "SNACKS: 12%", "WILL: SIGNED", "HEART: FAST", "HEART: LOUD", "PARACHUTES: NOT ENOUGH", "BAD FEELING: SPECIFIC", "SHOES: BOTH", "NOISE: YOU", "SLEEP: NONE SINCE MARCH",
	"TOO QUIET", "HANDS: SMALL", "HOME: THAT WAY", "SCREAM: READY", "BRAVE: ERROR", "DOOR: SHUT", "FRIENDS: 6"]

func _warnings(real: String) -> void:
	var a := WORRIES.duplicate()
	a.shuffle()
	var out := []
	for i in 13:
		out.append([a[i], randf_range(0.7, 1.7)])
	out.insert(1 if randf() < 0.5 else 3, [real, 0.0])
	hud.warnings = out

func _real(t: String) -> void:
	for w: Array in hud.warnings:
		if float(w[1]) <= 0.0:
			if w[0] != t:
				w[0] = t
			return

func _nearest_suit() -> float:
	var d := 999.0
	for h in hosts:
		d = minf(d, Vector2(h.position.x - player.global_position.x, h.position.z - player.global_position.z).length())
	return d

## Say the next thing on the list. They'll come and hear it.
func ability() -> void:
	if stage == 6 and hud.touch.buttons.ability[3] and not talking:
		_tell_them()

func _tell_them() -> void:
	talking = true
	hud.note_t = 0.0
	hud.touch.buttons.ability[0] = "..."
	var id: String = LIST[told] if told < LIST.size() else MORE[(told - LIST.size()) % MORE.size()]
	if id == "n91" and not home:
		id = "n92"
	told += 1
	await say(id)
	await wait(0.35)
	talking = false
	hud.touch.buttons.ability[0] = "TALK"

func _leading(dt: float) -> void:
	var p := player.global_position
	var out := Vector2(p.x - STEP.x, p.z - STEP.z).length()
	followers = 0
	for h in hosts:
		if h.id != "b" and Vector2(h.position.x - p.x, h.position.z - p.z).length() < 34.0:
			followers += 1
	var gone := hosts.filter(func(h): return h.id != "b" and Vector2(h.position.x, h.position.z).length() > 36.0).size()
	if not hud.touch.buttons.ability[3]:
		_real("SUITS: %d" % hosts.filter(func(h): return Vector2(h.position.x - p.x, h.position.z - p.z).length() < 12.0).size())
		if out > 7.0 and _nearest_suit() > 3.4:
			hud.touch.buttons.ability[3] = true
			hud.touch.buttons.ability[0] = "TALK"
			_clear_of_them()
		return
	_real("BEHIND YOU: %d OF 5" % followers if followers > 0 else "BEHIND YOU: NOBODY")
	if told >= 7 and not _loops.has("music") and not Game.testing:
		_loops.music = Sfx.ui("music_list", -13.0, 1.0, "Music")
	if out > 53.0 and stage == 6 and not talking:
		var need: int = [3, 4, 5][int(Game.settings.difficulty)]
		if gone >= need:
			hud.action = "Put the recorder down"
			if once("far"):
				say("n98")
		else:
			hud.action = ""
			if once("lost%d" % int(Time.get_ticks_msec() / 12000)):
				hud.tell("Some of them have stopped. They can't hear you from here.", 4.0)
	else:
		hud.action = ""

func _clear_of_them() -> void:
	await say("n80")
	if told == 0:
		hud.tell("Lead them away. Follow the old boot prints.", 6.0)

func _put_down() -> void:
	stage = 7
	hud.action = ""
	hud.touch.buttons.ability[3] = false
	_loop_off("music", 3.0)
	player.free = false
	player.velocity = Vector3.ZERO
	var at := player.global_position - player.global_basis.z * 0.8
	tape = Node3D.new()
	add_child(tape)
	tape.global_position = look.on_ground(at.x, at.z)
	tape.basis = Basis(Quaternion(Vector3.UP, look.normal(at.x, at.z)))
	Props.place_base(Props.put(tape,"tape",Vector3.ZERO,0.4,1.3),Vector3.ZERO)
	var g := OmniLight3D.new()
	g.light_color = Color(1.0, 0.45, 0.20)
	g.omni_range = 4.0
	g.light_energy = 0.9
	g.position = Vector3(0, 0.35, 0)
	tape.add_child(g)
	Sfx.ui("button", -6.0)
	player.watch(tape.global_position, 0.5)
	await wait(0.6)
	# it's you, on the radio, for ten seconds. Then it's the recorder, for as long as there's tape
	player.let_go()
	player.free = true
	await Radio.say("n99", tape, {"world": true, "tape": false})
	if over:
		return
	Game.reach("hush", 3)
	tape_on = true
	_play_tape()
	_head_home()

func _play_tape() -> void:
	hud.unwritten = ["n99"]
	while tape_on and not over:
		await wait(0.5)
		if tape_on and not over:
			await Radio.say("n99", tape, {"world": true, "tape": false})

func _head_home() -> void:
	stage = 7
	mouthful = 0.0
	_thought = 0
	hud.words = THOUGHTS[0]
	hud.touch.buttons.ability[3] = true
	hud.touch.buttons.ability[0] = "SHH"
	await wait(2.0)
	await say("n100")
	await wait(0.6)
	await say("n101")
	hud.tell("Words build up. Stand still and hold SHH to swallow them." if Controls.on_phone() else "Words build up. Stand still and hold F to swallow them.", 7.0)

## It's all right there behind your teeth.
func _walk_home(dt: float) -> void:
	var p := player.global_position
	var to := Vector2(p.x - STEP.x, p.z - STEP.z).length()
	shh = (Controls.held("ability") or bot_shh)
	player.speed_scale = 0.0 if shh else 0.8
	var near := _nearest_suit()
	var hard: float = [0.65, 1.0, 1.35][int(Game.settings.difficulty)]
	if shh:
		mouthful = maxf(0.0, mouthful - dt * 0.24)
		player.strain = minf(1.0, player.strain + dt * 0.10)
	else:
		var fast := Vector2(player.velocity.x, player.velocity.z).length() > 3.2          # out of breath, it all comes up
		mouthful += dt * hard * (0.068 * (2.4 if fast else 1.0) + 0.10 * clampf(1.0 - near / 9.0, 0.0, 1.0))
	if mouthful <= 0.0 and shh and hud.words != "":
		_think()
	if mouthful >= 1.0:
		_blurt()
	var ring := hosts.filter(func(h): return tape and h.position.distance_to(tape.global_position) < 5.0).size()
	_real("TAPE: STILL GOING" if tape_on else "NEAREST SUIT: %d M" % int(near))
	if tape_on and to < 24.0:
		tape_on = false
		Radio.cut()
		Voice.stop_all()
		Sfx.ui("power_down", -20.0, 1.6)
		await wait(1.4)
		await say("n106")
	if to < 17.0 and once("byport"):
		_of("b").awake = true
		_of("b").pace = 0.8
		player.strain = 0.6
		say("n107")
	if to < 3.4 and stage == 7:
		_at_the_hatch()

func _think() -> void:
	_thought += 1
	hud.words = THOUGHTS[_thought % THOUGHTS.size()]

func _blurt() -> void:
	mouthful = 0.0
	_think()
	player.strain = 1.0
	Controls.buzz(90, 0.8)
	say(["n102", "n103", "n104", "n105"].pick_random())

## All of it, at once. And then you can't see whether it got out.
func _at_the_hatch() -> void:
	stage = 8
	hud.touch.buttons.ability[3] = false
	player.free = false
	player.speed_scale = 1.0
	player.velocity = Vector3.ZERO
	hud.warnings = []
	var b := _of("b")
	player.watch(b.global_position + Vector3.UP * 1.6, 1.4)
	hud.words = "it's me it's Nibs it's me please open the door it's me it's me"
	mouthful = 0.0
	var t := create_tween()
	t.tween_property(self, "mouthful", 1.0, 4.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	shh = true
	await t.finished
	Controls.buzz(200, 1.0)
	Game.fade(1.0, 0.0)
	Radio.clear()
	Voice.stop_all()
	hud.words = ""
	hud.playing = false
	shh = false
	for k in _loops.keys():
		_loop_off(k, 0.05)
	Game.reach("hush", 4)
	hud.unwritten = []
	await wait(3.0)
	if not over:
		_door()

# ---- the door ---------------------------------------------------------------------------------------------------------

func _door() -> void:
	stage = 9
	if _headlamp:
		_headlamp.queue_free()
		_headlamp = null
	for m in _lamps:
		m.queue_free()
	_lamps.clear()
	_settle_in()
	if crew.is_empty():
		_cast(false)
	elif crew.has("nibs"):
		crew.nibs.queue_free()
		crew.erase("nibs")
	if things.is_empty():
		_things()
	places.erase("nibs")
	_hushed()
	_six({"b": [3.2, 1.05]}, 0.2, 30.0)
	for h in hosts:
		h.awake = false
		h.visible = h.id == "b"
	_of("b").rotation.y = PI * 0.5
	for k in things:
		things[k].on = false
	den.lamp = 0.34
	den.hour = 1.35
	den.lock = 0.35
	den.swing = 0.0
	player.duck = 0.0
	player.global_position = _d(0.55, 0.03, 1.72)
	player.reset_physics_interpolation()
	player.face(_yaw_to(_d(0.86, 1.2, 2.6)), 0.12)
	player.free = true
	lids = 0.0
	lids_to = 0.0
	hud.playing = true
	hud.touch.stick = true
	hud.touch.buttons.jump[3] = false
	if not Game.testing:
		_loops.fan = Sfx.loop("fan", den, -36.0, "Room")
		air_of("air_den")
		_loops.sand = Sfx.loop("sandwalk", self, -60.0, "Suit")
	Game.fade(0.0, 1.6)
	await wait(2.0)
	await say("n108")
	await wait(2.6)
	if not Game.returning:
		Game.progress.done.erase("din")
	if not bool(Game.progress.done.get("din", false)):
		await _noises()
		if over:
			return
	for v in 3:
		await _visitor(v)
		if over:
			return
	await wait(3.4)
	_nobody()

## Now that nobody's talking.
func _noises() -> void:
	din = Din.new()
	add_child(din)
	din.setup(self)
	await din.run()
	if over:
		return
	Game.progress.done.din = true
	Game.save()
	await wait(2.0)
	var h := _of("b")
	h.position = look.on_ground(SLOTS.b[0], SLOTS.b[1])
	h.rotation.y = PI * 0.5
	(h.body as HostBody).freeze()

## Everyone's as they were when Nibs left, which is quiet.
func _hushed() -> void:
	talkers = []
	if den.foam.get_parent() == den:
		_give_hand()
	_pose("ares", "r", Vector3(0.45, -0.75, -0.55), Vector3(-0.05, 0.75, -0.65), 1.0, 9.0)
	for i in 2:
		_pages[i].rotation.z = -1.5 if i == 0 else 1.5
	if home:
		crew.kepler.gaze = _d(-0.4, 1.5, -3.4)
	den.lift_lid()

const SAYS := [["x10", "n109", "x14"], ["x11", "", ""], ["x12", "n113", "x15"]]

## Something comes into the airlock, and it's somebody you know.
func _visitor(v: int) -> void:
	_visit = v
	opened = false
	_of("b").visible = false
	Sfx.at("hatch", _d(0.86, 1.0, 3.4), -4.0, 0.8, 7.0)
	Controls.buzz(80, 0.5)
	den.lock = 1.0
	await wait(1.1)
	Sfx.at("air_in", _d(0.86, 0.6, 3.0), -10.0, 1.0, 6.0)
	_everyone_looks(_d(0.86, 1.4, 2.6))
	await wait(1.0)
	_knocker = 1.0
	_shape_to = 1.0
	# it moves while it's talking. It knocks while it's talking. When it stops, it stops
	_knocks(3, 0.42)
	await _copy(SAYS[v][0])
	if over:
		return
	things.lever.on = true
	things.sniff.on = true
	if v == 0:
		hud.tell("Breathe in at the grille. The red lever opens the door. Or leave it shut.", 7.0)
		crew.ares.gaze = _d(0.86, 1.4, 2.6)
	await wait(0.8)
	await say({0: "n109", 1: "n111" if home else "n112", 2: "n113"}[v])
	if v == 0:
		_shake("ares")
	var t := 0.0
	while t < [15.0, 12.0, 17.0][v] and not opened and not over:
		await get_tree().process_frame
		t += get_process_delta_time()
		if v == 2 and t > 7.0 and once("still"):
			_knocks(3, 0.42)
			_copy("x15")
	if opened or over:
		return
	while _hold_on or Radio.busy():
		await get_tree().process_frame
		if opened or over:
			return
	things.lever.on = false
	things.sniff.on = false
	if v == 0:
		await _copy("x14")
	elif v == 1:
		await _copy("x11")
	else:
		await _copy("x12")
	_shape_to = 0.0
	Sfx.at("air_out", _d(0.86, 0.6, 3.0), -10.0, 1.0, 6.0)
	await wait(1.0)
	Sfx.at("hatch", _d(0.86, 1.0, 3.4), -6.0, 0.75, 7.0)
	den.lock = 0.35
	await wait(1.6)
	await say("n118")
	if v == 2:
		await wait(0.6)
		await say("n114")
	await wait(3.0)

func _knocks(n: int, gap: float) -> void:
	for i in n:
		Sfx.at("knock", _d(0.86, 1.2 if _knocker > 0.5 else 0.35, 2.6), 0.0 if _knocker > 0.5 else -7.0, 0.85 if _knocker > 0.5 else 1.5, 9.0)
		Controls.buzz(45 if _knocker > 0.5 else 22, 0.7)
		hud.tell("[knock]" if i == 0 else ("[knock knock]" if i == 1 else "[knock knock knock]"), 1.6)
		await wait(gap)

func _copy(id: String) -> void:
	_speaking = 1.0
	await Voice.speak(id, _d(0.86, 1.3, 3.0), "Radio")
	_speaking = 0.0

## Three knocks, low down, and nothing on the air at all.
func _nobody() -> void:
	_visit = 3
	opened = false
	_knocker = 0.0
	for turn in 2:
		Sfx.at("hatch", _d(0.86, 1.0, 3.4), -12.0, 1.15, 7.0) if turn == 0 else null
		den.lock = 1.0
		await wait(2.2)
		if turn == 0:
			Sfx.at("air_in", _d(0.86, 0.6, 3.0), -12.0, 1.0, 6.0)
			await wait(1.6)
		await _knocks(3, 0.55)
		_everyone_looks(_d(0.86, 0.5, 2.6))
		things.lever.on = true
		things.sniff.on = true
		await wait(1.8)
		await say("n115" if turn == 0 else "n117")
		var t := 0.0
		while t < 18.0 and not opened and not over:
			await get_tree().process_frame
			t += get_process_delta_time()
			if turn == 1 and t > 3.0 and once("sign"):
				_sign()
			if turn == 1 and t > 11.0 and once("one"):
				_knocks(1, 0.5)
		while _hold_on:
			await get_tree().process_frame
		if opened or over:
			return
	things.lever.on = false
	things.sniff.on = false
	_left_out()

## Zebra writes it down.
func _sign() -> void:
	things.sign = _hold_up("THEY CAN'T MOVE\nWHEN IT'S QUIET.\nIT'S QUIET.", Vector2(0.46, 0.30), 0.045)
	hud.tell("Zebra's holding something up.", 4.0)

## A page, held where you can read it.
func _hold_up(text: String, size: Vector2, letters: float) -> Node3D:
	var c := Node3D.new()
	den.add_child(c)
	var hips: Vector3 = den.seat("zebra")[0]
	var to := den.to_local(player.cam.global_position) - hips
	to.y = 0.0
	c.position = hips + to.normalized() * 0.52 + Vector3(0, 0.34, 0)
	den._part(c, den._brick(Vector3(size.x, size.y, 0.006)), den._mat(Color("e9e0ca"), 0.9))
	den._words(c, text, Vector3(0, 0, 0.005), letters, Color("1d1511"), Vector3.ZERO, "title")
	c.look_at(player.cam.global_position, Vector3.UP, true)
	_layer(c, 2)
	var side := c.basis.x * size.x * 0.54
	for s: Array in [["l", -0.17], ["r", 0.17]]:
		var body: CrewBody = crew.zebra
		var from := body.to_global(body.to_local(den.to_global(hips)) + Vector3(s[1], 0.40, 0))
		var ends := [den.to_global(c.position + side), den.to_global(c.position - side)]
		var at: Vector3 = ends[0] if body.to_local(ends[0]).x * float(s[1]) > body.to_local(ends[1]).x * float(s[1]) else ends[1]
		var v: Vector3 = (body.global_basis.inverse() * (at - from)).normalized()
		_pose("zebra", s[0], (v + Vector3(0, -0.75, 0.0)).normalized(), (v + Vector3(0, 0.35, 0.0)).normalized(), 1.0, 3.0)
	crew.zebra.gaze = player.cam
	Sfx.at("page_2", c.global_position, -4.0)
	return c

func _sniff() -> void:
	_holding(things.sniff, 1.5, func():
		var real := _visit == 3
		_scent_to = 1.0 if real else 0.0
		await say("n116" if real else "n110")
		await wait(0.6)
		_scent_to = 0.0)

func _lever() -> void:
	_holding(things.lever, 1.0, func():
		opened = true
		things.lever.on = false
		things.sniff.on = false
		if _visit == 3:
			_let_in()
		else:
			_let_it_in())

func _let_it_in() -> void:
	player.free = false
	Sfx.at("latch", _d(0.86, 0.95, 2.5), 0.0)
	create_tween().tween_property(den, "swing", 0.35, 0.8).set_trans(Tween.TRANS_SINE)
	_copy(SAYS[_visit][0])
	await wait(0.75)
	caught(_of("b"))

func _let_in() -> void:
	player.free = false
	hud.note_t = 0.0
	Sfx.at("latch", _d(0.86, 0.95, 2.5), 0.0)
	Sfx.at("door", _d(0.86, 0.95, 2.5), -10.0, 1.4)
	saved = true
	Game.progress.done.lost_nibs = false
	var b := CrewBody.make("nibs")
	den.add_child(b)
	b.position = Vector3(0.86, 0.10, 2.94)
	b.rotation.y = 0.0
	b.shiver = 0.016
	b.gaze = player.cam
	crew.nibs = b
	places.nibs = b
	_layer(b, 2)
	_pose("nibs", "r", Vector3(0.45, -0.35, -0.8), Vector3(-0.55, 0.8, -0.1), 1.0, 99.0)
	_pose("nibs", "l", Vector3(-0.45, -0.35, -0.8), Vector3(0.55, 0.8, -0.1), 1.0, 99.0)
	player.watch(_d(0.86, 0.55, 2.94), 0.5)
	create_tween().tween_property(den, "swing", 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	hud.playing = false
	hud.bars = 1.0
	await wait(3.0)
	_everyone_looks(b, "nibs")
	# both paws come down. Nibs opens that mouth. And shuts it again
	_pose("nibs", "r", Vector3(0.45, -0.35, -0.8), Vector3(-0.55, 0.8, -0.1), 0.0, 0.8)
	_pose("nibs", "l", Vector3(-0.45, -0.35, -0.8), Vector3(0.55, 0.8, -0.1), 0.0, 0.8)
	await wait(2.6)
	b.mouth = 1.0
	if b._jaw:
		b._jaw.rotation.x = 0.3
	await wait(0.5)
	b.shiver = 0.004
	await wait(2.0)
	var t := create_tween()
	t.tween_property(player.cam, "fov", 16.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.9)
	await Game.fade(1.0, 0.7)
	if over:
		return
	Game.progress.done.lost_nibs = false
	Game.reach("hush", 5)
	_silence()

func _left_out() -> void:
	saved = false
	player.free = false
	hud.playing = false
	hud.bars = 1.0
	await wait(3.0)
	Sfx.at("air_out", _d(0.86, 0.6, 3.0), -14.0, 1.0, 6.0)
	await wait(1.2)
	Sfx.at("hatch", _d(0.86, 1.0, 3.4), -14.0, 1.1, 7.0)
	den.lock = 0.35
	await wait(3.6)
	await Game.fade(1.0, 2.0)
	if over:
		return
	Game.progress.done.lost_nibs = true
	Game.reach("hush", 5)
	_silence()

# ---- two minutes ------------------------------------------------------------------------------------------------------

const LONG := 120.0
const LAST := [[4.0, "is it all right if I", 0.42], [16.0, "what if somebody", 0.36], [30.0, "is anyone going to", 0.30], [44.0, "what if", 0.42], [58.0, "I didn't", 0.40], [72.0, "nobody's", 0.30], [84.0, "it's", 0.5], [97.0, "oh", 1.0], [106.0, "it's the good kind", 1.0]]

## Nobody says anything until it's light. If Nibs came home, you're Nibs, who hasn't slept since March. If not, you're Buttons, who can't.
func _silence() -> void:
	stage = 10
	_quiet_for = 0.0
	Radio.clear()
	Voice.stop_all()
	for k in _loops.keys():
		_loop_off(k, 0.3)
	if things.has("sign") and is_instance_valid(things.sign):
		things.sign.queue_free()
	things.erase("sign")
	for k in things:
		things[k].on = false
	if crew.has("nibs"):
		crew.nibs.queue_free()
		crew.erase("nibs")
	for h in hosts:
		h.awake = false
		h.visible = h.id == "b"
	if _of("b"):
		_host("b", 9.5, 2.2, PI * 0.5)
	hud.note_t = 0.0
	hud.scent = 0.0
	_scent_to = 0.0
	_shape_to = 0.0
	den.swing = 0.0
	den.lock = 0.35
	den.lamp = 0.24
	den.hour = 4.6
	if saved:
		_become("nibs")
		_indoors(true)
		player.global_position = _d(STOOL.x, STOOL.y, STOOL.z)
		player.duck = -0.02
		var b := CrewBody.make("buttons", true)
		den.add_child(b)
		b.perch(Vector3(-1.02, 0.045, 1.86), -0.35)
		b.droop = 1.0
		crew.buttons = b
		_layer(b, 2)
	else:
		_settle_in()
		player.duck = 0.46
	player.reset_physics_interpolation()
	player.free = false
	player.velocity = Vector3.ZERO
	player.face(_yaw_to(_d(0.0, 0.8, -0.2)), 0.0)
	hud.playing = false
	hud.bars = 0.0
	hud.helmet = false
	hud.words_calm = true
	lids = 0.0
	lids_to = 0.0
	hud.wave = PackedFloat32Array()
	hud.wave_live = false
	for k in crew:
		_glance[k] = 0.0
	if not Game.testing:
		_loops.fan = Sfx.loop("fan", den, -38.0, "Room")
		air_of("air_den", -3.0)
	Game.fade(0.0, 2.4)

func _sitting_quietly(dt: float) -> void:
	var was := _quiet_for
	_quiet_for += dt * (8.0 if Game.testing else 1.0)
	var t := _quiet_for
	_dawn = smoothstep(55.0, LONG, t)
	den.lamp = lerpf(0.24, 0.10, _dawn)
	var eye := player.cam.global_position
	var f := -player.cam.global_basis.z
	for k: String in crew:
		var head: Vector3 = crew[k].global_position + Vector3.UP * (0.62 if k in ["buttons", "gary"] else 0.8)
		var on: bool = f.dot((head - eye).normalized()) > 0.955
		_glance[k] = clampf(float(_glance.get(k, 0.0)) + (dt if on else -dt * 0.4), 0.0, 3.0)
		if k != "buttons" and k != "kepler":
			crew[k].gaze = player.cam if _glance[k] > 0.4 else null
	if saved:
		_with_nibs(t, was)
	else:
		_without(t, was)
	if t >= LONG and not over:
		_finish()

func _with_nibs(t: float, was: float) -> void:
	# look at any of them and they'll tell you something
	if _glance.ares > 0.7:
		_pose("ares", "r", Vector3(0.55, -0.20, -0.80), Vector3(0.10, 1.0, -0.20), 1.0, 1.2)
	elif _glance.ares <= 0.0:
		_pose("ares", "r", Vector3(0.45, -0.85, -0.40), Vector3(-0.05, 0.35, -0.90), 1.0, 0.5)
	if _glance.zebra > 0.9 and once("page_one"):
		_page_one()
	if home and _glance.kepler > 0.8:
		_pose("kepler", "r", Vector3(0.45, -0.10, -0.85), Vector3(0.25, 0.45, -0.85), 1.0, 1.0)
	# Gary started doing this when you sat down. He'll get there
	var g := smoothstep(6.0, 112.0, t)
	_pose("gary", "r", Vector3(0.35, -0.9, -0.2).lerp(Vector3(0.25, 0.15, -0.95), g), Vector3(0.1, -0.6, -0.8).lerp(Vector3(0.05, 0.85, -0.5), g), 1.0, 9.0)
	# it still builds up. There's less of it every time
	hud.words_k = 0.0
	for q: Array in LAST:
		var into := (t - float(q[0])) / 9.0
		if into >= 0.0 and into < 1.0:
			hud.words = q[1]
			var top := float(q[2])
			hud.words_k = (smoothstep(0.0, 0.45, into) * top if into < 0.62 else top * (smoothstep(1.0, 0.62, into) if top < 1.0 else 1.0))
	lids_to = smoothstep(86.0, 117.0, t) * (0.90 + 0.10 * sin(t * 0.7)) if t < 116.0 else 1.0

func _without(t: float, was: float) -> void:
	# shut your eyes. They'll open again
	var c := fmod(t, 23.0)
	lids_to = 1.0 if c > 15.0 and c < 17.2 and t < 92.0 else 0.0
	if t > 98.0 and was <= 98.0:
		_shape_to = 0.0
		_good_night()

func _good_night() -> void:
	_speaking = 1.0
	await Voice.speak("x13", null, "Radio", -5.0)
	_speaking = 0.0

func _page_one() -> void:
	_hold_up("NUMBER TWO.\nSOMEBODY KNOCKS,\nAND WE OPEN\nTHE DOOR.", Vector2(0.44, 0.30), 0.035)

func _finish() -> void:
	over = true
	Game.fade(1.0, 0.0 if saved else 1.6)
	Game.progress.done.hush = true
	Game.progress.done.lost_nibs = not saved
	Game.progress.done.words = maxi(4, int(Game.progress.done.get("words", 0)))
	Game.place("bones", 0)
	Game.save()
	if Game.testing:
		return
	await wait(3.6)
	Game.on_to("bones", "...ALL PERSONNEL ARE CONSIDERED TO HAVE NEVER", "BEEN")

# ---- picking it up again ----------------------------------------------------------------------------------------------

func _skip_to(cp: int) -> void:
	Game.fade(1.0, 0.0)
	match cp:
		1:
			_settle_in()
			_cast()
			_things()
			_six(FIRST, 0.2, 90.0)
			for q: Array in [["b", 11.5, 1.2], ["d", 15.5, -8.0], ["e", -16.5, 3.6], ["a", 0.0, 21.0], ["c", -1.0, 29.0], ["f", 7.6, -30.0]]:
				_host(q[0], q[1], q[2])
			_of("f").pace = 0.10
			den.hour = 8.9
			den.lift_lid()
			player.global_position = _d(0.75, 0.03, 1.35)
			player.reset_physics_interpolation()
			player.face(_yaw_to(_d(0.0, 0.8, 0.0)), -0.05)
			player.free = true
			hud.playing = true
			hud.touch.buttons.jump[3] = false
			Game.fade(0.0, 1.0)
			await wait(0.6)
			_hushing()
		2:
			_outside()
		3:
			_outside_again()
		4:
			_door()
		5:
			_settle_in()
			_cast(false)
			_things()
			_hushed()
			_six({"b": [9.5, 2.2]}, 0.2, 30.0)
			saved = not bool(Game.progress.done.get("lost_nibs", false))
			_silence()

func _outside_again() -> void:
	_become("nibs")
	_indoors(false)
	player.global_position = look.on_ground(FAR.x + 5.5, FAR.y + 5.0, 0.05)
	player.reset_physics_interpolation()
	player.face(PI, 0.0)
	_head_light()
	_six({"a": [FAR.x - 1.4, FAR.y + 0.6], "c": [FAR.x + 1.3, FAR.y + 0.9], "d": [FAR.x + 0.4, FAR.y - 1.5], "e": [FAR.x - 1.0, FAR.y - 1.1], "f": [FAR.x + 1.7, FAR.y - 0.6], "b": [3.0, 1.05]}, _stroll(), 45.0)
	_of("b").awake = false
	_of("b").rotation.y = PI * 0.5
	tape = Node3D.new()
	add_child(tape)
	tape.global_position = look.on_ground(FAR.x, FAR.y)
	tape.basis = Basis(Quaternion(Vector3.UP, look.normal(FAR.x, FAR.y)))
	Props.place_base(Props.put(tape,"tape",Vector3.ZERO,0.4,1.3),Vector3.ZERO)
	var g := OmniLight3D.new()
	g.light_color = Color(1.0, 0.45, 0.20)
	g.omni_range = 4.0
	g.light_energy = 0.9
	g.position = Vector3(0, 0.35, 0)
	tape.add_child(g)
	_warnings("TAPE: STILL GOING")
	player.free = true
	hud.playing = true
	if not Game.testing:
		air_of("", 0.0, 0.1)
		_loops.breath = Sfx.loop("breath", self, -24.0, "Suit")
		_loops.wind = Sfx.loop("air_night", self, -17.0, "Air")
	Game.fade(0.0, 1.0)
	tape_on = true
	_play_tape()
	_head_home()

# ---- every frame ------------------------------------------------------------------------------------------------------

func stepped(p: Vector3, face_: float, foot: int) -> void:
	if not _inside:
		look.track(p, face_, foot, clampf(Vector2(player.velocity.x, player.velocity.z).length() * 0.13, 0.12, 0.6))

func goal() -> Variant:
	match stage:
		2: return things.port
		3: return things.loop
		6: return look.on_ground(FAR.x, FAR.y, 1.0)
		7: return look.on_ground(STEP.x, STEP.z, 1.2)
		9:
			if din and not din.done:
				for s: Dictionary in din.src.values():
					if s.on: return s.thing
	return null

func unhurried() -> bool:
	return stage in [0, 1, 5, 8, 10]

func advice() -> Array:
	match stage:
		6: return ["Get in front of them before you talk. They come straight at you.", "Talk, then stop and walk on while they're standing still."]
		7: return ["Don't run. Stand still and hold SHH before the words get to the top.", "Swallow them early, while the suits are far off."]
	return ["Look round the table. Everybody's got something that'd help."]

func hint() -> void:
	match stage:
		1: hud.tell("Open your eyes.", 4.0)
		2: hud.tell("There's a crate under the round window.", 4.0)
		3: hud.tell("The loop's on the wall, by the red light. There's a lid.", 4.0)
		4: _what_would_help()
		5: hud.tell("Listen.", 3.0)
		6: hud.tell("Talk, and they come. Stop, and they stop. Follow the old boot prints.", 5.0)
		7: hud.tell("Home's the way the prints came from. Hold it in.", 5.0)
		9 when din and not din.done: hud.tell("Something's making a noise. Go and stop it.", 4.0)
		9: hud.tell("Smell it. Look up at the glass. Think about when they move.", 5.0)

func _what_would_help() -> void:
	for q: Array in [["kepler", "n123"], ["zebra", "n121"], ["ares", "n120"], ["reg", "n122"]]:
		if talkers.has(q[0]):
			say(q[1])
			return
	hud.tell("Only Nibs now.", 3.0)

func _process(dt: float) -> void:
	super(dt)
	if over or den == null:
		return
	if hud.action != "" and player.target == null and hud.playing and Controls.tapped("use"):
		if _dozing:
			_wide_awake()
		elif stage == 6 and hud.action == "Put the recorder down":
			_put_down()
	_posing(dt)
	_air(dt)
	_lids(dt)
	_listen(dt)
	_paws(dt)
	_hold(dt)
	den.frost.set_shader_parameter("shape", move_toward(float(den.frost.get_shader_parameter("shape")) if den.frost.get_shader_parameter("shape") != null else 0.0, _shape_to, dt * 0.9))
	den.frost.set_shader_parameter("tall", 1.0)
	den.frost.set_shader_parameter("speaking", _speaking)
	hud.scent = move_toward(hud.scent, _scent_to, dt * 0.9)
	if hud.scent > 0.0:
		var at := _d(0.86, 0.56, 2.5)
		if not player.cam.is_position_behind(at):
			hud.scent_from = player.cam.unproject_position(at) / Vector2(get_viewport().get_visible_rect().size)
	if get_tree().paused:
		return
	if _inside:
		_at_the_glass(dt)
	match stage:
		4:
			_chatter(dt)
			_at_the_walls(dt)
			_stuck += dt
			if _stuck > 42.0 and _speaker == "":
				_stuck = 0.0
				_what_would_help()
		6: _leading(dt)
		7: _walk_home(dt)
		10: _sitting_quietly(dt)
	if stage in [7, 8]:
		hud.words_k = mouthful

## As close as they can get, they turn and face the voices. Only while there are any.
func _at_the_glass(dt: float) -> void:
	for h in hosts:
		var at: Array = SLOTS[h.id]
		if h.walking and Vector2(h.position.x - float(at[0]), h.position.z - float(at[1])).length() < 0.7:
			(h.body as HostBody).at_glass = true
			var to := Vector2(-float(at[0]) * 0.3 - h.position.x, 0.8 - h.position.z) if h.id in ["b", "d", "e"] else Vector2(0.0, 0.8 - h.position.z)
			h._turn = lerp_angle(h._turn, atan2(-to.x, -to.y), 1.0 - exp(-dt * 2.0))
			h.rotation.y = h._turn

## They've got as close as they can get, and somebody's still talking.
func _at_the_walls(dt: float) -> void:
	var h := _of("f")
	var s: Array = SLOTS.f
	if Vector2(h.position.x - float(s[0]), h.position.z - float(s[1])).length() < 0.6:
		if once("lock"):
			Sfx.at("hatch", _d(0.86, 1.0, 3.4), -4.0, 0.8, 7.0)
			hud.tell("There's one in the airlock.", 3.0)
			_shape_to = 1.0
			den.lock = 1.0
		if Radio.busy():
			_in_t += dt
		if _in_t > [1e9, 7.0, 4.0][int(Game.settings.difficulty)]:
			den.swing = 0.2
			caught(h)

func _air(dt: float) -> void:
	var e := look.env
	for m: ShaderMaterial in _panes:
		m.set_shader_parameter("glow", lerpf(1.0, 0.22, clampf(den.lamp, 0.0, 1.0)))
		m.set_shader_parameter("dawn", _dawn)
		m.set_shader_parameter("amount", 1.0 - 0.75 * _dawn if stage >= 9 else 1.0)
	if _inside and _dawn > 0.0:
		e.fog_light_color = Color(0.105, 0.094, 0.098).lerp(Color(0.36, 0.30, 0.29), _dawn)
		e.ambient_light_energy = lerpf(0.34, 0.75, _dawn)
		e.ambient_light_color = Color(0.62, 0.50, 0.44).lerp(Color(0.66, 0.68, 0.78), _dawn)
		den.set_.lamps.map(func(l): return l)
		if _circ == null:
			var o := OmniLight3D.new()
			o.light_color = Color(0.70, 0.80, 1.0)
			o.omni_range = 5.5
			o.light_specular = 0.2
			den.add_child(o)
			o.position = Vector3(-1.9, 1.4, -0.2)
			_circ = o
		(_circ as OmniLight3D).light_energy = _dawn * 1.4
	# the loop's hearing somebody
	var live := false
	for t in Radio.live:
		if _inside and t.at is Node3D and (den.is_ancestor_of(t.at) or t.at == player):
			live = true
	if _speaking > 0.5 and stage == 9:
		live = false
	den.on_air = move_toward(den.on_air, 1.0 if live else 0.0, dt * 7.0)

func _lids(dt: float) -> void:
	var was := lids
	lids = move_toward(lids, lids_to, dt * (0.9 if lids_to > lids else 1.6) * (0.35 if stage == 10 else 1.0))
	hud.lids = lids
	if absf(was - lids) > 0.0001 or stage == 1:
		Voice.doze(smoothstep(0.45, 1.0, lids) * (1.0 if stage < 9 else 0.0))

## What Buttons hears: whatever's on the air, and under it, sand.
func _listen(dt: float) -> void:
	var n := _walking()
	var near := 60.0
	for h in hosts:
		if h.walking:
			near = minf(near, h.global_position.distance_to(player.global_position))
	var loud := clampf(1.0 - near / 60.0, 0.0, 1.0) if n > 0 else 0.0
	if _loops.get("sand"):
		var want := lerpf(-60.0, lerpf(-25.0, -9.0, smoothstep(0.3, 1.0, lids)), minf(1.0, loud * 1.6)) if n > 0 else -60.0
		_loops.sand.volume_db = move_toward(_loops.sand.volume_db, want, dt * 90.0)
	if String(player.who.id) != "buttons" or stage == 10 or not hud.playing:
		return
	_wave_t += dt
	if _wave_t < 0.05:
		return
	_wave_t = 0.0
	var v := 0.02
	for t in Radio.live:
		var m: float = crew[t.who].mouth if crew.has(t.who) else randf_range(0.2, 0.9)
		v = maxf(v, 0.18 + m * randf_range(0.5, 0.95))
	if _speaking > 0.5:
		v = maxf(v, randf_range(0.3, 0.9))
	if din and not din.done:
		v = maxf(v, din.loud * randf_range(0.7, 1.0))
	if n > 0:
		v = maxf(v, 0.05 + 0.10 * absf(sin(Time.get_ticks_msec() * 0.004)) * (1.0 + 2.0 * lids))
	hud.wave.append(v)
	while hud.wave.size() > 64:
		hud.wave.remove_at(0)
	hud.wave_live = not Radio.live.is_empty()
	hud.tread = n > 0 and stage in [1, 2, 3, 4, 5]

func _paws(dt: float) -> void:
	for k: String in hands_:
		var want := -0.6
		if k == "palm":
			_used = maxf(0.0, _used - dt)
			want = 0.0 if _hold_on != null or _used > 0.0 else -0.6
		elif shh:
			want = 0.015
		_hand_up[k] = lerpf(_hand_up[k], want, 1.0 - exp(-dt * 9.0))
		var m: MeshInstance3D = hands_[k]
		m.visible = _hand_up[k] > -0.55
		var side := 1.0 if k != "l" else -1.0
		if k == "palm":
			var push := 0.06 if _hold_on == things.get("sniff") and _hold_on != null else 0.0
			m.position = Vector3(0.0, _hand_up[k], -push)
		else:
			m.position = Vector3(0.055 * side, _hand_up[k] + sin(Time.get_ticks_msec() * 0.03) * 0.003, 0.02)
			m.rotation = Vector3(0.15, 0.34 * side, 0)

func _loop_off(k: String, secs := 0.5) -> void:
	if _loops.get(k) != null and is_instance_valid(_loops[k]):
		var p: Node = _loops[k]
		var t := create_tween()
		t.tween_property(p, "volume_db", -60.0, secs)
		t.tween_callback(p.queue_free)
	_loops.erase(k)
