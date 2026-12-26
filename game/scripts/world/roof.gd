class_name Roof
extends Node3D
## What's up there, for anybody who can fly. Hoops: the first crew hung them, for throwing things through. A hammock, slung under the crane by
## somebody who didn't like sharing. A hat that thinks it's a nest. And six names, chalked where only a person lying in that hammock would see them.

const HOOPS := [Vector3(0, 8.0, 9.0), Vector3(4.2, 10.0, 17.5), Vector3(2.0, 13.2, 26.0), Vector3(-3.6, 10.0, 33.0), Vector3(3.4, 7.6, 41.0), Vector3(4.4, 9.2, 51.5), Vector3(-4.0, 13.4, 53.5), Vector3(-5.2, 13.6, 43.0), Vector3(-4.6, 8.2, 27.0), Vector3(-3.8, 6.6, 17.0)]
const WIDE := 1.75
const BED := Vector3(-4.5, 12.5, 36.5)
const NEST := Vector3(9.55, 10.42, 21.6)

var level: Level
var at := 0                                # the next hoop
var laps := 0
var going := 0.0
var best := 0.0
var lying := false
var rings: Array[Node3D] = []
var _was := Vector3.ZERO
var _bed: Node3D
var _bed_thing: Thing
var _mats: Array[StandardMaterial3D] = []
var _t := 0.0
var _said := {}
var _look := 0.0

