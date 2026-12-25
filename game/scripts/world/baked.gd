class_name Baked
extends Node3D
## A set built by tools/art/kit.py, standing in the light the ray tracer worked out for it, with live lights for the people.
## Lights in group 1 are on one switch.

const SURFACE := {"panel": ["panel", 0.62, 0.10, 0.7], "pad": ["pad", 1.1, 0.16, 1.2], "cloth": ["cloth", 1.3, -0.12, 0.8], "wood": ["wood", 0.55, 0.22, 0.7], "plate": ["plate", 0.6, 0.12, 0.9],
	"tread": ["tread", 0.9, 0.18, 1.0], "rubber": ["rubber", 1.0, 0.0, 0.9], "metal": ["panel", 1.1, 0.16, 0.5]}
const TINS := ["e6dac0", "cfc3a6", "8a8578", "3d3a36", "d9622a", "2f7f7a", "b88a3e", "1c1a19", "b5301c", "d8a234", "28324a", "6a1f22", "8a5a34", "efe9dc", "4f6b4a", "6f7378"]

var mats: Array[ShaderMaterial] = []
var parts := {}
var lamps: Array = []                     # [light, energy, group]
var power := 1.0
var flicker := 1.0

const WRECK := ["b7ad97", "8f8672", "5d574c", "3a3631", "7d2f1d", "c08a2e", "2f5f5a", "d8d0ba", "8a4a2a", "23211f", "6c7a6e", "a9452a", "4b443c", "d5a13c", "1d1b1a", "e8e2d2"]

func setup(n: String, age := 0.0, tint := Color(1.0, 0.86, 0.68), exposure := 5.0, paints: Array = TINS, prop_far := 60.0) -> void:
	var img := Image.create(16, 1, false, Image.FORMAT_RGB8)
	for i in 16:
		img.set_pixel(i, 0, Color(paints[i]))
	var tins := ImageTexture.create_from_image(img)
	var s := (load("res://models/%s.glb" % n) as PackedScene).instantiate()
	add_child(s)
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var nm := String(m.name)
		parts[nm] = m
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			var sn := src.resource_name if src else "panel"
			var q := ShaderMaterial.new()
			q.set_shader_parameter("rust", load("res://textures/g_rust.png"))
			q.set_shader_parameter("macro", load("res://textures/macro.png"))
			q.set_shader_parameter("age", age)
			q.set_shader_parameter("high_bay", Vector3(tint.r, tint.g, tint.b))
			q.set_shader_parameter("exposure", exposure)
			if nm.begins_with("pr_"):
				m.visibility_range_end = prop_far
				q.shader = load("res://shaders/ship_prop.gdshader")
				var kind := nm.trim_prefix("pr_").rsplit("_", true, 1)[0]
				var me := Props.mesh(kind)
				var o := me.surface_get_material(mini(i, me.get_surface_count() - 1)) as StandardMaterial3D
				q.set_shader_parameter("albedo", o.albedo_texture)
				q.set_shader_parameter("normal_map", o.normal_texture)
				q.set_shader_parameter("arm", o.roughness_texture if o.roughness_texture else o.ao_texture)
				if kind == "floods" and String(sn).contains("glass"):
					q.set_shader_parameter("glow", Color(3.0, 2.7, 2.2))
				if kind == "instrument" and i == 1:
					q.set_shader_parameter("glow", Color(0.05, 0.3, 0.12))
			else:
				var c: Array = SURFACE.get(sn, SURFACE.panel)
				var cave := nm.begins_with("lm_rock")
				q.shader = load("res://shaders/cave.gdshader" if cave else ("res://shaders/ship_big.gdshader" if nm.begins_with("lm_") else "res://shaders/ship_small.gdshader"))
				if cave:
					for t in ["strata", "gravel", "dust"]:
						q.set_shader_parameter(t, load("res://textures/g_%s.png" % t))
				if nm == "vx_lamps":                    # a stand right under its own lamp isn't as bright as the arithmetic says
					q.set_shader_parameter("exposure", exposure * 0.30)
				q.set_shader_parameter("detail", load("res://textures/g_%s.png" % c[0]))
				q.set_shader_parameter("tile", c[1])
				q.set_shader_parameter("gloss", c[2])
				q.set_shader_parameter("bump", c[3])
				if nm.begins_with("lm_"):
					q.set_shader_parameter("lightmap", load("res://textures/%s_%s.png" % [n, nm]))
					var pw := "res://textures/%s_pw_%s.png" % [n, nm]
					if ResourceLoader.exists(pw):
						q.set_shader_parameter("power_map", load(pw))
				else:
					q.set_shader_parameter("tins", tins)
			m.set_surface_override_material(i, q)
			mats.append(q)
	set_power(1.0)

var only_people := false                  # the lamps are for whoever walks past; the walls have theirs already
var apart := false                        # the walls can be told from the people: only where nothing else is using the layers

func lights(n: String, k := 0.21, reach := 4.5, shadows := false, fade := 0.0) -> void:
	if apart or only_people:
		apart = true
		for m in parts.values():
			m.layers = 2
		Game.settings_changed.connect(_who_for)
	for l: Array in Game.read_json("res://data/%s_lights.json" % n):
		var o := OmniLight3D.new()
		o.position = Vector3(l[1], l[2], l[3])
		o.light_color = Color(l[4], l[5], l[6])
		o.omni_range = reach * (1.0 if l[7] < 60 else 2.2)
		o.omni_attenuation = 1.2
		o.light_specular = 0.6
		o.shadow_enabled = shadows
		if fade > 0.0:
			o.distance_fade_enabled = true
			o.distance_fade_begin = fade
			o.distance_fade_length = 2.0
		o.light_cull_mask = _mask()
		add_child(o)
		lamps.append([o, sqrt(float(l[7])) * k, 1 if l[0] == "1" else 0])
	set_power(power)

func _who_for() -> void:
	for l: Array in lamps:
		(l[0] as OmniLight3D).light_cull_mask = _mask()

func _mask() -> int:
	return 0xFFFFD if apart and (only_people or int(Game.settings.quality) == 0) else 0xFFFFF

func set_power(v: float, f := 1.0) -> void:
	power = v
	flicker = f
	for m in mats:
		m.set_shader_parameter("power", Vector2(v, 0))
		m.set_shader_parameter("flicker", f)
	for l: Array in lamps:
		l[0].light_energy = l[1] * (v if l[2] == 1 else f)
