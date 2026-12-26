class_name Den
extends Node3D
## The inside of the Ares, two days after it landed: seats in a circle, a lamp on a crate, and a closet that's become an airlock.
## Every word said in here goes out on the radio, and the sign over the window lights up to say so.

var data: Dictionary = Game.read_json("res://data/cabin.json")
var plan: Dictionary = Game.read_json("res://data/den.json")
var set_: Baked
var door: Node3D
var lid: Node3D
var frost: ShaderMaterial
var bell: Node3D                          # the clock
var hands: Array[Node3D] = []
var hour := 8.72                          # what it says
var foam: Node3D
var lamp := 1.0                           # where the lamp's heading
var on_air := 0.0
var lock := 0.35                           # the light in the airlock
var swing := 0.0                          # the inner door, 0 shut, 1 open
var solids: StaticBody3D
var nest: MultiMeshInstance3D
var _lamp := 1.0
var _t := 0.0
var _flame: MeshInstance3D
var _sign: Label3D
var _bulb: StandardMaterial3D
var _loop: StandardMaterial3D
var _red: OmniLight3D
var _door_body: StaticBody3D

func _ready() -> void:
	set_ = Baked.new()
	add_child(set_)
	set_.setup("den", 0.25, Color(1.0, 0.70, 0.40), 6.5 / 7.0)
	set_.lights("den", 0.30 / sqrt(7.0), 3.6)
	_walls()
	door = Node3D.new()
	add_child(door)
	door.position = Vector3(float(data.door[1]) - 0.02, 0, 2.58)
	(set_.parts.vx_door as Node3D).reparent(door, true)
	lid = Node3D.new()
	add_child(lid)
	lid.position = Vector3(2.04, 1.12, 0.13)
	(set_.parts.vx_lid as Node3D).reparent(lid, true)
	_glass()
	_loop_box()
	_sign_()
	_clock()
	_lamp_()
	_leaves()
	foam = Node3D.new()
	add_child(foam)
	var f := (load("res://models/hand_foam.glb") as PackedScene).instantiate()
	foam.add_child(f)
	for m: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		m.material_override = Arms._mat("foam")
	foam.position = Vector3(plan.hook[0] - 0.10, plan.hook[1] - 0.52, plan.hook[2])
	foam.rotation = Vector3(0.0, -PI * 0.5, 0.12)

func _box(at: Vector3, size: Vector3, turn := Vector3.ZERO) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.position = at
	c.rotation = turn
	solids.add_child(c)
	return c

func _walls() -> void:
	solids = StaticBody3D.new()
	add_child(solids)
	var sec: Array = data.section
	for i in sec.size():
		var a := Vector2(sec[i][0], sec[i][1])
		var b := Vector2(sec[(i + 1) % sec.size()][0], sec[(i + 1) % sec.size()][1])
		var m := (a + b) * 0.5
		var n := (Vector2(0, 1.2) - m).normalized()
		_box(Vector3(m.x - n.x * 0.15, m.y - n.y * 0.15, 0.05), Vector3(a.distance_to(b) + 0.3, 0.42, 5.4), Vector3(0, 0, (b - a).angle()))
	_box(Vector3(0, 1.2, -2.62), Vector3(4.4, 2.6, 0.3))
	_box(Vector3(0, 0.55, -2.1), Vector3(2.9, 0.9, 0.8))
	var d: Array = data.door
	_box(Vector3((-2.2 + float(d[0])) * 0.5, 1.2, 2.74), Vector3(float(d[0]) + 2.2, 2.6, 0.3))
	_box(Vector3((2.2 + float(d[1])) * 0.5, 1.2, 2.74), Vector3(2.2 - float(d[1]), 2.6, 0.3))
	_box(Vector3(0, 1.2, 3.6), Vector3(3.0, 2.6, 0.3))
	for x in [float(d[0]) - 0.1, float(d[1]) + 0.1]:
		_box(Vector3(x, 1.2, 3.1), Vector3(0.2, 2.6, 0.9))
	_door_body = StaticBody3D.new()
	add_child(_door_body)
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(1.1, 2.4, 0.2)
	c.shape = s
	c.position = Vector3(0.86, 1.1, 2.62)
	_door_body.add_child(c)
	_box(Vector3(plan.table[0], 0.2, plan.table[1]), Vector3(0.52, 0.42, 0.44))
	for k: String in plan.ring:
		var r: Array = plan.ring[k]
		_box(Vector3(r[0], 0.35, r[1]), Vector3(0.46, 0.7, 0.46), Vector3(0, deg_to_rad(float(r[3])), 0))
	_box(Vector3(-0.08, 0.15, 1.26), Vector3(0.34, 0.30, 0.28))
	_box(Vector3(-1.46, 0.20, -0.16), Vector3(0.40, 0.38, 0.44))
	_box(Vector3(-1.52, 0.33, 1.46), Vector3(0.36, 0.64, 0.42))
	_box(Vector3(1.40, 0.15, 1.5), Vector3(0.3, 0.3, 0.4))

