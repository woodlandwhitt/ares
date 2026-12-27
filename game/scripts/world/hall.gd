class_name Hall
extends Node3D
## The cargo hall of the Providence. It's been holding its breath for thirty years.

const PAINT := ["c2b79c", "8f8672", "5f5a50", "3a3631", "a8441d", "c89030", "2c5e5a", "dcd3bc", "8a4a2a", "201e1c", "6c7a6e", "a9452a", "4b443c", "d5a13c", "28364a", "eee7d6"]
var data: Dictionary = Game.read_json("res://data/hall.json")
var set_: Baked
var recorder_tray: MeshInstance3D
var env: Environment
var shine: Array[SpotLight3D] = []
var bones: Array = []                     # {node, at, got, real}
var door: Node3D                          # between the lock and the hall
var _shut: StaticBody3D
var lid: OmniLight3D
var dawn: Dawn
var _t := 0.0
var _shafts: Array[ShaderMaterial] = []

func _ready() -> void:
	set_ = Baked.new()
	add_child(set_)
	set_.setup("hall", 0.75, Color(1, 1, 1), 2.35, PAINT, 45.0)
	(set_.parts["vx_cloth"] as MeshInstance3D).get_active_material(0).set_shader_parameter("exposure", 5.6)
	# The cargo stack is two open crates. Bridge the slats under the tape.
	var upper := Props.top(set_.parts.pr_crate_8)
	recorder_tray = Props.support(self,to_local(upper)+Vector3.UP*0.012,Vector3(0.52,0.032,0.49))
	set_.apart = true
	set_.lights("hall", 0.055, 7.0, false, 26.0)
	_air()
	_solids()
	_sky()
	_heat()
	_lock()
	_bones()
	dawn = Dawn.new()
	add_child(dawn)
	dawn.setup(Vector3(0, 3.0, 63.5), 58.0, -9.0, false)
	lid = OmniLight3D.new()
	lid.light_color = Color(1.0, 0.62, 0.30)
	lid.omni_range = 6.0
	lid.light_energy = 1.4
	add_child(lid)
	lid.position = Vector3(data.hatch[0], -1.4, data.hatch[1])

func _air() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.022, 0.018)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.72, 0.60)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.07
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.52, 0.345, 0.235)
	env.fog_density = 0.0075
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.08
	we.environment = env
	add_child(we)

func _solids() -> void:
	var b := StaticBody3D.new()
	add_child(b)
	for s: Array in data.solids:
		_block(b, Vector3(s[0], s[1], s[2]), Vector3(s[3], s[4], s[5]), 0.0)
	for s: Array in data.tilted:
		_block(b, Vector3(s[0], s[1], s[2]), Vector3(s[3], s[4], s[5]), float(s[6]))

func _block(b: StaticBody3D, at: Vector3, size: Vector3, roll: float) -> void:
	var c := CollisionShape3D.new()
	var q := BoxShape3D.new()
	q.size = size
	c.shape = q
	c.position = at
	c.rotation.z = deg_to_rad(roll)
	b.add_child(c)

