class_name Tube
extends Node3D
## Under the ship: eighty metres of lava tube, strung with wire. The horns never stop, so the suits never stop.

const WHOSE := ["marsh", "crewman", "pruitt", "delacroix", "okafor", "human"]      # who's in which place, going round
var data: Dictionary = Game.read_json("res://data/tube.json")
var set_: Baked
var env: Environment
var heads: Array = []                     # {node, mat, light, who, glow, want}
var stands: Array = []                    # the six new ones: {at, who, light}
var seventh: Node3D
var ring: Vector3
var dawn: Dawn
var horns: Array[Vector3] = []
var way: Array[Vector3] = []
var dim := 1.0
var _dim := 1.0
var _bulbs: StandardMaterial3D
var ends: Array[StaticBody3D] = []
var _h: PackedFloat32Array
var _t := 0.0

func _ready() -> void:
	set_ = Baked.new()
	add_child(set_)
	set_.setup("tube", 0.9, Color(1, 1, 1), 5.2, Hall.PAINT, 40.0)
	set_.only_people = true
	set_.lights("tube", 0.24, 6.5, false, 16.0)
	_h = PackedFloat32Array(data.height.h)
	ring = Vector3(data.ring[0], data.ring[1], data.ring[2])
	for a: Array in data.speakers:
		horns.append(Vector3(a[0], a[1], a[2]))
	for a: Array in data.way:
		way.append(Vector3(a[0], height(a[0], a[1]), a[1]))
	_air()
	for k in set_.parts:
		if String(k).begins_with("lm_rock"):
			(set_.parts[k] as MeshInstance3D).create_trimesh_collision()
	for z: float in [-0.35, 83.6]:                          # the ends of it
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var x := BoxShape3D.new()
		x.size = Vector3(60, 60, 0.4)
		c.shape = x
		b.add_child(c)
		b.position = Vector3(_mid(z), 0, z)
		add_child(b)
		ends.append(b)
	_heads()
	_lamps()
	dawn = Dawn.new()
	add_child(dawn)
	var z := 83.6
	dawn.setup(Vector3(_mid(z), height(_mid(z), z), z), 21.0, 4.2)
	# the morning's already in the stored light. The sun itself mustn't shine through solid rock
	for k in set_.parts:
		(set_.parts[k] as MeshInstance3D).layers = 2
	for l: DirectionalLight3D in dawn.find_children("*", "DirectionalLight3D", true, false):
		l.light_cull_mask &= ~2

func height(x: float, z: float) -> float:
	var g: Dictionary = data.height
	var u := clampf((x - float(g.x0)) / float(g.dx), 0.0, float(g.nx) - 1.001)
	var v := clampf((z - float(g.z0)) / float(g.dz), 0.0, float(g.nz) - 1.001)
	var i := int(u)
	var j := int(v)
	var n := int(g.nx)
	return lerpf(lerpf(_h[j * n + i], _h[j * n + i + 1], u - i), lerpf(_h[(j + 1) * n + i], _h[(j + 1) * n + i + 1], u - i), v - j)

func _along(a: Array, z: float) -> float:
	var u := clampf(z * 0.5, 0.0, a.size() - 1.001)
	return lerpf(a[int(u)], a[int(u) + 1], u - int(u))

func _mid(z: float) -> float:
	return _along(data.mid, z)

func wide(z: float) -> float:
	return _along(data.wide, z)

func at(z: float, u := 0.0) -> Vector3:
	var x := _mid(z) + u * wide(z)
	return Vector3(x, height(x, z), z)

## Which way they walk, from here to there. Nobody goes through the ring unless what they're after is in it.
func path(from: Vector3, to: Vector3, into := false, last := 80.0) -> PackedVector3Array:
	var r := PackedVector3Array([from])
	var goal := to
	var lim := wide(to.z) * 0.70
	goal.x = clampf(to.x, _mid(to.z) - lim, _mid(to.z) + lim)
	goal.z = clampf(goal.z, 12.0, last)
	var c := Vector2(ring.x, ring.z)
	var a := Vector2(from.x, from.z)
	var b := Vector2(goal.x, goal.z)
	if (b - c).length() < 3.9 and not into:
		b = c + (b - c).normalized() * 3.9 if (b - c).length() > 0.1 else c + Vector2(3.9, 0)
	var near := Geometry2D.get_closest_point_to_segment(c, a, b)
	if near.distance_to(c) < 3.7 and a.distance_to(c) > 3.0:
		var side := (near - c).normalized() if near.distance_to(c) > 0.05 else (b - a).orthogonal().normalized()
		var m := c + side * 4.6
		r.append(Vector3(m.x, 0, m.y))
	r.append(Vector3(b.x, 0, b.y))
	# the tube bends, and a straight line doesn't
	var o := PackedVector3Array([from])
	for i in range(1, r.size()):
		var p := r[i - 1]
		var q := r[i]
		var n := maxi(1, ceili(absf(q.z - p.z) / 4.0))
		for k in range(1, n + 1):
			var v := p.lerp(q, float(k) / n)
			var w := wide(v.z) * 0.58
			if k < n:
				v.x = clampf(v.x, _mid(v.z) - w, _mid(v.z) + w)
			o.append(v)
	return o

func _air() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.008, 0.007)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.58, 0.44)
	env.ambient_light_energy = 0.20
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.3
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.095, 0.052, 0.034)
	env.fog_density = 0.016
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.02
	we.environment = env
	add_child(we)