## Where somebody's hips go, and which way they face.
func seat(who: String) -> Array:
	var r: Array = plan.ring[who]
	var yaw := deg_to_rad(float(r[3]))
	return [Vector3(r[0], 0.40 * float(r[2]) - 0.15 + 0.126, r[1]) + Basis(Vector3.UP, yaw) * Vector3(0, 0, -0.05 + 0.05 * float(r[2])), yaw]

func _mat(c: Color, rough := 0.5, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

func _part(on: Node3D, mesh: Mesh, m: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.position = at
	i.rotation = turn
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(i)
	return i

func _tube(r: float, h: float, r2 := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r if r2 < 0.0 else r2
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 24
	c.rings = 1
	return c

func _brick(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

func _words(on: Node3D, t: String, at: Vector3, size: float, c: Color, turn := Vector3.ZERO, f := "bold", lit := true) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Game.font(f)
	l.font_size = 72
	l.pixel_size = size / 72.0
	l.modulate = c
	l.outline_size = 0
	l.shaded = lit
	l.double_sided = false
	l.position = at
	l.rotation = turn
	on.add_child(l)
	return l

func _glass() -> void:
	frost = ShaderMaterial.new()
	frost.shader = load("res://shaders/frost.gdshader")
	frost.set_shader_parameter("macro", load("res://textures/macro.png"))
	var q := QuadMesh.new()
	q.size = Vector2.ONE * float(plan.glass[2]) * 2.0
	var g := _part(self, q, frost, Vector3(plan.glass[0], plan.glass[1], 2.572), Vector3(0, PI, 0))
	g.reparent(door, true)
	_words(self, "KNOCK FIRST", Vector3(plan.glass[0], 1.83, 2.545), 0.055, Color("8a2f1c"), Vector3(0, PI, 0.05), "title").reparent(door, true)

func _loop_box() -> void:
	var x := float(plan.loop[0]) - 0.055
	var y := float(plan.loop[1])
	var z := float(plan.loop[2])
	_words(self, "COMFORT LOOP", Vector3(x - 0.006, y + 0.155, z), 0.044, Color("3a2a20"), Vector3(0, -PI * 0.5, 0), "title")
	_words(self, "FOR THE ENJOYMENT\nOF THE PUBLIC", Vector3(x - 0.012, y - 0.13, z - 0.13), 0.019, Color("2a1a10"), Vector3(0, -PI * 0.5, 0))
	_words(self, "THIS IS NOT A FAULT", Vector3(x - 0.006, y + 0.055, z + 0.11), 0.021, Color("efe3c8"), Vector3(0, -PI * 0.5, 0), "mono")
	_words(self, "NO SWITCH", Vector3(x - 0.006, y - 0.075, z + 0.11), 0.034, Color("e2682a"), Vector3(0, -PI * 0.5, 0))
	_loop = _mat(Color(0.25, 0.02, 0.01), 0.3)
	_loop.emission_enabled = true
	_loop.emission = Color(1.0, 0.10, 0.04)
	_part(self, _tube(0.022, 0.02), _loop, Vector3(x - 0.008, y + 0.155, z + 0.215), Vector3(0, 0, PI * 0.5))

func _sign_() -> void:
	_bulb = _mat(Color(0.16, 0.035, 0.02), 0.35)
	_bulb.emission_enabled = true
	_bulb.emission = Color(1.0, 0.16, 0.06)
	_part(self, _brick(Vector3(0.50, 0.145, 0.02)), _bulb, Vector3(0.76, 2.21, -2.393))
	_words(self, "07:31:16", Vector3(0, 2.21, -2.375), 0.17, Color(1.0, 0.62, 0.30) * 0.55, Vector3.ZERO, "mono", false)       # it stopped when they did
	_sign = _words(self, "ON AIR", Vector3(0.76, 2.21, -2.381), 0.105, Color(0.5, 0.36, 0.30), Vector3.ZERO, "title", false)
	_red = OmniLight3D.new()
	_red.light_color = Color(1.0, 0.16, 0.06)
	_red.omni_range = 3.2
	_red.position = Vector3(0.76, 2.0, -2.0)
	_red.light_energy = 0.0
	_red.light_specular = 0.3
	add_child(_red)

## Zebra's clock: two bells and an opinion.
func _clock() -> void:
	bell = Node3D.new()
	add_child(bell)
	bell.position = Vector3(-1.48, 0.775, 1.44)
	bell.rotation.y = deg_to_rad(118.0)
	bell.scale = Vector3.ONE * 1.25
	var brass := _mat(Color(0.62, 0.44, 0.18), 0.32, 0.85)
	var teal := _mat(Color("2f7f7a"), 0.4)
	_part(bell, _tube(0.095, 0.075), teal, Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	_part(bell, _tube(0.099, 0.014), brass, Vector3(0, 0, 0.036), Vector3(PI * 0.5, 0, 0))
	_part(bell, _tube(0.088, 0.004), _mat(Color("f0e6cd"), 0.7), Vector3(0, 0, 0.042), Vector3(PI * 0.5, 0, 0))
	for s in [-1, 1]:
		var b := SphereMesh.new()
		b.radius = 0.040
		b.height = 0.045
		b.is_hemisphere = true
		_part(bell, b, brass, Vector3(s * 0.052, 0.092, 0), Vector3(0, 0, -s * 0.5))
		_part(bell, _tube(0.008, 0.05), brass, Vector3(s * 0.055, -0.098, 0), Vector3(0, 0, s * 0.5))
	for i in 12:
		var a := i * TAU / 12.0
		var big := i % 3 == 0
		_part(bell, _brick(Vector3(0.006 if big else 0.0035, 0.016 if big else 0.010, 0.002)), _mat(Color("2a1f18"), 0.8), Vector3(sin(a) * 0.074, cos(a) * 0.074, 0.045), Vector3(0, 0, -a))
	var ink := _mat(Color("1d1511"), 0.6)
	for h: Array in [[0.045, 0.008], [0.066, 0.005]]:
		var n := Node3D.new()
		bell.add_child(n)
		n.position.z = 0.047 + hands.size() * 0.002
		_part(n, _brick(Vector3(h[1], h[0], 0.0015)), ink, Vector3(0, h[0] * 0.42, 0))
		hands.append(n)

func _lamp_() -> void:
	var l := Node3D.new()
	add_child(l)
	l.position = Vector3(plan.table[0], 0.402, plan.table[1])
	var brass := _mat(Color(0.50, 0.34, 0.14), 0.38, 0.8)
	_part(l, _tube(0.070, 0.05, 0.055), brass, Vector3(0, 0.025, 0))
	_part(l, _tube(0.050, 0.02), brass, Vector3(0, 0.06, 0))
	_part(l, _tube(0.058, 0.02, 0.03), brass, Vector3(0, 0.255, 0))
	for i in 4:
		_part(l, _tube(0.004, 0.19), brass, Vector3(cos(i * PI * 0.5) * 0.053, 0.16, sin(i * PI * 0.5) * 0.053))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.048
	ring.outer_radius = 0.055
	_part(l, ring, brass, Vector3(0, 0.30, 0), Vector3(PI * 0.5, 0, 0))
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.62, 0.26)
	_flame = _part(l, _tube(0.040, 0.17, 0.034), glow, Vector3(0, 0.155, 0))
	var h := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	h.mesh = q
	var hm := ShaderMaterial.new()
	hm.shader = load("res://shaders/lamp.gdshader")
	hm.set_shader_parameter("tint", Color(1.0, 0.55, 0.20))
	hm.set_shader_parameter("foot", 0.16)
	h.material_override = hm
	h.position.y = 0.16
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.name = "Halo"
	l.add_child(h)
	_flame.set_meta("halo", hm)

## Buttons's corner. It isn't messy, it's a nest.
func _leaves() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Heap.leaf()
	mm.instance_count = 420
	for i in 420:
		var a := r.randf() * TAU
		var d := pow(r.randf(), 0.6) * 0.62
		var at := Vector3(-1.02 + cos(a) * d * 1.1, 0.045 + maxf(0.0, 0.12 - d * 0.15) * r.randf(), 1.92 + sin(a) * d * 0.8)
		if i > 330:                                   # and the ones that got everywhere
			at = Vector3(r.randf_range(-1.4, 1.4), 0.012, r.randf_range(-1.6, 2.45))
		at.x = clampf(at.x, -1.46, 1.46)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.4, 0.4), r.randf() * TAU, r.randf_range(-0.5, 0.5))).scaled(Vector3.ONE * r.randf_range(0.7, 1.1)), at))
		mm.set_instance_color(i, Color(0.20, 0.27, 0.17).lerp(Color(0.42, 0.40, 0.22), r.randf()) * r.randf_range(0.7, 1.2))
	nest = MultiMeshInstance3D.new()
	nest.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	nest.material_override = m
	nest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nest)

