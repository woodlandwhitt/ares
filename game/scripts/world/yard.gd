class_name Yard
extends Node3D
## A backyard, some time in the nineteen fifties. The house is at +z with its lights on, the fence is at -z, and past the
## fence there's a town, and past the town there's a place where, officially, nothing's going on.

const FENCE := -8.0
const SIDE := 9.0
const PAINTS := ["cfd8c9", "f1ece0", "4b4540", "1c1a19", "b5452a", "2f7f7a", "b88a3e", "8a4634", "94714c", "e9c88c", "9a948a", "4f6b4a", "ebc868", "8a8f92", "5a3c26", "bcd3d6"]
const DEN := -1.83
const OAK := Vector3(-6.0, 0, -3.4)
const LAMP := Vector3(-0.22, 2.12, 6.72)

var house: Baked
var env: Environment
var sky: ShaderMaterial
var porch: OmniLight3D
var dusk: DirectionalLight3D
var fire: DirectionalLight3D
var data: Dictionary
var swing: Node3D
var pad := Vector3.ZERO
var fire_at := Vector3(60, 0, -700)
var heat := 0.0                            # how much light it's giving, 0 to 1 and a bit
var wave := -99.0
var gale := 0.0
var cub: Node3D
var _parts := {}
var _paint: ShaderMaterial
var _grass: ShaderMaterial
var _leaf: ShaderMaterial
var _wash: Array[ShaderMaterial] = []
var _panes: StandardMaterial3D
var _flies: GPUParticles3D
var _moths: Array[Node3D] = []
var _t := 0.0
var _swing := Vector2(0.02, 0.0)
var _swing_v := Vector2.ZERO
var _beacon: MeshInstance3D
var _dim := 1.0
var blown := 0.0                           # the lights in the house don't like it either

