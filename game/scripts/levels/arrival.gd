extends Level
## Chapter 4, "Open on Arrival". You're Zebra, it's the next morning, and the radio's been asking all night.
## Set the recycler from the binder, count the cargo, find the box. After the box nobody's joking.

const CAMP := {"ares": [0.7, -8.0, 3.0, "Idle", 0.9], "nibs": [-2.3, -8.7, 2.7, "Idle_Talking", 1.4], "kepler": [-6.6, -11.4, 0.5, "Idle", 0.6],
	"reg": [6.0, -8.3, 1.2, "Fixing_Kneeling", 0.6], "gary": [-3.6, -4.7, 3.6, "Sitting_Idle", 0.5], "buttons": [1.95, -4.55, 2.6, "Sitting_Idle", 0.5]}
# where everyone goes, afterwards
const APART := {"nibs": [-3.1, -1.5, 1.2, "Sitting_Idle"], "kepler": [-12.0, -17.0, 0.25, "Idle"], "reg": [7.7, -6.6, -0.7, "Fixing_Kneeling"], "buttons": [-7.0, -6.1, 0.9, "Idle"], "ares": [9.8, -15.8, -0.3, "Idle"]}
const VISITS := {"nibs": ["Sit with Nibs", "tape"], "kepler": ["Stand with Kepler", "photo"], "reg": ["Kneel by Reg", "weld"], "buttons": ["Stand with Buttons", "log"], "ares": ["Stand with Ares", ""]}
const BOARDS := [[["first", "photo", "tape", "log"], "WERE WE FIRST?"], [["first", "photo", "tape", "log", "weld", "call"], "WHO SENT THE CALL?"], [["first", "photo", "tape", "log", "weld", "call", "hearts", "letter"], "WHO IS STILL ALIVE?"]]
const CLASHES := [[["first", "photo"], ["first", "tape"]], [["call", "weld"], ["log", "weld"], ["call", "tape"], ["log", "tape"]], [["hearts", "call"], ["hearts", "letter"], ["hearts", "log"], ["letter", "tape"]]]
const PLACES := [["YESTERDAY, AT THE MAST", "Ares, calling Mission Control."], ["LAST NIGHT, IN THE BUNKS", "Reg, counting the six of them."], ["DAY 52, ON THE TAPE", "The woman who was one of the six."], ["JUST NOW, AT THE MAST", "Zebra."]]

var look: MarsLook
var book: Casebook
var crew := {}
var stage := 0                            # 0 the morning's jobs, 1 the leaves, 2 the box, 3 the letter, 4 everybody apart, 5 the pages, 6 asking it, 7 off
var things := {}
var hand: MeshInstance3D
var heap: Heap
var camp: Dictionary = {}
var needle := 0.0
var valve := 0                            # which one is next
var counted: Array = []                   # which crates
var crates: Array[Node3D] = []
var seen_calls := false
var visited: Array = []
var haze := 0.0
var hour := 0.0
var question := 0
var bot := false
var held_off := 0.0
var _was := Vector2.ZERO
var _swept := Vector2.ZERO
var _sweep := 0.0
var _hand_y := -0.5
var _leaf_snd := 0.0
var _turning := false
var _stare := 0.0
var _busy := false
var _call := 26.0
var _calls := 0
var _wrong := 0
var _round := 0
var _loops := {}
var _want_haze := 0.0
var _frozen := 0.0

func _ready() -> void:
	chapter = "arrival"
	Game.returning = false
	base("zebra")
	look = MarsLook.new()
	add_child(look)
	look.setup()
	look.hatch.rotation.y = 1.95
	look.lamp.light_energy = 0.5
	look.set_morning(0.0)
	look.sun.directional_shadow_max_distance = 48.0          # everything that matters is in the camp
	player.surface = "dust"
	book = Casebook.new()
	add_child(book)
	hud.holding = book
	hand = _hand("zebra")
	player.cam.add_child(hand)
	hand.visible = false
	book.hand_from(_hand("grip"))
	book.paired.connect(_paired)
	book.sourced.connect(_sourced)
	var r := RandomNumberGenerator.new()
	r.randomize()
	if Game.testing:
		r.seed = 5
	book.valves = [r.randi_range(28, 44), r.randi_range(56, 82), r.randi_range(12, 24)]
	hud.helmet = true
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[0] = "PAGE IT"
	Voice.started.connect(_mouths)
	Voice.thin_air(true)
	_build()
	_cast()
	if not Game.testing:
		_loops.wind = Sfx.loop("air_mars", self, -18.0, "Air")
		_loops.cloth = Sfx.loop("air_camp", camp.get("rig", self), 2.0, "World", 7.0)
		_loops.breath = Sfx.loop("breath", self, -25.0, "Suit")
		_loops.hiss = Sfx.loop("static", look.mast, -26.0, "Ship")
	var cp := Game.checkpoint
	if cp == 0:
		_wake()
	else:
		_skip_to(cp)

func _exit_tree() -> void:
	Voice.thin_air(false)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if crew.has(l.who):
		crew[l.who].say(id)

func _hand(n: String) -> MeshInstance3D:
	var s := (load("res://models/hand_%s.glb" % n) as PackedScene).instantiate()
	var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	m.owner = null
	m.get_parent().remove_child(m)
	s.free()
	m.material_override = Arms._mat(n)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

# ---- the camp ---------------------------------------------------------------------------------------------------------

func _stand(id: String, x: float, z: float, yaw: float, a := "Idle", sp := 1.0) -> CrewBody:
	var b: CrewBody = crew.get(id)
	if b == null:
		b = CrewBody.make(id)
		add_child(b)
		crew[id] = b
		places[id] = b
	if a == "Sitting_Idle":
		look.sit_down(b, x, z, yaw)
		b.speed = sp
	else:
		b.position = look.on_ground(x, z)
		b.rotation.y = yaw
		b.play(a, sp)
	return b

func _cast() -> void:
	for k: String in CAMP:
		var c: Array = CAMP[k]
		_stand(k, c[0], c[1], c[2], c[3], c[4])
	var box: Node3D = crates[0]
	crew.nibs.position = Props.top(box)              # on a crate, on watch
	crew.buttons.droop = 0.4

