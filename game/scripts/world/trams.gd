class_name Trams
extends Node3D
## How Gary gets about. The suits walk to whichever horn's talking, and there's a lever for that. He's a sloth: holding on
## is the one thing he's built for. And there are two doors down here that take an hour to open, which is fine. He's got an hour.

const STOPS := [["The ladder", 13.0, 0.10], ["The bucket", 27.0, 0.35], ["The ring", 36.5, 0.45], ["The sand", 56.5, 0.30], ["The far end", 75.5, 0.30]]
const LIFT := 0.70                         # how far off the floor he is, on somebody's back
const FAST := 1.55                         # metres a second. It doesn't seem to mind the weight

var level: Node
var tube: Tube
var menu: Array = []
var stop := -1                             # which horn's got the line
var riding: Host
var rode := {}
var gates: Array = []                      # {z, node, body, open, fill, on, bucket, thing}
var patient: Host
var _things := {}
var _near := 0
var _calm := 0.0
var _held := 0.0                           # how long the one he's on has been standing still
var _from := 0.0
var _winch: Node
var _bits := {}
var _mat: ShaderMaterial
var _pat_n := 0
var _rides := 0

func setup() -> void:
	tube = level.tube
	process_physics_priority = 20
	var s := (load("res://models/basin_bits.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		_bits[String(m.name)] = m.mesh
	s.free()
	_mat = MarsLook.hull_material(1.4, 0.5)
	for i in STOPS.size():
		_lever(i)
	_gate(30.6, 0)
	_gate(61.0, 1)
	for h: Host in level.hosts:
		h.pace = 0.62
		var t := Thing.put(h, h.global_position + Vector3.UP * 1.25, "Hold on", _grab.bind(h), 2.1)
		_things[h] = t
		h.zone = Rect2(-20, 9.5, 40, 20.0) if h.position.z < 30.6 else Rect2(-20, 31.6, 40, 28.4)
	# at least three of them on this side of the first door
	var k := 0
	for h: Host in level.hosts:
		if h.position.z < 30.0: k += 1
	for h: Host in level.hosts:
		if k < 3 and h.position.z > 30.6:
			h.position = tube.at(15.0 + k * 4.0, -0.3 + 0.3 * k)
			h.zone = Rect2(-20, 9.5, 40, 20.0)
			k += 1

func horn() -> Variant:
	if stop < 0:
		return null
	var p := tube.at(STOPS[stop][1], STOPS[stop][2])
	return p + Vector3.UP * 2.6

func _at(m: String, p: Vector3, yaw := 0.0, size := 1.0) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = _bits[m]
	i.material_override = _mat
	add_child(i)
	i.position = p
	i.rotation.y = yaw
	i.scale = Vector3.ONE * size
	return i

# ---- the points -------------------------------------------------------------------------------------------------------

func _lever(i: int) -> void:
	var at := tube.at(STOPS[i][1], STOPS[i][2])
	_at("horn", at, PI if i < 4 else 0.0, 1.05)
	var side := tube.at(STOPS[i][1] - 1.2, clampf(float(STOPS[i][2]) + 0.24, -0.5, 0.5))
	var post := Node3D.new()
	add_child(post)
	post.position = side
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("6c6a66")
	steel.metallic = 0.6
	steel.roughness = 0.5
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("b5301f")
	red.roughness = 0.45
	for q: Array in [[Vector3(0.10, 0.92, 0.10), Vector3(0, 0.42, 0), steel], [Vector3(0.24, 0.16, 0.14), Vector3(0, 0.92, 0), steel]]:
		var b := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = q[0]
		b.mesh = m
		b.material_override = q[2]
		b.position = q[1]
		post.add_child(b)
	var arm := Node3D.new()
	arm.name = "Arm"
	post.add_child(arm)
	arm.position = Vector3(0, 0.98, 0)
	arm.rotation.z = 0.5
	for q: Array in [[0.012, 0.38, 0.19, steel], [0.032, 0.09, 0.40, red]]:
		var b := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = q[0]
		m.bottom_radius = q[0]
		m.height = q[1]
		b.mesh = m
		b.material_override = q[3]
		b.position.y = q[2]
		arm.add_child(b)
	var l := Label3D.new()
	l.text = String(STOPS[i][0]).to_upper()
	l.font = Game.font("bold")
	l.font_size = 64
	l.outline_size = 0
	l.pixel_size = 0.0011
	l.modulate = Color("efe3c8")
	post.add_child(l)
	l.position = Vector3(0, 0.80, -0.055)
	l.rotation.y = PI
	Fit.label(l, 0.30)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.62, 0.34)
	lamp.omni_range = 2.6
	lamp.light_energy = 0.9
	lamp.light_specular = 0.2
	post.add_child(lamp)
	lamp.position = Vector3(0.1, 1.5, -0.55)
	_things["lever%d" % i] = {"post": post, "arm": arm, "thing": Thing.put(self, side + Vector3.UP * 1.0, "Change the points", _points.bind(i), 2.1)}

func _points(i: int) -> void:
	menu = []
	for k in STOPS.size():
		if k != i:
			menu.append(["Next stop: %s" % String(STOPS[k][0]).to_lower().replace("the ", "the "), _send.bind(k, i)])
	level.hud.choose(menu.map(func(m): return m[0]))

func _send(k: int, from: int) -> void:
	stop = k
	menu = []
	var arm: Node3D = _things["lever%d" % from].arm
	create_tween().tween_property(arm, "rotation:z", -arm.rotation.z, 0.22).set_trans(Tween.TRANS_BACK)
	Sfx.at("lever", arm.global_position, 0.0)
	Controls.buzz(45, 0.6)
	Radio.cut()                            # whoever was talking stops, and it's that one's turn
	Patches.give("points")
	if level.once("wrong horn"):
		Voice.speak("gg16", null, "Suit")
	if k != 4 and k != 0 and not gates[0].open and float(STOPS[k][1]) > float(gates[0].z):
		level.hud.tell("They'll go as far as the door.", 3.5)

# ---- being carried ----------------------------------------------------------------------------------------------------

func _grab(h: Host) -> void:
	if riding or level._busy or h == patient:
		return
	riding = h
	_held = 0.0
	_from = h.position.z
	h.pace = FAST
	h.awake = true
	level.player.seated = true
	level.player.velocity = Vector3.ZERO
	level.hud.action = "LET GO"
	level.hud.touch.buttons.use[3] = true
	(_things[h] as Thing).on = false
	Sfx.ui("grab", -4.0)
	Controls.buzz(35, 0.5)
	rode[h.id] = true
	_rides += 1
	if rode.size() >= 6:
		Patches.give("rides")
	if level.once("ride"):
		level.hud.tell("The lever picks which horn talks. They walk to that one.", 6.0)
		Voice.speak("gg02", null, "Suit")
	elif _rides in [3, 5, 7, 9]:
		Voice.speak(["gg04", "gg06", "gg14", "gg15"][(_rides - 3) / 2], null, "Suit")
	if not Game.testing:
		if _winch == null:
			_winch = Sfx.loop("winch", self, -30.0, "Suit")

func let_go() -> void:
	if riding == null:
		return
	var h := riding
	riding = null
	h.pace = 0.62
	(_things[h] as Thing).on = true
	var p := h.global_position + h.global_basis.x * 0.95
	p.x = clampf(p.x, tube._mid(p.z) - tube.wide(p.z) * 0.8, tube._mid(p.z) + tube.wide(p.z) * 0.8)
	p.y = tube.height(p.x, p.z) + 0.06
	level.player.global_position = p
	level.player.velocity = Vector3.ZERO
	level.player.seated = false
	level.player.reset_physics_interpolation()
	level.hud.action = ""
	level._bump_t = 5.0
	Sfx.ui("land_soft", -8.0)
	if level.once("off"):
		Voice.speak("gg03", null, "Suit")

func _physics_process(_dt: float) -> void:
	if riding and is_instance_valid(riding):
		var h := riding
		var sway := sin(h._step / 0.72 * PI) * 0.035 if h.walking else 0.0
		level.player.global_position = h.global_position + h.global_basis.z * 0.40 + h.global_basis.x * (0.17 + sway) + Vector3.UP * (LIFT + absf(sway) * 0.6)

# ---- the doors --------------------------------------------------------------------------------------------------------

func _gate(z: float, kind: int) -> void:
	var g := {"z": z, "kind": kind, "open": false, "fill": 0.0, "on": false}
	var n := Node3D.new()
	add_child(n)
	var mid := tube._mid(z)
	var w := tube.wide(z)
	n.position = Vector3(mid, 0, z)
	var rod := CylinderMesh.new()
	rod.top_radius = 0.028
	rod.bottom_radius = 0.028
	rod.height = 4.2
	rod.radial_segments = 8
	var t: Array[Transform3D] = []
	var x := -w
	while x <= w:
		t.append(Transform3D(Basis(), Vector3(x, tube.height(mid + x, z) + 1.95, 0)))
		x += 0.24
	Props.many(n, rod, _mat, t, 60.0)
	for y: float in [0.35, 1.5, 2.7]:
		var b := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(w * 2.0, 0.07, 0.05)
		b.mesh = m
		b.material_override = _mat
		n.add_child(b)
		b.position.y = tube.height(mid, z) + y
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(w * 2.4, 6.0, 0.2)
	c.shape = s
	body.add_child(c)
	add_child(body)
	body.position = Vector3(mid, 2.0, z)
	g.node = n
	g.body = body
	var at := tube.at(z - 2.6, -0.42 if kind == 0 else 0.42)
	g.at = at
	if kind == 0:
		var b := Props.put(self, "bucket", at + Vector3(0.7, 0.0, -0.4), 0.7, 1.15)
		g.bucket = b
		g.thing = Thing.put(self, at + Vector3(0.7, 0.35, -0.4), "Hang the bucket under the drip", _start.bind(0), 2.2)
		_rope(at + Vector3.UP * 3.4, Vector3(mid - w * 0.5, 3.4, z))
	else:
		var p := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = 0.16
		m.bottom_radius = 0.16
		m.height = 1.5
		p.mesh = m
		p.material_override = _mat
		add_child(p)
		p.position = at + Vector3.UP * 3.0
		g.thing = Thing.put(self, at + Vector3.UP * 1.3, "Open the pipe", _start.bind(1), 2.4)
		_rope(at + Vector3.UP * 3.4, Vector3(mid + w * 0.5, 3.4, z))
		var heap := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.0
		hm.bottom_radius = 0.8
		hm.height = 0.7
		heap.mesh = hm
		var sand := StandardMaterial3D.new()
		sand.albedo_color = Color(0.55, 0.31, 0.19)
		sand.roughness = 1.0
		heap.material_override = sand
		add_child(heap)
		heap.position = at
		heap.scale = Vector3(1, 0.01, 1)
		g.heap = heap
		var st := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.05
		sm.bottom_radius = 0.09
		sm.height = 2.3
		st.mesh = sm
		st.material_override = sand
		add_child(st)
		st.position = at + Vector3.UP * 1.15
		st.visible = false
		g.stream = st
	gates.append(g)

func _rope(a: Vector3, b: Vector3) -> void:
	var r := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.012
	m.bottom_radius = 0.012
	m.height = a.distance_to(b)
	m.radial_segments = 6
	r.mesh = m
	r.material_override = _mat
	add_child(r)
	r.position = (a + b) * 0.5
	r.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

func _start(k: int) -> void:
	var g: Dictionary = gates[k]
	if g.on:
		return
	g.on = true
	(g.thing as Thing).on = false
	Sfx.ui("latch", -6.0)
	Controls.buzz(30, 0.5)
	if k == 0:
		create_tween().tween_property(g.bucket, "position", g.at + Vector3.UP * 1.55, 0.9).set_trans(Tween.TRANS_SINE)
	else:
		(g.stream as Node3D).visible = true
		Sfx.at("dust_fall", g.at + Vector3.UP * 1.5, 0.0)
	await level.wait(1.0)
	await Voice.speak("gg07", null, "Suit")
	level.hud.tell("Hold GARY TIME." if Controls.on_phone() else "Hold F.", 5.0)

func _open(k: int) -> void:
	var g: Dictionary = gates[k]
	g.open = true
	(g.body as Node).queue_free()
	Sfx.at("shutter", (g.node as Node3D).position + Vector3.UP * 2.0, 2.0)
	Controls.buzz(120, 0.7)
	create_tween().tween_property(g.node, "position:y", 3.9, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if k == 1:
		(g.stream as Node3D).visible = false
	for h: Host in level.hosts:
		h.zone = Rect2(-20, 9.5, 40, 68.0 if gates[1].open else 50.4)
	Voice.speak("gg08", null, "Suit")
	if k == 1 and patient:
		await level.wait(2.6)
		await Voice.speak("gg09", null, "Suit")
		var p := patient
		patient = null
		if is_instance_valid(p):
			p.speaking = false
			p.awake = true
			(_things[p] as Thing).on = true
			stop = 4

## Everybody else is a blur. One of them isn't.
func _patience(g: Dictionary) -> void:
	var want := int(clampf((float(g.fill) - 0.12) / 0.17, 0.0, 5.0))
	if want <= _pat_n:
		return
	_pat_n = want
	var pl: Player = level.player
	if patient == null:
		var best := INF
		for h: Host in level.hosts:
			var d := h.global_position.distance_to(pl.global_position)
			if d < best and h != riding and h.position.z < 60.0:
				best = d
				patient = h
		if patient == null:
			return
		patient.awake = false
		patient.walking = false
		(_things[patient] as Thing).on = false
	var far: float = [13.0, 9.0, 6.0, 3.6, 1.7, 1.5][want]
	# somewhere he'll see it: ahead of him if there's room, and up the tunnel if there isn't
	var f := -pl.cam.global_basis.z
	f.y = 0.0
	f = f.normalized() if f.length() > 0.1 else Vector3.FORWARD
	var p := pl.global_position + f * far
	if p.z > 59.8 or p.z < 34.0 or absf(p.x - tube._mid(p.z)) > tube.wide(p.z) * 0.8:
		p = pl.global_position + Vector3(0.25, 0, -1).normalized() * far
	p.x = clampf(p.x, tube._mid(p.z) - tube.wide(p.z) * 0.75, tube._mid(p.z) + tube.wide(p.z) * 0.75)
	tube.dim = 0.08
	Sfx.ui("tick", -10.0, 0.5)
	await get_tree().create_timer(0.10, false, false, true).timeout
	if patient == null or not is_instance_valid(patient):
		tube.dim = 1.0
		return
	patient.position = Vector3(p.x, tube.height(p.x, p.z), p.z)
	var d := pl.global_position - patient.position
	patient.rotation.y = atan2(-d.x, -d.z)
	patient._turn = patient.rotation.y
	(patient.body as HostBody).freeze()
	if want >= 4:
		patient.speaking = true
		Sfx.ui("listen", -8.0)
		Controls.buzz(80, 0.7)
	tube.dim = 1.0
	if want == 3:
		Voice.speak("gg11", null, "Suit")
	elif want == 5:
		await Voice.speak("gg12", null, "Suit")
		await level.wait(9.0)
		if patient and not gates[1].open:
			Voice.speak("gg13", null, "Suit")

func tick(dt: float) -> void:
	var pl: Player = level.player
	if riding:
		if Controls.tapped("use") or not is_instance_valid(riding) or not level.hud.playing:
			let_go()
		else:
			var there: bool = horn() != null and riding.global_position.distance_to(Vector3(horn().x, riding.global_position.y, horn().z)) < 2.6
			_held = 0.0 if riding.walking and not there else _held + dt / maxf(1.0, Engine.time_scale)
			if _held > 1.6 and stop >= 0 and there:
				_held = -30.0
				level.hud.tell("That's as near as it's going.", 3.5)
				if stop == 4 and level.once("crowd"):
					Voice.speak("gg05", null, "Suit")
			if riding.position.z < _from - 5.0 and level.once("back"):
				Voice.speak("gg10", null, "Suit")
	for h: Host in level.hosts:                           # up at the far end there's a crowd, and it makes room for him
		if h.position.z > 68.0 and h != riding:
			var a := h.position - pl.global_position
			a.y = 0.0
			if a.length() < 1.6 and a.length() > 0.01:
				var side := signf(a.x) if absf(a.x) > 0.05 else 1.0
				var x := clampf(h.position.x + side * (1.6 - a.length()) * dt * 1.4, tube._mid(h.position.z) - tube.wide(h.position.z) * 0.85, tube._mid(h.position.z) + tube.wide(h.position.z) * 0.85)
				h.position = Vector3(x, tube.height(x, h.position.z), h.position.z)
	if _winch:
		_winch.volume_db = lerpf(_winch.volume_db, -17.0 if riding and riding.walking else -60.0, 0.1)
	for g: Dictionary in gates:
		if g.on and not g.open:
			g.fill = minf(1.0, float(g.fill) + dt / 95.0)
			if g.kind == 0:
				(g.bucket as Node3D).position.y = (g.at as Vector3).y + lerpf(1.55, 0.12, float(g.fill))
				if fmod(float(g.fill) * 95.0, 1.6) < dt:
					Sfx.at("drip", g.bucket.global_position + Vector3.UP * 0.3, -2.0, randf_range(0.95, 1.05))
			else:
				(g.heap as Node3D).scale = Vector3(0.5 + 0.7 * float(g.fill), maxf(0.02, float(g.fill)), 0.5 + 0.7 * float(g.fill))
				_patience(g)
			level.hud.ring = float(g.fill) if pl.global_position.distance_to(g.at) < 9.0 else -1.0
			if g.fill >= 1.0:
				level.hud.ring = -1.0
				_open(int(g.kind))
	if patient and is_instance_valid(patient):
		var d := pl.global_position - patient.global_position
		if _pat_n >= 4:                                     # it turns to follow him, exactly as slowly as he does
			patient.rotation.y = lerp_angle(patient.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * 0.35))
			(patient.body as HostBody).listen(pl.cam.global_position, 1.0)

## How fast the world can go by: quicker when he isn't doing anything at all.
func hurry(still: bool) -> float:
	_calm = _calm + get_process_delta_time() if still else 0.0
	return 9.0 if still and riding == null else (4.0 if riding else 5.0)
