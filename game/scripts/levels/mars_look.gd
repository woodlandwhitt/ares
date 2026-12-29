class_name MarsLook
extends Node3D
## Mars to look at: the ground, the rocks, the sky and the light, from afternoon (0) to blue dusk (1).

var data: Dictionary
var heights: PackedFloat32Array
var sun: DirectionalLight3D
var env: Environment
var sky: ShaderMaterial
var dusk := 0.0
var ground: Node3D
var tracks: MultiMesh
var _track := 0
var land := "mars"                      # which stretch of it

func setup() -> void:
	add_to_group("dust")
	data = Game.read_json("res://data/%s.json" % land)
	heights = FileAccess.get_file_as_bytes("res://data/%s_height.bin" % land).to_float32_array()
	_ground()
	_rocks()
	_light()
	_prints()
	_ships()

func height(x: float, z: float) -> float:
	var n := int(data.n)
	var u := clampf((x - float(data.x0)) / float(data.cell), 0, n - 1.001)
	var v := clampf((z - float(data.z0)) / float(data.cell), 0, n - 1.001)
	var i := int(u)
	var j := int(v)
	var a := u - i
	var b := v - j
	return lerpf(lerpf(heights[j * n + i], heights[j * n + i + 1], a), lerpf(heights[(j + 1) * n + i], heights[(j + 1) * n + i + 1], a), b)

func on_ground(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, height(x, z) + up, z)

func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - 0.6, z) - height(x + 0.6, z), 1.2, height(x, z - 0.6) - height(x, z + 0.6)).normalized()

func _ground() -> void:
	ground = (load("res://models/%s_ground.glb" % land) as PackedScene).instantiate()
	add_child(ground)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	for k in ["dust", "ripple", "gravel", "strata"]:
		m.set_shader_parameter(k, load("res://textures/g_%s.png" % k))
	m.set_shader_parameter("macro", load("res://textures/macro.png"))
	for g: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		g.material_override = m
		if not g.name.begins_with("n"):         # the far country shades itself
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := HeightMapShape3D.new()
	var n := int(data.n)
	s.map_width = n
	s.map_depth = n
	s.map_data = heights
	c.shape = s
	b.add_child(c)
	add_child(b)
	b.position = Vector3(float(data.x0) + (n - 1) * 0.5, 0, float(data.z0) + (n - 1) * 0.5)

## Put something down properly: level with the ground it's on and a little way into it, so no corner of it's in the air.
func rest(n: Node3D, sink := 0.015, lean := 1.0) -> Node3D:
	var b := Props.box(n)
	var k := n.scale
	var yaw := Basis(Vector3.UP, n.rotation.y)
	var pts: Array[Vector3] = []
	for i in 9:
		pts.append(yaw * (Vector3(b.position.x + b.size.x * (i % 3) * 0.5, 0, b.position.z + b.size.z * (i / 3) * 0.5) * k))
	# the slope under it: the best plane through nine places
	var mid := 0.0
	var gx := 0.0
	var gz := 0.0
	var xx := 0.0001
	var zz := 0.0001
	var h: Array[float] = []
	var c := yaw * (Vector3(b.get_center().x, 0, b.get_center().z) * k)
	for p in pts:
		h.append(height(n.position.x + p.x, n.position.z + p.z))
		mid += h[-1] / 9.0
	for i in 9:
		var d := pts[i] - c
		gx += d.x * (h[i] - mid)
		gz += d.z * (h[i] - mid)
		xx += d.x * d.x
		zz += d.z * d.z
	var up := Vector3(-gx / xx, 1.0, -gz / zz).normalized()
	up = Vector3.UP.slerp(up, lean).normalized() if up.angle_to(Vector3.UP) > 0.001 else Vector3.UP
	var tilt := Basis(Quaternion(Vector3.UP, up)) if up.angle_to(Vector3.UP) > 0.001 else Basis()
	n.basis = tilt * yaw * Basis.from_scale(k)
	var over := -INF
	for i in 9:
		var foot := Vector3(b.position.x + b.size.x * (i % 3) * 0.5, b.position.y, b.position.z + b.size.z * (i / 3) * 0.5)
		var w := n.basis * foot
		over = maxf(over, w.y - height(n.position.x + w.x, n.position.z + w.z))
	n.position.y = -over - sink
	return n