func setup(l: Level) -> void:
	level = l
	best = float(Game.progress.get("hoops", 0.0))
	var rope := _mat(Color("8d7a58"), 0.95)
	var tube := TorusMesh.new()
	tube.inner_radius = WIDE
	tube.outer_radius = WIDE + 0.075
	tube.rings = 48
	tube.ring_segments = 8
	for i in HOOPS.size():
		var h := Node3D.new()
		add_child(h)
		h.position = HOOPS[i]
		var a: Vector3 = HOOPS[(i - 1 + HOOPS.size()) % HOOPS.size()]
		var b: Vector3 = HOOPS[(i + 1) % HOOPS.size()]
		var d := (b - a) * Vector3(1, 0.35, 1)
		h.look_at(h.global_position + d.normalized(), Vector3.UP)
		var m := _mat(Color("b88a3e"), 0.45, 0.6)
		m.emission_enabled = true
		m.emission = Color("ffb45e")
		m.emission_energy_multiplier = 0.0
		_mats.append(m)
		var r := _part(h, tube, m, Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
		r.name = "Ring"
		# taped, by hand, in no particular order
		for k in 5:
			var t := BoxMesh.new()
			t.size = Vector3(0.12, 0.20, 0.12)
			var an := 0.6 + k * TAU / 5.0
			_part(h, t, _mat([Color("dc5f22"), Color("2f7f7a"), Color("e9e0ca")][k % 3], 0.8), Vector3(cos(an), sin(an), 0) * (WIDE + 0.038), Vector3(0, 0, an))
		for s: float in [-1.0, 1.0]:
			var foot := h.to_global(Vector3(s * WIDE * 0.72, WIDE * 0.72, 0))
			_line(foot, Vector3(foot.x + s * 0.2, _roof(foot.x), foot.z), 0.012, rope)
		rings.append(h)
	var sign_ := Label3D.new()
	sign_.text = "HOOPS\nWINNER DOESN'T WASH UP"
	_words(sign_, 0.15, Color("efe3c8"))
	add_child(sign_)
	sign_.position = Vector3(0, 5.7, 8.95)
	sign_.rotation.y = PI
	var board := BoxMesh.new()
	board.size = Vector3(1.9, 0.62, 0.05)
	_part(self, board, _mat(Color("2c5e5a"), 0.7), Vector3(0, 5.7, 9.0))
	for s: float in [-0.8, 0.8]:
		_line(Vector3(s, 6.0, 9.0), Vector3(s, 6.45, 9.0), 0.008, rope)
	Gnome.hide_in(l, self)
	_hammock(rope)
	_hat()

func _roof(x: float) -> float:
	return lerpf(18.7, 16.6, clampf((absf(x) - 3.6) / 5.0, 0.0, 1.0))

func _mat(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _part(on: Node3D, mesh: Mesh, m: Material, p := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.position = p
	i.rotation = turn
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(i)
	return i

func _line(a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 6
	c.rings = 1
	var i := _part(self, c, m, (a + b) * 0.5)
	i.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

func _words(l: Label3D, size: float, c: Color, f := "bold") -> void:
	l.font = Game.font(f)
	l.font_size = 72
	l.pixel_size = size / 72.0
	l.modulate = c
	l.outline_size = 0
	l.shaded = true

func _hammock(rope: Material) -> void:
	_bed = Node3D.new()
	add_child(_bed)
	_bed.position = BED
	# canvas, with a sag in it
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 18
	var nz := 8
	var p := func(i: int, j: int) -> Vector3:
		var u := i / float(nx) * 2.0 - 1.0
		var v := j / float(nz) * 2.0 - 1.0
		var w := 0.46 * sqrt(maxf(0.04, 1.0 - u * u * 0.96))
		return Vector3(u * 1.35, 0.62 * u * u + 0.30 * v * v * (1.0 - u * u) - 0.05 * sin(u * 9.0) * absf(v), v * w)
	for i in nx:
		for j in nz:
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_uv(Vector2((i + q[0]) / float(nx), (j + q[1]) / float(nz)))
				st.add_vertex(p.call(i + q[0], j + q[1]))
	st.index()
	st.generate_normals()
	var cloth := _mat(Color("9c4a2c"), 0.95)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	_part(_bed, st.commit(), cloth)
	for s: float in [-1.0, 1.0]:
		_line(BED + Vector3(s * 1.35, 0.62, 0), Vector3(BED.x + s * 1.9, 14.66, BED.z + 0.2), 0.018, rope)
	Props.put(_bed, "pillow", Vector3(-0.92, 0.36, 0), 1.4, 0.62)
	# and what you'd see from it
	var n := Label3D.new()
	n.text = "HALE   MARSH   PRUITT\nDELACROIX   OKAFOR\nLINDQVIST"
	_words(n, 0.235, Color("f4ecd8"), "title")
	add_child(n)
	n.position = Vector3(BED.x, 14.565, BED.z)
	var lid := BoxMesh.new()                            # a packing-case lid, tied up under the crane
	lid.size = Vector3(1.9, 0.05, 4.3)
	_part(self, lid, _mat(Color("4a3a2c"), 0.9), Vector3(BED.x, 14.60, BED.z))
	for z: float in [-1.3, 1.3]:
		var slat := BoxMesh.new()
		slat.size = Vector3(1.9, 0.05, 0.12)
		_part(self, slat, _mat(Color("6b5540"), 0.9), Vector3(BED.x, 14.565, BED.z + z * 1.42))
	n.rotation = Vector3(PI * 0.5, -PI * 0.5, 0)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.80, 0.56)
	lamp.omni_range = 4.0
	lamp.light_energy = 0.9
	add_child(lamp)
	lamp.position = BED + Vector3(0.9, 1.1, 0.7)
	_bed_thing = Thing.put(level, to_global(BED + Vector3(0, 0.3, 0)), "Lie down for a minute", _lie, 3.8)

func _hat() -> void:
	var h := Node3D.new()
	add_child(h)
	h.position = NEST
	h.rotation = Vector3(PI, 0.4, 0.10)                # it's upside down
	var wool := _mat(Color("2f5a78"), 1.0)
	wool.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dome := SphereMesh.new()
	dome.is_hemisphere = true
	dome.radius = 0.17
	dome.height = 0.17
	_part(h, dome, wool, Vector3(0, -0.17, 0))
	var brim := TorusMesh.new()
	brim.inner_radius = 0.145
	brim.outer_radius = 0.195
	_part(h, brim, _mat(Color("e9e0ca"), 1.0), Vector3(0, -0.17, 0))
	var pom := SphereMesh.new()
	pom.radius = 0.05
	pom.height = 0.1
	_part(h, pom, _mat(Color("dc5f22"), 1.0), Vector3(0, 0.02, 0))
	for i in 3:                                        # it's trying
		var e := SphereMesh.new()
		e.radius = 0.036
		e.height = 0.085
		_part(self, e, _mat([Color("efe6d2"), Color("e8dcc0"), Color("f4efe2")][i], 0.6), NEST + Vector3([-0.05, 0.05, 0.0][i], 0.10, [0.03, 0.02, -0.05][i]), Vector3(0.6 * i, i, 1.2))

# ---- lying in it ------------------------------------------------------------------------------------------------------

func _lie() -> void:
	if lying or level.flight == null:
		return
	lying = true
	var p: Player = level.player
	level.flight.on = false
	p.pilot = null
	p.float_free(false)
	p.velocity = Vector3.ZERO
	p.roll = 0.0
	p.seated = true
	level.wings.want = 0.0
	_bed_thing.on = false
	p.global_position = to_global(BED + Vector3(-0.72, 0.55, 0)) - Vector3.UP * float(p.who.eye)
	p.reset_physics_interpolation()
	p.watch(to_global(Vector3(BED.x + 0.15, 14.6, BED.z)), 1.1)
	Sfx.at("creak", _bed.global_position, -6.0)
	level.hud.action = "GET UP"
	level.hud.touch.buttons.jump[0] = "WINGS"
	await level.wait(1.3)
	if lying:
		p.let_go()
	await level.wait(0.6)
	if lying:
		_names()

func up() -> void:
	if not lying:
		return
	lying = false
	var p: Player = level.player
	p.let_go()
	p.seated = false
	level.hud.action = ""
	level.hud.touch.buttons.jump[0] = "FLAP"
	p.global_position += Vector3(0, 0.1, 1.2)
	p.pitch = 0.0
	level.flight.take_off(3.4)
	_bed_thing.on = true
	Sfx.at("creak", _bed.global_position, -8.0, 1.2)

func _names() -> void:
	if _said.has("names"):
		return
	_said.names = true
	Patches.give("roof")
	await level.settled()
	await level.say("qq05")

# ---- all the time -----------------------------------------------------------------------------------------------------

func _tell(k: String, id: String) -> void:
	if not _said.has(k) and level.quiet():
		_said[k] = true
		level.say(id)

func tick(dt: float) -> void:
	_t += dt
	var p: Player = level.player
	_bed.rotation.x = 0.05 * sin(_t * 0.9) * (1.6 if lying else 0.6)
	if lying:
		p.roll = 0.03 * sin(_t * 0.9)
		if Controls.tapped("use") or Controls.tapped("jump"):
			up()
		return
	var e := p.cam.global_position
	if level.flight.on:
		for h: Vector3 in level.flight.heat:
			if Vector2(p.global_position.x - h.x, p.global_position.z - h.z).length() < 1.8 and p.global_position.y > 2.0 and p.global_position.y < 14.0:
				_tell("warm", "qq01")
	if e.distance_to(to_global(BED)) < 6.0:
		_tell("bed", "qq02")
	if e.distance_to(to_global(NEST)) < 3.2:
		_tell("hat", "qq03")
	# the names, on the way past underneath, if he looks up
	var up_ := to_global(Vector3(BED.x, 14.6, BED.z)) - e
	_look = _look + dt if up_.length() < 5.5 and (-p.cam.global_basis.z).dot(up_.normalized()) > 0.92 else 0.0
	if _look > 0.8:
		_names()
	_hoops(dt, e)

func _hoops(dt: float, e: Vector3) -> void:
	for i in rings.size():
		var want := 0.0 if not level.flight.on else (1.6 + 0.7 * sin(_t * 4.0) if i == at else 0.12)
		_mats[i].emission_energy_multiplier = lerpf(_mats[i].emission_energy_multiplier, want, 1.0 - exp(-dt * 5.0))
	if at > 0:
		going += dt
		if going > 240.0:                                  # somebody's wandered off
			at = 0
	if _was != Vector3.ZERO and level.flight.on:
		for i: int in ([at] if at > 0 else [0]):
			var r := rings[i]
			var a := r.to_local(_was)
			var b := r.to_local(e)
			if a.z * b.z <= 0.0 and a.distance_to(b) < 4.0 and Vector2(b.x, b.y).length() < WIDE:
				_through(i)
	_was = e

func _through(i: int) -> void:
	if i == 0:
		going = 0.0
	at = i + 1
	level.flight.speed = minf(level.flight.speed + 1.6, 16.0)
	Sfx.ui("ping", -9.0, pow(2.0, [0, 2, 4, 7, 9, 12, 14, 16, 19, 21][i] / 12.0) * 0.6)
	Controls.buzz(22, 0.5)
	level.hud.note = "%d" % (i + 1)
	level.hud.note_t = 1.0
	if at >= rings.size():
		at = 0
		laps += 1
		var new := best <= 0.0 or going < best
		if new:
			best = going
			Game.progress.hoops = snappedf(best, 0.1)
			Game.save()
		level.hud.tell("%d hoops, %.1f seconds.%s" % [rings.size(), going, " Nobody's ever been quicker." if new else " Best: %.1f." % best], 5.0)
		Sfx.ui("patch", -8.0)
		_tell("round", "qq04")
