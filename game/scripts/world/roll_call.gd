extends Node3D
## Seven folding bunks, the morning ledger and the one track nobody made.
## Batch the canvas, rails and pillows by material instead of a draw per leg.
const CAMP := Vector2(5, -20)
var land: BasinLook
var beds: Array[Vector3] = []
var lamps: Array[MeshInstance3D] = []
var receiver: Node3D
var glow := {}
var _parts := {}

func _paint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.86
	return m

func lit(c: Color) -> StandardMaterial3D:
	if not glow.has(c):
		var m := _paint(c)
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 2.2
		glow[c] = m
	return glow[c]

func _part(base: Transform3D, p: Vector3, s: Vector3, color: Color) -> void:
	if not _parts.has(color):
		var list: Array[Transform3D] = []
		_parts[color] = list
	_parts[color].append(base * Transform3D(Basis.from_scale(s), p))

func _mark(on: Node3D, pos: Vector3, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var lens := SphereMesh.new()
	lens.radius = 0.085
	lens.height = 0.17
	lens.radial_segments = 10
	lens.rings = 5
	m.mesh = lens
	m.material_override = lit(c)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 100
	on.add_child(m)
	m.position = pos
	return m

func _solid(on: Node3D, pose: Transform3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	shape.shape = bounds
	body.add_child(shape)
	body.transform = pose
	on.add_child(body)

func pitch(ground: BasinLook, names: Array) -> void:
	land = ground
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var metal := Color("494647")
	var linen := Color("cfb089")
	for i in 8:
		var angle := i * TAU / 8
		var out := Vector2.from_angle(angle)
		var stop := CAMP + out * 4.3
		for foot in [-1, 1]:
			var q := stop + out.orthogonal() * 0.14 * int(foot)
			land._print(st, q.x, q.y, -PI / 2 - angle, 0.42, 0.54, foot)
		for j in range(1, 7):
			var a := angle + TAU / 8 * j / 7.0
			var side := 1 if j % 2 else -1
			var q := CAMP + Vector2.from_angle(a) * (4.25 + 0.11 * side)
			land._print(st, q.x, q.y, PI - a, 0.36, 0.46, side)
		if i == 7:
			continue
		var q := CAMP + out * 5.9
		var t := Transform3D(Basis(Vector3.UP, PI / 2 - angle), land.on_ground(q.x, q.y))
		var cloth := Color("925134") if i % 2 else Color("416465")
		_part(t, Vector3(0, 0.33, 0), Vector3(0.88, 0.12, 2.15), linen)
		_part(t, Vector3(0, 0.41, -0.32), Vector3(0.89, 0.09, 1.42), cloth)
		_part(t, Vector3(0, 0.46, 0.75), Vector3(0.62, 0.16, 0.35), Color("efe3c8"))
		for side in [-1, 1]:
			_part(t, Vector3(side * 0.46, 0.30, 0), Vector3(0.045, 0.06, 2.25), metal)
			for end in [-1, 1]:
				var foot := Vector3(side * 0.45, 0, end * 0.86)
				var w := t * foot
				var bottom := land.height(w.x, w.z) - w.y - 0.04
				foot.y = (0.31 + bottom) * 0.5
				_part(t, foot, Vector3(0.055, maxf(0.04, 0.31 - bottom), 0.055), metal)
		_part(t, Vector3(0, 0.45, -1.07), Vector3(0.93, 0.24, 0.09), metal)
		_solid(self, t.translated_local(Vector3(0, 0.22, 0)), Vector3(0.92, 0.44, 2.15))
		beds.append(t * Vector3(0, 0.48, -0.70))
		lamps.append(_mark(self, t * Vector3(-0.39, 0.59, -1.07), Game.ORANGE))
		var tag := Label3D.new()
		tag.text = String(names[i]).to_upper()
		tag.font = Game.font("mono")
		tag.font_size = 36
		tag.pixel_size = 0.003
		tag.outline_size = 6
		tag.basis = t.basis * Basis(Vector3.UP, PI)
		tag.visibility_range_end = 12
		add_child(tag)
		tag.position = t * Vector3(0, 0.45, -1.118)
	for color: Color in _parts:
		Props.many(self, BoxMesh.new(), _paint(color), _parts[color], 75.0)
	st.generate_tangents()
	var tracks := MeshInstance3D.new()
	tracks.mesh = st.commit()
	tracks.material_override = land.print_material(0.16)
	tracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tracks.visibility_range_end = 52.0
	add_child(tracks)
	receiver = station(CAMP + Vector2.from_angle(-PI / 4) * 5.6)
	_mark(receiver, receiver.get_meta("lens"), Game.LISTENING)

func station(site: Vector2) -> Node3D:
	var rack := Node3D.new()
	add_child(rack)
	rack.position = land.on_ground(site.x, site.y)
	var crate := land.set_down("crate", site.x, site.y, 0.28, 1.25, 0.01)
	crate.reparent(rack)
	var box := Props.box(crate)
	_solid(rack, Transform3D(crate.basis.orthonormalized(), crate.transform * box.get_center()), box.size * 1.25)
	var shelf := Props.lid(crate)
	Props.place_base(Props.put(shelf, "tape", Vector3.ZERO, -0.36, 1.45), Vector3(-0.19, 0, 0))
	var lamp := Props.place_base(Props.put(shelf, "cage_light", Vector3.ZERO, 0, 0.85), Vector3(0.19, 0, 0))
	rack.set_meta("lens", rack.to_local(Props.top(lamp)))
	return rack

func gate(site: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 2.7
	hoop.outer_radius = 2.83
	hoop.rings = 48
	hoop.ring_segments = 8
	m.mesh = hoop
	m.material_override = lit(Game.TEAL)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(m)
	m.position.y = 8
	return m
