class_name Pod
extends Node3D
## The inside of the little ship: six seats in a ring, two windows, and three switches. The door's at -z.

const PAINT := ["d9ceb2", "b9ad92", "6d6a62", "35322e", "b9501f", "2c6f69", "b08238", "1b1918", "b02c1a", "cf9c30", "2a3550", "6a1f22", "7d5230", "ece4d0", "56684a", "74777a"]
# who sits where, going round from the back. Ares has the one that looks straight out
const PLACES := {"zebra": 0, "ares": 1, "kepler": 2, "nibs": 3, "reg": 4, "buttons": 5}
var data: Dictionary = Game.read_json("res://data/pod.json")
var set_: Baked
var line_: Node3D
var go_: Node3D
var off_: Node3D
var cover: Node3D
var lamp: OmniLight3D
var panel: Vector3
var plate: Vector3
var _bulb: StandardMaterial3D
var _signal := Color("9fe08a")
var _sig := 1.0
var _t := 0.0
var _haze: Array[StandardMaterial3D] = []
var _glass: Array[Node3D] = []

func _ready() -> void:
	set_ = Baked.new()
	add_child(set_)
	set_.setup("pod", 0.35, Color(1, 1, 1), 0.62, PAINT, 45.0)
	set_.lights("pod", 0.13, 3.6)
	panel = Vector3(data.panel[0], data.panel[1], data.panel[2])
	plate = Vector3(data.plate[0], data.plate[1], data.plate[2])
	_switches()
	_plate()
	_windows()
	_solid()

func seat(who: String) -> Dictionary:
	var s: Array = data.seats[PLACES[who]]
	return {"at": Vector3(s[0], float(s[3])-.005, s[1]), "yaw": float(s[2]), "size_":float(s[4])}