func setup() -> void:
	data = Game.read_json("res://data/yard.json")
	pad = Vector3(data.pad[0], data.pad[1], data.pad[2])
	fire_at = pad
	var s := (load("res://models/yard_bits.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		_parts[String(m.name)] = m.mesh
	s.free()
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://shaders/paint.gdshader")
	_paint.set_shader_parameter("wood", load("res://textures/g_wood.png"))
	_paint.set_shader_parameter("macro", load("res://textures/macro.png"))
	_light()
	_house()
	_ground()
	_fence()
	_tree()
	_line()
	_things()
	_town()
	_insects()

func part(n: String, at: Vector3, yaw := 0.0, mat: Material = null, far := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _parts[n]
	m.material_override = mat if mat else _paint
	m.position = at
	m.rotation.y = yaw
	m.visibility_range_end = far
	add_child(m)
	return m

func solid(at: Vector3, size: Vector3, yaw := 0.0) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	add_child(b)
	b.position = at
	b.rotation.y = yaw

func post(at: Vector3, r: float, h: float) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	c.shape = s
	b.add_child(c)
	add_child(b)
	b.position = at + Vector3.UP * h * 0.5

# ---- light ------------------------------------------------------------------------------------------------------------

func _light() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	sky = ShaderMaterial.new()
	sky.shader = load("res://shaders/sky_yard.gdshader")
	sky.set_shader_parameter("macro", load("res://textures/macro.png"))
	var sk := Sky.new()
	sk.sky_material = sky
	sk.radiance_size = Sky.RADIANCE_SIZE_64
	sk.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY
	env.sky = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.43, 0.66)
	env.ambient_light_energy = 0.36
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.45
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.105, 0.098, 0.135)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.10
	we.environment = env
	add_child(we)
	dusk = DirectionalLight3D.new()                      # what's left in the west
	dusk.light_color = Color(0.62, 0.56, 0.72)
	dusk.light_energy = 0.20
	dusk.shadow_enabled = false
	add_child(dusk)
	dusk.look_at_from_position(Vector3(12, 9, -14), Vector3.ZERO)
	fire = DirectionalLight3D.new()
	fire.light_color = Color(1.0, 0.56, 0.26)
	fire.light_energy = 0.0
	fire.light_specular = 1.7                            # and it lights the house as well
	fire.shadow_enabled = true
	fire.shadow_bias = 0.03
	fire.shadow_normal_bias = 1.2
	fire.shadow_blur = 1.4
	fire.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	fire.directional_shadow_max_distance = 26.0
	fire.visible = false
	add_child(fire)
	porch = OmniLight3D.new()
	porch.light_color = Color(1.0, 0.72, 0.40)
	porch.light_energy = 2.3
	porch.omni_range = 11.0
	porch.omni_attenuation = 1.25
	porch.light_specular = 0.4
	porch.shadow_enabled = true
	porch.shadow_bias = 0.05
	porch.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	porch.light_cull_mask = 0xFFFFD                      # the house has had its share worked out already
	add_child(porch)
	porch.position = LAMP + Vector3(0.0, 0.0, -0.35)
	# the kitchen window, lying on the grass
	var k := SpotLight3D.new()
	k.light_color = Color(1.0, 0.80, 0.50)
	k.light_energy = 1.7
	k.spot_range = 9.0
	k.spot_angle = 34.0
	k.spot_angle_attenuation = 0.5
	k.light_specular = 0.2
	k.light_cull_mask = 0xFFFFD
	add_child(k)
	k.look_at_from_position(Vector3(3.05, 2.1, 7.1), Vector3(3.2, 0.0, 2.6))
	_warm.append([k, 1.7])
	_warm.append([porch, 2.3])

var _warm: Array = []

# ---- what's here ------------------------------------------------------------------------------------------------------

func _house() -> void:
	house = Baked.new()
	add_child(house)
	house.setup("yard", 0.12, Color(1, 0.9, 0.78), 1.75, PAINTS)
	for m: MeshInstance3D in house.parts.values():
		m.layers = 2
	# glass, and the screen in the screen door
	_panes = StandardMaterial3D.new()
	_panes.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_panes.albedo_color = Color(0.55, 0.62, 0.75, 0.10)
	_panes.roughness = 0.08
	_panes.metallic_specular = 0.8
	for w: Array in [[3.05, 1.75, 1.7, 1.1], [-5.05, 1.775, 1.3, 1.05]]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(w[2], w[3])
		q.mesh = qm
		q.material_override = _panes
		q.position = Vector3(w[0], w[1], 6.985)
		q.rotation.y = PI
		add_child(q)
	# half a curtain on each side, with the light coming through it
	for w: Array in [[2.2, 3.9, 1.2, 2.3, Color(1.0, 0.66, 0.26), 1.15], [-5.7, -4.4, 1.25, 2.3, Color(0.30, 0.42, 0.66), 0.30]]:
		for s in [0, 1]:
			var c := MeshInstance3D.new()
			var cm := QuadMesh.new()
			cm.size = Vector2((float(w[1]) - float(w[0])) * 0.30, float(w[3]) - float(w[2]))
			c.mesh = cm
			var ct := ShaderMaterial.new()
			ct.shader = load("res://shaders/curtain.gdshader")
			ct.set_shader_parameter("color", w[4])
			ct.set_shader_parameter("glow", w[5])
			ct.set_shader_parameter("flip", float(s))
			c.material_override = ct
			_curtains.append(ct)
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.position = Vector3((float(w[0]) + cm.size.x * 0.5) if s == 0 else (float(w[1]) - cm.size.x * 0.5), (float(w[2]) + float(w[3])) * 0.5, 7.05)
			c.rotation.y = PI
			add_child(c)
	var mesh := MeshInstance3D.new()
	var mq := QuadMesh.new()
	mq.size = Vector2(0.80, 1.90)
	mesh.mesh = mq
	var mm := StandardMaterial3D.new()
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(0.03, 0.035, 0.04, 0.42)
	mm.roughness = 0.6
	mesh.material_override = mm
	mesh.position = Vector3(-1.05, 1.47, 6.99)
	mesh.rotation.y = PI
	add_child(mesh)
	# the bulb
	var b := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.034
	bs.height = 0.078
	b.mesh = bs
	_bulb = StandardMaterial3D.new()
	_bulb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bulb.albedo_color = Color(1.0, 0.80, 0.48) * 5.0
	b.material_override = _bulb
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.position = Vector3(-0.22, 2.115, 6.80)
	add_child(b)
	var h := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.7, 1.7)
	h.mesh = hq
	_halo = ShaderMaterial.new()
	_halo.shader = load("res://shaders/lamp.gdshader")
	_halo.set_shader_parameter("tint", Color(0.55, 0.36, 0.18))
	h.material_override = _halo
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(h)
	# what you can't walk through
	solid(Vector3(0, 1.5, 7.6), Vector3(18.0, 3.2, 1.2))
	solid(Vector3(-0.9, 0.225, 6.0), Vector3(5.2, 0.45, 2.02))
	solid(Vector3(-1.05, 0.15, 4.80), Vector3(1.7, 0.30, 0.42))
	solid(Vector3(-1.05, 0.075, 4.50), Vector3(1.7, 0.15, 0.42))
	for x: float in [-3.42, -1.98, -0.12, 1.62]:
		solid(Vector3(x, 1.6, 5.10), Vector3(0.13, 2.4, 0.13))
	for r: Array in [[-2.70, 1.34], [0.75, 1.62]]:
		solid(Vector3(r[0], 0.92, 5.10), Vector3(r[1], 0.95, 0.09))
	for x: float in [-3.42, 1.62]:
		solid(Vector3(x, 0.92, 6.05), Vector3(0.09, 0.95, 1.9))

