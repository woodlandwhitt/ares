class_name Cabin
extends Node3D
## The inside of the Ares: the set, what's outside it, and the parts of it that move.

var data: Dictionary = Game.read_json("res://data/cabin.json")
var set_: Baked
var space: Space
var leaves: Leaves
var door: Node3D
var clock: Label3D
var clock_t := 18000.0                    # mission time in seconds
var clock_runs := true
var lever: Node3D
var levers: Array[Node3D] = []            # the six breakers
var lamps_on := 1.0                       # where the power's heading
var sun: DirectionalLight3D
var earth_glow: OmniLight3D
var red: OmniLight3D
var alarm := false
var vibration := 0.0
var _power := 1.0
var _t := 0.0
var _last := -1

func seat(who: String) -> Vector3:
	var s: Array = data.seats[who]
	return Vector3(s[0], 0.62 * float(s[2]), float(s[1]) - 0.12)

## The top of the cushion.
func cushion(who: String) -> Vector3:
	var s: Array = data.seats[who]
	return Vector3(s[0], 0.40 * float(s[2]) + 0.126, float(s[1]) - 0.05 + 0.05 * float(s[2]))

func _ready() -> void:
	set_ = Baked.new()
	add_child(set_)
	set_.setup("cabin", 0.0, Color(1.0, 0.86, 0.68), 2.1)
	set_.lights("cabin", 0.15, 3.6)
	# A first-aid shelf meets the sloping hull. Buttons' pillow rests on his armrest.
	Props.support(self, Vector3(-1.71,0.419,1.62),Vector3(0.48,0.044,0.56))
	if set_.parts.has("pr_pillow_6"):
		set_.parts.pr_pillow_6.position += Vector3(-0.18,0.013,0)
	space = Space.new()
	add_child(space)
	space.env.fog_enabled = false
	sun = DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(Space.SUN * 5.0, Vector3.ZERO)
	sun.light_color = Color(1.0, 0.94, 0.85)
	sun.light_energy = 0.0
	red = OmniLight3D.new()
	red.light_color = Color(1.0, 0.10, 0.04)
	red.omni_range = 5.0
	red.position = Vector3(0, 2.1, 0.2)
	red.light_energy = 0.0
	add_child(red)
	earth_glow = OmniLight3D.new()
	earth_glow.light_color = Color(0.45, 0.68, 1.0)
	earth_glow.omni_range = 3.4
	earth_glow.position = Vector3(-1.95, 1.25, -0.2)
	earth_glow.light_energy = 0.0
	add_child(earth_glow)
	leaves = Leaves.new()
	add_child(leaves)
	_walls()
	_door()
	_clock()
	_lever()
	_breakers()

func _solid(at: Vector3, size: Vector3, roll := 0.0) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	add_child(b)
	b.position = at
	b.rotation.z = roll

func _walls() -> void:
	var sec: Array = data.section
	for i in sec.size():
		var a := Vector2(sec[i][0], sec[i][1])
		var b := Vector2(sec[(i + 1) % sec.size()][0], sec[(i + 1) % sec.size()][1])
		var m := (a + b) * 0.5
		var n := (Vector2(0, 1.2) - m).normalized()
		_solid(Vector3(m.x - n.x * 0.15, m.y - n.y * 0.15, 0.05), Vector3(a.distance_to(b) + 0.3, 0.42, 5.4), (b - a).angle())
	_solid(Vector3(0, 1.2, -2.62), Vector3(4.4, 2.6, 0.3))
	_solid(Vector3(0, 0.55, -2.1), Vector3(2.9, 0.9, 0.8))
	_solid(Vector3(0, 1.2, 2.74), Vector3(4.4, 2.6, 0.3))
	for k: String in data.seats:
		var s: Array = data.seats[k]
		_solid(Vector3(s[0], 0.55 * s[2], float(s[1]) + 0.28), Vector3(0.40, 1.05 * s[2], 0.12))

func _door() -> void:
	var d: Array = data.door
	door = Node3D.new()
	add_child(door)
	door.position = Vector3(d[1], (d[2] + d[3]) * 0.5, 2.58)
	var m: MeshInstance3D = set_.parts.vx_door
	m.reparent(door, true)
	# what's leaning on the other side of it
	var a: Array[Transform3D] = []
	var r := RandomNumberGenerator.new()
	r.seed = 6
	for i in 90:
		a.append(Transform3D(Basis.from_euler(Vector3(r.randf() * TAU, r.randf() * TAU, 0)).scaled(Vector3.ONE * r.randf_range(1.0, 1.6)), Vector3(r.randf_range(d[0] + 0.06, d[1] - 0.06), r.randf_range(d[2] + 0.05, d[3] - 0.1), 2.68 + r.randf() * 0.25)))
	_stuffing = Props.many(self, leaves.multimesh.mesh, leaves.material_override, a, 20.0, false)