func lift_lid() -> void:
	create_tween().tween_property(lid, "rotation:z", 1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func passable(on: bool) -> void:
	(_door_body.get_child(0) as CollisionShape3D).set_deferred("disabled", on)

## Whether any of it can be bumped into: not while you're outside.
func solid(on: bool) -> void:
	solids.collision_layer = 1 if on else 0
	_door_body.collision_layer = 1 if on else 0

func _process(dt: float) -> void:
	_t += dt
	_lamp = move_toward(_lamp, lamp, dt * 0.9)
	var f := 1.0 + 0.035 * sin(_t * 9.0) * sin(_t * 5.3) + 0.02 * sin(_t * 23.0)
	set_.set_power(_lamp * f)
	(_flame.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.62, 0.26) * (0.25 + 1.5 * _lamp * f)
	(_flame.get_meta("halo") as ShaderMaterial).set_shader_parameter("amount", 0.22 * _lamp * f)
	var on := on_air
	_bulb.emission_energy_multiplier = on * 2.2
	_loop.emission_energy_multiplier = on * 3.0
	_sign.modulate = Color(0.5, 0.36, 0.30).lerp(Color(1.5, 1.25, 1.1), on)
	_red.light_energy = on * 0.55
	frost.set_shader_parameter("lamp", lock)
	door.rotation.y = -swing * 1.9
	hands[0].rotation.z = -hour / 12.0 * TAU
	hands[1].rotation.z = -fmod(hour, 1.0) * TAU
