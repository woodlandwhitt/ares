class_name DeckLook
extends Node3D
## Deck C to look at: the ship from Blender in its stored light, the fixtures' live shine, the dust, and the empty suits.

const SURFACE := {"panel": ["panel", 0.42, 0.06, 1.0], "rib": ["rib", 0.55, 0.0, 1.1], "plate": ["plate", 0.36, 0.20, 0.9], "tread": ["tread", 0.62, 0.16, 1.1], "rubber": ["rubber", 0.62, 0.10, 0.9],
	"ceil": ["plate", 0.3, 0.0, 0.8], "metal": ["panel", 0.8, 0.05, 0.7]}
const TINS := ["b7ad97", "8f8672", "5d574c", "3a3631", "7d2f1d", "c08a2e", "2f5f5a", "d8d0ba", "8a4a2a", "23211f", "6c7a6e", "a9452a", "4b443c", "d5a13c", "1d1b1a", "e8e2d2"]

var level: Node
var mats: Array[ShaderMaterial] = []
var fixtures: Array = []                  # [light, energy, group]
var shafts: Array = []                    # [material, strength, group]
var on := Vector2.ZERO
var want := Vector2.ZERO
var env: Environment
var lamp: SpotLight3D
var arms: Arms
var fuse: Node3D
var tape: Node3D
var _t := 0.0
var _macro: Texture2D

func setup(l: Node) -> void:
	level = l
	_macro = load("res://textures/macro.png")
	_ship()
	_air()
	_lights()
	_people()
	_loose()

func _tex(m: ShaderMaterial, k: String, p: String) -> void:
	if ResourceLoader.exists(p):
		m.set_shader_parameter(k, load(p))

func _ship() -> void:
	var img := Image.create(16, 1, false, Image.FORMAT_RGB8)
	for i in 16:
		img.set_pixel(i, 0, Color(TINS[i]))
	var tins := ImageTexture.create_from_image(img)
	var s := (load("res://models/deck_c.glb") as PackedScene).instantiate()
	add_child(s)
	var data: Dictionary = Game.read_json("res://data/deck_lights.json")
	for n: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var nm := String(n.name)
		if nm.begins_with("pr_strip_light_"):
			var y := (n.transform * n.mesh.get_aabb()).position.y
			Props.light_tray(self,n,snappedf(y+0.065,0.1))
		elif nm=="pr_crate_15":
			var bounds := n.transform * n.mesh.get_aabb()
			var top_ := bounds.get_center()
			top_.y = bounds.end.y + 0.008
			var tray := Props.support(self,top_,Vector3(0.68,0.022,0.41))
			level.set_meta("tape_tray",tray)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nm.begins_with("lm_") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in n.mesh.get_surface_count():
			var src := n.mesh.surface_get_material(i)
			var sn := src.resource_name if src else "panel"
			var m := ShaderMaterial.new()
			m.set_shader_parameter("rust", load("res://textures/g_rust.png"))
			m.set_shader_parameter("macro", _macro)
			if nm.begins_with("pr_"):
				m.shader = load("res://shaders/ship_prop.gdshader")
				_prop(m, nm, i, n, data)
				n.visibility_range_end = 34.0
			else:
				var c: Array = SURFACE.get(sn, SURFACE.panel)
				m.shader = load("res://shaders/ship_big.gdshader" if nm.begins_with("lm_") else "res://shaders/ship_small.gdshader")
				m.set_shader_parameter("detail", load("res://textures/g_%s.png" % c[0]))
				m.set_shader_parameter("tile", c[1])
				m.set_shader_parameter("gloss", c[2])
				m.set_shader_parameter("bump", c[3])
				if nm.begins_with("lm_"):
					m.set_shader_parameter("lightmap", load("res://textures/deck_%s.png" % nm))
					if nm == "lm_hold":
						m.set_shader_parameter("power_map", load("res://textures/deck_power.png"))
				else:
					m.set_shader_parameter("tins", tins)
			n.set_surface_override_material(i, m)
			mats.append(m)

