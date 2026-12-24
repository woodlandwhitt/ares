class_name ClimbLook
extends MarsLook
## Chapter 5 to look at: the mesa, the antenna on it, the first crew's markers, a sky with one star too many, and a storm.

const F := Vector2(-0.6187, -0.7857)      # from the top toward camp, which is also toward the sunset
const R := Vector2(0.7857, -0.6187)       # and right of that
const TOP := Vector2(148, 188)
const BEARING := -0.6671                  # F, as an angle from north
# the first crew's chart: [degrees right of camp, degrees up, how bright]
const KETTLE := [[-30, 30, 1.0], [-22, 33, 0.8], [-20, 26, 0.9], [-29, 23, 0.7], [-14, 37, 0.8]]
const WALK := [[12, 20, 0.7], [17, 25, 0.9], [23, 24, 0.8], [29, 29, 1.0], [36, 28, 0.7]]
const DOG := [[-8, 48, 0.8], [0, 51, 1.0], [5, 46, 0.7], [10, 50, 0.8]]
const HAT := [[30, 44, 0.9], [36, 48, 1.0], [42, 43, 0.8]]
const LONERS := [[-44, 40, 0.9], [4, 34, 0.8], [-8, 20, 0.7], [21, 37, 0.8], [48, 20, 0.9]]
const EARTH := [0, 26, 1.35]

var up: PackedVector3Array                # the way up: x, how high, z
var seg: PackedFloat32Array               # and how far along each corner is
var homeward: PackedVector2Array
var wrong: Array[PackedVector2Array] = []
var ledge := Vector2.ZERO                 # where it starts and stops, along the way up
var stars: Node3D
var star_mat: ShaderMaterial
var wall: MeshInstance3D
var veil: MeshInstance3D
var gusts: MultiMeshInstance3D
var devil: MeshInstance3D
var tower: Node3D
var yoke: Node3D
var dish: Node3D
var desk: Node3D
var markers: Array[Node3D] = []
var spoons: Array[Node3D] = []
var parts := {}
var storm := 0.0
var above := 0.0                          # 1 = your head's out of the top of it
var _sway := 0.0

static func ba(a: float, b: float) -> Vector2:
	return TOP + F * b + R * a

static func ab(p: Vector3) -> Vector2:
	var d := Vector2(p.x, p.z) - TOP
	return Vector2(d.dot(R), d.dot(F))

func setup() -> void:
	land = "climb"
	super()
	sun.shadow_bias = 0.10
	sun.shadow_normal_bias = 4.0                                # it's nearly flat to the ground up here
	for p: Array in data.up:
		up.append(Vector3(p[0], p[2], p[1]))
	seg.append(0.0)
	for i in range(1, up.size()):
		seg.append(seg[i - 1] + Vector2(up[i].x - up[i - 1].x, up[i].z - up[i - 1].z).length())
	ledge = Vector2(data.ledge[0], data.ledge[1])
	for p: Array in data.homeward:
		homeward.append(Vector2(p[0], p[1]))
	for w: Array in data.wrong:
		wrong.append(PackedVector2Array([Vector2(w[0][0], w[0][1]), Vector2(w[1][0], w[1][1])]))
	providence.position.y = -14.5
	mast.visible = true
	_built()
	_sky()
	_weather()
	set_dusk(0.62)

## The nearest point on the way up: x is how far along it is, y is how far off to the sunset side.
func along(p: Vector3) -> Vector2:
	var best := 1e9
	var r := Vector2.ZERO
	var q := Vector2(p.x, p.z)
	for i in up.size() - 1:
		var a := Vector2(up[i].x, up[i].z)
		var v := Vector2(up[i + 1].x, up[i + 1].z) - a
		var t := clampf((q - a).dot(v) / v.length_squared(), 0.0, 1.0)
		var d := q - a - v * t
		if d.length() < best:
			best = d.length()
			r = Vector2(seg[i] + t * v.length(), d.length() * signf(v.y * d.x - v.x * d.y))
	return r

## A place on the way up: so far along, so far to the sunset side.
func way(u: float, off := 0.0) -> Vector3:
	for i in up.size() - 1:
		if u <= seg[i + 1] or i == up.size() - 2:
			var a := Vector2(up[i].x, up[i].z)
			var v := Vector2(up[i + 1].x, up[i + 1].z) - a
			var p := a + v * clampf((u - seg[i]) / v.length(), 0.0, 1.0) + Vector2(v.y, -v.x).normalized() * off
			return on_ground(p.x, p.y)
	return Vector3.ZERO