func _mat(c: Color, rough := 0.6, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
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

## Three holes in the roof with thirty years of frost grown across them, and the morning coming through.
func _sky() -> void:
	for a: Array in data.sky:
		var z: float = a[0]
		var pane := QuadMesh.new()
		pane.size = Vector2(6.9, 3.9)
		var f := ShaderMaterial.new()
		f.shader = load("res://shaders/icepane.gdshader")
		f.set_shader_parameter("macro", load("res://textures/macro.png"))
		_part(self, pane, f, Vector3(0, 18.92, z), Vector3(PI * 0.5, 0, 0))
		var s := SpotLight3D.new()
		s.light_color = Color(1.0, 0.76, 0.52)
		s.light_energy = 9.0
		s.spot_range = 24.0
		s.spot_angle = 24.0
		s.spot_attenuation = 0.5
		s.light_specular = 0.5
		s.position = Vector3(-1.2, 18.4, z - 1.0)
		add_child(s)
		s.look_at(Vector3(1.4, 0, z + 1.2), Vector3.RIGHT)
		shine.append(s)
		for k in 3:
			var c := CylinderMesh.new()
			c.top_radius = [2.9, 1.9, 1.1][k]
			c.bottom_radius = [4.4, 2.8, 1.6][k]
			c.height = 18.4
			c.radial_segments = 28
			c.rings = 1
			c.cap_top = false
			c.cap_bottom = false
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/shaft.gdshader")
			m.set_shader_parameter("color", Color(1.0, 0.72, 0.46))
			m.set_shader_parameter("strength", [0.055, 0.06, 0.07][k])
			m.set_shader_parameter("macro", load("res://textures/macro.png"))
			_shafts.append(m)
			_part(self, c, m, Vector3([0.2, -1.2, 1.3][k], 9.4, z + 0.3), Vector3(0.10, 0, 0.12))
	# what's floating about in it
	var p := GPUParticles3D.new()
	p.amount = 260
	p.lifetime = 14.0
	p.preprocess = 10.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(7, 9, 29)
	pm.direction = Vector3(0.3, -1, 0.2)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.16
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.25
	pm.turbulence_noise_scale = 3.0
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.022
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.albedo_color = Color(1.5, 1.15, 0.8)
	q.material = mm
	p.draw_pass_1 = q
	p.visibility_aabb = AABB(Vector3(-9, -10, -31), Vector3(18, 20, 62))
	add_child(p)
	p.position = Vector3(0, 9, 31)

func _heat() -> void:
	for a: Array in data.heat:
		var p := GPUParticles3D.new()
		p.amount = 34
		p.lifetime = 5.0
		p.preprocess = 4.0
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(0.9, 0.05, 0.9)
		pm.direction = Vector3.UP
		pm.spread = 6.0
		pm.initial_velocity_min = 1.4
		pm.initial_velocity_max = 2.6
		pm.gravity = Vector3.ZERO
		pm.scale_min = 0.7
		pm.scale_max = 1.8
		var fd := Gradient.new()
		fd.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		fd.colors = PackedColorArray([Color(1, 0.9, 0.8, 0), Color(1, 0.88, 0.76, 0.085), Color(1, 0.85, 0.7, 0)])
		var ft := GradientTexture1D.new()
		ft.gradient = fd
		pm.color_ramp = ft
		p.process_material = pm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = load("res://textures/puff.png")
		var q := QuadMesh.new()
		q.size = Vector2(1.3, 1.9)
		q.material = m
		p.draw_pass_1 = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3(-3, 0, -3), Vector3(6, 15, 6))
		add_child(p)
		p.position = Vector3(a[0], 0.1, a[1])