## A prop on the ground.
func set_down(n: String, x: float, z: float, yaw := 0.0, size := 1.0, sink := 0.015) -> Node3D:
	return rest(Props.put(self, n, Vector3(x, 0, z), yaw, size), sink)

## The same, but if you walk into it, it goes.
func set_loose(n: String, x: float, z: float, yaw := 0.0, size := 1.0) -> Loose:
	# somewhere it'd actually stay put: the flattest bit of ground within a stride
	var best := INF
	var at := Vector2(x, z)
	for i in 25:
		var c := Vector2(x, z) + Vector2(i % 5 - 2, i / 5 - 2) * 0.35
		var h := height(c.x, c.y)
		var bend := 0.0
		for q: Vector2 in [Vector2(0.42, 0), Vector2(0, 0.42), Vector2(0.3, 0.3), Vector2(0.3, -0.3)]:
			bend = maxf(bend, absf(height(c.x + q.x, c.y + q.y) + height(c.x - q.x, c.y - q.y) - 2.0 * h))
		var r := bend * 9.0 + (1.0 - normal(c.x, c.y).y) * 1.5 + c.distance_to(Vector2(x, z)) * 0.05
		if r < best:
			best = r
			at = c
	x = at.x
	z = at.y
	var p := set_down(n, x, z, yaw, size, 0.004)
	var t := p.transform
	p.queue_free()
	return Loose.make(self, n, t)

var seats: Array[Node3D] = []            # things that are the right height to sit on

## Sit somebody down on whatever's there. If nothing is, they've brought a stool.
func sit_down(b: CrewBody, x: float, z: float, yaw: float, a := "Sitting_Idle") -> void:
	var on: Node3D = null
	for s in seats:
		if is_instance_valid(s) and Vector2(s.global_position.x - x, s.global_position.z - z).length() < 0.75:
			on = s
	if on == null:
		on = set_down("stool", x, z, yaw, clampf(float(CrewBody.BODY[b.who][0]) * 0.92 + 0.06, 0.45, 1.05))
		seats.append(on)
	var top := Props.top(on)
	var extent := Props.box(on).size*on.global_basis.get_scale().abs()*.5
	var relative := yaw-on.global_rotation.y
	var edge := absf(cos(relative))*extent.z + absf(sin(relative))*extent.x
	b.fit_seat(top,yaw,edge,maxf(.01,top.y-height(top.x,top.z)),1.,a,false)

func _rocks() -> void:
	for k: String in data.rocks:
		var bins := {}
		var small := k.begins_with("stone")
		var m := Props.mesh(k)
		var size := m.get_aabb()
		for r: Array in data.rocks[k]:
			var t := Transform3D(Basis.from_euler(Vector3(r[4], r[3], r[5])).scaled(Vector3(r[6], r[7], r[8])), Vector3(r[0], r[1], r[2]))
			if not small:                             # no rock with daylight under it
				var foot := t * size
				var low := INF
				for q: Vector2 in [Vector2.ZERO, Vector2(0.55, 0), Vector2(-0.55, 0), Vector2(0, 0.55), Vector2(0, -0.55)]:
					low = minf(low, height(foot.get_center().x + q.x * foot.size.x * 0.5, foot.get_center().z + q.y * foot.size.z * 0.5))
				t.origin.y -= maxf(0.0, foot.position.y - (low - 0.07 * foot.size.y))
			var key := Vector2i(int(floor(r[0] / 40.0)), int(floor(r[2] / 40.0))) if small else Vector2i(int(floor(r[0] / 110.0)), int(floor(r[2] / 110.0)))
			if not bins.has(key):
				var a: Array[Transform3D] = []
				bins[key] = a
			bins[key].append(t)
			if k.begins_with("boulder") or k == "spire":
				solid(m, t)
		for b in bins:
			Props.many(self, m, Props.rock_material(k), bins[b], 60.0 if small else 260.0, not small)