## How wide the ledge is, either side of its middle.
func wide(s: float) -> float:
	var l := ledge.y - ledge.x
	var neck := maxf(smoothstep(5.0, 1.5, absf(s - l * 0.40)), smoothstep(5.0, 1.5, absf(s - l * 0.74)))
	return (4.2 + 1.5 * sin(s / 6.5)) * (1.0 - neck) + 1.75 * neck

func _own(m: Node3D) -> Node3D:
	m.owner = null
	m.get_parent().remove_child(m)
	return m

func _built() -> void:
	var s := (load("res://models/antenna.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		parts[String(m.name)] = _own(m)
	s.free()
	var steel := hull_material(0.9, 0.35)
	var t := ba(7.5, -3.5)
	tower = Node3D.new()
	add_child(tower)
	tower.position = on_ground(t.x, t.y, -0.05)
	for k in ["tower", "yoke", "dish"]:
		(parts[k] as MeshInstance3D).visibility_range_end = 0.0
	tower.add_child(parts.tower)
	(parts.tower as MeshInstance3D).create_trimesh_collision()
	yoke = parts.yoke
	tower.add_child(yoke)
	yoke.position.y = 5.45
	dish = parts.dish
	yoke.add_child(dish)
	dish.position.y = 1.15
	yoke.rotation.y = 2.2
	dish.rotation.x = 0.25
	desk = Node3D.new()
	add_child(desk)
	var d := ba(1.5, 1.0)
	desk.position = on_ground(d.x, d.y, -0.02)
	desk.rotation.y = atan2(-F.x, -F.y)
	desk.add_child(parts.desk)
	var plate := MeshInstance3D.new()                           # the chart, screwed to it. Close up you get the real one
	var face := QuadMesh.new()
	face.size = Vector2(1.22, 0.32)
	plate.mesh = face
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = load("res://textures/chart_small.png")
	ink.roughness = 0.5
	plate.material_override = ink
	plate.position = Vector3(0, 1.17, -0.052)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	desk.add_child(plate)
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.4, 1.35, 0.7)
	c.shape = b
	c.position.y = 0.68
	body.add_child(c)
	desk.add_child(body)
	# the markers. The second one's got spoons on it
	var l := ledge.y - ledge.x
	for i in 4:
		var at: Vector3 = [on_ground(9.5, 58.0), on_ground(13.2, 143.0), way(ledge.x + l * 0.24, -2.6), way(ledge.x + l * 0.585, -2.4)][i]
		var m := Node3D.new()
		add_child(m)
		m.position = at
		m.rotation.y = [0.2, 0.1, atan2(-F.x, -F.y) + PI, atan2(-F.x, -F.y) + PI][i]
		for k in ["marker", "button", "lamp"]:
			var q := (parts[k] as MeshInstance3D).duplicate() as MeshInstance3D
			m.add_child(q)
		var g := OmniLight3D.new()
		g.light_color = Color(1.0, 0.66, 0.36)
		g.light_energy = 0.9
		g.omni_range = 5.0
		g.position.y = 2.75
		m.add_child(g)
		m.set_meta("light", g)
		if i == 1:
			for k in 6:
				var sp: Node3D = parts["spoon_%d" % k]
				m.add_child(sp)
				spoons.append(sp)
		markers.append(m)
	# frost, where the sun hasn't been
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.72, 0.84, 0.95)
	ice.roughness = 0.08
	ice.metallic_specular = 0.9
	ice.emission_enabled = true
	ice.emission = Color(0.10, 0.16, 0.24)
	ice.rim_enabled = true
	ice.rim = 0.8
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var spots: Array[Transform3D] = []
	for i in 34:
		var p := on_ground(r.randf_range(7.0, 14.5), 84.6 + r.randf_range(-0.7, 1.6), -0.01)
		spots.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.8, 2.6)), p))
	for i in 60:
		var u := r.randf_range(215.0, 316.0)
		spots.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.6, 1.9)), way(u, -r.randf_range(4.2, 6.5))))
	Props.many(self, (parts.frost as MeshInstance3D).mesh, ice, spots, 70.0, false)
	# an arch, made by weather for somebody shorter
	rock("slab", on_ground(18.0, 150.0) + Vector3(0, 2.62, 0), 0.2, Vector3(4.1, 2.3, 2.0), Vector2(0.04, -0.03))
	rock("boulder_a", on_ground(14.6, 149.6, -0.6), 0.7, Vector3(1.5, 2.6, 1.6))
	rock("boulder_c", on_ground(21.6, 150.6, -0.6), 2.1, Vector3(1.6, 3.0, 1.7))
	# and things to go round, on the way down
	for q: Array in [[-3.6, 40, 0.5], [3.4, 51, 2.0], [-0.6, 64, 4.0], [5.2, 74, 1.0], [-5.4, 82, 3.0]]:
		var p := ba(q[0], q[1])
		rock("spire", on_ground(p.x, p.y, -0.3), q[2], Vector3(0.9, 1.3, 0.9))

