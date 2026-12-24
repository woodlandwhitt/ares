class_name Space
extends Node3D
## What's outside the windows: a sky that thins as you climb, and two planets that are never as far apart as they should be.

const SUN := Vector3(0.52, 0.42, 0.62)
var sky: ShaderMaterial
var env: Environment
var earth: Node3D
var mars: Node3D
var height := 0.0: set = _height
var rush := 0.0

func _ready() -> void:
	sky = ShaderMaterial.new()
	sky.shader = load("res://shaders/sky_space.gdshader")
	sky.set_shader_parameter("sun", SUN)
	var s := Sky.new()
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_32
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	earth = _planet(100.0, {"day": "earth", "night": "earth_night", "cloud": "earth_cloud"}, Color(0.35, 0.6, 1.0), 1.0, 0.0)
	mars = _planet(100.0, {"day": "mars"}, Color(0.95, 0.62, 0.42), 0.45, 1.0)
	earth.visible = false
	mars.visible = false

func _planet(r: float, tex: Dictionary, air: Color, amount: float, detail: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var b := MeshInstance3D.new()
	b.name = "Ball"
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 96
	sm.rings = 48
	b.mesh = sm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/planet.gdshader")
	for k in tex:
		m.set_shader_parameter(k, load("res://textures/planet_%s.jpg" % tex[k]))
	m.set_shader_parameter("sun", SUN)
	m.set_shader_parameter("air", air)
	m.set_shader_parameter("air_amount", amount)
	m.set_shader_parameter("sea", 1.0 - detail)
	m.set_shader_parameter("detail", detail)
	b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(b)
	var h := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = r * (1.0 + 0.045 * amount)
	hm.height = hm.radius * 2.0
	hm.radial_segments = 96
	hm.rings = 48
	h.mesh = hm
	var q := ShaderMaterial.new()
	q.shader = load("res://shaders/halo.gdshader")
	q.set_shader_parameter("air", air)
	q.set_shader_parameter("sun", SUN)
	h.material_override = q
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(h)
	return n

func _height(v: float) -> void:
	height = v
	if sky:
		sky.set_shader_parameter("height", v)

func _process(dt: float) -> void:
	sky.set_shader_parameter("rush", rush)
	earth.get_node("Ball").rotate_y(dt * 0.004)
	mars.get_node("Ball").rotate_y(dt * 0.006)
