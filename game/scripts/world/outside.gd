class_name Outside
extends Node3D
## The end of the tunnel, from the other side: a cliff with a hole in it, the old ship on top, and the little one waiting.

var tube: Tube
var dawn: Dawn
var ship: Node3D
var ground_y := 0.0
var step: Vector3                         # where you stand at the door
var foot: Vector3                         # the bottom of the ladder
var out: Vector3                          # which way the door faces
var door: Node3D
var window: Node3D                        # the one that opens
var faces := {}                           # who's behind it
var _shutter: Node3D
var _dune := FastNoiseLite.new()
var _view: SubViewport
var _glow: MeshInstance3D
var _spill: OmniLight3D

func setup(t: Tube) -> void:
	tube = t
	dawn = t.dawn
	ship = dawn.ship
	for b in tube.ends:
		if b.position.z > 40.0:
			b.queue_free()
	tube.ends = tube.ends.filter(func(b): return b.position.z < 40.0)
	out = -(ship.basis.z).normalized()
	step = ship.to_global(Vector3(0, 2.84, -1.90))
	foot = ship.to_global(Vector3(0, 0, -3.35))
	foot.y = dawn.ground(foot.x, foot.z)
	ground_y = height(tube._mid(83.6), 84.0)
	_dune.frequency = 0.28
	_dune.seed = 4
	_land()
	_drift()
	_cliff()
	_solid()
	_window()
	_above()

func height(x: float, z: float) -> float:
	return dawn.ground(x, z)

## Whatever's on top, at the end of the tunnel or past it: rock, or ground, or the sand that's blown in.
func floor_y(x: float, z: float) -> float:
	return maxf(_bare(x, z), _sand(x, z))

func _bare(x: float, z: float) -> float:
	var t := tube.height(x, minf(z, 84.0))
	return t if z < 83.4 else (maxf(t, height(x, z)) if z < 84.05 else height(x, z))

func _sand(x: float, z: float) -> float:
	if z < 77.0 or z > 90.0:
		return -INF
	var u := absf(x - tube._mid(minf(z, 84.0))) / tube.wide(minf(z, 84.0))
	var a := lerpf(-0.22, 0.085, smoothstep(78.0, 83.6, z)) if z < 84.0 else lerpf(0.085, -0.16, smoothstep(84.2, 88.5, z))
	return lerpf(tube.height(x, minf(z, 84.0)), height(x, maxf(z, 83.6)), smoothstep(82.6, 84.8, z)) + a - 0.25 * smoothstep(0.72, 1.0, u) + _dune.get_noise_2d(x, z) * 0.10

## The middle of where there's anything to walk to.
func ring_mid() -> Vector3:
	return Vector3(ship.position.x - 2.0, 0, ship.position.z - 6.0)

func _land() -> void:
	var f := PackedVector3Array()
	var mid := tube._mid(83.6)
	const D := 1.5
	for j in 32:
		for i in 50:
			var x := mid + (i - 25) * D
			var z := 83.3 + j * D
			var a := Vector3(x, height(x, z), z)
			var b := Vector3(x + D, height(x + D, z), z)
			var c := Vector3(x, height(x, z + D), z + D)
			var d := Vector3(x + D, height(x + D, z + D), z + D)
			f.append_array([a, b, c, b, d, c])
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var q := ConcavePolygonShape3D.new()
	q.backface_collision = true
	q.set_faces(f)
	c.shape = q
	b.add_child(c)
	# you can walk about, but not away: the cliff on one side, and a ring of nothing in particular
	var wall := func(at: Vector3, size: Vector3, yaw: float) -> void:
		var k := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = size
		k.shape = s
		k.position = at
		k.rotation.y = yaw
		b.add_child(k)
	for s: float in [-1.0, 1.0]:
		wall.call(Vector3(mid + s * 24.4, ground_y + 10.0, 83.6), Vector3(32.0, 40.0, 1.0), 0.0)
	var c0 := ring_mid()
	for i in 30:
		var a := TAU * i / 30.0
		var p := c0 + Vector3(sin(a), 0, cos(a)) * 21.5
		if p.z > 78.0 and absf(p.x - mid) > 9.6 or p.z > 86.0:
			wall.call(Vector3(p.x, ground_y + 10.0, p.z), Vector3(4.8, 40.0, 0.6), a)
	for r: Array in dawn.rocks:
		var k := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.62 * float(r[1])
		k.shape = s
		k.position = (r[0] as Vector3) + Vector3.UP * 0.35 * float(r[1])
		b.add_child(k)
	add_child(b)

