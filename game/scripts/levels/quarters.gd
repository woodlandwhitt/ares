class_name Quarters
extends Node3D
## The crew quarters of the Providence: the set, and everything in it that moves.

const WHERE := {"suits": Rect2(1, -6.6, 7, 6), "galley": Rect2(9.5, -7, 7.5, 6.4), "bunks": Rect2(8, 3, 8, 6), "radio": Rect2(24.4, -1.3, 4.6, 5), "hall": Rect2(0, 0, 24, 2.4)}

var data: Dictionary = Game.read_json("res://data/quarters.json")
var set_: Baked
var env: Environment
var fan: Node3D
var fan_speed := 14.0
var fan_wall: StaticBody3D
var weak := {}                            # id -> {node, body, gone}
var doors := {}                           # room -> {shut, cut, body}
var levers := {}                          # room -> the handle that turns
var beds := {}
var outer: Node3D
var outside: Node3D
var tapes := {}
var power := 0.0
var want := 0.0
var dim := 1.0                            # turned down while the dust is up
var _t := 0.0
var _dim := 1.0

func _ready() -> void:
	set_ = Baked.new()
	add_child(set_)
	set_.setup("quarters", 1.0, Color(0.88, 0.95, 1.0), 5.5, Baked.WRECK, 13.0)
	for id: String in set_.parts:
		if id.begins_with("pr_strip_light_"):
			Props.light_tray(self, set_.parts[id], 2.8)
	set_.apart = true
	set_.lights("quarters", 0.19, 4.2, false, 9.0)
	_air()
	_solids()
	_doors()
	_moving()
	_latches()
	_prints()
	_outside()
	set_power(0.0)

func _air() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.010, 0.017)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.56, 0.7)
	env.ambient_light_energy = 0.12
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.3
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.026, 0.026, 0.032)
	env.fog_density = 0.035
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.06
	we.environment = env
	add_child(we)

func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	add_child(b)
	b.position = at
	return b

func _solids() -> void:
	# one body, many boxes: a phone would rather have it that way
	var b := StaticBody3D.new()
	add_child(b)
	for s: Array in data.solids:
		var c := CollisionShape3D.new()
		var q := BoxShape3D.new()
		q.size = Vector3(s[3], s[4], s[5])
		c.shape = q
		c.position = Vector3(s[0], s[1], s[2])
		b.add_child(c)

