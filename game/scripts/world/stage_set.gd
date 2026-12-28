extends Node3D
## Batch static set dressing by material and keep structural collision separate.
const HULL := Color("373f49")
const BLACK := Color("141923")
const STEEL := Color("637076")
const JADE := Color("356c71")
const IVORY := Color("d3bd95")
const RUST := Color("af5027")
const AMBER := Color("ffb965")
const ICE := Color("77ede6")
const RED := Color("ff5941")
var _paint := {}
var _batches := {}
var _shapes := [BoxMesh.new(), CylinderMesh.new(), SphereMesh.new()]

func coat(color: Color) -> StandardMaterial3D:
	if not _paint.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.76
		if color in [AMBER,ICE,RED]:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 1.65
		elif color == STEEL:
			mat.metallic = 0.4
		_paint[color] = mat
	return _paint[color]

func piece(at: Vector3, dims: Vector3, color: Color, shape := 0, rot := Vector3.ZERO) -> void:
	var key := [color,shape]
	if not _batches.has(key):
		var poses: Array[Transform3D] = []
		_batches[key] = poses
	_batches[key].append(Transform3D(Basis.from_euler(rot)*Basis.from_scale(dims),at))

func batch(parent: Node3D, reach := 65.0) -> void:
	for k: Array in _batches:
		Props.many(parent, _shapes[k[1]], coat(k[0]), _batches[k], reach, false)
	_batches.clear()

func dynamic(parent: Node3D, pos: Vector3, dims: Vector3, col: Color, shape := 0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _shapes[shape]
	m.material_override = coat(col)
	m.scale = dims
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func solid(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	col.shape = b
	body.add_child(col)
	add_child(body)
	body.position = at
	return body

func wall(at: Vector3, dims: Vector3, color := HULL) -> void:
	piece(at,dims,color)
	solid(at,dims)

func word(at: Vector3, line: String, width: float, yaw := 0.0, tint := IVORY) -> Label3D:
	var tag := Label3D.new()
	tag.text = line
	tag.font = Game.font("bold")
	tag.font_size = 48
	tag.pixel_size = 0.013
	tag.outline_size = 3
	tag.modulate = tint
	tag.visibility_range_end = 30
	add_child(tag)
	tag.position = at
	tag.rotation.y = yaw
	return Fit.label(tag,width)

func light(at: Vector3, color: Color, power: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = power
	lamp.omni_range = reach
	lamp.shadow_enabled = false
	add_child(lamp)
	lamp.position = at
	return lamp