# ---- the sky ----------------------------------------------------------------------------------------------------------

static func aim(az: float, el: float) -> Vector3:
	var a := BEARING + deg_to_rad(az)
	var e := deg_to_rad(el)
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))

static func charted() -> Array:
	return KETTLE + WALK + DOG + HAT + LONERS

func _sky() -> void:
	sky.set_shader_parameter("few", 1.0)
	stars = Node3D.new()
	add_child(stars)
	star_mat = ShaderMaterial.new()
	star_mat.shader = load("res://shaders/star.gdshader")
	var all := charted()
	all.append(EARTH)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = all.size()
	for i in all.size():
		var st: Array = all[i]
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 62.0 * (0.62 + 0.45 * float(st[2]))), aim(st[0], st[1]) * 3000.0))
		# Earth's a bit bluer than the rest. Only a bit
		mm.set_instance_custom_data(i, Color(0.62, 0.80, 1.0) if i == all.size() - 1 else Color(1.0, 0.95, 0.88).lerp(Color(0.86, 0.90, 1.0), fmod(i * 0.37, 1.0)))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = star_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -4000, Vector3.ONE * 8000)
	stars.add_child(m)

# ---- weather ----------------------------------------------------------------------------------------------------------

func _sheet(shader: String, m: Mesh, box := AABB()) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/%s.gdshader" % shader)
	if shader != "gust":
		s.set_shader_parameter("macro", load("res://textures/macro.png"))
	if shader == "stormwall":
		s.set_shader_parameter("storm", load("res://textures/g_storm.png"))
	i.material_override = s
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if box.size != Vector3.ZERO:
		i.custom_aabb = box
	add_child(i)
	return i

func _weather() -> void:
	# the front: part of a great ring, with the sun behind the middle of it
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for i in n:
		var a := [BEARING + lerpf(-1.9, 1.9, i / float(n)), BEARING + lerpf(-1.9, 1.9, (i + 1) / float(n))]
		var p := func(k: int, y: float) -> void:
			st.set_uv(Vector2((i + k) / float(n), y))
			st.add_vertex(Vector3(sin(a[k]), y, -cos(a[k])))
		for c in [[0, 0.0], [0, 1.0], [1, 1.0], [0, 0.0], [1, 1.0], [1, 0.0]]:
			p.call(c[0], c[1])
	wall = _sheet("stormwall", st.commit(), AABB(Vector3(-1, 0, -1), Vector3(2, 1, 2)))
	wall.visible = false
	var pl := PlaneMesh.new()
	pl.size = Vector2(520, 520)
	pl.subdivide_width = 72
	pl.subdivide_depth = 72
	veil = _sheet("veil", pl, AABB(Vector3(-260, -6, -260), Vector3(520, 12, 520)))
	(veil.material_override as ShaderMaterial).set_shader_parameter("sun", Vector3(F.x, 0.05, F.y))
	veil.visible = false
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = 190
	gusts = MultiMeshInstance3D.new()
	gusts.multimesh = mm
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/gust.gdshader")
	gm.set_shader_parameter("wind", Vector3(-F.x, -0.05, -F.y))
	gusts.material_override = gm
	gusts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gusts.custom_aabb = AABB(Vector3.ONE * -9000, Vector3.ONE * 18000)
	gusts.visible = false
	add_child(gusts)
	# and one small one, with nothing to do
	var ds := SurfaceTool.new()
	ds.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 14:
		for i in 20:
			for c in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var h: float = (j + c[1]) / 14.0
				var a: float = (i + c[0]) / 20.0 * TAU
				var w: float = 0.7 + 5.2 * h * h + 0.9 * h
				ds.set_uv(Vector2((i + c[0]) / 20.0, h))
				ds.set_normal(Vector3(cos(a), 0.0, sin(a)))
				ds.add_vertex(Vector3(cos(a) * w, h * 38.0, sin(a) * w))
	devil = _sheet("dust_devil", ds.commit(), AABB(Vector3(-12, 0, -12), Vector3(24, 40, 24)))