func _pivot(part: String, at: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	(set_.parts[part] as Node3D).reparent(n, true)
	return n

func _doors() -> void:
	for k: String in ["suits", "galley", "bunks", "radio"]:
		var d: Array = data.doors[k]
		var at := Vector3(d[1], 1.05, d[2]) if d[0] == "x" else Vector3(d[2], 1.05, d[1])
		doors[k] = {"shut": set_.parts["vx_door_" + k], "cut": set_.parts["vx_cut_" + k], "body": _box(at, Vector3(1.1, 2.1, 0.4) if d[0] == "x" else Vector3(0.4, 2.1, 1.1)), "at": at}
		doors[k].cut.visible = false

func open(k: String) -> void:
	var d: Dictionary = doors[k]
	if k == "bunks":                          # and somebody had to put a shoulder to it
		beds.a.position.x = 9.55
		beds.a.rotation.y = 0.05
		beds.b.position.x = 14.2
	d.shut.visible = false
	d.cut.visible = true
	if d.body:
		d.body.queue_free()
		d.body = null

func _plain(c: Color, rough := 0.6, metal := 0.0, tex := "") -> StandardMaterial3D:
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

func _cube(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

func _rod(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 1
	return c

func _moving() -> void:
	var f: Array = data.fan
	fan = _pivot("vx_fan", Vector3(f[0] + 0.5, 3.475, f[1] + 0.5))
	fan_wall = _box(fan.position, Vector3(0.2, 0.95, 1.0))
	for k: String in data.weak:
		var c: Array = data.weak[k]
		weak[k] = {"node": _pivot("vx_weak_" + k, Vector3(c[0] + 0.5, 3.0, c[1] + 0.5)), "body": _box(Vector3(c[0] + 0.5, 2.9, c[1] + 0.5), Vector3(1, 0.2, 1)), "gone": false, "at": Vector3(c[0] + 0.5, 3.0, c[1] + 0.5)}
	for k: String in data.beds:
		var b: Array = data.beds[k]
		var n := _pivot("vx_bed_" + k, Vector3(b[0], 0, b[1]))
		var sb := StaticBody3D.new()
		n.add_child(sb)
		for q: Array in [[Vector3(0, 0.43, 0), Vector3(2, 0.26, 0.9)], [Vector3(0, 1.39, 0), Vector3(2, 0.26, 0.9)], [Vector3(-0.97, 0.85, 0), Vector3(0.06, 1.7, 0.9)], [Vector3(0.97, 0.85, 0), Vector3(0.06, 1.7, 0.9)]]:
			var c := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = q[1]
			c.shape = bs
			c.position = q[0]
			sb.add_child(c)
		beds[k] = n
	outer = Node3D.new()
	add_child(outer)
	outer.position = Vector3(-0.16, 1.1, 1.2)
	var steel := _plain(Color(0.30, 0.27, 0.23), 0.65, 0.3)
	steel.normal_enabled = true
	_part(outer, _cube(Vector3(0.18, 2.24, 1.56)), steel)
	for i in 3:
		_part(outer, _cube(Vector3(0.05, 0.10, 1.4)), _plain(Color(0.42, 0.13, 0.07), 0.6), Vector3(0.10, -0.7 + i * 0.7, 0))
	outer.set_meta("body", _box(Vector3(-0.16, 1.1, 1.2), Vector3(0.3, 2.3, 1.6)))

func jam_fan() -> void:
	create_tween().tween_property(self, "fan_speed", 0.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if fan_wall:
		fan_wall.queue_free()
		fan_wall = null

func drop_panel(k: String, now := false) -> void:
	var w: Dictionary = weak[k]
	if w.gone:
		return
	w.gone = true
	w.body.queue_free()
	if now:
		w.node.visible = false
		return
	var t := create_tween().set_parallel()
	t.tween_property(w.node, "position:y", 1.7, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(w.node, "rotation:z", 1.3, 0.55)
	t.chain().tween_property(w.node, "visible", false, 0.01)

func open_outer(secs := 4.0) -> void:
	if outer.has_meta("body"):
		(outer.get_meta("body") as Node).queue_free()
		outer.remove_meta("body")
	create_tween().tween_property(outer, "position:y", 3.3, secs).set_trans(Tween.TRANS_SINE)

## Three handles, each a bit higher than anyone needed.
func _latches() -> void:
	for k: String in data.latches:
		var l: Array = data.latches[k]
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(l[0], l[1], l[2])
		n.rotation.y = deg_to_rad(l[3])
		_part(n, _cube(Vector3(0.34, 0.52, 0.10)), _plain(Color(0.36, 0.33, 0.28), 0.6, 0.3))
		_part(n, _cube(Vector3(0.28, 0.07, 0.112)), _plain(Color(0.62, 0.42, 0.10), 0.6), Vector3(0, 0.20, 0))
		var a := Node3D.new()
		n.add_child(a)
		a.position = Vector3(0, -0.02, 0.07)
		var red := _plain(Color(0.55, 0.08, 0.04), 0.4)
		_part(a, _rod(0.035, 0.05), _plain(Color(0.5, 0.5, 0.48), 0.4, 0.8), Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
		_part(a, _cube(Vector3(0.045, 0.30, 0.025)), red, Vector3(0, 0.15, 0.02))
		_part(a, _rod(0.020, 0.19), red, Vector3(0, 0.30, 0.06), Vector3(PI * 0.5, 0, 0))
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.55, 0.2)
		o.omni_range = 1.6
		o.light_energy = 0.7
		o.position = Vector3(0, 0.45, 0.3)
		n.add_child(o)
		levers[k] = {"node": n, "arm": a, "light": o, "done": false}

func pull(k: String, now := false) -> void:
	var l: Dictionary = levers[k]
	l.done = true
	l.light.light_color = Color(0.35, 1.0, 0.55)
	if now:
		l.arm.rotation.z = PI
	else:
		create_tween().tween_property(l.arm, "rotation:z", PI, 0.85).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

## Paper, paint and tape. `uv` picks one picture out of a sheet: [columns, rows, which].
func _paper(n: String, at: Vector3, size: Vector2, turn: Vector3, uv := [1, 1, 0], glow := 0.05) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	var t: Texture2D = load("res://textures/print_%s.png" % n)
	m.albedo_texture = t
	m.roughness = 0.95
	m.emission_enabled = true
	m.emission_texture = t
	m.emission_energy_multiplier = glow
	if n in ["dont", "isnt", "days", "drag"]:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = false
	else:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.uv1_scale = Vector3(1.0 / uv[0], 1.0 / uv[1], 1)
	m.uv1_offset = Vector3(float(uv[2] % int(uv[0])) / uv[0], float(uv[2] / int(uv[0])) / uv[1], 0)
	var q := QuadMesh.new()
	q.size = size
	var p := _part(self, q, m, at, turn)
	p.visibility_range_end = 11.0
	return p

func _prints() -> void:
	var up := Vector3(-PI * 0.5, 0, 0)
	for i in 6:
		_paper("names", Vector3(float(data.racks[i]), 2.02, -5.7235), Vector2(0.62, 0.104), Vector3.ZERO, [1, 6, i], 0.04)
	# the galley: they wrote everything down
	var notes := [[Vector3(12.55, 1.80, -6.5985), Vector3(0, 0, 0.05), 0], [Vector3(12.88, 1.68, -6.5985), Vector3(0, 0, -0.08), 1], [Vector3(13.42, 1.78, -6.5985), Vector3(0, 0, 0.04), 2], [Vector3(16.35, 1.45, -6.1935), Vector3(0, 0, -0.05), 3], [Vector3(16.62, 1.25, -6.1935), Vector3(0, 0, 0.07), 5],
		[Vector3(12.2, 0.792, -3.45), up + Vector3(0, 0.5, 0), 4], [Vector3(13.75, 0.792, -4.05), up + Vector3(0, 2.7, 0), 6], [Vector3(12.45, 0.792, -4.1), up + Vector3(0, 3.0, 0), 1], [Vector3(13.4, 0.792, -3.3), up + Vector3(0, -0.2, 0), 7], [Vector3(11.0, 0.932, -6.5), up + Vector3(0, 0.3, 0), 2]]
	for n: Array in notes:
		_paper("notes", n[0], Vector2(0.17, 0.17), n[1], [4, 2, n[2]], 0.03)
	_paper("page40", Vector3(14.75, 1.42, -0.612), Vector2(0.34, 0.34), Vector3(0, PI, 0), [1, 1, 0], 0.05)
	_paper("dont", Vector3(12.2, 2.20, 8.985), Vector2(3.3, 0.72), Vector3(0, PI, 0))
	_paper("isnt", Vector3(15.985, 1.62, 6.9), Vector2(1.7, 0.62), Vector3(0, -PI * 0.5, 0.05))
	_paper("days", Vector3(8.015, 1.35, 7.9), Vector2(0.9, 0.45), Vector3(0, PI * 0.5, 0))
	_paper("drag", Vector3(4.5, 0.012, -2.7), Vector2(1.5, 4.6), up)
	# tape, over anything that could speak
	var tape := _plain(Color(0.42, 0.40, 0.36), 0.5)
	for a: Array in [[Vector3(10.4, 1.10, -6.50), 0.5], [Vector3(10.4, 1.05, -6.49), -0.6], [Vector3(10.9, 2.17, -6.745), 0.2], [Vector3(10.9, 2.23, -6.744), -0.3], [Vector3(14.6, 2.25, -6.93), 0.6], [Vector3(14.6, 2.25, -6.92), -0.6]]:
		_part(self, _cube(Vector3(0.42, 0.045, 0.006)), tape, a[0], Vector3(0, 0, a[1]))
	_part(self, _cube(Vector3(0.30, 0.30, 0.10)), _plain(Color(0.3, 0.29, 0.26), 0.7, 0.2), Vector3(14.6, 2.25, -6.98))

## What you can see of Mars from the front door. You can look; the way on is inside.
func _outside() -> void:
	outside = Node3D.new()
	add_child(outside)
	var lie := func(x: float, z: float) -> float:
		var d := Vector2(x + 0.6, z - 1.2).length()
		return -0.13 + smoothstep(3.0, 22.0, d) * 2.1 + (sin(x * 0.9 + z * 0.5) * 0.05 + sin(z * 1.3 - x * 0.4) * 0.04) * smoothstep(1.5, 5.0, d)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 40
	for j in N + 1:
		for i in N + 1:
			var x := -0.45 - pow(float(i) / N, 1.7) * 44.0
			var z := 1.2 + signf(j - N * 0.5) * pow(absf(j - N * 0.5) / (N * 0.5), 1.5) * 34.0
			st.set_color(Color(0.0, 0.30, 1.0, 0.0))
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, lie.call(x, z), z))
	for j in N:
		for i in N:
			var k := j * (N + 1) + i
			for q: int in [k, k + N + 1, k + 1, k + 1, k + N + 1, k + N + 2]:
				st.add_index(q)
	st.generate_normals()
	var g := ShaderMaterial.new()
	g.shader = load("res://shaders/ground.gdshader")
	for k in ["dust", "ripple", "gravel", "strata"]:
		g.set_shader_parameter(k, load("res://textures/g_%s.png" % k))
	g.set_shader_parameter("macro", load("res://textures/macro.png"))
	_part(outside, st.commit(), g)
	for a: Array in [["boulder_a", -4.4, -1.9, 0.9, 0.5], ["boulder_b", -6.3, 3.9, 1.1, 2.0], ["rock_b", -3.1, 3.3, 0.7, 1.0], ["boulder_d", -10.5, 0.6, 1.5, 0.3], ["rock_a", -3.6, -0.3, 0.45, 2.2], ["boulder_a", -13.0, -6.0, 2.2, 4.0], ["boulder_b", -14.0, 7.0, 2.4, 1.1]]:
		var i := _part(outside, Props.mesh(a[0]), Props.rock_material(a[0]), Vector3(a[1], lie.call(a[1], a[2]) - 0.12 * a[3], a[2]), Vector3(0, a[4], 0))
		i.scale = Vector3.ONE * float(a[3])
	var dome := SphereMesh.new()
	dome.radius = 90.0
	dome.height = 180.0
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.34, 0.47, 0.5])
	gr.colors = PackedColorArray([Color(0.010, 0.013, 0.024), Color(0.030, 0.030, 0.042), Color(0.145, 0.092, 0.072), Color(0.20, 0.118, 0.082)])
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 256
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.cull_mode = BaseMaterial3D.CULL_FRONT
	dm.disable_fog = true
	dm.albedo_texture = gt
	_part(outside, dome, dm)
	var l := SpotLight3D.new()                   # the lamp over the door
	l.light_color = Color(1.0, 0.80, 0.56)
	l.light_energy = 3.2
	l.shadow_enabled = true
	l.shadow_bias = 0.05
	l.spot_range = 17.0
	l.spot_angle = 58.0
	l.position = Vector3(-0.5, 2.5, 1.2)
	l.rotation = Vector3(-0.62, PI * 0.5, 0)
	outside.add_child(l)
	_box(Vector3(-0.42, 1.6, 1.2), Vector3(0.30, 4.0, 3.0))
	outside.visible = false

func room_at(p: Vector3) -> String:
	for k: String in WHERE:
		if (WHERE[k] as Rect2).has_point(Vector2(p.x, p.z)) and p.y < 2.7:
			return k
	return ""

func set_power(v: float) -> void:
	power = v
	want = v
	set_.parts.vx_lamps.visible = v > 0.0

func _process(dt: float) -> void:
	_t += dt
	if fan_speed > 0.01:
		fan.rotate_x(fan_speed * dt)
	power = move_toward(power, want, dt * 0.8)
	_dim = move_toward(_dim, dim, dt * 0.5)
	var f := 1.0 - 0.10 * float(randf() > 0.965)
	set_.set_power(power * _dim, f * lerpf(0.35, 1.0, _dim))
	env.ambient_light_energy = lerpf(0.12, 0.26, power * _dim)