var _bulb: StandardMaterial3D
var _curtains: Array[ShaderMaterial] = []
var _halo: ShaderMaterial

func _ground() -> void:
	var g := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(26, 26)
	p.subdivide_width = 12
	p.subdivide_depth = 12
	g.mesh = p
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lawn.gdshader")
	m.set_shader_parameter("turf", load("res://textures/turf.jpg"))
	m.set_shader_parameter("turf_n", load("res://textures/turf_n.jpg"))
	m.set_shader_parameter("macro", load("res://textures/macro.png"))
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	solid(Vector3(0, -0.5, 0), Vector3(40, 1.0, 40))
	_grass = ShaderMaterial.new()
	_grass.shader = load("res://shaders/grass.gdshader")
	var r := RandomNumberGenerator.new()
	r.seed = 6
	var kinds := [_tuft(r, 0.090, 11), _tuft(r, 0.130, 10), _tuft(r, 0.062, 13)]
	# in squares, so that what's behind you isn't drawn
	for gx in 5:
		for gz in 4:
			var o := Vector2(-SIDE + gx * 3.6, FENCE + gz * 3.8)
			var lists := [[], [], []]
			for i in 430:
				var x := o.x + r.randf() * 3.6
				var z := o.y + r.randf() * 3.8
				if z > 6.85 or (x > -3.6 and x < 1.8 and z > 4.9) or (x > -2.0 and x < -0.1 and z > 4.2) or Vector2(x - OAK.x, z - OAK.z).length() < 0.42:
					continue
				var edge := minf(minf(SIDE - absf(x), z - FENCE), 9.0)
				var k := 1 if edge < 0.32 or r.randf() < 0.16 else (2 if r.randf() < 0.34 else 0)
				var s := r.randf_range(0.78, 1.18) * (1.7 if edge < 0.20 else 1.0)
				lists[k].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1.15, s, 1.15)), Vector3(x, -0.004, z)))
			for k in 3:
				if not lists[k].is_empty():
					var t: Array[Transform3D] = []
					t.assign(lists[k])
					var mi := Props.many(self, kinds[k], _grass, t, 24.0, false)
					mi.visibility_range_end_margin = 1.0

