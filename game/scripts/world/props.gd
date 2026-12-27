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

## Scans can have an arbitrary pivot. Put the footprint on a support plane.
static func place_base(n: Node3D, at: Vector3) -> Node3D:
	var b := box(n)
	n.position = at - n.basis * Vector3(b.get_center().x, b.position.y, b.get_center().z)
	return n

static func center(n: Node3D) -> Vector3:
	return n.global_transform * box(n).get_center()

## Small mounts for scanned items, with dimensions in the parent's coordinates.
static func support(parent: Node3D, at: Vector3, size: Vector3, paint := Color("504c49")) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = size
	part.mesh = slab
	var mat := StandardMaterial3D.new()
	mat.albedo_color = paint
	mat.roughness = 0.82
	part.material_override = mat
	part.visibility_range_end = 70
	parent.add_child(part)
	part.position = at
	return part

static func light_tray(on: Node3D, strip: MeshInstance3D, ceiling: float) -> void:
	var b := on.global_transform.affine_inverse() * strip.global_transform * strip.mesh.get_aabb()
	var y := b.position.y + 0.015
	var mid := b.get_center()
	if y < ceiling:
		support(on, Vector3(mid.x, (y+ceiling)*0.5, mid.z), Vector3(b.size.x,ceiling-y,b.size.z))

## A solid lid follows the fitted crate's slope. Its origin is the work surface.
static func lid(crate: Node3D) -> Node3D:
	var b := box(crate)
	var surface := Node3D.new()
	crate.add_child(surface)
	surface.scale = Vector3.ONE / crate.scale
	surface.position = Vector3(b.get_center().x, b.end.y + 0.023 / crate.scale.y, b.get_center().z)
	support(surface, Vector3(0,-0.013,0), Vector3(b.size.x*crate.scale.x,0.026,b.size.z*crate.scale.z), Color("705342"))
	return surface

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
	# The dummy renderer returns identity for every instance. Retain real poses only for the scanner.
	if Game.has_meta("scan_placements"):
		var placements: Array[Transform3D] = []
		for t in places:
			placements.append(t.translated(-mid))
		i.set_meta("placements", placements)
	i.material_override = mat
	i.position = mid
	i.visibility_range_end = far
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(i)
	return i
