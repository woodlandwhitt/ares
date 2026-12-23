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