func solid(m: Mesh, t: Transform3D) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = m.create_convex_shape(true, true)
	b.add_child(c)
	add_child(b)
	# a body can't be scaled, so its shape's points are
	var pts := (c.shape as ConvexPolygonShape3D).points
	for i in pts.size():
		pts[i] = t.basis * pts[i]
	(c.shape as ConvexPolygonShape3D).points = pts
	b.position = t.origin

func rock(k: String, at: Vector3, yaw: float, size: Vector3, tilt := Vector2.ZERO, hard := true) -> void:
	var t := Transform3D(Basis.from_euler(Vector3(tilt.x, yaw, tilt.y)).scaled_local(size), at)
	var i := MeshInstance3D.new()
	i.mesh = Props.mesh(k)
	i.material_override = Props.rock_material(k)
	i.transform = t
	add_child(i)
	if hard:
		solid(i.mesh, t)

func _light() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var s := Sky.new()
	sky = ShaderMaterial.new()
	sky.shader = load("res://shaders/sky_mars.gdshader")
	sky.set_shader_parameter("macro", load("res://textures/macro.png"))
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_128
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.0
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 75.0
	sun.directional_shadow_split_1 = 0.13
	sun.shadow_blur = 1.2
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.6
	sun.light_angular_distance = 0.35
	add_child(sun)
	set_dusk(0.0)

func set_dusk(v: float) -> void:
	dusk = clampf(v, 0.0, 1.0)
	var el := deg_to_rad(lerpf(27.0, 3.2, pow(dusk, 0.8)))
	var az := deg_to_rad(lerpf(-128.0, -38.0, dusk))              # from the west round toward the ridge
	var d := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun.look_at_from_position(d * 10.0, Vector3.ZERO)
	sky.set_shader_parameter("sun", d)
	sky.set_shader_parameter("dusk", smoothstep(0.35, 1.0, dusk))
	sun.light_color = Color(1.0, 0.86, 0.70).lerp(Color(0.80, 0.88, 1.0), smoothstep(0.55, 1.0, dusk))
	sun.light_energy = lerpf(3.1, 1.25, smoothstep(0.4, 1.0, dusk))
	env.ambient_light_energy = lerpf(1.0, 1.5, dusk)
	env.fog_light_color = Color(0.70, 0.44, 0.27).lerp(Color(0.20, 0.125, 0.10), smoothstep(0.35, 1.0, dusk))
	env.fog_sun_scatter = lerpf(0.11, 0.17, dusk)
	# Low sun, cooler skylight in shadow. Preserve separation from the dust.
	env.ambient_light_sky_contribution = lerpf(0.94,0.71,dusk)
	env.ambient_light_color = Color("ffe6cb").lerp(Color("859bc7"),dusk)
	env.tonemap_exposure = lerpf(1.12,1.25,dusk)
	env.fog_density = lerpf(0.0011, 0.0019, dusk)
	for pm in _pm:
		_sunlit(pm)