var _stuffing: Node3D

## The door swells: k is 0 shut, 1 about to go.
func bulge(k: float) -> void:
	door.rotation.y = -0.10 * k
	door.scale = Vector3(1.0, 1.0 + 0.015 * k, 1.0 + 2.2 * k)
	door.position.x = 1.30 + (randf() - 0.5) * 0.006 * k

func blow() -> void:
	var t := create_tween()
	door.scale = Vector3.ONE
	t.tween_property(door, "rotation:y", -2.05, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(door, "rotation:y", -1.78, 0.6).set_trans(Tween.TRANS_BACK)
	leaves.burst(Vector3(0.86, 1.05, 2.65), Vector3(-0.25, 0.10, -1.0))

func _clock() -> void:
	clock = Label3D.new()
	clock.font = Game.font("mono")
	clock.font_size = 96
	clock.pixel_size = 0.0014
	clock.modulate = Color(1.0, 0.80, 0.45)
	clock.shaded = false
	clock.outline_size = 0
	clock.position = Vector3(0, 2.21, -2.37)
	add_child(clock)
	clock.text = "00:00:00"

func _mat(c: Color, rough := 0.45, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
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

func _rod(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 14
	c.rings = 1
	return c

## The big one, the red one.
func _lever() -> void:
	lever = Node3D.new()
	add_child(lever)
	lever.position = Vector3(0, 0.80, -2.12)
	var steel := _mat(Color(0.62, 0.62, 0.62), 0.35, 0.8)
	var paint := _mat(Color(0.72, 0.09, 0.05), 0.35)
	_part(lever, _rod(0.013, 0.34), steel, Vector3(0, 0.17, 0))
	_part(lever, _rod(0.022, 0.20), paint, Vector3(0, 0.35, 0), Vector3(0, 0, PI * 0.5))
	for s in [-1, 1]:
		var b := SphereMesh.new()
		b.radius = 0.024
		b.height = 0.048
		_part(lever, b, paint, Vector3(s * 0.10, 0.35, 0))
	pull_lever(0.0)

func pull_lever(k: float) -> void:
	lever.rotation.x = lerpf(-0.20, 1.15, k)

func grip() -> Vector3:
	return lever.to_global(Vector3(0, 0.35, 0))

func _breakers() -> void:
	var b: Array = data.box
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.66, 0.54)
	face.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://textures/print_breakers.png")
	m.roughness = 0.7
	face.material_override = m
	face.position = Vector3(float(b[0]) + 0.004, b[1], b[2])
	face.rotation.y = PI * 0.5
	add_child(face)
	var black := _mat(Color(0.07, 0.065, 0.06), 0.4)
	var plate := _mat(Color(0.5, 0.49, 0.46), 0.4, 0.6)
	for i in 6:
		var n := Node3D.new()
		face.add_child(n)
		n.position = Vector3(-0.205 + (i % 3) * 0.205 - 0.015, 0.072 - (i / 3) * 0.19, 0.0)
		var p := BoxMesh.new()
		p.size = Vector3(0.062, 0.115, 0.012)
		_part(n, p, plate, Vector3(0, 0, 0.006))
		var arm := Node3D.new()
		n.add_child(arm)
		arm.position.z = 0.012
		var h := BoxMesh.new()
		h.size = Vector3(0.030, 0.032, 0.062)
		_part(arm, h, black, Vector3(0, 0, 0.026))
		levers.append(arm)
		throw(i, false)

func throw(i: int, on: bool) -> void:
	create_tween().tween_property(levers[i], "rotation:x", -0.60 if on else 0.60, 0.07)

func _process(dt: float) -> void:
	_t += dt
	if clock_runs:
		clock_t += dt
	var s := int(clock_t)
	if s != _last:
		_last = s
		clock.text = "%02d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	_power = move_toward(_power, lamps_on, dt * (3.0 if lamps_on > _power else 1.6))
	var p := _power
	if _power > 0.05 and _power < 0.95:
		p *= 0.4 + 0.6 * float(randf() > 0.35)
	if vibration > 0.25:
		p *= 1.0 - 0.22 * vibration * float(randf() > 0.7)
	set_.set_power(p)
	red.light_energy = (0.5 + 0.5 * sin(_t * 4.2)) * 1.5 if alarm else 0.0
	clock.modulate = Color(1.0, 0.80, 0.45) * (1.0 if p > 0.1 else 0.55)
	var e := space.env
	e.ambient_light_color = Color(0.34, 0.26, 0.28).lerp(Color(0.86, 0.80, 0.74), p)
	e.ambient_light_energy = lerpf(0.30, 0.42, p)