func _prop(m: ShaderMaterial, nm: String, i: int, n: MeshInstance3D, data: Dictionary) -> void:
	var kind := nm.trim_prefix("pr_").rsplit("_", true, 1)[0]
	var src := Props.mesh(kind).surface_get_material(mini(i, Props.mesh(kind).get_surface_count() - 1)) as StandardMaterial3D
	m.set_shader_parameter("albedo", src.albedo_texture)
	m.set_shader_parameter("normal_map", src.normal_texture)
	m.set_shader_parameter("arm", src.roughness_texture if src.roughness_texture else src.ao_texture)
	if kind in ["strip_light", "cage_light"] and (i == 1 or String(src.resource_name).contains("glass")):
		var c := n.global_transform * n.mesh.get_aabb().get_center()
		var best := 2.5
		for l: Array in data.lights:
			var d := c.distance_to(Vector3(l[1], l[2], l[3]))
			if d < best:
				best = d
				m.set_shader_parameter("glow", Color(l[4], l[5], l[6]) * (0.5 if l[7] < 8 else 1.0))
				m.set_shader_parameter("exposure", 5.0)
	elif kind == "instrument" and i == 1:
		m.set_shader_parameter("glow", Color(0.05, 0.3, 0.12))

func _air() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.009, 0.012)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.56, 0.7)
	env.ambient_light_energy = 0.10
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.030, 0.036, 0.046)
	env.fog_density = 0.028
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.08
	we.environment = env
	add_child(we)
	for r: Dictionary in level.map.rooms:
		var a: Array = r.rect
		var p := ReflectionProbe.new()
		p.size = Vector3(a[2] - a[0] + 1.0, r.h, a[3] - a[1] + 1.0) + Vector3.ONE * 0.2
		p.position = Vector3((a[0] + a[2] + 1) * 0.5, r.h * 0.5, (a[1] + a[3] + 1) * 0.5)
		p.box_projection = true
		p.interior = true
		p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		p.update_mode = ReflectionProbe.UPDATE_ONCE
		p.intensity = 0.7
		p.max_distance = 40.0
		p.origin_offset = Vector3(0, -0.2, 0)
		add_child(p)

func _lights() -> void:
	var d: Dictionary = Game.read_json("res://data/deck_lights.json")
	for l: Array in d.lights:
		var o := OmniLight3D.new()
		o.position = Vector3(l[1], l[2] - 0.15, l[3])
		o.light_color = Color(l[4], l[5], l[6])
		var e := clampf(sqrt(float(l[7])) * 0.21, 0.35, 3.4)
		o.omni_range = 5.0 if l[7] < 30 else (8.0 if l[7] < 200 else 10.5)
		o.omni_attenuation = 1.3
		o.light_specular = 0.55
		o.distance_fade_enabled = true
		o.distance_fade_begin = 24.0
		o.distance_fade_length = 6.0
		var g: int = 0 if l[0] == "E" else int(l[0])
		o.light_energy = e if g == 0 else 0.0
		add_child(o)
		fixtures.append([o, e, g])
	for p: Array in d.ports:
		_shaft(Vector3(p[0], 6.4, p[1] - 0.1), Vector3(p[0] + 0.7, 0.0, p[1] - 8.4), 0.55, 1.5, Color(0.28, 0.5, 1.0), 0.20, 0)
		var g := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.6
		c.bottom_radius = 0.6
		c.height = 0.03
		g.mesh = c
		g.rotation.x = PI * 0.5
		g.position = Vector3(p[0], 6.4, p[1] + 0.06)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.45, 0.75, 1.3) * 1.6
		g.material_override = m
		add_child(g)
	for p: Array in d.high:
		_shaft(Vector3(p[1], 6.7, p[2]), Vector3(p[1], 0.3, p[2]), 0.3, 2.3, Color(1.0, 0.8, 0.55), 0.13, int(p[0]))
	_shaft(Vector3(9.5, 3.0, 13), Vector3(9.5, 0.2, 13), 0.5, 1.5, Color(0.8, 0.92, 1.0), 0.10, 0)
	lamp = SpotLight3D.new()
	lamp.light_color = Color(1.0, 0.93, 0.80)
	lamp.light_energy = 3.0
	lamp.spot_range = 17.0
	lamp.spot_angle = 30.0
	lamp.spot_angle_attenuation = 1.4
	lamp.spot_attenuation = 1.1
	lamp.light_specular = 1.0
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.06
	lamp.position = Vector3(0.16, 0.14, 0.05)
	level.player.cam.add_child(lamp)
	# motes, wherever you are
	var gp := GPUParticles3D.new()
	gp.amount = 110
	gp.lifetime = 9.0
	gp.preprocess = 6.0
	gp.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(6, 2, 6)
	pm.gravity = Vector3(0, -0.012, 0)
	pm.initial_velocity_min = 0.01
	pm.initial_velocity_max = 0.07
	pm.spread = 180.0
	pm.scale_min = 0.4
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.011
	var mm := StandardMaterial3D.new()
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.albedo_color = Color(1.0, 0.92, 0.82, 0.55)
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	q.material = mm
	gp.draw_pass_1 = q
	level.player.add_child(gp)
	gp.position.y = 1.5