## Early. The sun's low over the other side, and it's blue around it. Then dust comes: 0 is a clear morning, 1 is none at all.
func set_morning(hour: float, haze := 0.0) -> void:
	dusk = 0.0
	var el := deg_to_rad(lerpf(11.0, 24.0, hour))
	var az := deg_to_rad(lerpf(52.0, 74.0, hour))
	var d := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun.look_at_from_position(d * 10.0, Vector3.ZERO)
	sky.set_shader_parameter("sun", d)
	sky.set_shader_parameter("dusk", lerpf(0.52, 0.30, hour) + haze * 0.1)
	sun.light_color = Color(1.0, 0.88, 0.76).lerp(Color(1.0, 0.74, 0.55), haze)
	sun.light_energy = lerpf(2.5, 0.55, haze)
	sun.shadow_opacity = lerpf(1.0, 0.35, haze)
	env.ambient_light_energy = lerpf(1.15, 1.25, haze)
	env.fog_light_color = Color(0.55, 0.36, 0.25).lerp(Color(0.40, 0.25, 0.155), haze)
	env.fog_sun_scatter = lerpf(0.16, 0.05, haze)
	env.fog_density = lerpf(0.0020, 0.030, haze * haze)
	env.fog_sky_affect = haze * 0.96
	env.adjustment_saturation = lerpf(1.0, 0.72, haze)
	for pm in _pm:
		_sunlit(pm)
		pm.set_shader_parameter("strength", lerpf(1.0, 0.55, haze))

## After the sun's gone: starlight, and whatever you brought.
func set_night() -> void:
	set_dusk(1.0)
	sky.set_shader_parameter("night", 1.0)
	sun.look_at_from_position(Vector3(4.0, 6.0, 5.0), Vector3.ZERO)
	sun.light_color = Color(0.55, 0.68, 1.0)
	sun.light_energy = 0.16
	sun.shadow_enabled = false
	env.ambient_light_energy = 0.30
	env.fog_light_color = Color(0.012, 0.015, 0.025)
	env.fog_sun_scatter = 0.0
	env.fog_density = 0.006
	for pm in _pm:
		_sunlit(pm)
		pm.set_shader_parameter("strength", 0.6)

func _prints() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Array in data.prints:
		_print(st, p[0], p[1], p[2], 0.38, 0.48, -1.0 if (int(p[0] * 1000) % 2) else 1.0)
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = print_material(0.75)
	m.name = "OldPrints"
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	# and the ones being made now
	tracks = MultiMesh.new()
	tracks.transform_format = MultiMesh.TRANSFORM_3D
	var q := PlaneMesh.new()
	q.size = Vector2(0.38, 0.48)
	q.subdivide_depth = 2
	tracks.mesh = q
	tracks.instance_count = 240
	for i in 240:
		tracks.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -99, 0)))
	var ti := MultiMeshInstance3D.new()
	ti.multimesh = tracks
	ti.material_override = print_material(0.1)
	ti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ti.custom_aabb = AABB(Vector3(-250, -60, -350), Vector3(500, 120, 500))
	add_child(ti)

var _pm: Array[ShaderMaterial] = []

func print_material(age: float) -> ShaderMaterial:
	var pm := ShaderMaterial.new()
	_pm.append(pm)
	_sunlit(pm)
	pm.shader = load("res://shaders/print.gdshader")
	pm.set_shader_parameter("print", load("res://textures/print.png"))
	pm.set_shader_parameter("age", age)
	return pm

func _print(st: SurfaceTool, x: float, z: float, a: float, w: float, l: float, flip: float) -> void:
	var r := Vector3(cos(a), 0, -sin(a)) * w * 0.5 * flip
	var f := Vector3(-sin(a), 0, -cos(a)) * l * 0.5
	for j in 3:
		for i in 1:
			var c := [Vector2(-1, 1 - j * 0.6667), Vector2(1, 1 - j * 0.6667), Vector2(-1, 1 - (j + 1) * 0.6667), Vector2(1, 1 - (j + 1) * 0.6667)]
			for k in ([0, 1, 2, 1, 3, 2] if flip > 0 else [0, 2, 1, 1, 2, 3]):
				var q: Vector2 = c[k]
				var p := Vector3(x, 0, z) + r * q.x + f * q.y
				st.set_uv(Vector2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5))
				st.set_normal(normal(p.x, p.z))
				st.set_color(Color(1, 1, 1, 1))
				st.add_vertex(on_ground(p.x, p.z, 0.012))

func _sunlit(pm: ShaderMaterial) -> void:
	if sun:
		pm.set_shader_parameter("sun", sun.basis.z)

var _puffs: Array[GPUParticles3D] = []
var _puff := 0