func _mat(c: String, rough := 0.55, metal := 0.2, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(c)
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

func _rod(r: float, h: float, r1 := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r if r1 < 0.0 else r1
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 28
	c.rings = 1
	return c

func _cube(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

func _word(t: String, at: Vector3, size: int, c: Color, on: Node3D = self, width := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Game.font("bold")
	l.font_size = size * 2
	l.pixel_size = 0.0006
	l.modulate = c
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	if width > 0.0:
		l.width = width / l.pixel_size
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	on.add_child(l)
	l.position = at
	return l

func _switches() -> void:
	var paint := MarsLook.hull_material(0.55, 0.15)
	var b := (load("res://models/board.glb") as PackedScene).instantiate()
	var lever: Mesh = null
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).begins_with("lever"):
			lever = m.mesh
	b.free()
	var dark := Color("1a1512")
	var x := -0.27
	# the line: a knife switch, and a lamp over it that says somebody can hear you
	line_ = Node3D.new()
	add_child(line_)
	line_.position = panel + Vector3(x, -0.065, 0.016)
	line_.rotation.x = 0.16
	var k := _part(line_, lever, paint)
	k.scale = Vector3.ONE * 0.42
	for dx in [-0.019, 0.019]:
		_part(self, _cube(Vector3(0.012, 0.026, 0.022)), _mat("b4632c", 0.4, 0.7), panel + Vector3(x + dx, -0.066, 0.009))
		_part(self, _cube(Vector3(0.011, 0.022, 0.022)), _mat("b4632c", 0.4, 0.7), panel + Vector3(x + dx, 0.008, 0.009))
	_word("LINE", panel + Vector3(x, -0.128, 0.004), 22, dark)
	_bulb = _mat("9fe08a", 0.3, 0.0, 2.0)
	var s := SphereMesh.new()
	s.radius = 0.013
	s.height = 0.026
	_part(self, s, _bulb, panel + Vector3(x, 0.118, 0.006))
	lamp = OmniLight3D.new()
	lamp.omni_range = 0.5
	lamp.light_energy = 0.25
	add_child(lamp)
	lamp.position = panel + Vector3(x, 0.118, 0.08)
	# go: a handle, for whoever's flying
	go_ = Node3D.new()
	add_child(go_)
	go_.position = panel + Vector3(0, -0.04, 0.0)
	go_.rotation.x = -0.42
	_part(self, _rod(0.040, 0.016), _mat("35322e", 0.5, 0.4), panel + Vector3(0, -0.04, 0.006), Vector3(PI * 0.5, 0, 0))
	_part(go_, _rod(0.010, 0.13), _mat("8a8378", 0.35, 0.8), Vector3(0, 0, 0.065), Vector3(PI * 0.5, 0, 0))
	_part(go_, _rod(0.017, 0.12), _mat("d9622a", 0.45, 0.0), Vector3(0, 0, 0.135), Vector3(0, 0, PI * 0.5))
	_word("GO", panel + Vector3(0, -0.128, 0.004), 24, Color("efe3c8"))
	# everything off: red, under a cover, because somebody thought about it
	x = 0.27
	off_ = Node3D.new()
	add_child(off_)
	off_.position = panel + Vector3(x, -0.02, 0.0)
	_part(self, _rod(0.050, 0.012), _mat("cf9c30", 0.6, 0.1), panel + Vector3(x, -0.02, 0.004), Vector3(PI * 0.5, 0, 0))
	_part(off_, _rod(0.036, 0.034, 0.032), _mat("c3281a", 0.35, 0.0), Vector3(0, 0, 0.022), Vector3(PI * 0.5, 0, 0))
	cover = Node3D.new()
	add_child(cover)
	cover.position = panel + Vector3(x, 0.052, 0.006)
	var g := _mat("d8b878", 0.1, 0.0)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color.a = 0.30
	_part(cover, _cube(Vector3(0.115, 0.135, 0.004)), g, Vector3(0, -0.070, 0.058))
	for dx in [-0.056, 0.056]:
		_part(cover, _cube(Vector3(0.004, 0.135, 0.056)), g, Vector3(dx, -0.070, 0.030))
	_part(cover, _rod(0.006, 0.125), _mat("8a8378", 0.4, 0.8), Vector3.ZERO, Vector3(0, 0, PI * 0.5))
	_word("ALL OFF", panel + Vector3(x, -0.128, 0.004), 20, dark)

## Page 40, for people who like things in brass.
func _plate() -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = plate
	n.rotation.y = float(data.plate[3]) + PI
	n.translate_object_local(Vector3(0, 0, 0.026))
	_word("PAGE FORTY", Vector3(0, 0.150, 0), 20, Color("2a1c0c"), n)
	_word("IN THE EVENT OF MISSION FAILURE, ALL PERSONNEL ARE CONSIDERED TO HAVE NEVER BEEN LAUNCHED.", Vector3(0, -0.020, 0), 25, Color("2a1c0c"), n, 0.50)

func _windows() -> void:
	for w: Array in data.windows:
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(w[0], w[1], w[2])
		n.rotation.y = float(w[3]) + PI
		var q := QuadMesh.new()
		q.size = Vector2(0.60, 0.46)
		var m := StandardMaterial3D.new()              # what's between you and it: nothing, or a lot of dust
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.74, 0.44, 0.27, 0.0)
		m.albedo_texture = null
		_haze.append(m)
		_part(n, q, m, Vector3(0, 0, -0.04))
		var g := StandardMaterial3D.new()
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.albedo_color = Color(0.55, 0.75, 0.9, 0.012)
		g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_part(n, q, g, Vector3(0, 0, -0.02))
		_glass.append(n)

func haze(v: float, c := Color(0.74, 0.44, 0.27)) -> void:
	for m in _haze:
		m.albedo_color = Color(c, v)

func _solid() -> void:
	var b := StaticBody3D.new()
	add_child(b)
	var add := func(s: Shape3D, at: Vector3, yaw := 0.0) -> void:
		var c := CollisionShape3D.new()
		c.shape = s
		c.position = at
		c.rotation.y = yaw
		b.add_child(c)
	var box := func(v: Vector3) -> BoxShape3D:
		var s := BoxShape3D.new()
		s.size = v
		return s
	add.call(box.call(Vector3(5, 0.2, 5)), Vector3(0, -0.1, 0))
	for k in 12:
		var a := TAU * k / 12.0
		add.call(box.call(Vector3(1.2, 2.6, 0.2)), Vector3(sin(a) * 2.09, 1.3, cos(a) * 2.09), a)
	for s: Array in data.seats:
		var q := CylinderShape3D.new()
		q.radius = 0.42
		q.height = 1.4
		add.call(q, Vector3(float(s[0]) * 0.99, 0.7, float(s[1]) * 0.99))

func shut_line(shut: bool) -> void:
	create_tween().tween_property(line_, "rotation:x", 1.95 if shut else 0.16, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.at("breaker", line_.global_position, 2.0, 1.2)
	_sig = 0.0 if shut else 1.0

func signal_as(c: Color) -> void:
	_signal = c

func open_cover() -> void:
	create_tween().tween_property(cover, "rotation:x", -1.9, 0.35).set_trans(Tween.TRANS_SINE)
	Sfx.at("latch", cover.global_position, -2.0, 1.4)

func press_off() -> void:
	create_tween().tween_property(off_, "position:z", panel.z - 0.016, 0.08)

func push_go(secs := 1.6) -> void:
	create_tween().tween_property(go_, "rotation:x", 0.55, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _process(dt: float) -> void:
	_t += dt
	var on := _sig * (0.75 + 0.25 * sin(_t * 3.0))
	_bulb.albedo_color = _signal.darkened(0.75 * (1.0 - _sig))
	_bulb.emission = _signal
	_bulb.emission_energy_multiplier = 2.6 * on
	lamp.light_color = _signal
	lamp.light_energy = 0.30 * on
