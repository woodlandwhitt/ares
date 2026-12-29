extends Level
## What came of it. A garden, or a ring with one more place in it, and then everybody's names.

const NAMES := {"launch": ["GO FOR LAUNCH", "You shut the line, and nobody said a word, all the way up."], "goodwill": ["GOODWILL AMBASSADORS", "You left the line open, the way they asked."],
	"dead": ["DEAD AIR", "You turned everything off, and stayed."], "neighbors": ["GOOD NEIGHBORS", "Everybody lived. You heard every one of them out. And Gary went back to say goodnight."]}

var ending := ""
var stage := 0                            # 0 there, 1 sitting, 2 the names
var hall: Hall
var tube: Tube
var crew := {}
var things := {}
var gone := []
var suits: Array[HostBody] = []
var said_ := 0                            # how far Gary's lesson has got
var _seats: Array = []
var _loops := {}
var _busy := false
var _roll: Credits

func _ready() -> void:
	chapter = "after"
	ending = String(Game.progress.done.get("ending", "launch"))
	base("gary" if ending == "neighbors" else "ares")
	process_priority = 5
	places[String(player.who.id)] = player
	for k in ["kepler", "nibs", "reg"]:
		if bool(Game.progress.done.get("lost_" + k, false)):
			gone.append(k)
	Voice.started.connect(_mouths)
	for b in ["radio", "ability", "thumb"]:
		hud.touch.buttons[b][3] = false
	hud.claims = {}
	hud.display = 0.0
	Game.progress.erase("walkabout_current")
	var ends: Array = Game.progress.get_or_add("ends", [])
	if not ending in ends:
		ends.append(ending)
		Patches.give("end_" + ending)
		if ends.size() >= 4:
			Patches.give("four")
	Game.save()
	match ending:
		"dead": _garden()
		"neighbors": _ring()
		_:
			player.free = false
			player.seated = true
			_names()

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if crew.has(l.who) and is_instance_valid(crew[l.who]):
		crew[l.who].say(id)

func _here(k: String) -> bool:
	return not k in gone

func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	return PackedVector3Array([from, to])

func open_at(_p: Vector3) -> bool:
	return true

func loop_(k: String, n: String, db: float, bus := "World", on: Node = null) -> void:
	if not Game.testing:
		_loops[k] = Sfx.loop(n, on if on else self, db, bus)

# ---- dead air ------------------------------------------------------------------------------------------------------------