## Dust, the way it goes up in thin air: in a sheet, further than you'd think, and straight back down with nothing to hold it.
func puff(at: Vector3, k := 0.4, way := Vector3.ZERO) -> void:
	if _puffs.is_empty():
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = load("res://textures/puff.png")
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.15
		q.material = m
		var c := CurveTexture.new()
		var cv := Curve.new()
		cv.add_point(Vector2(0, 0.45))
		cv.add_point(Vector2(0.3, 1.0))
		cv.add_point(Vector2(1, 1.7))
		cv.max_value = 2.0
		c.curve = cv
		var fd := Gradient.new()
		fd.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
		fd.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var ft := GradientTexture1D.new()
		ft.gradient = fd
		for i in 8:
			var p := GPUParticles3D.new()
			p.amount = 18
			p.lifetime = 1.35
			p.one_shot = true
			p.emitting = false
			p.explosiveness = 0.96
			p.local_coords = false
			p.draw_pass_1 = q
			p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
			var pm := ParticleProcessMaterial.new()
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			pm.emission_sphere_radius = 0.09
			pm.spread = 62.0
			pm.gravity = Vector3(0, -3.71, 0)
			pm.scale_min = 0.5
			pm.scale_max = 1.5
			pm.scale_curve = c
			pm.color_ramp = ft
			p.process_material = pm
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(p)
			_puffs.append(p)
	var n := _puffs[_puff]
	_puff = (_puff + 1) % _puffs.size()
	var pm := n.process_material as ParticleProcessMaterial
	pm.direction = (Vector3.UP + way * 0.8).normalized()
	pm.initial_velocity_min = 0.25 + k * 0.5
	pm.initial_velocity_max = 0.6 + k * 1.7
	var lit := clampf(sun.light_energy * 0.24, 0.10, 0.80) if sun else 0.5
	pm.color = Color(0.66 * lit + 0.05, 0.40 * lit + 0.03, 0.26 * lit + 0.02, clampf(0.16 + k * 0.34, 0.0, 0.5))
	n.amount_ratio = clampf(0.35 + k * 0.65, 0.0, 1.0)
	n.global_position = at + Vector3.UP * 0.03
	n.restart()

func track(at: Vector3, yaw: float, foot: int, k := 0.22) -> void:
	if absf(at.y - height(at.x, at.z)) > 0.25:
		return
	var b := Basis(Vector3.UP, yaw)
	var p := at + b.x * 0.13 * foot
	var n := normal(p.x, p.z)
	var x := b.x * foot
	var z := x.cross(n).normalized() * foot
	tracks.set_instance_transform(_track, Transform3D(Basis(x, n, b.z), on_ground(p.x, p.z, 0.014)))
	_track = (_track + 1) % tracks.instance_count
	puff(Vector3(p.x, height(p.x, p.z), p.z), k, b.z * 0.5)

