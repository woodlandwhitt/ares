class_name Lantern
extends Node3D
## A storm lantern in somebody's hand. It hangs, whatever the arm's doing.

var body: CrewBody
var bone := -1
var halo: MeshInstance3D
var light: OmniLight3D
var _was := Vector3.ZERO
var _lean := Vector3.ZERO

static func _tube(r: float, h: float, top := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if top < 0.0 else top
	c.height = h
	c.radial_segments = 14
	c.rings = 0
	return c

func _part(m: Mesh, mat: Material, at: Vector3, turn := Vector3.ZERO) -> void:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mat
	i.position = at
	i.rotation = turn
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)

## In their right hand. `far` is how big the glow around it looks, `lit` how much of the ground it shows.
static func carry(b: CrewBody, far := 2.0, lit := 0.0, size := 1.25) -> Lantern:
	var l := Lantern.new()
	l.body = b
	l.bone = b.skel.find_bone("hand_r")
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.50, 0.34, 0.14)
	brass.roughness = 0.38
	brass.metallic = 0.8
	l._part(_tube(0.070, 0.05, 0.055), brass, Vector3(0, -0.31, 0))
	l._part(_tube(0.050, 0.02), brass, Vector3(0, -0.275, 0))
	l._part(_tube(0.058, 0.02, 0.03), brass, Vector3(0, -0.08, 0))
	for i in 4:
		l._part(_tube(0.004, 0.19), brass, Vector3(cos(i * PI * 0.5) * 0.053, -0.175, sin(i * PI * 0.5) * 0.053))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.048
	ring.outer_radius = 0.055
	ring.rings = 16
	ring.ring_segments = 6
	l._part(ring, brass, Vector3(0, -0.035, 0), Vector3(PI * 0.5, 0, 0))
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.70, 0.36)
	l._part(_tube(0.040, 0.17, 0.034), glow, Vector3(0, -0.18, 0))
	l.halo = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * far / size
	l.halo.mesh = q
	var hm := ShaderMaterial.new()
	hm.shader = load("res://shaders/lamp.gdshader")
	hm.set_shader_parameter("tint", Color(1.0, 0.60, 0.26))
	l.halo.material_override = hm
	l.halo.position.y = -0.18
	l.halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(l.halo)
	if lit > 0.0:
		l.light = OmniLight3D.new()
		l.light.light_color = Color(1.0, 0.66, 0.34)
		l.light.light_energy = lit
		l.light.omni_range = 11.0
		l.light.position.y = -0.18
		l.add_child(l.light)
	b.add_child(l)
	l.top_level = true
	l.scale = Vector3.ONE * size
	l.set_meta("size", size)
	l._process(0.0)
	return l

func _process(dt: float) -> void:
	if body == null or bone < 0:
		return
	var h := body.skel.global_transform * body.skel.get_bone_global_pose(bone)
	var p := h.origin + h.basis.y.normalized() * 0.09 * body.scale.y      # in the palm, not the wrist
	var v := (p - _was) / maxf(dt, 0.001) if dt > 0.0 else Vector3.ZERO
	_was = p
	_lean = _lean.lerp((v * 0.12).limit_length(0.35), 1.0 - exp(-dt * 5.0))
	var up := (Vector3.UP + _lean).normalized()
	global_transform = Transform3D(Basis(Quaternion(Vector3.UP, up)).scaled(Vector3.ONE * float(get_meta("size"))), p)
	(halo.material_override as ShaderMaterial).set_shader_parameter("foot", maxf(halo.global_position.y - body.global_position.y, 0.05))