## A handful of blades, each one bent its own way.
func _tuft(r: RandomNumberGenerator, h: float, n: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for b in n:
		var a := r.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.115)
		var out := Vector3(cos(a + r.randf_range(-0.8, 0.8)), 0, sin(a + r.randf_range(-0.8, 0.8)))
		var side := out.cross(Vector3.UP).normalized() * r.randf_range(0.0036, 0.0066)
		var hh := h * r.randf_range(0.62, 1.2)
		var bend := r.randf_range(0.10, 0.55) * hh
		var i0 := v.size()
		for k in 3:
			var t := k / 3.0
			var c := at + Vector3.UP * hh * t + out * bend * t * t
			for s in [-1.0, 1.0]:
				v.append(c + side * s * (1.0 - t * 0.55))
				nn.append(out)
				uv.append(Vector2(0.5 + 0.5 * s, t))
		v.append(at + Vector3.UP * hh * 0.97 + out * bend)
		nn.append(out)
		uv.append(Vector2(0.5, 1.0))
		ix.append_array([i0, i0 + 1, i0 + 2, i0 + 1, i0 + 3, i0 + 2, i0 + 2, i0 + 3, i0 + 4, i0 + 3, i0 + 5, i0 + 4, i0 + 4, i0 + 5, i0 + 6])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _fence() -> void:
	var pk: Array[Transform3D] = []
	var rl: Array[Transform3D] = []
	var ps: Array[Transform3D] = []
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for run: Array in [[Vector3(-SIDE, 0, FENCE), Vector3(SIDE, 0, FENCE)], [Vector3(-SIDE, 0, 7.0), Vector3(-SIDE, 0, FENCE)], [Vector3(SIDE, 0, FENCE), Vector3(SIDE, 0, 7.0)]]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var l := a.distance_to(b)
		var d := (b - a) / l
		var yaw := atan2(-d.z, d.x)
		var n := int(l / 0.137)
		for i in n:
			if r.randf() < 0.012:
				continue                                     # one or two have gone missing
			pk.append(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, r.randf_range(-0.022, 0.022)), a + d * (i + 0.5) * l / n + Vector3(0, r.randf_range(0.025, 0.045), 0) + d.cross(Vector3.UP) * 0.03))
		var bays := int(round(l / 2.2))
		for i in bays + 1:
			ps.append(Transform3D(Basis(Vector3.UP, yaw), a + d * l * i / bays))
		for i in bays:
			for y: float in [0.27, 0.76]:
				rl.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(l / bays, 1, 1)), a + d * l * (i + 0.5) / bays + Vector3.UP * y))
		solid((a + b) * 0.5 + Vector3.UP * 1.5, Vector3(l + 0.2, 3.0, 0.14), yaw)
	Props.many(self, _parts.picket, _paint, pk, 60.0)
	Props.many(self, _parts.rail, _paint, rl, 60.0)
	Props.many(self, _parts.post, _paint, ps, 60.0)
	for x: float in [-1.0, 1.0]:                            # from the fence to the corner of the house
		solid(Vector3(x * 8.6, 1.5, 7.0), Vector3(1.0, 3.0, 0.3))

func _tree() -> void:
	part("oak", OAK)
	post(OAK, 0.32, 3.0)
	_leaf = ShaderMaterial.new()
	_leaf.shader = load("res://shaders/leaf.gdshader")
	_leaf.set_shader_parameter("leaf", load("res://textures/leaf_oak.png"))
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var t: Array[Transform3D] = []
	for l: Array in data.leaves:
		t.append(Transform3D((Basis(Vector3.UP, l[4]) * Basis(Vector3.RIGHT, l[5])).scaled(Vector3.ONE * float(l[3])), OAK + Vector3(l[0], l[1], l[2])))
	Props.many(self, q, _leaf, t, 80.0)
	# a tire on a rope: every yard had one
	swing = Node3D.new()
	add_child(swing)
	swing.position = OAK + Vector3(data.swing[0], data.swing[1], data.swing[2])
	var rope := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.013
	c.bottom_radius = 0.013
	c.height = 1.98
	c.radial_segments = 6
	c.rings = 1
	rope.mesh = c
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.55, 0.45, 0.30)
	rm.roughness = 1.0
	rope.material_override = rm
	rope.position.y = -0.99
	swing.add_child(rope)
	var ty := Props.put(swing, "tyre", Vector3(0, -2.28, 0), 0.5, 1.02, 60.0)
	ty.name = "Tyre"