func _shaft(a: Vector3, b: Vector3, r0: float, r1: float, c: Color, s: float, g: int) -> void:
	var m := MeshInstance3D.new()
	var y := CylinderMesh.new()
	y.top_radius = r0
	y.bottom_radius = r1
	y.height = a.distance_to(b)
	y.cap_top = false
	y.cap_bottom = false
	y.radial_segments = 28
	m.mesh = y
	add_child(m)
	m.position = (a + b) * 0.5
	var up := (a - b).normalized()
	m.basis = Basis(Quaternion(Vector3.UP, up))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/shaft.gdshader")
	sm.set_shader_parameter("color", c)
	sm.set_shader_parameter("macro", _macro)
	sm.set_shader_parameter("strength", s if g == 0 else 0.0)
	m.material_override = sm
	shafts.append([sm, s, g])

func _people() -> void:
	for k in level.hosts:
		var b := HostBody.new()
		level.hosts[k].add_child(b)
		level.hosts[k].body = b
	var n := CrewBody.make("nibs")
	add_child(n)
	n.position = Vector3(6.6, 4.0, 24.2)          # standing on the desk, to see out
	n.rotation.y = PI
	n.play("Idle_Talking", 1.4)
	n.gaze = level.player.cam
	level.set_meta("nibs", n)
	Voice.started.connect(_mouths)
	arms = Arms.new()
	arms.player = level.player
	level.player.cam.add_child(arms)

func _mouths(l: Dictionary, id: String, _a: Variant) -> void:
	if l.who == "nibs":
		(level.get_meta("nibs") as CrewBody).say(id)

