class_name Heap
extends MultiMeshInstance3D
## A pile of eucalyptus on the ground. Sweep it and it flies, slowly, because it's Mars.

var n := 860
var at := PackedVector3Array()
var vel := PackedVector3Array()
var spin := PackedVector3Array()
var turn: Array[Basis] = []
var loose := PackedByteArray()
var center := Vector3.ZERO
var half := Vector2(0.62, 0.42)           # what's underneath
var ground: Callable                      # (x, z) -> height
var high := 0.0
var moving := 0
var _full := 0

static func leaf() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := [Vector3(0, 0, -0.085), Vector3(0.016, 0.007, -0.02), Vector3(-0.016, 0.007, -0.02), Vector3(0.013, 0.009, 0.035), Vector3(-0.013, 0.009, 0.035), Vector3(0.014, 0.0, 0.10)]
	for f in [[0, 1, 2], [2, 1, 3], [2, 3, 4], [4, 3, 5]]:
		for k in f:
			st.set_normal(Vector3(p[k].x * 20.0, 1, 0).normalized())
			st.add_vertex(p[k])
	return st.commit()

func setup(c: Vector3, box: Basis, tall: float, ground_: Callable) -> void:
	center = c
	ground = ground_
	high = tall
	var r := RandomNumberGenerator.new()
	r.seed = 9
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = leaf()
	multimesh.instance_count = n
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	m.metallic_specular = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(0.10, 0.13, 0.08)
	material_override = m
	custom_aabb = AABB(c - Vector3(6, 2, 6), Vector3(12, 6, 12))
	for i in n:
		var a := r.randf() * TAU
		var d := pow(r.randf(), 0.62) * 1.15
		var q := box * Vector3(cos(a) * d * 0.98, 0, sin(a) * d * 0.74)
		var on := clampf(1.0 - d / 1.2, 0.0, 1.0)
		var y := lerpf(0.02, tall + 0.13, smoothstep(0.0, 0.36, on)) * r.randf_range(0.86, 1.08)
		at.append(Vector3(c.x + q.x, float(ground.call(c.x + q.x, c.z + q.z)) + y, c.z + q.z))
		vel.append(Vector3.ZERO)
		spin.append(Vector3(r.randf_range(-6, 6), r.randf_range(-6, 6), r.randf_range(-6, 6)))
		turn.append(Basis.from_euler(Vector3(r.randf_range(-0.7, 0.7), r.randf() * TAU, r.randf_range(-0.7, 0.7))).scaled(Vector3.ONE * r.randf_range(1.2, 2.1)))
		loose.append(0)
		multimesh.set_instance_color(i, Color(0.16, 0.25, 0.16).lerp(Color(0.29, 0.37, 0.25), r.randf()).lerp(Color(0.42, 0.33, 0.20), 0.6 if r.randf() < 0.12 else 0.0))
		multimesh.set_instance_transform(i, Transform3D(turn[i], at[i]))
	_full = 1
	_full = _over()

## How much of the box is still under leaves, 0 to 1.
func cover() -> float:
	return clampf(_over() / float(maxi(1, _full)), 0.0, 1.0)

func _over() -> int:
	var k := 0
	for i in n:
		var d := at[i] - center
		if loose[i] == 0 and absf(d.x) < half.x and absf(d.z) < half.y and d.y > 0.05:
			k += 1
	return k

func brush(eye: Vector3, dir: Vector3, side: Vector3, hard: float) -> int:
	var k := 0
	for i in n:
		if loose[i] == 1:
			continue
		var d := at[i] - eye
		var l := d.length()
		if l < 3.4 and dir.dot(d / l) > 0.955 and randf() < 0.5:
			vel[i] = (side * randf_range(0.8, 2.2) + Vector3.UP * randf_range(0.5, 1.5) + dir * 0.35 + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))) * hard
			loose[i] = 1
			k += 1
	return k

func blow_away() -> void:
	for i in n:
		var d := at[i] - center
		if absf(d.x) < half.x + 0.12 and absf(d.z) < half.y + 0.12:
			vel[i] = Vector3(d.x, 0, d.z).normalized() * randf_range(1.0, 2.0) + Vector3.UP * randf_range(0.6, 1.4)
		loose[i] = 1                          # nothing's holding the rest of them up now

func _physics_process(dt: float) -> void:
	moving = 0
	for i in n:
		if loose[i] == 0:
			continue
		moving += 1
		vel[i].y -= 2.6 * dt
		vel[i] -= Vector3(vel[i].x, vel[i].y * 0.6, vel[i].z) * minf(1.0, dt * 1.1)
		at[i] += vel[i] * dt
		turn[i] = Basis.from_euler(spin[i] * dt) * turn[i]
		var g := float(ground.call(at[i].x, at[i].z)) + 0.02
		if at[i].y < g and vel[i].y < 0.0:
			at[i].y = g
			loose[i] = 0
			var s := turn[i].get_scale().x
			turn[i] = Basis.from_euler(Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.3, 0.3))).scaled(Vector3.ONE * s)
		multimesh.set_instance_transform(i, Transform3D(turn[i], at[i]))