func _line() -> void:
	var a := Vector3(3.6, 0, -4.6)
	var b := Vector3(8.0, 0, -4.2)
	for p: Vector3 in [a, b]:
		part("line_post", p)
		post(p, 0.07, 2.2)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.62, 0.60, 0.55)
	rm.roughness = 1.0
	for z: float in [-0.45, 0.0, 0.45]:
		var last := Vector3.ZERO
		for i in 13:
			var t := i / 12.0
			var p := a.lerp(b, t) + Vector3(0, 2.05 - 0.14 * 4.0 * t * (1.0 - t), z)
			if i:
				var s := MeshInstance3D.new()
				var c := CylinderMesh.new()
				c.top_radius = 0.0045
				c.bottom_radius = 0.0045
				c.height = p.distance_to(last)
				c.radial_segments = 4
				c.rings = 0
				s.mesh = c
				s.material_override = rm
				s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(s)
				s.position = (p + last) * 0.5
				s.quaternion = Quaternion(Vector3.UP, (p - last).normalized())
			last = p
	# two sheets and somebody's best tablecloth
	for w: Array in [[0.27, 0.0, 1.75, 1.45, Color(0.88, 0.87, 0.82), 0.0], [0.74, 0.0, 1.55, 1.38, Color(0.80, 0.84, 0.88), 0.0], [0.47, -0.45, 1.15, 0.95, Color(0.90, 0.86, 0.76), 1.0]]:
		var m := MeshInstance3D.new()
		var g := PlaneMesh.new()
		g.size = Vector2(w[2], w[3])
		g.subdivide_width = 14
		g.subdivide_depth = 10
		g.orientation = PlaneMesh.FACE_Z
		m.mesh = g
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/wash.gdshader")
		sm.set_shader_parameter("color", w[4])
		sm.set_shader_parameter("stripes", w[5])
		m.material_override = sm
		_wash.append(sm)
		add_child(m)
		var t: float = w[0]
		m.position = a.lerp(b, t) + Vector3(0, 2.05 - 0.14 * 4.0 * t * (1.0 - t) - float(w[3]) * 0.5 + 0.01, w[1])
		m.rotation.y = -0.09
		m.extra_cull_margin = 0.6

func _things() -> void:
	# his house
	part("lion_house", Vector3(6.3, 0, 1.7), DEN)
	solid(Vector3(6.3, 0.6, 1.7), Vector3(1.36, 1.2, 1.66), DEN)
	var sg := Label3D.new()
	sg.text = "ARES"
	sg.font = load("res://fonts/title.ttf")
	sg.font_size = 64
	sg.pixel_size = 0.0021
	sg.modulate = Color(0.16, 0.10, 0.07)
	sg.outline_size = 0
	sg.shaded = true
	sg.double_sided = false
	add_child(sg)
	var ln := Basis(Vector3.UP, DEN)
	sg.position = Vector3(6.3, 0, 1.7) + ln * Vector3(0, 0.86, 0.835)
	sg.rotation.y = DEN
	Fit.label(sg, 0.52)
	# what gets left out on a lawn
	Props.put(self, "gnome", Vector3(-7.9, 0, 3.2), 1.9, 0.80, 40.0)
	post(Vector3(-7.9, 0, 3.2), 0.11, 0.5)
	Props.put(self, "can", Vector3(2.15, 0, 6.25), 2.4, 1.6, 40.0)
	post(Vector3(2.15, 0, 6.25), 0.16, 0.3)
	Props.put(self, "trash", Vector3(7.4, 0, 6.2), 0.6, 0.92, 40.0)
	post(Vector3(7.4, 0, 6.2), 0.30, 0.95)
	Props.put(self, "basket", Vector3(4.9, 0, -3.4), 0.4, 1.35, 40.0)
	post(Vector3(4.9, 0, -3.4), 0.24, 0.16)
	Props.put(self, "sprinkler", Vector3(-3.1, 0, -5.3), 0.9, 1.1, 40.0)
	Props.put(self, "bucket", Vector3(-7.7, 0, -5.9), 0.2, 0.95, 40.0)
	post(Vector3(-7.7, 0, -5.9), 0.18, 0.34)
	for q: Array in [["bush", Vector3(-7.2, 0, 6.1), 0.3, 0.72], ["bush", Vector3(5.6, 0, 6.2), 2.1, 0.62], ["bush", Vector3(-4.6, 0, 6.3), 4.1, 0.55], ["bush", Vector3(8.0, 0, -6.9), 1.0, 0.80], ["bush", Vector3(-8.1, 0, -7.0), 5.0, 0.7]]:
		var b := Props.put(self, q[0], q[1], q[2], q[3], 50.0)
		for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			_dim_leaves(m)
		post(q[1], 0.42 * float(q[3]) / 0.7, 0.9)