func _garden() -> void:
	hall = Hall.new()
	add_child(hall)
	hall.set_.set_power(1.0, 0.8)
	hall.lid.visible = false
	player.surface = "hull"
	air_of("air_hall", -8.0)
	hud.helmet = false
	hud.playing = true
	for b: Dictionary in hall.bones:
		b.node.visible = false
	var soil := hall._mat(Color("3a2418"), 1.0)
	var wood := hall._mat(Color("7a5230"), 0.85)
	var body := StaticBody3D.new()
	add_child(body)
	var a := 0
	for q: Array in [[-4.7, 46.6, 0.15], [-5.0, 50.2, -0.1], [4.7, 46.2, -0.12], [5.2, 50.6, 0.1], [-1.6, 43.6, 1.45], [1.9, 43.4, 1.65]]:
		var bed := Node3D.new()
		add_child(bed)
		bed.position = Vector3(q[0], 0, q[1])
		bed.rotation.y = q[2]
		hall._part(bed, hall._cube(Vector3(1.10, 0.34, 2.50)), wood, Vector3(0, 0.17, 0))
		hall._part(bed, hall._cube(Vector3(0.98, 0.03, 2.38)), soil, Vector3(0, 0.345, 0))
		for s in [-1.0, 1.0]:
			hall._part(bed, hall._cube(Vector3(0.06, 0.40, 2.56)), wood, Vector3(0.55 * s, 0.20, 0))
			hall._part(bed, hall._cube(Vector3(1.16, 0.40, 0.06)), wood, Vector3(0, 0.20, 1.25 * s))
		var c := CollisionShape3D.new()
		var x := BoxShape3D.new()
		x.size = Vector3(1.16, 0.9, 2.56)
		c.shape = x
		c.position = bed.position + Vector3.UP * 0.45
		c.rotation.y = q[2]
		body.add_child(c)
		_grow(bed, "sapling_a", Vector3(0.05, 0.34, -0.55 + 0.2 * (a % 3)), 0.9 + 0.12 * (a % 4), a * 1.3)
		_grow(bed, "sapling_b", Vector3(-0.15, 0.34, 0.65), 0.9 + 0.1 * (a % 3), a * 2.1)
		_grow(bed, "sapling_b", Vector3(0.22, 0.34, -1.0), 0.6 + 0.1 * (a % 2), a * 0.7)
		_rows(bed, a)
		a += 1
	for q: Array in [[-3.1, 53.4, 0.9], [3.2, 53.2, 0.8], [-6.2, 53.8, 1.1], [6.4, 54.0, 1.0], [-2.2, 58.4, 0.9], [2.4, 59.0, 1.2]]:      # and some that wouldn't wait for a bed
		var tub := hall._part(self, hall._cube(Vector3(0.62, 0.46, 0.62)), wood, Vector3(q[0], 0.23, q[1]), Vector3(0, q[1], 0))
		hall._part(tub, hall._cube(Vector3(0.54, 0.02, 0.54)), soil, Vector3(0, 0.235, 0))
		_grow(self, "sapling_a", Vector3(q[0], 0.46, q[1]), q[2], q[0] * 3.0)
		hall._block(body, Vector3(q[0], 0.4, q[1]), Vector3(0.62, 0.8, 0.62), 0.0)
	# they're very good at standing still. It turns out there's a use for that
	for s: Array in [[-2.9, 47.6, 0.6], [2.9, 48.0, -0.7], [-6.6, 48.4, 1.3], [6.9, 48.4, -1.4], [0.1, 41.4, 0.1]]:
		var b := HostBody.new()
		add_child(b)
		b.position = Vector3(s[0], 0, s[1])
		b.rotation.y = s[2]
		suits.append(b)
		_vine(b)
	var who := {"buttons": [-3.75, 50.1, 1.45, "Idle"], "nibs": [3.7, 46.6, -1.6, "Idle"], "zebra": [2.6, 45.0, -2.5, "Idle_Lantern"], "kepler": [-1.3, 57.6, PI, "Idle"], "reg": [-3.4, 45.1, 2.4, "Idle_FoldArms"]}
	for k: String in who:
		if not _here(k):
			continue
		var b := CrewBody.make(k, true)
		add_child(b)
		b.position = Vector3(who[k][0], 0, who[k][1])
		b.rotation.y = who[k][2]
		b.play(who[k][3], 0.6)
		crew[k] = b
		places[k] = b
	crew.buttons.droop = 0.75
	crew.buttons.aims = {"l": [Vector3(-0.35, -0.15, -0.9), Vector3(0.55, 0.0, -0.80), 0.9], "r": [Vector3(0.35, -0.05, -0.9), Vector3(-0.55, 0.15, -0.80), 0.9]}
	if crew.has("nibs"):
		crew.nibs.shiver = 0.0
		var jug := Props.put(self, "jug", Vector3.ZERO, 0.0, 0.8)
		crew.nibs.give(jug, "hand_r", Transform3D(Basis.from_euler(Vector3(0.2, 0, 1.4)).scaled(Vector3.ONE * 0.8), Vector3(0, 0.10, 0.03)))
		crew.nibs.aims.r = [Vector3(0.2, -0.3, -0.9), Vector3(0.0, 0.05, -1.0), 0.9]
	var g := CrewBody.make("gary", true)
	add_child(g)
	Props.chest(self, Vector3(0.55, 0, 52.0), 0.0)
	Props.chest(self, Vector3(-0.55, 0, 52.0), 0.1)
	g.fit_seat(Vector3(0.55,.475,52.0),PI,.25,.475,1.0,"Sitting_Idle",false)
	g.gaze = Vector3(0, 12.3, 62.0)
	crew.gary = g
	places.gary = g
	things.sit = Thing.put(self, Vector3(-0.55, 0.575, 52.0), "Sit down", _sit.bind(Vector3(-0.55, 0.475, 52.0)), 2.4)
	things.sit.on = false
	player.global_position = Vector3(0.6, 0.03, 38.6)
	player.face(PI, 0.05)
	player.free = true
	player.speed_scale = 0.75
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 3.0)
	if not Game.testing:
		_loops.music = Sfx.ui("music_garden", -10.0, 1.0, "Music")
	await wait(4.0)
	await say("f44" if _here("nibs") else "f45")
	things.sit.on = true
	await wait(12.0)
	if stage == 0 and not over:
		hud.point_at = things.sit
		hud.point_t = 6.0