## What each head sits in: a cup, welded to the top of its post.
func _cups() -> void:
	var at: Array[Vector3] = []
	for a: Array in data.places:
		at.append(Vector3(a[0], float(a[1]) + float(a[3]) - 0.245, a[2]))
	for a: Array in data.new:
		at.append(Vector3(a[0], float(a[1]) + float(a[3]) - 0.335, a[2]))
	var c := CylinderMesh.new()
	c.top_radius = 0.143
	c.bottom_radius = 0.032
	c.height = 0.09
	c.radial_segments = 28
	c.rings = 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = c
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, Transform3D(Basis(), at[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("5a3a28")
	m.metallic = 0.4
	m.roughness = 0.6
	mi.material_override = m
	mi.layers = 2
	add_child(mi)

func _heads() -> void:
	var void_ := load("res://shaders/void_glass.gdshader")
	var hat := CrewBody.hat("human")
	var r: float = CrewBody.INFO.human[0] * CrewBody.INFO.human[1]
	var ball := SphereMesh.new()
	ball.radius = r * 0.995
	ball.height = r * 1.99
	ball.radial_segments = 36
	ball.rings = 18
	_cups()
	for i in data.places.size():
		var a: Array = data.places[i]
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(a[0], float(a[1]) + float(a[3]), a[2])
		var to := ring - n.position
		n.rotation = Vector3(0.10, atan2(-to.x, -to.z), 0.05 * (1 if i % 2 else -1))
		var shell := MeshInstance3D.new()
		shell.mesh = hat
		shell.material_override = CrewBody.mat("human_suit")
		shell.rotation.y = PI
		n.add_child(shell)
		var g := MeshInstance3D.new()
		g.mesh = ball
		var m := ShaderMaterial.new()
		m.shader = void_
		g.material_override = m
		n.add_child(g)
		var l := OmniLight3D.new()
		l.light_color = Game.LISTENING
		l.omni_range = 2.6
		l.light_energy = 0.0
		l.position = Vector3(0, -0.1, -0.45)
		n.add_child(l)
		heads.append({"node": n, "mat": m, "light": l, "who": WHOSE[i], "glow": 0.12, "want": 0.12})
	for a: Array in data.new:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.66, 0.36)
		l.omni_range = 1.7
		l.light_energy = 0.25
		add_child(l)
		l.position = Vector3(a[0], float(a[1]) + float(a[3]) + 0.12, a[2]).move_toward(Vector3(ring.x, float(a[1]) + float(a[3]) + 0.12, ring.z), 0.25)
		stands.append({"at": Vector3(a[0], float(a[1]) + float(a[3]) - 0.14, a[2]), "who": a[5], "light": l, "yaw": float(a[4])})

## One of the crew's own helmets, where there was only a stand.
func fill(who: String) -> void:
	for s: Dictionary in stands:
		if s.who == who:
			var h := MeshInstance3D.new()
			h.mesh = CrewBody.hat(who)
			h.material_override = CrewBody.mat(who + "_suit")
			add_child(h)
			h.position = s.at + Vector3(0, 0.28, 0)
			var to: Vector3 = ring - s.at
			h.rotation.y = atan2(to.x, to.z)

## Somebody's gone and got another stand.
func one_more() -> void:
	if seventh:
		return
	seventh = Node3D.new()
	add_child(seventh)
	var a := 0.26 + PI / 12.0 + PI
	var p := Vector3(ring.x + sin(a) * 3.0, 0, ring.z + cos(a) * 3.0)
	p.y = height(p.x, p.z)
	seventh.position = p
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("7d8f4e")
	m.roughness = 0.6
	var c := CylinderMesh.new()
	c.top_radius = 0.024
	c.bottom_radius = 0.024
	c.height = 0.95
	var i := MeshInstance3D.new()
	i.mesh = c
	i.material_override = m
	i.position.y = 0.47
	seventh.add_child(i)
	var d := CylinderMesh.new()
	d.top_radius = 0.15
	d.bottom_radius = 0.15
	d.height = 0.035
	var j := MeshInstance3D.new()
	j.mesh = d
	j.material_override = m
	j.position.y = 0.01
	seventh.add_child(j)
	var k := CylinderMesh.new()
	k.top_radius = 0.10
	k.bottom_radius = 0.10
	k.height = 0.10
	var q := MeshInstance3D.new()
	q.mesh = k
	q.material_override = m
	q.position.y = 0.98
	q.rotation = Vector3(PI * 0.5, a, 0)
	seventh.add_child(q)

func _lamps() -> void:
	_bulbs = StandardMaterial3D.new()
	_bulbs.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bulbs.albedo_color = Color(5.0, 3.1, 1.5)
	var s := SphereMesh.new()
	s.radius = 0.030
	s.height = 0.066
	s.radial_segments = 10
	s.rings = 6
	var a: Array[Transform3D] = []
	for b: Array in data.bulbs:
		a.append(Transform3D(Basis(), Vector3(b[0], float(b[1]) - 0.055, b[2])))
	Props.many(self, s, _bulbs, a, 90.0, false)

func glow(who: String, on: bool) -> void:
	for h: Dictionary in heads:
		if h.who == who:
			h.want = 1.0 if on else 0.12

func _process(dt: float) -> void:
	_t += dt
	_dim = move_toward(_dim, dim, dt * 0.45)
	var f := _dim * (1.0 - 0.18 * float(randf() > 0.985))
	set_.set_power(1.0, f)
	_bulbs.albedo_color = Color(5.0, 3.1, 1.5) * f
	for h: Dictionary in heads:
		h.glow = move_toward(h.glow, h.want, dt * 3.0)
		h.mat.set_shader_parameter("glow", h.glow * (0.8 + 0.2 * sin(_t * 9.0 + h.node.position.x)) if h.want > 0.5 else h.glow)
		h.light.light_energy = h.glow * 1.1