func _loose() -> void:
	tape = Props.put(level.decoy, "tape", Vector3.ZERO, 0.0, 1.5, 60.0)
	level.decoy.clearance = -(tape.transform * Props.box(tape)).position.y
	var blink := OmniLight3D.new()
	blink.light_color = Color(1, 0.25, 0.1)
	blink.omni_range = 1.4
	blink.light_energy = 0.8
	blink.position.y = 0.12
	level.decoy.add_child(blink)
	var surface: Vector3 = Props.top(level.get_meta("tape_tray"))
	var on_table := Props.place_base(Props.put(self,"tape",surface,0.4,1.5,60.0),to_local(surface))
	level.things.tape.global_position = Props.center(on_table)
	level.set_meta("table_tape", on_table)
	fuse = Node3D.new()
	add_child(fuse)
	fuse.position = level.at("fuse", 1.3) + Vector3(0, 0, -0.42)
	level.things.fuse.global_position = fuse.global_position
	Props.support(self, fuse.position+Vector3(0,-0.59,-0.12),Vector3(0.27,1.42,0.16))
	for side in [-1,1]:
		Props.support(self,fuse.position+Vector3(0,side*0.126,-0.026),Vector3(0.14,0.028,0.18))
	var c := MeshInstance3D.new()
	var y := CylinderMesh.new()
	y.top_radius = 0.045
	y.bottom_radius = 0.045
	y.height = 0.26
	c.mesh = y
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.75, 0.5)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.55, 0.15)
	m.emission_energy_multiplier = 1.6
	c.material_override = m
	fuse.add_child(c)
	var g := MeshInstance3D.new()          # the window onto comms
	var b := BoxMesh.new()
	b.size = Vector3(0.03, 1.4, 3.0)
	g.mesh = b
	g.position = Vector3(9.5, 1.65, 3.5)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/helmet_glass.gdshader")
	gm.set_shader_parameter("dust", 0.10)
	g.material_override = gm
	add_child(g)
	var lever := MeshInstance3D.new()        # the shutter's lever: long, and very orange
	var lb := BoxMesh.new()
	lb.size = Vector3(0.05, 0.42, 0.05)
	lever.mesh = lb
	lever.position = Vector3(23.86, 1.42, 40.7)
	lever.rotation.z = 0.5
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Game.ORANGE
	lm.emission_enabled = true
	lm.emission = Color(0.9, 0.3, 0.1)
	lm.emission_energy_multiplier = 0.35
	lever.material_override = lm
	add_child(lever)
	# the doors, dressed
	for k in level.doors:
		var d: StaticBody3D = level.doors[k]
		var sh := (d.get_child(0) as CollisionShape3D).shape as BoxShape3D
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sh.size
		mi.mesh = bm
		var hm := MarsLook.hull_material(0.7 if k != "shutter" else 0.5, 0.0)
		mi.material_override = hm
		var st := SurfaceTool.new()
		st.create_from(bm, 0)
		var am := st.commit()
		var arr := am.surface_get_arrays(0)
		var cols := PackedColorArray()
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for i in uvs.size():
			var c0 := Color("a9452a") if k == "shutter" else (Color("c08a2e") if k == "neck" else Color("6c7a6e"))
			cols.append(Color(c0.srgb_to_linear(), 0.55))
			uvs[i] *= 3.0
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = uvs
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mi.mesh = out
		d.add_child(mi)

## A breaker's thrown: the high lights come back a row at a time, not all at once and not gracefully.
func power(n: int) -> void:
	var row := n
	var v := Vector2(1.0 if row >= 1 else 0.0, 1.0 if row >= 2 else 0.0)
	for i in 5:
		want = v if i % 2 == 0 else v * 0.15
		await get_tree().create_timer(randf_range(0.05, 0.22), false).timeout
	want = v

func hatch(s: String) -> void:
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.5)
	l.light_energy = 9.0
	l.spot_range = 12.0
	l.spot_angle = 48.0
	add_child(l)
	l.position = Vector3(18.2 if s == "l" else 24.8, 1.6, 42.8)
	l.rotation.y = -PI * 0.5 if s == "l" else PI * 0.5
	var z := CrewBody.make("zebra")
	add_child(z)
	z.position = Vector3(18.7 if s == "l" else 24.3, 0, 42.8)
	z.rotation.y = -PI * 0.5 if s == "l" else PI * 0.5
	z.gaze = level.player.cam

func _process(dt: float) -> void:
	_t += dt
	on = on.lerp(want, 1.0 - exp(-dt * 16.0))
	var fl := 1.0 - 0.10 * maxf(0.0, sin(_t * 2.1) * sin(_t * 7.3) * sin(_t * 23.0)) - (0.35 if fmod(_t, 11.3) < 0.06 else 0.0)
	for m in mats:
		m.set_shader_parameter("power", on)
		m.set_shader_parameter("flicker", fl)
	for f in fixtures:
		(f[0] as OmniLight3D).light_energy = f[1] * (fl if f[2] == 0 else (on.x if f[2] == 1 else on.y))
	for s in shafts:
		if s[2] > 0:
			(s[0] as ShaderMaterial).set_shader_parameter("strength", s[1] * (on.x if s[2] == 1 else on.y))
	if level == null or level.over:
		return
	fuse.visible = level.things.fuse.on
	(level.get_meta("table_tape") as Node3D).visible = level.things.tape.on
	(level.get_meta("nibs") as Node3D).visible = level.nibs_here
	arms.show_hold = 1.0 if level.has_decoy and arms.talking < 0.05 else 0.0
	arms.talking = 1.0 if Radio.live.any(func(t): return t.who == "ares" and t.at is Player) else move_toward(arms.talking, 0.0, dt * 2.0)