## The little room they squeezed into: three metres by three, and one red lamp.
func _lock() -> void:
	var steel := _mat(Color("4b463e"), 0.7, 0.25)
	steel.albedo_texture = load("res://textures/g_plate.png")
	steel.albedo_texture = null
	var tan_ := _mat(Color("7d745f"), 0.65, 0.1)
	var b := StaticBody3D.new()
	add_child(b)
	for w: Array in [[Vector3(0, -0.1, -1.8), Vector3(3.2, 0.2, 3.2), steel], [Vector3(0, 2.75, -1.8), Vector3(3.2, 0.2, 3.2), steel], [Vector3(-1.6, 1.3, -1.8), Vector3(0.2, 2.9, 3.2), tan_], [Vector3(1.6, 1.3, -1.8), Vector3(0.2, 2.9, 3.2), tan_], [Vector3(0, 1.3, -3.4), Vector3(3.2, 2.9, 0.2), tan_], [Vector3(-1.1, 1.3, -0.3), Vector3(0.95, 2.9, 0.25), steel], [Vector3(1.1, 1.3, -0.3), Vector3(0.95, 2.9, 0.25), steel], [Vector3(0, 2.5, -0.3), Vector3(1.3, 0.5, 0.25), steel]]:
		_part(self, _cube(w[1]), w[2], w[0])
		_block(b, w[0], w[1], 0.0)
	for i in 5:
		_part(self, _cube(Vector3(0.05, 2.6, 0.05)), steel, Vector3(-1.48, 1.3, -3.1 + i * 0.6))
		_part(self, _cube(Vector3(0.05, 2.6, 0.05)), steel, Vector3(1.48, 1.3, -3.1 + i * 0.6))
	var red := OmniLight3D.new()
	red.light_color = Color(1.0, 0.24, 0.12)
	red.omni_range = 4.0
	red.light_energy = 0.9
	add_child(red)
	red.position = Vector3(0, 2.45, -2.9)
	_part(self, _cube(Vector3(0.3, 0.1, 0.12)), _mat(Color(1.0, 0.25, 0.12), 0.4, 0.0, 2.5), Vector3(0, 2.52, -3.25))
	door = Node3D.new()
	add_child(door)
	door.position = Vector3(0, 1.12, -0.28)
	_part(door, _cube(Vector3(1.26, 2.24, 0.12)), _mat(Color("8a7f68"), 0.55, 0.3))
	for y in [-0.7, 0.0, 0.7]:
		_part(door, _cube(Vector3(1.10, 0.09, 0.16)), _mat(Color("a8441d"), 0.6, 0.1), Vector3(0, y, 0))
	_shut = StaticBody3D.new()
	add_child(_shut)
	_block(_shut, Vector3(0, 1.2, -0.28), Vector3(1.4, 2.5, 0.3), 0.0)

func open_door(secs := 2.6) -> void:
	if _shut:
		_shut.queue_free()
		_shut = null
	create_tween().tween_property(door, "position:y", 3.32, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Eleven rocks, and one that isn't.
func _bones() -> void:
	var n := 0
	for a: Array in data.bones:
		var node := Node3D.new()
		add_child(node)
		node.position = Vector3(a[0], a[1], a[2])
		var real := n == 11
		if real:
			var bone := _mat(Color("e6dcc4"), 0.7)
			var spine := CapsuleMesh.new()
			spine.radius = 0.008
			spine.height = 0.09
			_part(node, spine, bone, Vector3(0, 0.012, 0), Vector3(0, 0.5, PI * 0.5))
			for i in 6:
				var rib := CapsuleMesh.new()
				rib.radius = 0.0035
				rib.height = 0.05
				_part(node, rib, bone, Vector3(-0.03 + i * 0.012, 0.014, 0.012 * (1 if i % 2 else -1)), Vector3(PI * 0.5, 0.3, 0.2))
			var skull := SphereMesh.new()
			skull.radius = 0.014
			skull.height = 0.024
			_part(node, skull, bone, Vector3(0.062, 0.016, 0.02))
		else:
			var r := _part(node, Props.mesh(["rock_a", "stone_a", "rock_b", "stone_b"][n % 4]), Props.rock_material(["rock_a", "stone_a", "rock_b", "stone_b"][n % 4]), Vector3(0, 0.03, 0), Vector3(0.1 * n, n * 1.3, 0.2))
			r.scale = Vector3.ONE * (0.10 + 0.012 * (n % 3))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.85, 0.62)
		l.omni_range = 1.8
		l.light_energy = 0.7
		l.position = Vector3(0, 0.35, 0)
		node.add_child(l)
		bones.append({"node": node, "at": node.position, "got": false, "real": real, "light": l})
		n += 1

func _process(dt: float) -> void:
	_t += dt
	for b: Dictionary in bones:
		if not b.got:
			b.light.light_energy = 0.55 + 0.45 * sin(_t * 2.1 + b.at.z)
			if not b.real:
				b.node.rotation.y += dt * 0.25