func _grow(on: Node3D, n: String, at: Vector3, size: float, yaw: float) -> void:
	var s := (load("res://models/sapling.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).begins_with(n):
			var i := MeshInstance3D.new()
			i.mesh = m.mesh
			var p := StandardMaterial3D.new()
			p.vertex_color_use_as_albedo = true
			p.vertex_color_is_srgb = false
			p.roughness = 0.8
			p.backlight_enabled = true
			p.backlight = Color(0.10, 0.14, 0.05)
			i.material_override = p
			i.position = at
			i.rotation.y = yaw
			i.scale = Vector3.ONE * size
			on.add_child(i)
	s.free()

static var _leaf: ArrayMesh

## One leaf: a point at each end and a fold down the middle.
static func leaf() -> ArrayMesh:
	if _leaf == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s: float in [-1.0, 1.0]:
			for v: Vector3 in [Vector3(0, 0, 0), Vector3(0.024 * s, 0.045, 0.010), Vector3(0, 0.055, 0), Vector3(0, 0.055, 0), Vector3(0.024 * s, 0.045, 0.010), Vector3(0, 0.115, -0.012)]:
				st.set_normal(Vector3(0.25 * s, 0.15, 1.0).normalized())
				st.add_vertex(v)
		_leaf = st.commit()
	return _leaf

static func green(c: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(0.12, 0.18, 0.05)
	return m

## Things in rows: low ones along the front, and beans up canes behind.
func _rows(bed: Node3D, n: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 50 + n
	for tone in 2:
		var at: Array[Transform3D] = []
		for i in 9:
			var c := Vector3(r.randf_range(-0.42, 0.42), 0.355, r.randf_range(-1.1, 1.1))
			var big := r.randf_range(0.9, 2.1)
			for k in 15:
				var a := k * 2.399 + r.randf()
				var lean := r.randf_range(0.25, 1.25)
				at.append(Transform3D((Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean)).scaled(Vector3.ONE * big * r.randf_range(0.7, 1.15)), c + Vector3(sin(a), 0, cos(a)) * 0.02))
		Props.many(bed, leaf(), green(["6f9a4c", "4d7a45"][tone]), at, 45.0, false)
	var up: Array[Transform3D] = []
	for i in 4:
		var p := Vector3(0.30 if n % 2 else -0.30, 0.34, -0.9 + i * 0.58)
		Wire.lay(bed, [p, p + Vector3(0.02, 1.35, 0.01)] as Array[Vector3], 0.010, Color("b79a5e"))
		var pts: Array[Vector3] = []
		var tall := r.randf_range(0.8, 1.3)
		for k in 40:
			var t := k / 39.0
			var a := t * 17.0 + i
			pts.append(p + Vector3(sin(a) * 0.022, t * tall, cos(a) * 0.022))
			if k % 2 == 0:
				var o := Vector3(sin(a * 1.7), 0, cos(a * 1.7))
				up.append(Transform3D((Basis(Vector3.UP, a * 1.7) * Basis(Vector3.RIGHT, r.randf_range(0.7, 1.7))).scaled(Vector3.ONE * r.randf_range(0.8, 1.5)), pts[-1] + o * 0.02))
		Wire.lay(bed, pts, 0.005, Color("557a3c"))
	Props.many(bed, leaf(), green("7fa653"), up, 45.0, false)

## Something's growing up him.
func _vine(b: HostBody) -> void:
	var pts: Array[Vector3] = []
	for i in 60:
		var t := i / 59.0
		var a := t * 15.0
		var r := lerpf(0.24, 0.40, smoothstep(0.35, 0.72, t)) + 0.02 * sin(a * 3.0)
		pts.append(Vector3(sin(a) * r, t * 1.42, cos(a) * r))
	Wire.lay(b, pts, 0.008, Color("4f6b40"))
	var at: Array[Transform3D] = []
	for i in range(1, 60):
		for k in 3:
			var p := pts[i].lerp(pts[i - 1], k / 3.0)
			var o := Vector3(p.x, 0, p.z).normalized()
			at.append(Transform3D((Basis(Vector3.UP, atan2(o.x, o.z)) * Basis(Vector3.RIGHT, 0.7 + 0.6 * sin(i * 2.3 + k)) * Basis(Vector3.BACK, 1.3 * sin(i * 1.7 + k * 2.0))).scaled(Vector3.ONE * (1.0 + 0.4 * sin(i + k * 4.0))), p + o * 0.012))
	Props.many(b, leaf(), green("668f4a"), at, 45.0, false)

func _sit(top: Vector3) -> void:
	if _busy:
		return
	_busy = true
	stage = 1
	things.sit.on = false
	player.free = false
	player.seated = true
	hud.touch.stick = false
	hud.touch.buttons.jump[3] = false
	var t := create_tween().set_parallel()
	t.tween_property(player, "global_position", Vector3(top.x, 0, top.z), 1.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(player, "duck", float(player.who.eye) - top.y - 0.80, 1.0).set_trans(Tween.TRANS_SINE)
	player.watch(Vector3(0, 12.0, 62.0), 1.6)
	await wait(3.4)
	player.let_go()
	crew.gary.gaze = player.cam
	await say("f46")
	await wait(1.8)
	await say("f47")
	await wait(1.0)
	crew.gary.gaze = Vector3(0, 12.3, 62.0)
	await wait(6.0)
	await Game.fade(1.0, 3.5)
	_names()

# ---- good neighbors --------------------------------------------------------------------------------------------------------

func _ring() -> void:
	tube = Tube.new()
	add_child(tube)
	tube.dim = 0.42
	tube._dim = 0.42
	tube.one_more()
	player.surface = "dust"
	air_of("air_tube", -5.0)
	hud.helmet = true
	hud.playing = true
	hud.claims = {}
	player.look_scale = 0.6
	player.speed_scale = 0.62 / float(player.who.walk)
	player.global_position = tube.at(33.8, 0.05) + Vector3.UP * 0.05
	player.face(PI, -0.04)
	player.free = true
	hud.touch.buttons.jump[3] = false
	var lamp := SpotLight3D.new()
	lamp.light_color = Color(1.0, 0.93, 0.80)
	lamp.light_energy = 0.9
	lamp.spot_range = 11.0
	lamp.spot_angle = 36.0
	lamp.spot_attenuation = 0.8
	lamp.light_specular = 2.0
	lamp.position = Vector3(0.12, 0.10, -0.05)
	player.cam.add_child(lamp)
	# somewhere for everybody
	for i in 7:
		var a := 0.26 + PI / 12.0 + PI + TAU * i / 7.0
		var p := Vector3(tube.ring.x + sin(a) * 2.15, 0, tube.ring.z + cos(a) * 2.15)
		p.y = tube.height(p.x, p.z)
		Props.chest(self, p - Vector3.UP * 0.03, a, 0.95)
		_seats.append([p, a, p + Vector3.UP * 0.42])
		if i == 0:
			continue
		var b := HostBody.new()
		add_child(b)
		var out := Vector3(tube.ring.x + sin(a) * 3.9, 0, tube.ring.z + cos(a) * 3.9)
		out.y = tube.height(out.x, out.z)
		b.position = out
		b.rotation.y = a
		b.glow = 0.25
		suits.append(b)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.42)
	l.omni_range = 7.0
	l.light_energy = 1.1
	add_child(l)
	l.position = tube.ring + Vector3.UP * 2.6
	things.sit = Thing.put(self, _seats[0][2] + Vector3.UP * 0.1, "Sit down", _join, 2.2)
	things.sit.on = false
	for k: String in ["ares", "zebra", "nibs", "buttons"]:
		places[k] = tube.at(12.0) + Vector3.UP * 2.0
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 2.6)
	loop_("breath", "breath", -25.0, "Suit")
	if not Game.testing:
		_loops.music = Sfx.ui("music_true", -15.0, 1.0, "Music")
	await wait(3.0)
	while player.global_position.distance_to(tube.ring) > 6.6 and not over:
		await get_tree().process_frame
	await say("f60")
	await wait(1.0)
	_all_glow(1.0)
	await _it("ring7", tube.ring + Vector3.UP)
	await wait(0.7)
	await say("f62")
	things.sit.on = true

func _all_glow(v: float) -> void:
	for b in suits:
		var t := create_tween()
		t.tween_property(b, "glow", v, 0.8 + randf() * 0.6)
	for h: Dictionary in tube.heads:
		h.want = v

func _it(id: String, at: Vector3) -> void:
	await Radio.say(id, at, {"world": true, "copy": true, "tape": false})

func _join() -> void:
	if _busy:
		return
	_busy = true
	things.sit.on = false
	player.free = false
	await say("f63")
	await wait(1.4)
	await _it("ring6", tube.ring + Vector3.UP)
	await wait(0.6)
	await say("f61")
	stage = 1
	player.seated = true
	hud.touch.stick = false
	var top: Vector3 = _seats[0][2]
	var t := create_tween().set_parallel()
	t.tween_property(player, "global_position", Vector3(top.x, top.y - 0.35, top.z), 2.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(player, "duck", float(player.who.eye) - 0.35 - 0.66, 2.0).set_trans(Tween.TRANS_SINE)
	player.watch(tube.ring + Vector3.UP * 1.0, 1.6)
	await wait(3.0)
	player.let_go()
	# the nearest of them comes round behind the last place, and puts its hands out for his helmet
	var b: HostBody = suits[0]
	var go: Vector3 = player.cam.global_position - player.global_basis.z * 0.95
	go.y = tube.height(go.x, go.z)
	var d := go - b.position
	b.rotation.y = atan2(-d.x, -d.z)
	player.watch(b.position + Vector3.UP * 1.6, 0.8)
	var secs := d.length() / 0.75
	var w := create_tween()
	w.tween_property(b, "position", go, secs)
	var n := 0.0
	while n < secs:
		b.walk(0.75)
		player.watch(b.position + Vector3.UP * 1.6, 0.6)
		await get_tree().process_frame
		n += get_process_delta_time()
	b.suit.play("Idle", 0.4, 0.4)
	n = 0.0
	while n < 2.2:
		b.near(player, 1.2)
		await get_tree().process_frame
		n += get_process_delta_time()
	b.suit.set_process(false)
	Sfx.ui("suit_move", -6.0, 0.7)
	Controls.buzz(60, 0.6)
	player.strain = 0.8
	_busy = false
	said_ = 1
	_prompt()

func _prompt() -> void:
	hud.touch.buttons.radio[3] = true
	hud.choose(radio_choices().map(func(x): return x[0]))

func radio_choices() -> Array:
	if _busy or stage != 1:
		return []
	match said_:
		1: return [["\"Nope.\"", _lesson.bind(1)], ["(Say nothing)", _wait_it_out]]
		2: return [["\"You say, may I.\"", _lesson.bind(2)], ["(Say nothing)", _wait_it_out]]
		3: return [["\"Sure.\"", _lesson.bind(3)]]
		4: return [["\"Goodnight.\"", _lesson.bind(4)], ["(Stay a bit)", _wait_it_out]]
	return []

## There's no hurry. It hasn't got anywhere to be either.
func _wait_it_out() -> void:
	_busy = true
	await wait(5.0)
	_busy = false
	if hud.choices.is_empty() and stage == 1:
		_prompt.call_deferred()

func _lesson(n: int) -> void:
	_busy = true
	hud.touch.buttons.radio[3] = false
	var b: HostBody = suits[0]
	var near: Vector3 = b.position + Vector3.UP * 1.6
	match n:
		1:
			await say("f64")
			await wait(0.8)
			_lower(b, 0.45)
			await wait(1.2)
			await _it("c2", near)
			await wait(0.5)
			said_ = 2
		2:
			await say("f65")
			await wait(1.8)
			await _it("c6", near)
			await wait(0.4)
			await say("f66")
			await wait(2.2)
			_lower(b, 0.0)
			await _it("c7", near)
			await wait(0.4)
			said_ = 3
		3:
			await say("f67")
			await wait(0.4)
			_take_a_seat(0)
			await wait(2.0)
			await say("f68")
			for i in range(1, 6):
				_take_a_seat(i)
				await wait(0.7)
			await wait(1.4)
			_all_glow(0.45)
			await say("f69")
			await wait(0.6)
			await say("f70")
			await wait(1.2)
			await say("f71")
			await wait(0.5)
			if _here("nibs"):
				await say("f72")
				await wait(0.4)
			await say("f73")
			await wait(1.0)
			said_ = 4
		4:
			await say("f74")
			await wait(2.8)
			_all_glow(1.0)
			await wait(1.0)
			Sfx.ui("click_on", -10.0)
			await _it("c8", tube.ring + Vector3.UP * 1.4)
			await wait(0.35)
			Sfx.ui("click", -3.0)                          # it's the first one it's ever sent
			Controls.buzz(14, 0.4)
			await wait(1.3)
			await say("f75")
			await wait(1.6)
			_all_glow(0.0)
			tube.dim = 0.0
			await wait(3.0)
			await Game.fade(1.0, 2.4)
			_names()
			return
	_busy = false
	_prompt.call_deferred()

func _lower(b: HostBody, to: float) -> void:
	b.suit.set_process(true)
	for k: String in b.suit.aims:
		var a: Array = b.suit.aims[k]
		create_tween().tween_method(func(v: float): a[2] = v, float(a[2]), to, 1.2)

func _take_a_seat(i: int) -> void:
	var b: HostBody = suits[i]
	var s: Array = _seats[i + 1]
	var a := b.suit
	_borrow(a)
	b.set_process(true)
	a.set_process(true)
	a.aims = {}
	var to: Vector3 = s[2]
	var from := b.position
	var yaw: float = s[1]
	var d := to - from
	b.rotation.y = atan2(-d.x, -d.z) if d.length() > 0.8 else yaw
	var secs := maxf(0.6, Vector2(d.x, d.z).length() / 1.1)
	a.play("Zombie_Walk_Fwd", 1.1, 0.2)
	var spot := Vector3(to.x, tube.height(to.x, to.z), to.z) - Vector3(sin(yaw), 0, cos(yaw)) * 0.30
	create_tween().tween_property(b, "position", spot, secs)
	await wait(secs)
	if not is_instance_valid(b):
		return
	b.rotation.y = yaw
	a.fit_seat(b.to_local(to), 0.0, 0.21, 0.42, 0.95, "Sitting_Idle", false)
	Sfx.at("suit_move", b.global_position, -2.0, 0.8)

## Nobody ever made this suit sit down. Zebra knows how.
func _borrow(a: CrewBody) -> void:
	if a.anim.has_animation("Sitting_Idle"):
		return
	var z := (load("res://models/crew/zebra.glb") as PackedScene).instantiate()
	var p: AnimationPlayer = z.find_child("AnimationPlayer", true, false)
	for n in p.get_animation_list():
		if String(n).begins_with("Sitting_Idle"):
			var q := p.get_animation(n).duplicate(true) as Animation
			q.loop_mode = Animation.LOOP_LINEAR
			a.anim.get_animation_library("").add_animation("Sitting_Idle", q)
	z.free()

# ---- everybody's names -------------------------------------------------------------------------------------------------------

func _names() -> void:
	stage = 2
	over = true
	hud.playing = false
	hud.visible = false
	Radio.cut()
	Voice.stop_all()
	for k in _loops:
		if is_instance_valid(_loops[k]):
			_loops[k].queue_free()
	air_of("")
	Game.fade(0.0, 0.0)
	_roll = Credits.new()
	_roll.ending = NAMES[ending]
	add_child(_roll)
	if Game.testing:
		return
	await _roll.finished
	await Game.fade(1.0, 1.2)
	await Game.field_note("actual")
	Game.go("res://scenes/title.tscn", 0, 0.05)

func _physics_process(_dt: float) -> void:
	if tube and stage == 0 and player.free:
		var p := player.global_position
		var z := clampf(p.z, 31.0, 50.0)
		var w := tube.wide(z) * 0.88
		var x := clampf(p.x, tube._mid(z) - w, tube._mid(z) + w)
		if x != p.x or z != p.z:
			player.global_position = Vector3(x, p.y, z)
	if hall and stage == 0 and player.free and player.global_position.distance_to(Vector3(0, 0, 55)) < 1.9:       # nobody falls down the hatch in a garden
		var d := player.global_position - Vector3(0, 0, 55)
		d.y = 0
		player.global_position = Vector3(0, player.global_position.y, 55) + d.normalized() * 1.9

func goal() -> Variant:
	return things.get("sit")

func unhurried() -> bool:
	return true

func caught(_by: Node) -> void:
	pass

func hint() -> void:
	hud.tell("There's no hurry." if ending == "dead" else "Go and sit with them.", 4.0)

func floor_at(p: Vector3) -> String:
	if tube:
		return "dust" if absf(p.x - tube._mid(p.z)) < 1.5 else "rock"
	return "hull"