## Thirty years of sand, blown in at the door.
func _drift() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 44
	const NZ := 30
	for j in NZ + 1:
		var z := 77.2 + 12.4 * j / NZ
		for i in NX + 1:
			var x := tube._mid(minf(z, 84.0)) + (i / float(NX) * 2.0 - 1.0) * tube.wide(minf(z, 84.0)) * 1.02
			st.set_color(Color(0.0, 0.30, clampf(0.30 + (z - 77.0) * 0.12, 0.0, 1.0), 0.0))
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, _sand(x, z), z))
	for j in NZ:
		for i in NX:
			var k := j * (NX + 1) + i
			for q: int in [k, k + 1, k + NX + 1, k + 1, k + NX + 2, k + NX + 1]:
				st.add_index(q)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = land_paint(dawn)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.create_trimesh_collision()

func _cliff() -> void:
	ground_y = height(tube._mid(83.6), 84.0)
	add_child(cliff(rim_of(tube), Vector3(tube._mid(84.0), ground_y, 84.0), land_paint(dawn)))

static func land_paint(d: Dawn) -> Material:
	return (d.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override

static func rim_of(t: Tube) -> Array[Vector3]:
	var rim: Array[Vector3] = []
	var seen := {}
	for k in t.set_.parts:
		if String(k).begins_with("lm_rock"):
			var m: Mesh = (t.set_.parts[k] as MeshInstance3D).mesh
			for v: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if v.z > 83.95:
					var id := Vector2i(int(roundf(v.x * 60.0)), int(roundf(v.y * 60.0)))
					if not seen.has(id):
						seen[id] = true
						rim.append(v)
	return rim

## The rim's exactly the end of the tunnel. From there it goes out, and up, and back. `at` is on the ground in the middle of it.
static func cliff(rim: Array[Vector3], at: Vector3, paint: Material) -> MeshInstance3D:
	var c := at + Vector3.UP * 2.6
	rim.sort_custom(func(a, b): return atan2(a.y - c.y, a.x - c.x) < atan2(b.y - c.y, b.x - c.x))
	var n := FastNoiseLite.new()
	n.seed = 8
	n.frequency = 0.085
	n.fractal_octaves = 4
	const R := 26
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in rim:
		var d := Vector2(v.x - c.x, v.y - c.y).normalized()
		for j in R + 1:
			var s := pow(j / float(R), 2.1) * 95.0
			var up := d.y * s
			var y := v.y + (up if up < 9.0 else 9.0 + (up - 9.0) * 0.10)
			var x := v.x + d.x * s
			var k := smoothstep(0.0, 1.8, s)
			var z := v.z + sin(minf(1.0, s / 2.6) * PI) * 0.55 - maxf(0.0, up) * 0.16 - maxf(0.0, up - 8.0) * 1.1
			var q := n.get_noise_3d(x, y * 1.7, 3.0) * 3.0 + n.get_noise_3d(x * 4.0, y * 5.0, 9.0) * 0.55
			z += (q + absf(q) * 0.4) * k * smoothstep(0.0, 9.0, s + 3.0)
			y += n.get_noise_2d(x * 2.0, s * 2.0) * 1.2 * k
			y = maxf(y, at.y - 5.0)
			st.set_color(Color(1.0, 0.45, clampf(0.45 + s * 0.12, 0.0, 1.0), 0.0))
			st.add_vertex(Vector3(x, y, z))
	var w := R + 1
	for i in rim.size():
		for j in R:
			var a := i * w + j
			var b := ((i + 1) % rim.size()) * w + j
			for q: int in [a, b, a + 1, b, b + 1, a + 1]:
				st.add_index(q)
	st.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = st.commit()
	land.material_override = paint
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return land

func _block(b: StaticBody3D, s: Shape3D, at: Vector3, turn := Basis()) -> void:
	var c := CollisionShape3D.new()
	c.shape = s
	c.transform = Transform3D(turn, at)
	b.add_child(c)

func _solid() -> void:
	var b := StaticBody3D.new()
	ship.add_child(b)
	var can := func(r: float, h: float) -> CylinderShape3D:
		var s := CylinderShape3D.new()
		s.radius = r
		s.height = h
		return s
	var box := func(v: Vector3) -> BoxShape3D:
		var s := BoxShape3D.new()
		s.size = v
		return s
	_block(b, can.call(1.72, 1.10), Vector3(0, 2.36, 0))
	_block(b, can.call(0.62, 1.0), Vector3(0, 1.4, 0))
	_block(b, can.call(1.47, 2.5), Vector3(0, 4.15, 0))
	_block(b, box.call(Vector3(1.0, 0.08, 0.76)), Vector3(0, 2.80, -1.88))
	for s in [-1.0, 1.0]:
		_block(b, box.call(Vector3(0.05, 1.3, 0.80)), Vector3(0.52 * s, 3.45, -1.88))
	_block(b, box.call(Vector3(1.1, 1.3, 0.05)), Vector3(0, 3.45, -2.32))
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var p := Vector3(cos(a) * 1.7, 2.7, -sin(a) * 1.7)
		var q := Vector3(cos(a) * 3.5, 0.15, -sin(a) * 3.5)
		var d := (q - p).normalized()
		_block(b, can.call(0.13, p.distance_to(q)), (p + q) * 0.5, Basis(Quaternion(Vector3.UP, d)))
		_block(b, can.call(0.44, 0.2), Vector3(q.x, 0.08, q.z))

func _mat(c: String, rough := 0.6, metal := 0.3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = rough
	m.metallic = metal
	return m

func _slab(on: Node, size: Vector3, m: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	i.mesh = b
	i.material_override = m
	i.position = at
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(i)
	return i

## Two windows by the door, and a little one over it to see who's knocking. All with plates pulled down over them.
func _window() -> void:
	for a: float in [-0.42, 0.42, 0.0]:
		var o := Vector3(sin(a), 0, -cos(a))
		var n := (o * cos(0.42) + Vector3.UP * sin(0.42)).normalized()
		var u := (Vector3.UP * cos(0.42) - o * sin(0.42)).normalized()
		var w := Node3D.new()
		ship.add_child(w)
		w.transform = Transform3D(Basis(u.cross(n), u, n), o * (1.435 if a == 0.0 else 1.415) + Vector3.UP * (4.36 if a != 0.0 else 4.40))
		if a == 0.0:
			w.scale = Vector3(0.90, 0.95, 1.0)
		for q: Array in [[Vector3(0.50, 0.035, 0.05), Vector3(0, 0.165, 0)], [Vector3(0.50, 0.035, 0.05), Vector3(0, -0.165, 0)], [Vector3(0.035, 0.36, 0.05), Vector3(0.232, 0, 0)], [Vector3(0.035, 0.36, 0.05), Vector3(-0.232, 0, 0)]]:
			_slab(w, q[0], _mat("8a8073", 0.5, 0.5), q[1])
		_slab(w, Vector3(0.50, 0.365, 0.14), _mat("7d7466", 0.6, 0.4), Vector3(0, 0, -0.078))
		var sh := Node3D.new()
		w.add_child(sh)
		sh.position = Vector3(0, 0, 0.020)
		_slab(sh, Vector3(0.43, 0.30, 0.012), _mat("c9bfa6", 0.6, 0.2))
		_slab(sh, Vector3(0.20, 0.022, 0.022), _mat("c8541f", 0.6, 0.1), Vector3(0, -0.09, 0.012))
		for y in [-0.03, 0.03, 0.09]:
			_slab(sh, Vector3(0.36, 0.008, 0.006), _mat("8a8073", 0.7, 0.2), Vector3(0, y, 0.008))
		if a == 0.0:
			window = w
			_shutter = sh
	for m: MeshInstance3D in ship.find_children("door*", "MeshInstance3D", true, false):
		door = m
	_glow = MeshInstance3D.new()
	var g := QuadMesh.new()
	g.size = Vector2(0.76, 1.0)
	_glow.mesh = g
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(1.9, 1.35, 0.8)
	_glow.material_override = gm
	_glow.visible = false
	ship.add_child(_glow)
	_glow.position = Vector3(0, 3.42, -1.525)
	_glow.rotation.y = PI
	_spill = OmniLight3D.new()
	_spill.light_color = Color(1.0, 0.78, 0.5)
	_spill.omni_range = 4.0
	_spill.light_energy = 0.0
	ship.add_child(_spill)
	_spill.position = Vector3(0, 3.7, -1.85)

## Everybody who's in there, with their noses against it.
func people(who: Array) -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(560, 380)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.10, 0.06)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1.0, 0.78, 0.56)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.2
	we.environment = e
	_view.add_child(we)
	var cam := Camera3D.new()
	_view.add_child(cam)
	cam.fov = 34.0
	cam.position = Vector3(0, 1.62, 0)
	cam.current = true
	for a: Array in [[Vector3(-0.8, 2.3, -0.3), Color(1, 0.86, 0.66), 1.5], [Vector3(0.9, 1.2, -0.5), Color(1.0, 0.6, 0.35), 0.7]]:
		var l := OmniLight3D.new()
		l.light_color = a[1]
		l.light_energy = a[2]
		l.omni_range = 3.5
		_view.add_child(l)
		l.position = a[0]
	# the far side of the room
	var back := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 2.0
	bc.bottom_radius = 2.0
	bc.height = 3.0
	bc.cap_top = false
	bc.cap_bottom = false
	back.mesh = bc
	var bm := _mat("b9ad92", 0.8, 0.0)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	back.material_override = bm
	_view.add_child(back)
	back.position = Vector3(0, 1.5, -0.9)
	for i in 7:
		_slab(_view, Vector3(0.06, 3.0, 0.06), _mat("b9501f" if i % 2 else "6d6a62", 0.6, 0.2), Vector3(sin(-1.2 + i * 0.4) * 1.96, 1.5, -0.9 - cos(-1.2 + i * 0.4) * 1.96))
	_slab(_view, Vector3(4.0, 0.05, 0.05), _mat("cf9c30", 0.6, 0.2), Vector3(0, 1.98, -2.6))
	# [how far across, how high the face is, how far in]
	var spots := {"zebra": [-0.02, 1.655, 0.98], "buttons": [-0.27, 1.53, 0.80], "nibs": [0.25, 1.51, 0.70], "kepler": [0.33, 1.80, 1.30], "reg": [-0.40, 1.80, 1.35], "gary": [0.0, 1.86, 1.7]}
	for k: String in who:
		var s: Array = spots[k]
		var b := CrewBody.make(k, true)
		b.treads = false
		_view.add_child(b)
		b.smooth = false
		b.rotation.y = PI
		b.play("Idle", 0.7, 0.0)
		b.anim.advance(0.02)
		var head := b.skel.global_transform * b.skel.get_bone_global_pose(b._head).origin - b.global_position
		b.position = Vector3(float(s[0]) - head.x, float(s[1]) - head.y - 0.10 * float(CrewBody.INFO[k][1]), -float(s[2]) - head.z)
		b.gaze = cam
		faces[k] = b
	var i := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.44, 0.30)
	i.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _view.get_texture()
	m.albedo_color = Color(0.95, 0.95, 0.95)
	i.material_override = m
	window.add_child(i)
	i.position.z = 0.006

func open_shutter() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Sfx.at("shutter", window.global_position, 0.0, 0.8)
	create_tween().tween_property(_shutter, "position:y", 0.305, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func open_door(secs := 1.6) -> void:
	_glow.visible = true
	Sfx.at("door", door.global_position, 2.0, 1.1)
	var t := create_tween().set_parallel()
	t.tween_property(door, "position:y", 1.06, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_spill, "light_energy", 2.6, secs)

func _above() -> void:
	add_child(old_ship(Vector3(tube._mid(83.6), ground_y, 83.6)))

## The Providence, on top of all of it.
static func old_ship(at: Vector3) -> Node3D:
	var s := (load("res://models/providence.glb") as PackedScene).instantiate() as Node3D
	var m := MarsLook.hull_material()
	for i: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		i.material_override = m
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.position = at + Vector3(-4.0, 15.5, -31.6)
	s.rotation = Vector3(0.02, 0.35, 0.05)
	return s