func _build() -> void:
	var s := (load("res://models/camp.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		m.owner = null
		m.get_parent().remove_child(m)
		camp[String(m.name)] = m
	s.free()
	var cloth := ShaderMaterial.new()
	cloth.shader = load("res://shaders/canopy.gdshader")
	camp.canopy.material_override = cloth
	camp.canopy.extra_cull_margin = 1.0
	for k in ["canopy", "poles"]:
		look.add_child(camp[k])
		camp[k].position.y = look.height(0.0, -5.0)
	# a line from the top of each pole to a peg, and a plate where the pole goes in. The ground's where it is
	var base: float = look.height(0.0, -5.0)
	var line := StandardMaterial3D.new()
	line.albedo_color = Color("d9ccae")
	line.roughness = 0.9
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.40, 0.39, 0.37)
	iron.metallic = 0.7
	iron.roughness = 0.45
	for a: Array in [[5.3, 3.15, -9.6], [-5.3, 2.95, -9.6], [6.9, 2.5, -3.2], [-6.7, 2.35, -3.2], [0.0, 0.0, -5.1]]:
		var x: float = a[0]
		var z: float = a[2]
		var pad := _stick(Vector3.ZERO, Vector3.UP * 0.035, 0.12, iron, 20)
		pad.transform = Transform3D(Basis(Quaternion(Vector3.UP, look.normal(x, z))), look.on_ground(x, z, 0.004))
		if x == 0.0:
			continue
		var e := look.on_ground(x * 1.42, z + (-2.0 if z < -5.0 else 0.9))
		var away := (Vector3(x, 0, z) - Vector3(e.x, 0, e.z)).normalized()
		_stick(e + away * 0.05 - Vector3.UP * 0.25, e - away * 0.03 + Vector3.UP * 0.20, 0.018, iron, 10)
		_stick(e - away * 0.025 + Vector3.UP * 0.17, Vector3(x, base + float(a[1]), z), 0.007, line, 6)
	# what the sun does to orange cloth
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.62, 0.34)
	glow.light_energy = 0.8
	glow.omni_range = 7.5
	glow.position = look.on_ground(0.6, -6.0, 2.3)
	glow.light_specular = 0.0
	add_child(glow)
	camp.glow = glow
	# the recycler
	var at := look.on_ground(4.55, -6.1)
	var rig := Node3D.new()
	add_child(rig)
	at.y = minf(look.height(4.55 + 0.31, -6.1 + 0.54), look.height(4.55 - 0.31, -6.1 - 0.54))        # its two feet; the posts go down as far as they need to
	rig.position = at
	rig.rotation.y = -1.05
	camp.rig = rig
	rig.add_child(camp.panel)
	var pump := rig.to_global(Vector3(0.1, 0.0, -0.62))
	camp.pump = look.set_down("compressor", pump.x, pump.z, -1.05, 1.0, 0.04)
	for x in [-0.82, 0.92]:
		var t := (load("res://models/cylinder.glb") as PackedScene).instantiate() as Node3D
		rig.add_child(t)
		t.scale = Vector3.ONE * 1.15
		var stand := rig.to_global(Vector3(x, 0.0, -0.35))
		t.global_position = look.on_ground(stand.x, stand.z, -0.03)
		(t.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override = MarsLook.hull_material(1.2, 0.3)
	var dial := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.27, 0.27)
	dial.mesh = q
	var dm := StandardMaterial3D.new()
	dm.albedo_texture = load("res://textures/gauge.png")
	dm.roughness = 0.4
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	dial.material_override = dm
	dial.position = Vector3(0, 1.40, 0.090)
	rig.add_child(dial)
	rig.add_child(camp.needle)
	camp.needle.position = Vector3(0, 1.40, 0.098)
	for w: Array in [["AIR RECYCLER", -0.40, 1.36, 70], ["PAGE 26", 0.40, 1.36, 70], ["BREATHE NORMALLY", -0.40, 1.26, 40], ["THANK YOU", 0.40, 1.26, 40]]:
		var l := Label3D.new()
		l.text = w[0]
		l.font = Game.font("bold")
		l.font_size = w[3]
		l.pixel_size = 0.0009
		l.modulate = Color("3a2a20")
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		l.render_priority = 1
		rig.add_child(l)
		l.position = Vector3(w[1], w[2], 0.036)
	var names := ["red", "white", "yellow"]
	things.valves = []
	for i in 3:
		var v: MeshInstance3D = camp["valve_" + names[i]]
		rig.add_child(v)
		v.position = Vector3([-0.4, 0.0, 0.4][i], 1.02, 0.18)
		var t := Thing.put(self, rig.to_global(v.position), "Hold: %s valve" % names[i], _valve_tap.bind(i), 1.9)
		t.hold = true
		things.valves.append(t)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.0, 1.8, 1.3)
	shape.shape = bs
	shape.position = Vector3(0.05, 0.9, -0.55)
	body.add_child(shape)
	rig.add_child(body)
	# the cargo: five crates, and a pile of leaves
	for c: Array in [[-2.3, -8.9, 0.3, 0.86, 0.0], [-3.4, -8.2, 1.5, 0.8, 0.0], [2.5, -9.7, 2.3, 0.9, 0.0], [-3.7, -4.9, 0.7, 0.62, -0.06], [3.3, -9.3, 0.5, 0.75, 0.0]]:
		var k := look.set_down("crate", c[0], c[1], c[2], c[3], 0.03)
		crates.append(k)
		var size := Props.box(k).size * float(c[3])
		_solid(k, size)
	for a: Array in [["toolbox", 3.6, -4.9, 1.2, 1.0], ["drum", -5.6, -7.0, 0.4, 0.9], ["searchlight", -4.4, -9.6, 2.4, 1.2], ["medkit", 6.5, -9.0, 0.8, 1.1], ["thermos", -3.05, -5.3, 0.2, 1.2], ["ukulele", -4.5, -5.7, 1.1, 1.0], ["jug", 1.2, -9.8, 0.4, 1.0], ["bin", 5.6, -3.0, 1.9, 0.9], ["cans", 0.9, -5.0, 0.4, 1.1], ["pot", 0.45, -5.35, 1.4, 1.1]]:
		look.set_loose(a[0], a[1], a[2], a[3], a[4])
	# the box, and what it's under
	var b := Node3D.new()
	add_child(b)
	b.position = look.on_ground(3.0, -3.7, -0.04)
	b.rotation.y = 0.45 + PI                          # its front's to the camp
	camp.box = b
	b.add_child(camp.case)
	b.add_child(camp.lid)
	b.add_child(camp.seal)
	camp.lid.position = Vector3(0, 0.345, -0.31)
	for side: Array in [[Vector3(0, 0.15, 0.3345), 0.0, 0.00108], [Vector3(0, 0.1045, 0.31), -PI * 0.5, 0.00118]]:
		var l := Label3D.new()
		l.text = "OPEN ON ARRIVAL"
		l.font = Game.font("title")
		l.font_size = 88
		l.pixel_size = side[2]
		l.modulate = Color("e9dcc0")
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		l.render_priority = 1
		(camp.lid if side[1] != 0.0 else camp.case).add_child(l)
		l.position = side[0]
		l.rotation.x = side[1]
	# paper
	for i in 5:
		var p := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.23, 0.004, 0.31)
		p.mesh = pm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("e4dcc6") if i != 3 else Color("b9b2a2")
		m.roughness = 0.9
		p.material_override = m
		camp.case.add_child(p)
		p.position = Vector3(-0.22 + i * 0.11, 0.19 + i * 0.004, 0.02 * (i % 3 - 1))
		p.rotation.y = [0.1, -0.2, 0.25, -0.06, 0.4][i]
	_solid(b, Vector3(1.0, 0.44, 0.62))
	heap = Heap.new()
	add_child(heap)
	heap.setup(b.position, b.basis, 0.46, look.height)
	things.box = Thing.put(self, b.position + Vector3.UP * 0.35, "Break the seal", _open_box, 2.4)
	things.box.on = false
	things.mast = Thing.put(self, look.mast.global_position + Vector3(0, 1.2, 0.1), "Write down the calls", _count_calls, 2.6)
	things.sit = Thing.put(self, look.on_ground(-3.0, -5.6, 0.5), "Sit down and write", _write, 2.4)
	things.sit.on = false

