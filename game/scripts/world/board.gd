class_name Board
extends Node3D
## The power board. Twelve of something comes in, and every lever takes some of it. Whatever's left over goes down the wire.

const LOADS := [["lamps", 2, "LAMPS"], ["air", 3, "AIR"], ["heat", 2, "HEAT"], ["crane", 1, "CRANE"], ["horns", 4, "HORNS"]]
const ALL := 12
const WANT := 9
var on := {}
var levers := {}
var pips := {}
var spots := {}                           # where to look, for each
var lit := 0.0                            # what the needle says
var _needle: Node3D
var _dial: OmniLight3D
var _on_mat: StandardMaterial3D
var _off_mat: StandardMaterial3D

func left() -> int:
	var n := ALL
	for l: Array in LOADS:
		if on[l[0]]:
			n -= int(l[1])
	return n

func _paint(c: String, rough := 0.6, metal := 0.2, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = glow
	return m

func _ready() -> void:
	var s := (load("res://models/board.glb") as PackedScene).instantiate()
	add_child(s)
	var paint := MarsLook.hull_material(0.55, 0.45)
	var lever: Mesh = null
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		m.material_override = paint
		if String(m.name).begins_with("lever"):
			lever = m.mesh
			m.visible = false
	_on_mat = _paint("ffb45e", 0.4, 0.0, 3.0)
	_off_mat = _paint("3a2a1c", 0.5, 0.0)
	for i in LOADS.size():
		var l: Array = LOADS[i]
		var x := -0.72 + 0.36 * i
		on[l[0]] = true
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = Vector3(x, 1.16, 0.165)
		pivot.rotation.x = 0.16
		var m := MeshInstance3D.new()
		m.mesh = lever
		m.material_override = paint
		pivot.add_child(m)
		levers[l[0]] = pivot
		_word(l[2], Vector3(x, 0.835, 0.158), 30, Color("efe3c8"))
		var a := []
		for k in int(l[1]):
			var b := MeshInstance3D.new()
			var q := SphereMesh.new()
			q.radius = 0.016
			q.height = 0.032
			q.radial_segments = 14
			q.rings = 7
			b.mesh = q
			b.material_override = _on_mat
			add_child(b)
			b.position = Vector3(x + (k - (int(l[1]) - 1) * 0.5) * 0.052, 1.475, 0.152)
			a.append(b)
		pips[l[0]] = a
		spots[l[0]] = Vector3(x, 1.18, 0.24)
	# the dial: twelve marks, and a red one where the ship wakes up
	_word("WIRE", Vector3(0, 1.735, 0.168), 26, Color("1a1512"))
	for k in ALL + 1:
		var t := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.007 if k % 3 else 0.012, 0.030 if k % 3 else 0.045, 0.004)
		t.mesh = b
		t.material_override = _paint("b5301c" if k >= WANT else "1a1512", 0.8, 0.0)
		add_child(t)
		var a := _angle(k)
		t.position = Vector3(sin(a) * 0.166, 1.80 + cos(a) * 0.166, 0.168)
		t.rotation.z = -a
	_needle = Node3D.new()
	add_child(_needle)
	_needle.position = Vector3(0, 1.80, 0.176)
	var n := MeshInstance3D.new()
	var nb := BoxMesh.new()
	nb.size = Vector3(0.009, 0.165, 0.004)
	n.mesh = nb
	n.position.y = 0.068
	n.material_override = _paint("b5301c", 0.5, 0.0)
	_needle.add_child(n)
	_needle.rotation.z = -_angle(0)
	_dial = OmniLight3D.new()
	_dial.light_color = Color(1.0, 0.76, 0.46)
	_dial.omni_range = 1.7
	_dial.light_energy = 0.9
	add_child(_dial)
	_dial.position = Vector3(0, 1.72, 0.62)

func _angle(v: float) -> float:
	return lerpf(-2.1, 2.1, v / ALL)

func _word(t: String, at: Vector3, size: int, c: Color) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = Game.font("bold")
	l.font_size = size * 2
	l.pixel_size = 0.0011
	l.modulate = c
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	add_child(l)
	l.position = at

func throw(k: String) -> void:
	on[k] = not on[k]
	create_tween().tween_property(levers[k], "rotation:x", 0.16 if on[k] else 1.95, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for b: MeshInstance3D in pips[k]:
		b.material_override = _on_mat if on[k] else _off_mat

func _process(dt: float) -> void:
	lit = lerpf(lit, float(left()), 1.0 - exp(-dt * 2.6))
	_needle.rotation.z = -_angle(lit + sin(Time.get_ticks_msec() * 0.021) * 0.05 * (1.0 if left() > 0 else 0.0))
	_dial.light_energy = 0.28 + 0.07 * lit
