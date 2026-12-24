class_name Echo
extends Node3D
## One of Reg's Last Rounds: the dust gets up and stands where they stood.

var figures: Array = []                   # {node, mat, head, seen}
var form := 0.0
var counted := 0
var _motes: GPUParticles3D
static var _poses := {}

static func poses() -> Dictionary:
	if _poses.is_empty():
		var s := (load("res://models/figures.glb") as PackedScene).instantiate()
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			_poses[String(m.name)] = m.mesh
		s.free()
	return _poses

const HEADS := {"push": 1.52, "low": 1.10, "listen": 1.64, "cover": 0.74, "hold": 1.24, "hang": 1.68, "weld": 1.06, "stand": 1.66}

## [[pose, place, which way], ...]; a yaw of 0 faces +z.
func setup(list: Array) -> void:
	for i in list.size():
		var l: Array = list[i]
		var m := MeshInstance3D.new()
		m.mesh = poses()[l[0]]
		var q := ShaderMaterial.new()
		q.shader = load("res://shaders/echo.gdshader")
		q.set_shader_parameter("seed", float(i) * 7.3)
		m.material_override = q
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.position = l[1]
		m.rotation.y = l[2]
		m.scale = Vector3.ONE * (0.96 + 0.03 * (i % 3))
		figures.append({"node": m, "mat": q, "head": l[1] + Vector3(0, HEADS[l[0]], 0), "seen": false})
	_motes = GPUParticles3D.new()
	_motes.amount = 160
	_motes.lifetime = 3.2
	_motes.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	var mid := Vector3.ZERO
	var far := Vector3.ZERO
	for f in figures:
		mid += f.node.position / figures.size()
	for f in figures:
		far = far.max((f.node.position - mid).abs())
	pm.emission_box_extents = far + Vector3(0.5, 0.05, 0.5)
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0, -0.1, 0)
	pm.scale_min = 0.4
	_motes.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * 0.013
	var mm := StandardMaterial3D.new()
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.albedo_color = Color(0.75, 0.42, 0.26)
	mm.emission_enabled = true
	mm.emission = Color(0.35, 0.17, 0.08)
	qm.material = mm
	_motes.draw_pass_1 = qm
	add_child(_motes)
	_motes.position = mid + Vector3(0, 0.05, 0)
	set_form(0.0)
	visible = false

func set_form(v: float) -> void:
	form = v
	for f in figures:
		f.mat.set_shader_parameter("form", v)

func rise(secs := 3.4) -> void:
	visible = true
	_motes.emitting = true
	var t := create_tween()
	t.tween_method(set_form, 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	_motes.emitting = false

func settle(secs := 1.8) -> void:
	_motes.emitting = true
	var t := create_tween()
	t.tween_method(set_form, form, 0.0, secs)
	await t.finished
	_motes.emitting = false
	visible = false

## Look at one and it's counted. Returns true the moment a new one is.
func count(cam: Camera3D) -> bool:
	if form < 0.9:
		return false
	var e := cam.global_position
	var f := -cam.global_basis.z
	for g in figures:
		if g.seen:
			continue
		var d: Vector3 = to_global(g.head) - Vector3(0, 0.25, 0) - e
		if d.length() < 7.0 and f.dot(d.normalized()) > 0.965:
			g.seen = true
			counted += 1
			g.mat.set_shader_parameter("counted", 1.0)
			return true
	return false