## A straight round thing from here to there.
func _stick(a: Vector3, b: Vector3, r: float, m: Material, n := 10) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = n
	c.rings = 1
	var i := MeshInstance3D.new()
	i.mesh = c
	i.material_override = m
	look.add_child(i)
	var y := (b - a).normalized()
	i.transform = Transform3D(Basis(Quaternion(Vector3.UP, y)) if y.y < 0.9999 else Basis(), (a + b) * 0.5)
	return i

func _solid(on: Node3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	add_child(body)
	body.add_child(shape)
	body.global_transform = Transform3D(on.global_basis.orthonormalized(), on.global_position) * Transform3D(Basis(), Vector3.UP * size.y * 0.5)

func stepped(p: Vector3, face_: float, foot: int) -> void:
	look.track(p, face_, foot, clampf(Vector2(player.velocity.x, player.velocity.z).length() * 0.13, 0.12, 0.6))

# ---- the morning ------------------------------------------------------------------------------------------------------

func _wake() -> void:
	Game.reach("arrival", 0)
	player.global_position = look.on_ground(0.9, -6.4, 0.05)
	player.face(0.62, -0.03)
	hud.playing = false
	player.free = false
	book.held = true
	if not Game.testing:
		Game.fade(0.0, 0.0)
		await hud.chapter_title("arrival", 3.6)
	if not await crane_down(30.0, 13.0, -11.0, 7.0):
		Game.fade(1.0, 0.0)
		Game.fade(0.0, 1.8)
	hud.bars = 1.0
	await wait(1.6)
	await Radio.say("p01", look.mast, {"tape": false})
	await wait(0.9)
	book.open_at(Casebook.DAY)
	book.want = 1.0
	await say("g01")
	await say("g03")
	await wait(1.2)
	hud.playing = true
	hud.bars = 0.0
	hud.display = 1.0
	player.free = true
	_jobs()
	hud.touch.buttons.ability[0] = "PUT AWAY"
	await talk(["g04", "g05", "g06", "g07"], 0.25)
	if stage == 0:
		await say("g08")
		hud.tell("Drag the binder where you want it. Pinch to change its size." if Controls.on_phone() else "F puts the binder away.", 6.0)

func _jobs() -> void:
	stage = 0
	hud.touch.buttons.ability[3] = true

func _tasks() -> void:
	if stage == 0:
		hud.list = [["AIR", "DONE" if valve > 2 else "%d OF 3 VALVES" % valve, valve > 2], ["CALLS", "DONE" if seen_calls else "AT THE MAST", seen_calls], ["CARGO", "%d OF 6" % counted.size(), false]]
	elif stage in [1, 2]:
		hud.list = [["AIR", "DONE", true], ["CALLS", "DONE", true], ["CARGO", "5 OF 6", false, true]]
	else:
		hud.list = []

func _slack() -> float:
	return [6.0, 3.0, 1.5][int(Game.settings.difficulty)]

func _valve_tap(i: int) -> void:
	if stage != 0 or valve > 2 or i == valve:
		return
	hud.tell("In order. Red, then white, then yellow.", 2.5)

func _recycler(dt: float) -> void:
	if valve > 2:
		return
	var on: bool = player.target != null and player.target == things.valves[valve] and (Controls.held("use") or bot)
	if bot and needle > float(book.valves[valve]) - 0.4:
		on = false
	if on:
		if not _turning:
			_turning = true
			Sfx.ui("switch", -6.0)
			_loops.valve = Sfx.loop("air_in", self, -8.0, "Suit") if not Game.testing else null
		var rate := 15.0 + 9.0 * sin(Time.get_ticks_msec() * 0.0016) + 10.0 * smoothstep(0.0, 60.0, needle)
		needle = minf(100.0, needle + maxf(5.0, rate) * dt)
		var v: MeshInstance3D = camp["valve_" + ["red", "white", "yellow"][valve]]
		v.rotation.z -= dt * 2.4
		Controls.buzz(8, 0.12 + needle * 0.002)
	elif _turning:
		_turning = false
		_loop_off("valve", 0.2)
		var off := needle - float(book.valves[valve])
		if absf(off) <= _slack():
			valve += 1
			book.closed = valve
			book.reprint()
			Sfx.ui("latch", -3.0)
			Controls.buzz(60, 0.7)
			if absf(off) < 0.8 and once("exact"):
				chat(["g11"])
			var t := create_tween()
			t.tween_property(self, "needle", 0.0, 0.8).set_delay(0.7).set_trans(Tween.TRANS_SINE)
			if valve > 2:
				_humming()
		elif off > 0.0:
			Sfx.ui("air_out", -5.0, 1.3)
			Controls.buzz(120, 0.6)
			create_tween().tween_property(self, "needle", 0.0, 0.5)
			if once("over") or randf() < 0.3:
				chat(["g12"])

func _humming() -> void:
	if not Game.testing:
		_loops.hum = Sfx.loop("hum", camp.rig, -16.0, "World")
	Sfx.ui("power_up", -9.0)
	if book.want > 0.5 and book.spread == Casebook.AIR:
		_put_away()
	await wait(1.0)
	chat(["g13", "g14"])
	_maybe()

func _count_calls() -> void:
	if seen_calls or _busy:
		return
	_busy = true
	things.mast.on = false
	await settled()
	await Radio.say("p02", look.mast, {"tape": false})
	await wait(0.8)
	Sfx.ui("page_2", -8.0)
	seen_calls = true
	await say("g19")
	_busy = false
	_maybe()

func _count_crates(dt: float) -> void:
	var e := player.cam.global_position
	var f := -player.cam.global_basis.z
	var on := -1
	for i in crates.size():
		if i in counted:
			continue
		var d := crates[i].global_position + Vector3.UP * 0.3 - e
		if d.length() < 5.2 and f.dot(d.normalized()) > 0.95:
			on = i
	_stare = _stare + dt if on >= 0 else 0.0
	if _stare > 0.4 and on >= 0:
		_stare = 0.0
		counted.append(on)
		Sfx.ui("count", -8.0, 0.8 + 0.08 * counted.size())
		Controls.buzz(16, 0.4)
		hud.tell("Crate %d." % counted.size(), 1.4)
		if counted.size() == 5:
			_five()

func _five() -> void:
	await wait(0.6)
	chat(["g15"])
	_maybe()

func _maybe() -> void:
	if stage != 0 or valve < 3 or not seen_calls or counted.size() < 5:
		return
	stage = 1
	Game.reach("arrival", 1)
	await settled()
	await wait(0.4)
	crew.buttons.gaze = player.cam
	chat(["g16", "g17", "g18"])
	await settled()
	if stage == 1:
		hud.tell("Drag to sweep the leaves off." if Controls.on_phone() else "Sweep the mouse to clear the leaves.", 5.0)

# ---- the box ----------------------------------------------------------------------------------------------------------

func _found() -> void:
	stage = 2
	heap.blow_away()
	Sfx.ui("leaves_1", -4.0)
	Controls.buzz(40, 0.6)
	things.box.on = true
	await settled()
	await wait(0.6)
	player.watch(camp.box.global_position + Vector3.UP * 0.25, 0.8)
	await say("g20")
	player.let_go()
	for k in ["ares", "nibs", "reg", "kepler"]:
		_walk(k, {"ares": Vector2(4.6, -4.9), "nibs": Vector2(3.0, -5.6), "reg": Vector2(5.0, -3.9), "kepler": Vector2(0.9, -6.7)}[k], {"ares": 2.6, "nibs": 1.5, "reg": 3.4, "kepler": 4.4}[k], camp.box.position)
	chat(["g21", "g22", "g23", "g24"])

func _open_box() -> void:
	if stage != 2 or _busy:
		return
	_busy = true
	things.box.on = false
	hud.list = []
	await settled()
	stage = 3
	hud.touch.buttons.ability[3] = false
	_put_away()
	player.free = false
	hud.bars = 1.0
	var b: Node3D = camp.box
	var at: Vector3 = b.to_global(Vector3(0.0, 0.0, 1.55))
	create_tween().tween_property(player, "global_position", look.on_ground(at.x, at.z, 0.03), 0.9).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(player, "duck", 0.55, 0.9)
	player.watch(b.global_position + Vector3.UP * 0.2, 0.8)
	await wait(1.0)
	Sfx.ui("shred", -8.0, 1.3)
	Controls.buzz(80, 0.8)
	camp.seal.visible = false
	await wait(0.6)
	Sfx.ui("latch", -4.0, 0.8)
	var t := create_tween()
	t.tween_property(camp.lid, "rotation:x", -1.95, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# and that's the last of the jokes
	_loop_to("wind", -40.0, 3.0)
	_loop_to("hiss", -44.0, 3.0)
	_loop_to("hum", -34.0, 3.0)
	for k in crew:
		crew[k].droop = 0.0
	await wait(1.9)
	Sfx.ui("page_0", -6.0, 0.8)
	hud.display = 0.0
	hud.claims = {}
	await _read()

func _read() -> void:
	book.file_letter()
	book.held = true
	book.home()
	book.open_at(Casebook.LETTER)
	book.want = 1.0
	hud.playing = true
	player.looking = true
	player.let_go()
	await wait(1.4)
	for id in ["g30", "g31", "g32"]:
		await say(id)
		await wait(0.5)
	for k in crew:
		crew[k].gaze = player.cam
	await wait(0.7)
	_want_haze = 0.35
	await say("g33")
	await wait(1.4)
	await say("g34")
	await wait(0.7)
	await say("g35")
	await wait(1.6)
	book.go(Casebook.SIGNED)
	await wait(1.0)
	create_tween().tween_property(book, "stamp", 1.0, 0.1)
	Sfx.ui("land_metal", -16.0, 0.6)
	book.reprint()
	await say("g36")
	Game.progress.done.words = maxi(2, int(Game.progress.done.get("words", 0)))
	await wait(1.6)
	book.want = 0.0
	hud.playing = false
	await wait(2.6)
	# nobody says anything
	player.watch(_head("nibs"), 1.2)
	crew.nibs.play("Idle", 0.8)
	await wait(1.8)
	await say("g37")
	await wait(1.6)
	player.watch(_head("kepler"), 1.6)
	crew.kepler.gaze = null
	await wait(0.9)
	await say("g38")
	await wait(1.2)
	player.watch(_head("gary"), 1.6)
	await say("g39")
	await wait(0.7)
	await say("g40")
	await wait(1.3)
	player.watch(_head("buttons"), 1.3)
	await wait(0.6)
	await say("g41")
	await wait(0.6)
	await say("g42")
	await wait(0.5)
	await say("g43")
	await wait(1.8)
	player.watch(_head("ares"), 1.3)
	await wait(1.0)
	await say("g44")
	crew.ares.gaze = null
	_walk("ares", Vector2(APART.ares[0], APART.ares[1]), 11.0)
	await wait(3.4)
	_walk("reg", Vector2(APART.reg[0], APART.reg[1]), 5.0)
	await wait(1.0)
	_walk("kepler", Vector2(APART.kepler[0], APART.kepler[1]), 12.0)
	await wait(1.6)
	Game.reach("arrival", 2)
	await Game.fade(1.0, 1.4)
	await wait(0.8)
	_apart()
	Game.fade(0.0, 1.6)

func _head(k: String) -> Vector3:
	var b: CrewBody = crew[k]
	return b.skel.global_transform * b.skel.get_bone_global_pose(b._head).origin

func _walk(k: String, to: Vector2, secs: float, then: Variant = null) -> void:
	var b: CrewBody = crew[k]
	var from := b.position
	from.y = look.height(from.x, from.z)
	var end := look.on_ground(to.x, to.y)
	var d := end - from
	b.gaze = null
	b.play("Walk", clampf(d.length() / secs * 0.95, 0.6, 1.8))
	create_tween().tween_property(b, "rotation:y", b.rotation.y + wrapf(atan2(-d.x, -d.z) - b.rotation.y, -PI, PI), 0.5)
	var t := create_tween()
	t.tween_method(func(v: float): b.position = look.on_ground(lerpf(from.x, end.x, v), lerpf(from.z, end.z, v)), 0.0, 1.0, secs)
	await t.finished
	if not is_instance_valid(b):
		return
	b.play("Idle", 0.8)
	if then is Vector3:
		var r: Vector3 = then - b.position
		create_tween().tween_property(b, "rotation:y", b.rotation.y + wrapf(atan2(-r.x, -r.z) - b.rotation.y, -PI, PI), 0.5)
		b.gaze = then

# ---- everybody apart --------------------------------------------------------------------------------------------------

func _apart() -> void:
	stage = 4
	_busy = false
	hud.list = []
	hud.bars = 0.0
	hud.playing = true
	hud.touch.buttons.ability[3] = true
	hud.touch.buttons.ability[0] = "BINDER"
	hud.display = 0.35
	hud.claims = {}
	player.duck = 0.0
	player.looking = true
	player.let_go()
	player.free = true
	player.speed_scale = 0.8
	player.global_position = look.on_ground(2.0, -6.2, 0.05)
	player.face(0.5, -0.05)
	camp.lid.rotation.x = -1.95
	camp.seal.visible = false
	things.box.on = false
	things.mast.on = false
	heap.blow_away()
	_want_haze = 0.5
	if not Game.testing:
		_loops.music = Sfx.loop("music_apart", self, -13.0, "Music")
	for k: String in APART:
		var a: Array = APART[k]
		var b := _stand(k, a[0], a[1], a[2], a[3], 0.5)
		b.gaze = null
		b.droop = 0.12
		if not things.has("to_" + k):
			things["to_" + k] = Thing.put(self, b.position + Vector3.UP * {"nibs": 0.4, "buttons": 0.7, "kepler": 1.7, "reg": 0.8, "ares": 1.4}[k], VISITS[k][0], _visit.bind(k), 2.8)
		things["to_" + k].on = not k in visited
	var g: Array = CAMP.gary
	_stand("gary", g[0], g[1], g[2], "Sitting_Idle", 0.4).gaze = null
	if Game.progress.done.has("visits"):
		for k in Game.progress.done.visits:
			if not k in visited:
				visited.append(k)
				things["to_" + k].on = false
	await wait(1.6)
	if visited.is_empty():
		hud.tell("Go and see how everybody is.", 5.0)
	_all_seen()

func _visit(k: String) -> void:
	if _busy or k in visited:
		return
	_busy = true
	things["to_" + k].on = false
	if book.want > 0.5:
		_put_away()
	player.free = false
	var b: CrewBody = crew[k]
	player.watch(_head(k), 1.0)
	if k in ["nibs", "reg", "buttons"]:
		create_tween().tween_property(player, "duck", 0.6, 1.0)
	await wait(1.7)
	b.gaze = player.cam
	await wait(0.8)
	match k:
		"nibs":
			await talk(["g50", "g51"], 1.1)
		"kepler":
			b.gaze = null
			await talk(["g52", "g53"], 1.1)
		"reg":
			await say("g54" if bool(Game.progress.done.get("told_door", false)) else "g55")
			await wait(0.8)
			await say("g56")
		"buttons":
			await say("g65")
		"ares":
			b.gaze = null
			await say("g59")
			player.looking = true
			hud.choose(radio_choices().map(func(x): return x[0]))
			while not _said.has("odds") and not over:
				await get_tree().process_frame
	await wait(0.9)
	if VISITS[k][1] != "":
		Sfx.ui("page_1", -7.0)
		hud.tell("In the binder: %s." % {"tape": "the tape from the wreck", "photo": "the photograph", "weld": "which side the weld was on", "log": "last night's calls"}[VISITS[k][1]], 3.0)
	create_tween().tween_property(player, "duck", 0.0, 0.8)
	player.let_go()
	player.looking = true
	player.free = true
	visited.append(k)
	Game.progress.done.visits = visited.duplicate()
	Game.save()
	_want_haze = 0.5 + 0.06 * visited.size()
	_busy = false
	_all_seen()

func radio_choices() -> Array:
	if stage == 4 and not _said.has("odds"):
		return [["\"Point eight.\"", _odds.bind(true)], ["\"It doesn't say.\"", _odds.bind(false)]]
	return []

func _odds(honest: bool) -> void:
	Game.progress.done.told_odds = honest
	if honest:
		await say("g60")
		await wait(1.0)
		crew.ares.gaze = player.cam
		await say("g61")
	else:
		await say("g62")
		await wait(1.0)
		crew.ares.gaze = player.cam
		await say("g63")
	await wait(1.4)
	crew.ares.gaze = null
	await say("g64")
	_said.odds = true

func _all_seen() -> void:
	if visited.size() < VISITS.size() or stage != 4:
		return
	things.sit.on = true
	await wait(1.4)
	if stage == 4 and not _busy:
		hud.tell("Gary hasn't moved. There's room next to him.", 5.0)

# ---- the pages --------------------------------------------------------------------------------------------------------

func _write() -> void:
	if _busy:
		return
	_busy = true
	things.sit.on = false
	player.free = false
	if book.want > 0.5:
		_put_away()
	create_tween().tween_property(player, "global_position", look.on_ground(-3.05, -5.75, 0.03), 1.4).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(player, "duck", 0.72, 1.4)
	player.watch(_head("gary"), 1.4)
	crew.gary.gaze = player.cam
	await say("g57")
	player.watch(look.on_ground(-9.0, -60.0, 3.0), 2.2)
	crew.gary.gaze = null
	_loop_off("music", 4.0)
	# and for a while, that's all that happens
	await wait(6.0)
	await say("g58")
	await wait(2.4)
	await say("g70")
	stage = 5
	Game.reach("arrival", 3)
	_begin_board()

func _begin_board() -> void:
	_busy = false
	hud.playing = true
	hud.touch.buttons.ability[3] = false
	player.free = false
	player.looking = true
	book.file_letter()
	book.home()
	book.solved = []
	_round = 0
	_lay()
	book.want = 1.0

func _lay() -> void:
	_wrong = 0
	var b: Array = BOARDS[_round]
	book.lay_out(b[0], b[1])
	Sfx.ui("page_0", -8.0)

func _paired(a: String, c: String) -> void:
	if stage != 5 or _busy:
		return
	_busy = true
	var hit: bool = CLASHES[_round].any(func(p): return (p[0] == a and p[1] == c) or (p[0] == c and p[1] == a))
	if not hit:
		_wrong += 1
		Sfx.ui("tick", -10.0, 0.6)
		var old := _round > 0 and book.solved.any(func(p): return (p[0] == a and p[1] == c) or (p[0] == c and p[1] == a))
		if old:
			hud.tell("You've got that one already.", 2.0)
		else:
			await say("g77" if _wrong % 2 == 1 else "g78")
		var limit: int = [1, 2, 99][int(Game.settings.difficulty)]
		if _wrong >= limit:
			book.nudge = CLASHES[_round][0][_wrong % 2]
			book.reprint()
		_busy = false
		return
	book.nudge = ""
	book.solved.append([a, c])
	book.reprint()
	Sfx.ui("switch", -5.0, 0.8)
	Controls.buzz(70, 0.8)
	if _round < 2:
		await wait(0.5)
		await say(["g71", "g72"][_round])
		await wait(0.5)
		_round += 1
		_lay()
		_busy = false
		return
	await wait(1.2)
	book.go(Casebook.SHEETS)
	await wait(0.8)
	await _dates()

func _dates() -> void:
	stage = 6
	await say("g73")
	await wait(0.7)
	await say("g74")
	await wait(0.9)
	book.want = 0.0
	hud.playing = false
	hud.bars = 1.0
	for k in ["ares", "nibs", "kepler", "reg", "buttons"]:
		crew[k].gaze = player.cam
	player.watch(_head("gary"), 1.0)
	crew.gary.gaze = player.cam
	await wait(1.0)
	await say("g75")
	await wait(1.0)
	await say("g76")
	await wait(2.4)
	player.watch(look.mast.global_position + Vector3(0, 1.3, 0), 1.0)
	await Radio.say("p02", look.mast, {"tape": false})
	for k in crew:
		crew[k].gaze = look.mast.global_position + Vector3(0, 1.4, 0)
	await wait(1.8)
	Sfx.ui("listen", -8.0)
	await say("g79")
	await wait(1.6)
	Game.reach("arrival", 4)
	await Game.fade(1.0, 0.8)
	await wait(0.7)
	_round_mast()

# ---- asking it --------------------------------------------------------------------------------------------------------

func _round_mast() -> void:
	stage = 6
	_busy = false
	var m := look.mast.global_position
	for a: Array in [["ares", -1.9, -0.5], ["nibs", -1.0, -1.5], ["kepler", -3.0, -2.3], ["reg", 1.25, -1.7], ["buttons", 0.15, -1.55], ["gary", 2.2, -0.7]]:
		var b := _stand(a[0], m.x + a[1], m.z + a[2], 0.0, "Idle", 0.5)
		var d := m - b.position
		b.rotation.y = atan2(-d.x, -d.z)
		b.gaze = m + Vector3(0, 1.4, 0)
		b.droop = 0.0
	for k in APART:
		if things.has("to_" + k):
			things["to_" + k].on = false
	things.sit.on = false
	things.mast.on = false
	_want_haze = 0.86
	haze = maxf(haze, 0.7)
	hud.bars = 0.55
	hud.playing = true
	hud.list = []
	hud.display = 0.0
	hud.touch.buttons.ability[3] = false
	player.duck = 0.0
	player.free = false
	player.global_position = look.on_ground(m.x + 0.55, m.z + 1.75, 0.03)
	player.face(atan2(0.55, 1.75), -0.06)
	player.let_go()
	player.looking = true
	_loop_to("hiss", -18.0, 1.0)
	Game.fade(0.0, 1.2)
	await wait(1.6)
	await say("g80")
	await wait(0.2)
	await say("g81")
	await wait(0.6)
	question = 0
	_ask_thing()

func _ask_thing() -> void:
	player.free = false
	hud.action = ["ASK WHO", "ASK HOW MANY", "ASK WHY"][question]
	hud.touch.buttons.use[3] = true

func _ask() -> void:
	hud.action = ""
	_busy = true
	Sfx.ui("click_on", -6.0)
	await say(["g82", "g85", "g87"][question])
	_loop_to("hiss", -34.0, 0.6)
	await wait([3.0, 3.4, 5.2][question])
	await _it_says()
	_loop_to("hiss", -20.0, 1.0)
	await wait([0.9, 0.8, 1.6][question])
	if question == 0:
		await say("g83")
		await wait(0.4)
	book.asking = ["\"This is Ares Actual.\"", "\"All six.\"", "\"What do you want?\""][question]
	var list: Array = PLACES.duplicate()
	if question < 2:
		list = [PLACES[1], PLACES[0], PLACES[2]] if question == 0 else [PLACES[0], PLACES[1], PLACES[2]]
	book.home()
	book.trace(list)
	book.want = 1.0
	_wrong = 0
	_busy = false

func _it_says() -> void:
	Controls.buzz(40, 0.4)
	await Radio.say(["x2", "x3", "x4"][question], look.mast, {"tape": false})

func _sourced(i: int) -> void:
	if stage != 6 or _busy or book.want < 0.5:
		return
	_busy = true
	var truth: Array = [PLACES[0], PLACES[2], PLACES[3]][question]
	if book.sources[i] != truth:
		await say("g92")
		await wait(0.3)
		await _it_says()
		_busy = false
		return
	book.right = i
	book.reprint()
	Sfx.ui("switch", -5.0, 0.8)
	Controls.buzz(70, 0.8)
	await wait(0.9)
	book.want = 0.0
	await wait(0.5)
	await say(["g84", "g86", "g88"][question])
	await wait(1.0)
	question += 1
	_busy = false
	if question < 3:
		_ask_thing()
		return
	crew.buttons.gaze = player.cam
	await wait(0.8)
	await say("g89")
	await wait(1.4)
	stage = 7
	hud.action = "HOLD: OFF"
	hud.touch.buttons.use[3] = true
	held_off = 0.0

func _off(dt: float) -> void:
	if over or _busy:
		return
	var on := Controls.held("use") or bot
	held_off = clampf(held_off + (dt / 1.8 if on else -dt), 0.0, 1.0)
	hud.ring = held_off if held_off > 0.0 else -1.0
	if held_off >= 1.0:
		_end()

func _end() -> void:
	_busy = true
	hud.ring = -1.0
	hud.action = ""
	hud.playing = false
	Sfx.ui("cutoff", -3.0)
	Controls.buzz(90, 1.0)
	for k in _loops.keys():
		if k != "breath":
			_loop_off(k, 0.05)
	Radio.cut()
	hud.bars = 1.0
	await wait(2.6)
	player.watch(_head("gary"), 1.4)
	await say("g90")
	await wait(3.6)
	# the mast is off. This is in their helmets.
	for k in crew:
		crew[k].gaze = player.cam
	Sfx.ui("click_on", -10.0)
	await Voice.speak("p03", null, "Radio")
	over = true
	Game.fade(1.0, 0.0)
	_loop_off("breath", 0.0)
	Game.progress.done.arrival = true
	Game.progress.done.erase("visits")
	Game.place("climb", 0)
	Game.save()
	if Game.testing:
		return
	await wait(2.6)
	Game.on_to("climb", "...ALL PERSONNEL ARE CONSIDERED TO", "HAVE")

func _skip_to(cp: int) -> void:
	Game.fade(1.0, 0.0)
	hud.playing = true
	hud.display = 1.0
	player.global_position = look.on_ground(1.4, -6.2, 0.05)
	player.face(-0.6, -0.1)
	valve = 3
	book.closed = 3
	seen_calls = true
	counted = [0, 1, 2, 3, 4]
	things.mast.on = false
	match cp:
		1:
			stage = 1
			hud.touch.buttons.ability[3] = true
		2:
			haze = 0.4
			book.file_letter()
			_apart()
		3:
			haze = 0.75
			_want_haze = 0.8
			_apart_quietly()
			stage = 5
			player.global_position = look.on_ground(-3.05, -5.75, 0.03)
			player.duck = 0.72
			player.face(0.1, 0.0)
			_begin_board()
		_:
			haze = 0.8
			_apart_quietly()
			_round_mast()
			return
	Game.fade(0.0, 1.2)

func _apart_quietly() -> void:
	camp.lid.rotation.x = -1.95
	camp.seal.visible = false
	things.box.on = false
	heap.blow_away()
	hud.display = 0.0
	for k: String in APART:
		var a: Array = APART[k]
		_stand(k, a[0], a[1], a[2], a[3], 0.5)
	visited = VISITS.keys()

# ---- the binder, and the rest of every frame --------------------------------------------------------------------------

func _put_away() -> void:
	book.want = 0.0
	Sfx.ui("page_0", -12.0, 0.8)

## Page It. If she looks at a thing that's in the manual, it opens there. If it isn't in the manual, everything stops for a second.
func ability() -> void:
	if not hud.touch.buttons.ability[3] or _busy or _frozen > 0.0:
		return
	if book.want > 0.5:
		_put_away()
		return
	var e := player.cam.global_position
	var f := -player.cam.global_basis.z
	var to_rig: Vector3 = camp.rig.to_global(Vector3(0, 1.2, 0)) - e
	var to_box: Vector3 = camp.box.global_position + Vector3.UP * 0.2 - e
	var to_mast: Vector3 = look.mast.global_position + Vector3.UP * 1.4 - e
	if stage <= 2 and to_rig.length() < 5.5 and f.dot(to_rig.normalized()) > 0.8 and valve < 3:
		book.open_at(Casebook.AIR)
		book.aside()
		if once("page"):
			chat(["g10"])
	elif stage <= 2 and ((to_box.length() < 4.0 and f.dot(to_box.normalized()) > 0.9 and stage == 2) or (to_mast.length() < 4.0 and f.dot(to_mast.normalized()) > 0.85)):
		_frozen = 1.2
		player.free = false
		hud.tell("That isn't in the manual.", 1.6)
		Controls.buzz(200, 0.3)
		return
	book.want = 1.0
	Sfx.ui("page_0", -12.0, 0.8)

func goal() -> Variant:
	match stage:
		0:
			if valve < 3:
				return things.valves[valve]
			return things.mast if things.mast.on else super()
		1, 2: return things.box
		4:
			if visited.size() >= VISITS.size():
				return things.sit
			return super()
	return null

func unhurried() -> bool:
	return stage in [3, 5, 6, 7]

func hint() -> void:
	match stage:
		0: hud.tell("The recycler's on the right. Page 26 has its numbers." if valve < 3 else ("The mast. Somebody should write down what it says." if not seen_calls else "Look at each crate. There should be six."), 5.0)
		1: hud.tell("Buttons keeps the leaves by the ship. Sweep them off.", 5.0)
		2: hud.tell("Open the box.", 4.0)
		4: hud.tell("Everybody's gone off on their own. Go and see them." if visited.size() < VISITS.size() else "There's room next to Gary.", 5.0)
		5: hud.tell("Touch one page, then another. Which two can't both be true?", 5.0)
		6: hud.tell("Listen to whose voice it is.", 4.0)
		7: hud.tell("Hold the switch.", 4.0)

func _process(dt: float) -> void:
	super(dt)
	if over or book == null:
		return
	if _frozen > 0.0:
		_frozen -= dt
		if _frozen <= 0.0:
			player.free = true
	if stage < 4:
		hour = minf(1.0, hour + dt / 420.0)
	haze = move_toward(haze, _want_haze, dt * 0.035)
	if Engine.get_process_frames() % 4 == 0:
		look.set_morning(hour, haze)
		camp.glow.light_energy = lerpf(0.8, 0.12, haze)
		(camp.canopy.material_override as ShaderMaterial).set_shader_parameter("gust", 1.0 + haze * 2.2)
	book.light = Color.WHITE.lerp(Color(0.93, 0.84, 0.74), haze * 0.8)
	_tasks()
	camp.needle.rotation.z = deg_to_rad(135.0 - needle * 2.7)
	if stage <= 2:
		_exact()
		hud.touch.buttons.ability[0] = "PUT AWAY" if book.want > 0.5 else "PAGE IT"
	elif stage == 4:
		hud.touch.buttons.ability[0] = "PUT AWAY" if book.want > 0.5 else "BINDER"
	match stage:
		0:
			if hud.playing:
				_recycler(dt)
				_count_crates(dt)
				if not _busy and not _turning:
					moments(dt, {"ares": ["v01", "v02"], "nibs": ["v08", "v09"], "reg": ["v13", "v14"]})
		1: _clearing(dt)
		6:
			if not _busy and hud.action != "" and book.want < 0.5 and (Controls.tapped("use") or bot):
				_ask()
		7: _off(dt)
	_hands(dt)
	_edges()
	hud.touch.buttons.jump[3] = player.free
	if stage in [0, 1, 4] and hud.playing and quiet() and not _busy and not Radio.busy():
		_call -= dt
		if _call <= 0.0:
			_call = 48.0
			_calls += 1
			if stage != 0 or seen_calls:
				Radio.say(["p01", "p02", "p03"][_calls % 3], look.mast, {"tape": false})
			elif once("pink"):
				chat(["g09"])
	for k in ["ares", "buttons", "gary", "reg"]:
		if stage < 2 and crew.has(k):
			crew[k].gaze = player.cam if crew[k].global_position.distance_to(player.global_position) < 3.6 else null

## Zebra's visor doesn't round.
func _exact() -> void:
	var t := Time.get_ticks_msec() * 0.001
	hud.claims = {"AIR": "%.1f%%  (P. 26)" % (94.2 - hour * 3.0 if valve < 3 else 99.1), "TEMP": "%.1f C  (P. 71)" % (-58.4 + hour * 9.0), "WIND": "%.1f M/S" % (6.1 + sin(t * 0.4) * 0.6), "CREW": "7 OF 7  (P. 3)"}
	if stage > 0:
		hud.claims.erase("AIR")

func _clearing(dt: float) -> void:
	if not hud.playing:
		return
	var e := player.cam.global_position
	var f := -player.cam.global_basis.z
	var near := e.distance_to(heap.center) < 3.3 and f.dot((heap.center + Vector3.UP * 0.2 - e).normalized()) > 0.72
	if near and (_swept.length() > 1.0 or bot):
		var side := (-player.cam.global_basis.x * _swept.x + player.cam.global_basis.y * _swept.y).normalized() if _swept.length() > 0.2 else player.cam.global_basis.x
		var n := heap.brush(e, f, side, clampf(_swept.length() * 0.34, 0.7, 1.5))
		_sweep = 0.3
		if n > 0:
			Controls.buzz(8, 0.3)
			if _leaf_snd <= 0.0:
				_leaf_snd = 0.2
				Sfx.ui("leaves_%d" % (randi() % 3), -8.0, randf_range(0.9, 1.1))
	_leaf_snd = maxf(0.0, _leaf_snd - dt)
	if heap.cover() < 0.16:
		_found()

func _hands(dt: float) -> void:
	var l := Vector2(player.yaw + player._loose.x, player.pitch + player._loose.y)
	var d := Vector2(wrapf(l.x - _was.x, -PI, PI), l.y - _was.y)
	_was = l
	_swept = _swept.lerp(d / maxf(dt, 0.001), 1.0 - exp(-dt * 14.0))
	_sweep = maxf(0.0, _sweep - dt)
	var near := stage == 1 and player.cam.global_position.distance_to(heap.center) < 3.3
	var at_valve: bool = stage == 0 and player.target != null and player.target in things.valves
	var up := near or at_valve or _sweep > 0.0 or stage == 7
	_hand_y = lerpf(_hand_y, 0.0 if up else -0.46, 1.0 - exp(-dt * 8.0))
	hand.visible = _hand_y > -0.44
	hand.position = Vector3(-_swept.x * 0.04, _hand_y + _swept.y * 0.03, -0.05 if _turning or held_off > 0.0 else 0.0)
	hand.rotation = Vector3(_swept.y * 0.05, _swept.x * 0.05, -_swept.x * 0.10 + (sin(Time.get_ticks_msec() * 0.006) * 0.12 if _turning else 0.0))

func _edges() -> void:
	var p := player.global_position
	var d := Vector2(p.x, p.z + 6.0)
	if d.length() > 34.0 and player.free:
		d = d.normalized() * 33.0
		player.global_position = look.on_ground(d.x, d.y - 6.0, 0.05)
		hud.tell("Not on your own.", 2.5)

func _loop_off(k: String, secs := 0.5) -> void:
	if _loops.get(k) != null and is_instance_valid(_loops[k]):
		var p: Node = _loops[k]
		if secs <= 0.0:
			p.queue_free()
		else:
			var t := create_tween()
			t.tween_property(p, "volume_db", -60.0, secs)
			t.tween_callback(p.queue_free)
	_loops.erase(k)

func _loop_to(k: String, db: float, secs: float) -> void:
	if _loops.get(k) != null and is_instance_valid(_loops[k]):
		create_tween().tween_property(_loops[k], "volume_db", db, secs)
