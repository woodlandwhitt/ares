class_name GoingUp
extends Node3D
## A rocket, a long way off, and nobody's announced it. The light gets to you first. The noise has to walk.

signal lifted

var yard: Yard
var t := -1.0                              # since somebody lit it
var body: MeshInstance3D
var star := 0.0                            # 1 when it's only a light
var _flame: MeshInstance3D
var _fm: ShaderMaterial
var _halo: MeshInstance3D
var _hm: ShaderMaterial
var _trail: MeshInstance3D
var _tm: ShaderMaterial
var _puffs: Array = []                     # [mesh, material, which way, how big, when]
var _up := false
const LAST := 120.0
const HOLD := 2.6                          # it stands there and thinks about it

static func height(s: float) -> float:
	var a := maxf(0.0, s - HOLD)
	return 1.45 * a * a / (1.0 + a * 0.006) + 0.6 * a

## Where it is at a given moment: straight up, and then leaning away toward the sea.
func at(s: float) -> Vector3:
	var h := height(s)
	var over := maxf(0.0, s - 13.0)
	return yard.pad + Vector3(-over * over * 0.10, 2.0 + h, -over * over * 0.62)

func setup(y: Yard) -> void:
	yard = y
	body = MeshInstance3D.new()
	body.mesh = y._parts.rocket
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.5
	m.emission_enabled = true
	m.emission = Color(0.05, 0.05, 0.07)
	m.disable_fog = true
	body.material_override = m
	body.scale = Vector3.ONE * 4.4
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	body.position = y.pad + Vector3.UP * 2.0
	var noise: Texture2D = load("res://textures/g_billow.png")
	_flame = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.center_offset = Vector3(0, -0.5, 0)
	_flame.mesh = q
	_fm = ShaderMaterial.new()
	_fm.shader = load("res://shaders/flame.gdshader")
	_fm.set_shader_parameter("puff", noise)
	_flame.material_override = _fm
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flame)
	_flame.visible = false
	_halo = MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2.ONE
	_halo.mesh = hq
	_hm = ShaderMaterial.new()
	_hm.shader = load("res://shaders/lamp.gdshader")
	_hm.set_shader_parameter("tint", Color(1.0, 0.55, 0.22))
	_hm.set_shader_parameter("reach", 60000.0)
	_halo.material_override = _hm
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)
	_halo.visible = false
	_trail = MeshInstance3D.new()
	_trail.mesh = _ribbon()
	_tm = ShaderMaterial.new()
	_tm.shader = load("res://shaders/plume.gdshader")
	_tm.set_shader_parameter("puff", noise)
	_trail.material_override = _tm
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.custom_aabb = AABB(Vector3(-6000, -100, -12000), Vector3(12000, 12000, 12000))
	add_child(_trail)
	_trail.visible = false
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 11:
		var p := MeshInstance3D.new()
		var pq := QuadMesh.new()
		pq.size = Vector2(2, 2)
		p.mesh = pq
		var pm := ShaderMaterial.new()
		pm.shader = load("res://shaders/billow.gdshader")
		pm.set_shader_parameter("puff", noise)
		pm.set_shader_parameter("seed", r.randf() * 7.0)
		var side := (i - 5) / 5.0
		pm.set_shader_parameter("way", side)
		pm.render_priority = -1
		p.material_override = pm
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		p.visible = false
		_puffs.append([p, pm, side + r.randf_range(-0.06, 0.06), r.randf_range(0.8, 1.25), r.randf_range(0.0, 1.1) + absf(side) * 0.8, r.randf_range(-14.0, 14.0)])

## The whole of the way up, laid out beforehand. Each bit of it turns up when the rocket's been there.
func _ribbon() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var s := HOLD - 0.6
	var i := 0
	while s < LAST:
		var p := at(s)
		var d := (at(s + 0.1) - at(s - 0.1)).normalized()
		if d.length() < 0.5:
			d = Vector3.UP
		for x in 2:
			v.append(p + Vector3(0, -8.0, 0))
			n.append(d)
			uv.append(Vector2(x, s))
		if i:
			ix.append_array([i * 2 - 2, i * 2 - 1, i * 2, i * 2 - 1, i * 2 + 1, i * 2])
		i += 1
		s += 0.35 if s < 20.0 else 0.7
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func go() -> void:
	t = 0.0
	_flame.visible = true
	_halo.visible = true
	_trail.visible = true
	for p: Array in _puffs:
		p[0].visible = true

func _process(dt: float) -> void:
	if t < 0.0:
		return
	t = minf(t + dt, LAST - 1.0)
	if t > HOLD and not _up:
		_up = true
		lifted.emit()
	var p := at(t)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := (at(t + 0.1) - at(t - 0.1))
	d = d.normalized() if d.length() > 0.02 else Vector3.UP
	body.position = p
	body.quaternion = Quaternion(Vector3.UP, d)
	var far := cam.global_position.distance_to(p)
	star = smoothstep(2200.0, 5200.0, far)
	body.visible = far < 3600.0
	var lit := smoothstep(0.0, 0.9, t)
	# the flame faces you, and hangs down the way it's come
	var to := (cam.global_position - p).normalized()
	var x := d.cross(to).normalized()
	var breath := 1.0 + 0.05 * sin(t * 6.1) + 0.03 * sin(t * 10.3)
	var long_ := lerpf(40.0, 135.0, smoothstep(HOLD - 1.0, HOLD + 7.0, t)) * breath * (1.0 + 0.25 * star)
	var wide := lerpf(20.0, 29.0, smoothstep(HOLD, HOLD + 8.0, t)) * (1.0 + 1.1 * smoothstep(1100.0, 3500.0, far))
	_flame.global_transform = Transform3D(Basis(x * wide, d * long_, x.cross(d)), p - d * 1.0)
	_flame.visible = star < 0.98
	_fm.set_shader_parameter("power", lit * (1.0 - star * 0.8))
	_halo.global_position = p - d * lerpf(14.0, 4.0, star)
	# far enough off, it's a star: it stops getting smaller
	_halo.scale = Vector3.ONE * lerpf(420.0, far * 0.050, star)
	_hm.set_shader_parameter("tint", Color(1.0, 0.55, 0.22).lerp(Color(1.0, 0.86, 0.70), star) * lit * lerpf(0.95, 1.5, star) * breath)
	_tm.set_shader_parameter("now", t)
	_tm.set_shader_parameter("bright", lit)
	yard.fire_at = p
	# how much of it gets here. It holds up well, and then it's only a light
	yard.heat = lit * lerpf(0.42, 1.0, smoothstep(HOLD - 1.0, HOLD + 6.0, t)) * smoothstep(5200.0, 1100.0, far) * (1.0 + 0.03 * sin(t * 7.3))
	for q: Array in _puffs:
		var a := t - float(q[4])
		var mesh: MeshInstance3D = q[0]
		mesh.visible = a > 0.0
		if a <= 0.0:
			continue
		var g := (1.0 - exp(-a * 0.24))
		var s := (30.0 + 78.0 * g) * float(q[3])
		mesh.position = yard.pad + Vector3(float(q[2]) * (34.0 + 190.0 * g), s * 0.52 - 6.0, 24.0 + float(q[5]))
		mesh.scale = Vector3(s * 1.25, s * 0.86, 1.0)
		mesh.rotation.y = atan2(cam.global_position.x - mesh.position.x, cam.global_position.z - mesh.position.z)
		(q[1] as ShaderMaterial).set_shader_parameter("age", a)
		(q[1] as ShaderMaterial).set_shader_parameter("fire", lit * exp(-maxf(0.0, p.y - 60.0) * 0.0042))