## The mast stands up straight on ground that doesn't. Each leg is as long as it has to be.
func _mast() -> void:
	var paint := hull_material(0.8, 0.25)
	mast = _place("mast", on_ground(-8, -4.5), Vector3(0, 0.4, 0), paint, false)
	var leg: MeshInstance3D = mast.find_child("leg", true, false)
	var foot: MeshInstance3D = mast.find_child("foot", true, false)
	var rod := CylinderMesh.new()
	rod.top_radius = 0.012
	rod.bottom_radius = 0.012
	rod.height = 1.0
	rod.radial_segments = 10
	rod.rings = 1
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.36, 0.35, 0.33)
	steel.metallic = 0.6
	steel.roughness = 0.5
	for k in 3:
		var out := Basis(Vector3.UP, 0.4) * Vector3(cos(TAU * k / 3.0), 0, -sin(TAU * k / 3.0))
		var pin := mast.position + out * 0.175 + Vector3.UP * 1.65
		var at := on_ground(mast.position.x + out.x * 1.12, mast.position.z + out.z * 1.12)
		var n := normal(at.x, at.z)
		var f := foot if k == 0 else foot.duplicate() as MeshInstance3D
		if k > 0:
			mast.add_child(f)
		f.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)), at + n * 0.004)
		var ankle := at + n * 0.085
		var l := leg if k == 0 else leg.duplicate() as MeshInstance3D
		if k > 0:
			mast.add_child(l)
		var y := (pin - ankle).normalized()
		var x := y.cross(out).normalized()
		l.global_transform = Transform3D(Basis(x, y * pin.distance_to(ankle), x.cross(y)), pin)
		# a brace from the lower ring to a third of the way down the leg
		var a := mast.position + out * 0.12 + Vector3.UP * 0.84
		var b := pin.lerp(ankle, 0.50)
		var r := MeshInstance3D.new()
		r.mesh = rod
		r.material_override = steel
		mast.add_child(r)
		var v := (b - a).normalized()
		var s := v.cross(Vector3.UP).normalized()
		r.global_transform = Transform3D(Basis(s, v * a.distance_to(b), s.cross(v)), (a + b) * 0.5)
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var p := CylinderShape3D.new()
	p.radius = 0.24
	p.height = 2.6
	c.shape = p
	c.position.y = 1.3
	body.add_child(c)
	add_child(body)
	body.position = mast.position

## Somebody else's boot, the size of their boot.
func track_of(at: Vector3, yaw: float, foot: int, k: float, v: float) -> void:
	if not is_visible_in_tree() or absf(at.y - height(at.x, at.z)) > 0.3 * k + 0.1:
		return
	var b := Basis(Vector3.UP, yaw)
	var n := normal(at.x, at.z)
	var x := b.x * foot
	tracks.set_instance_transform(_track, Transform3D(Basis(x * (0.55 + 0.45 * k), n, b.z * (0.45 + 0.55 * k)), on_ground(at.x, at.z, 0.014)))
	_track = (_track + 1) % tracks.instance_count
	if v > 0.5:
		puff(on_ground(at.x, at.z), 0.12 * k * v, b.z * 0.4)

static func hull_material(tile := 0.35, dusty := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/hull.gdshader")
	m.set_shader_parameter("plate", load("res://textures/g_plate.png"))
	m.set_shader_parameter("rust", load("res://textures/g_rust.png"))
	m.set_shader_parameter("macro", load("res://textures/macro.png"))
	m.set_shader_parameter("tile", tile)
	m.set_shader_parameter("dusty", dusty)
	return m

var capsule: Node3D
var hatch: MeshInstance3D
var providence: Node3D
var mast: Node3D
var lamp: OmniLight3D

func _place(n: String, at: Vector3, rot: Vector3, mat: Material, solid_ := true) -> Node3D:
	var s := (load("res://models/%s.glb" % n) as PackedScene).instantiate() as Node3D
	add_child(s)
	s.position = at
	s.rotation = rot
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mat
		if solid_:
			m.create_trimesh_collision()
	return s

func _ships() -> void:
	var paint := hull_material(0.42, 0.8)
	paint.set_shader_parameter("inside", 1.0)
	capsule = _place("capsule", on_ground(0, 0.8, 0.12), Vector3(deg_to_rad(-9), deg_to_rad(4), deg_to_rad(6)), paint)
	hatch = capsule.find_child("hatch", true, false)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 1.6
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 2.2, 0)
	capsule.add_child(lamp)
	_mast()
	var y := height(-26, -250)
	providence = _place("providence", Vector3(-22, y + 5.0, -238), Vector3(0, deg_to_rad(11), deg_to_rad(-2)), hull_material(0.16, 1.15), false)
	providence.scale = Vector3.ONE * 1.3
	var fore: Node3D = providence.find_child("fore", true, false)
	fore.rotation = Vector3(0.22, 0.10, 0.075)
	fore.position.y -= 0.6
	(providence.find_child("aft", true, false) as Node3D).rotation = Vector3(-0.3, -0.05, 0.03)
