class_name BasinLook
extends MarsLook
## The Basin, dressed: the ship you came in, the ship that came first, and everything anybody's left lying about since.

const PAPER := Vector2(-256.0, -330.0)
var bits := {}
var flags := {}                           # id -> {pole, cloth, thing}
var door: Node3D
var arch_top := Vector3.ZERO
var night := false
var fire: OmniLight3D
var _cloth: ShaderMaterial
var _t := 0.0

func setup() -> void:
	land = "basin"
	var s := (load("res://models/basin_bits.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		bits[String(m.name)] = m.mesh
	s.free()
	super()
	set_day()
	_country()

func _ships() -> void:
	super()
	for m: MeshInstance3D in providence.find_children("*", "MeshInstance3D", true, false):
		m.create_trimesh_collision()

func set_day() -> void:
	night = false
	sky.set_shader_parameter("night", 0.0)
	sun.shadow_enabled = true
	env.adjustment_saturation = 1.0
	env.fog_sky_affect = 0.0
	set_dusk(0.22)

## One of the things from the box of bits, put down properly.
func bit(n: String, x: float, z: float, yaw := 0.0, size := 1.0, hard := true, up := 0.0, flat := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = bits[n]
	m.material_override = hull_material(1.4, 0.55)
	add_child(m)
	m.scale = Vector3.ONE * size
	m.position = on_ground(x, z, up)
	m.rotation.y = yaw
	if flat:
		m.basis = Basis(Quaternion(Vector3.UP, normal(x, z))) * m.basis
	m.visibility_range_end = 190.0
	if hard:
		m.create_trimesh_collision()
	return m

func at(k: String) -> Vector2:
	return Vector2(data.places[k][0], data.places[k][2])

func _country() -> void:
	# the edge of it: past the top of the wall there's nothing to see, so there's a wall you can't
	for q: Array in [[Vector3(233, 40, -74), Vector3(2, 160, 480)], [Vector3(-233, 40, -74), Vector3(2, 160, 480)], [Vector3(0, 40, 159), Vector3(480, 160, 2)], [Vector3(0, 40, -307), Vector3(480, 160, 2)]]:
		_box(q[0], q[1])
	# the arch
	var a := at("arch")
	var arch := bit("arch", a.x, a.y, 0.5, 1.45, true, -1.6)
	var gm := (ground.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override
	arch.material_override = gm
	arch.visibility_range_end = 0.0
	arch_top = Vector3(a.x, arch.position.y + 13.5, a.y)
	# the boneyard
	var b := at("boneyard")
	for q: Array in [["probe_a", -7, -2, 0.4, 1.0], ["probe_b", 5, 7, 2.2, 1.0], ["probe_c", 9, -8, 0.0, 1.0], ["probe_d", -3, -13, 1.1, 1.0], ["probe_a", 14, 3, 1.9, 0.72], ["probe_d", -14, 9, -0.6, 0.85]]:
		bit(q[0], b.x + q[1], b.y + q[2], q[3], q[4], true, -0.05, true)
	# home plate's sixty feet, six inches from the rubber. The bases are ninety feet
	var d := at("diamond")
	bit("plate", d.x, d.y + 12, 0.0, 1.0, false, 0.0, true)
	bit("rubber", d.x, d.y + 12 - 18.44, 0.0, 1.0, false, 0.0, true)
	for q: Vector2 in [Vector2(19.4, -19.4), Vector2(0, -38.8), Vector2(-19.4, -19.4)]:
		bit("base", d.x + q.x, d.y + 12 + q.y, PI / 4, 1.0, false, 0.0, true)
	bit("backstop", d.x, d.y + 16.5, 0.0, 1.0)
	# the listening field: horns, all facing in
	var f := at("field")
	for i in 14:
		var u := TAU * i / 14.0
		var r := 15.0 + 5.0 * float(i % 3)
		bit("horn", f.x + cos(u) * r, f.y + sin(u) * r, atan2(cos(u), sin(u)), 0.9 + 0.1 * float(i % 4), false)
	# somebody's holiday
	var p := at("pool")
	bit("pool", p.x, p.y, 0.0, 1.0, false, -0.03, true)
	set_down("lawn_chair", p.x + 2.4, p.y - 0.8, -2.0)
	set_down("side_table", p.x + 2.9, p.y + 0.5, 0.4, 0.8)
	# a door
	door = Node3D.new()
	add_child(door)
	var s: Array = data.slot[-1]
	door.position = Vector3(float(s[0]) + 1.5, height(float(s[0]) + 1.5, float(s[2]) - 9.0), float(s[2]) - 9.0)
	door.rotation.y = 0.35
	var fr := MeshInstance3D.new()
	fr.mesh = bits.door_frame
	fr.material_override = hull_material(1.4, 0.4)
	door.add_child(fr)
	fr.create_trimesh_collision()
	var lf := MeshInstance3D.new()
	lf.mesh = bits.door_leaf
	lf.material_override = fr.material_override
	lf.name = "Leaf"
	door.add_child(lf)
	lf.position = Vector3(-0.44, 0.0, 0.0)
	# the camp
	bit("bench", -5.2, -3.4, 0.9, 1.0)
	set_loose("toolbox", -6.3, -2.2, 0.7)
	set_down("crate", 3.4, -2.6, 0.3, 0.72, 0.05)
	set_down("crate", 4.2, -1.7, 1.2, 0.6, 0.05)
	set_loose("bin", 5.8, -3.4, 1.9)
	fire = OmniLight3D.new()
	fire.light_color = Color(1.0, 0.66, 0.34)
	fire.omni_range = 9.0
	fire.light_energy = 0.8
	add_child(fire)
	fire.position = on_ground(-1.2, -5.4, 0.8)
	_cloth = ShaderMaterial.new()
	_cloth.shader = load("res://shaders/flag.gdshader")

func _box(c: Vector3, s: Vector3) -> void:
	var b := StaticBody3D.new()
	var q := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = s
	q.shape = x
	b.add_child(q)
	add_child(b)
	b.position = c

## A pole, and the flag if somebody's put it up.
func flag(id: String, p: Vector3, up: bool) -> void:
	var pole := MeshInstance3D.new()
	pole.mesh = bits.flagpole
	pole.material_override = hull_material(1.4, 0.3)
	add_child(pole)
	pole.position = p
	var c := MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.orientation = PlaneMesh.FACE_Z
	m.size = Vector2(1.05, 0.66)
	m.subdivide_width = 14
	m.subdivide_depth = 6
	m.center_offset = Vector3(0.525, 0, 0)
	c.mesh = m
	c.material_override = _cloth
	pole.add_child(c)
	c.position = Vector3(0.02, 2.18 if up else 0.55, 0)
	c.visible = up
	c.extra_cull_margin = 0.5
	flags[id] = {"pole": pole, "cloth": c}

func raise(id: String) -> void:
	var c: MeshInstance3D = flags[id].cloth
	c.visible = true
	create_tween().tween_property(c, "position:y", 2.18, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Where a place is on Kepler's map, 0 to 1 each way.
static func on_map(p: Vector3) -> Vector2:
	return Vector2((p.x - PAPER.x) / 512.0, (p.z - PAPER.y) / 512.0)