func _dim_leaves(m: MeshInstance3D) -> void:
	for i in m.mesh.get_surface_count():
		var s := m.mesh.surface_get_material(i) as StandardMaterial3D
		if s and not s.has_meta("yard"):
			s.set_meta("yard", true)
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			s.alpha_scissor_threshold = 0.4

func _town() -> void:
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.roughness = 1.0
	fm.metallic_specular = 0.1
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var f := part("far", Vector3.ZERO, 0.0, fm)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.albedo_color = Color(1.0, 0.70, 0.36) * 1.5
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(1.15, 1.0)
	var t: Array[Transform3D] = []
	for w: Array in data.windows:
		t.append(Transform3D(Basis(Vector3.UP, w[3]), Vector3(w[0], w[1], w[2])))
	Props.many(self, q, wm, t, 400.0, false)
	var hq := QuadMesh.new()
	hq.size = Vector2.ONE
	var h: Array[Transform3D] = []
	for l: Array in data.hedge:
		h.append(Transform3D((Basis(Vector3.UP, l[4]) * Basis(Vector3.RIGHT, l[5])).scaled(Vector3.ONE * float(l[3])), Vector3(l[0], l[1], l[2])))
	Props.many(self, hq, _leaf, h, 120.0, false)
	_beacon = MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(26, 26)
	_beacon.mesh = bq
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/lamp.gdshader")
	bm.set_shader_parameter("tint", Color(1.0, 0.10, 0.05))
	bm.set_shader_parameter("reach", 900.0)
	_beacon.material_override = bm
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beacon)
	_beacon.position = Vector3(data.beacon[0], data.beacon[1], data.beacon[2])

func _insects() -> void:
	_flies = GPUParticles3D.new()
	_flies.amount = 26
	_flies.lifetime = 7.0
	_flies.preprocess = 6.0
	_flies.visibility_aabb = AABB(Vector3(-10, 0, -9), Vector3(20, 4, 16))
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(8.4, 0.6, 5.6)
	p.gravity = Vector3(0, 0.02, 0)
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.22
	p.spread = 180.0
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.35
	p.turbulence_noise_scale = 1.2
	p.turbulence_influence_min = 0.05
	p.turbulence_influence_max = 0.12
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.10, 0.20, 0.42, 0.52, 0.62, 0.84, 0.93, 1.0])       # on, and off, and on again
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	p.color_ramp = gt
	_flies.process_material = p
	var q := QuadMesh.new()
	q.size = Vector2(0.055, 0.055)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://textures/soft.png")
	m.albedo_color = Color(1.7, 2.1, 0.55)
	q.material = m
	_flies.draw_pass_1 = q
	_flies.position = Vector3(0, 0.75, -1.6)
	_flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flies)
	# the light has a moth problem
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.75, 0.68, 0.55)
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mm.emission_enabled = true
	mm.emission = Color(0.55, 0.42, 0.25)
	for i in 3:
		var n := Node3D.new()
		add_child(n)
		for s in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var pq := PrismMesh.new()
			pq.size = Vector3(0.020, 0.024, 0.001)
			w.mesh = pq
			w.material_override = mm
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w.position.x = s * 0.009
			n.add_child(w)
		_moths.append(n)

