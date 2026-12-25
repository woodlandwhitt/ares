class_name Props
extends RefCounted
## Scanned things (Poly Haven, CC0) placed in the world, one at a time or a great many at once.

static var _packed := {}
static var _rock := {}

static func scene(n: String) -> PackedScene:
	if not _packed.has(n):
		_packed[n] = load("res://props/%s.glb" % n)
	return _packed[n]

static func mesh(n: String) -> Mesh:
	var s := scene(n).instantiate()
	var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	var r := m.mesh
	s.free()
	return r

static func put(on: Node, n: String, at: Vector3, yaw := 0.0, size := 1.0, far := 70.0) -> Node3D:
	var s := scene(n).instantiate() as Node3D
	on.add_child(s)
	s.position = at
	s.rotation.y = yaw
	s.scale = Vector3.ONE * size
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = far
	return s

## How big it is, as it stands, before it's turned or moved.
static var _sizes := {}
## A cargo box, for sitting on or putting things on. Its top's at 0.475.
static func chest(on: Node, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var n := (load("res://models/chest.glb") as PackedScene).instantiate() as Node3D
	on.add_child(n)
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.material_override = MarsLook.hull_material(1.1, 0.4)
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var q := BoxShape3D.new()
	q.size = Vector3(0.68, 0.475, 0.44)
	c.shape = q
	c.position.y = 0.2375
	b.add_child(c)
	n.add_child(b)
	return n

static func box(n: Node3D) -> AABB:
	var b := AABB()
	var first := true
	for m: Node in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var t := Transform3D.IDENTITY
		var p: Node = m
		while p != n and p is Node3D:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var a := t * (m as MeshInstance3D).mesh.get_aabb()
		b = a if first else b.merge(a)
		first = false
	return b

## The middle of the top of something, where you'd sit.
static func top(n: Node3D) -> Vector3:
	var b := box(n)
	return n.global_transform * Vector3(b.get_center().x, b.end.y, b.get_center().z)

## A rock keeps its own scan but wears the planet's colors.
static func rock_material(n: String) -> ShaderMaterial:
	if not _rock.has(n):
		var src := mesh(n).surface_get_material(0) as StandardMaterial3D
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/rock.gdshader")
		m.set_shader_parameter("albedo", src.albedo_texture)
		m.set_shader_parameter("normal_map", src.normal_texture)
		m.set_shader_parameter("arm", src.ao_texture if src.ao_texture else src.roughness_texture)
		m.set_shader_parameter("dust", load("res://textures/g_dust.png"))
		m.set_shader_parameter("lift", 1.0 if n in ["boulder_a", "boulder_b", "boulder_d", "stone_c", "rock_b"] else 0.85)
		_rock[n] = m
	return _rock[n]

static func many(on: Node, m: Mesh, mat: Material, places: Array[Transform3D], far := 90.0, shadow := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = places.size()
	var mid := Vector3.ZERO
	for p in places:
		mid += p.origin / places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i].translated(-mid))
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = mat
	i.position = mid
	i.visibility_range_end = far
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(i)
	return i
