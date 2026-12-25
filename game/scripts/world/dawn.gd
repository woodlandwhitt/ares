class_name Dawn
extends Node3D
## Mars from a hole in the ground, a minute after sunup, with a small ship standing in it.

const SUN := Vector3(-0.42, 0.24, 1.0)        # which way the light's coming from
var ship: Node3D
var sun: DirectionalLight3D
var _lie: Callable
var rocks: Array = []                     # [where, how big]

## `lip` is the height of the ground at the opening, `door` where it is. +z goes out.
func setup(door: Vector3, far := 24.0, side := 3.0, lit := true) -> void:
	_lie = func(x: float, z: float) -> float:
		var d := z - door.z
		var r := Vector2(x - door.x, d).length()
		return door.y - smoothstep(0.0, 9.0, d) * 1.4 + (sin(x * 0.31 + z * 0.17) * 0.35 + sin(z * 0.43 - x * 0.2) * 0.22) * smoothstep(3.0, 14.0, r) + smoothstep(50.0, 170.0, r) * (15.0 + 16.0 * sin(x * 0.021 + 1.0) + 9.0 * sin(x * 0.055 + z * 0.03))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 56
	for j in N + 1:
		for i in N + 1:
			var u := (i / float(N)) * 2.0 - 1.0
			var v := j / float(N)
			var z := door.z + pow(v, 2.0) * 200.0
			var x := door.x + signf(u) * pow(absf(u), 1.5) * (14.0 + 220.0 * v)
			var y: float = _lie.call(x, z)
			st.set_color(Color(smoothstep(8.0, 26.0, y - door.y) * 0.8, 0.35, 1.0, 0.0))
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, y, z))
	for j in N:
		for i in N:
			var k := j * (N + 1) + i
			for q: int in [k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1]:
				st.add_index(q)
	st.generate_normals()
	var g := ShaderMaterial.new()
	g.shader = load("res://shaders/ground.gdshader")
	for k in ["dust", "ripple", "gravel", "strata"]:
		g.set_shader_parameter(k, load("res://textures/g_%s.png" % k))
	g.set_shader_parameter("macro", load("res://textures/macro.png"))
	var land := MeshInstance3D.new()
	land.mesh = st.commit()
	land.material_override = g
	add_child(land)
	var dome := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 420.0
	sp.height = 840.0
	dome.mesh = sp
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/dawn.gdshader")
	sm.set_shader_parameter("sun", SUN.normalized())
	dome.material_override = sm
	dome.position = door
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.ignore_occlusion_culling = true
	add_child(dome)
	ship = (load("res://models/ascent.glb") as PackedScene).instantiate()
	add_child(ship)
	ship.position = Vector3(door.x + side, _lie.call(door.x + side, door.z + far) - 0.05, door.z + far)
	ship.rotation.y = 0.80                      # the door and the ladder are on the side you come up to
	var paint := MarsLook.hull_material(0.6, 0.35)
	for m: MeshInstance3D in ship.find_children("*", "MeshInstance3D", true, false):
		m.material_override = paint
	for a: Array in [["boulder_a", -7.0, 12.0, 1.3, 0.4], ["boulder_b", 11.0, 16.0, 1.6, 2.0], ["rock_b", 3.6, 6.0, 0.8, 1.0], ["boulder_d", -13.0, 30.0, 2.6, 3.0], ["boulder_c", 16.0, 38.0, 3.2, 1.4], ["rock_a", -3.4, 7.5, 0.6, 2.2]]:
		var r := MeshInstance3D.new()
		r.mesh = Props.mesh(a[0])
		r.material_override = Props.rock_material(a[0])
		r.scale = Vector3.ONE * float(a[3])
		r.rotation.y = a[4]
		add_child(r)
		r.position = Vector3(door.x + a[1], _lie.call(door.x + a[1], door.z + a[2]) - 0.14 * a[3], door.z + a[2])
		rocks.append([r.position, a[3]])
	if lit:
		sun = DirectionalLight3D.new()
		sun.light_color = Color(1.0, 0.76, 0.54)
		sun.light_energy = 2.4
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 60.0
		add_child(sun)
		sun.look_at_from_position(SUN * 10.0, Vector3.ZERO)

func ground(x: float, z: float) -> float:
	return _lie.call(x, z)