# ---- every frame ------------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	_t += dt
	# a tire, a rope, and whatever's pushing it
	_swing_v += (-_swing * 3.4 - _swing_v * 0.10) * minf(dt, 0.05) + Vector2(sin(_t * 0.7) * 0.012, cos(_t * 0.43) * 0.010) * dt
	_swing_v.y += gale * 1.1 * dt * (1.0 if wave > OAK.z else 0.0)
	if cub and is_instance_valid(cub):
		var tp := (swing.get_node("Tyre") as Node3D).global_position
		var d := Vector2(tp.x - cub.global_position.x, tp.z - cub.global_position.z)
		if d.length() < 0.52:                                 # you've walked into it
			_swing_v += d.normalized() * (0.52 - d.length()) * dt * 26.0
		_grass.set_shader_parameter("cub", cub.global_position)
	_swing = (_swing + _swing_v * dt).limit_length(0.55)
	swing.rotation = Vector3(_swing.y, sin(_t * 0.31) * 0.35, -_swing.x)
	for i in _moths.size():
		var a := _t * (2.3 + i * 0.7) + i * 2.0
		_moths[i].position = Vector3(-0.22, 2.12, 6.68) + Vector3(cos(a) * (0.13 + 0.06 * sin(a * 0.37)), 0.10 * sin(a * 1.31), sin(a * 0.9) * 0.10)
		_moths[i].rotation.y = -a
		for s in 2:
			(_moths[i].get_child(s) as Node3D).rotation.y = (1.0 if s else -1.0) * sin(_t * 46.0 + i) * 1.0
	# the fire, wherever it's got to
	var to := fire_at - Vector3(0, 0.5, 0)
	fire.visible = heat > 0.01
	if fire.visible:
		var dir := to.normalized()
		dir.y = maxf(dir.y, 0.035)
		fire.look_at_from_position(dir * 20.0, Vector3.ZERO)
		fire.light_energy = heat * 1.45
	sky.set_shader_parameter("fire", heat)
	sky.set_shader_parameter("fire_dir", to.normalized())
	env.ambient_light_color = Color(0.36, 0.43, 0.66).lerp(Color(0.86, 0.55, 0.40), clampf(heat * 0.55, 0.0, 0.7))
	env.ambient_light_energy = 0.36 + heat * 0.18
	_flies.amount_ratio = clampf(1.0 - heat * 1.4, 0.0, 1.0) * [0.45, 0.85, 1.0][clampi(int(Game.settings.quality), 0, 2)]
	for m: ShaderMaterial in [_grass, _leaf] + _wash:
		m.set_shader_parameter("gale", gale)
	_grass.set_shader_parameter("wave", wave)
	for m in _wash:
		m.set_shader_parameter("wave", wave)
	_dim = lerpf(_dim, 1.0 - blown * 0.65, 1.0 - exp(-dt * 5.0))
	for l: Array in _warm:
		(l[0] as Light3D).light_energy = float(l[1]) * _dim
	_bulb.albedo_color = Color(1.0, 0.80, 0.48) * 5.0 * _dim
	for m in _curtains:
		m.set_shader_parameter("lit", _dim)
	for m in house.mats:
		m.set_shader_parameter("flicker", 0.35 + 0.65 * _dim)
	var bl := 0.5 + 0.5 * sin(_t * 2.6)
	(_beacon.material_override as ShaderMaterial).set_shader_parameter("tint", Color(1.0, 0.10, 0.05) * (0.25 + 0.75 * bl * bl))