## How far off the front is, in metres. 0 or less: it's here.
func front(dist: float) -> void:
	wall.visible = dist > 60.0 and dist < 2600.0
	wall.position = Vector3(TOP.x, -30, TOP.y)
	wall.scale = Vector3(dist, 330.0, dist)
	var m := wall.material_override as ShaderMaterial
	m.set_shader_parameter("amount", smoothstep(2600.0, 1900.0, dist))
	m.set_shader_parameter("across", dist * 3.8 / 880.0)          # so the puffs keep their shape, and grow
	m.set_shader_parameter("near", smoothstep(700.0, 100.0, dist))

## The storm itself: 0 is a clear evening, 1 is your own hands and not much else. eye is where you're looking from.
func set_storm(v: float, over: float, eye: Vector3) -> void:
	storm = v
	above = over
	set_dusk(1.0)
	var g := height(eye.x, eye.z)
	sun.light_energy = lerpf(1.25, 0.30, v)
	sun.shadow_opacity = 1.0 - v
	env.ambient_light_energy = lerpf(1.5, lerpf(2.3, 1.7, over), v)
	env.fog_light_color = Color(0.20, 0.125, 0.10).lerp(Color(0.43, 0.255, 0.155), v * (1.0 - 0.8 * over))
	(wall.material_override as ShaderMaterial).set_shader_parameter("inside", smoothstep(0.0, 0.5, v))
	(wall.material_override as ShaderMaterial).set_shader_parameter("air", env.fog_light_color)
	env.fog_sun_scatter = lerpf(0.13, 0.0, v)
	env.fog_density = lerpf(lerpf(0.0019, 0.088, pow(v, 1.6)), 0.004, over)
	env.fog_sky_affect = v * (1.0 - over)
	env.fog_height = g + 4.4
	env.fog_height_density = over * v * 1.3
	env.adjustment_saturation = lerpf(1.0, 0.82, v * (1.0 - over))
	gusts.visible = v > 0.05
	(gusts.material_override as ShaderMaterial).set_shader_parameter("amount", v * (1.0 - over * 0.8))
	veil.visible = over * v > 0.02
	veil.position = Vector3(eye.x, g + 4.7, eye.z)
	(veil.material_override as ShaderMaterial).set_shader_parameter("amount", smoothstep(0.0, 0.7, over) * v)
	star_mat.set_shader_parameter("amount", lerpf(1.0, over, v))

func follow(eye: Vector3) -> void:
	stars.global_position = eye

## Turn the dish to a place in the sky.
func point(d: Vector3, dt: float) -> float:
	var y := atan2(-d.x, -d.z)
	var e := atan2(d.y, Vector2(d.x, d.z).length())
	var k := 1.0 - exp(-dt * 1.6)
	yoke.rotation.y = lerp_angle(yoke.rotation.y, y - tower.rotation.y, k)
	dish.rotation.x = lerp_angle(dish.rotation.x, e, k)
	return absf(angle_difference(yoke.rotation.y, y)) + absf(angle_difference(dish.rotation.x, e))

func _process(dt: float) -> void:
	_sway += dt
	for i in spoons.size():
		spoons[i].rotation = Vector3(sin(_sway * 1.7 + i) * 0.22, 0, sin(_sway * 2.1 + i * 1.9) * 0.30)
	if devil.visible:
		var p := ba(-62.0 + sin(_sway * 0.05) * 26.0, 128.0 + cos(_sway * 0.037) * 16.0)
		devil.position = on_ground(p.x, p.y, -0.5)
