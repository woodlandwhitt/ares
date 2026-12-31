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
## A long hall's cut into lengths this deep, because one mesh can only be lit by eight lamps and a hall has thirty.
var cell := 0.0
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

## The same paint on something that's been in use: see stage.gdshader. Anything that glows stays plain.
const Worn := preload("res://shaders/stage.gdshader")
const SKINS := {"plate": preload("res://textures/g_plate.png"), "wood": preload("res://textures/g_wood.png"), "cloth": preload("res://textures/g_cloth.png"),
	"tread": preload("res://textures/g_tread.png"), "panel": preload("res://textures/g_panel.png"), "pad": preload("res://textures/g_pad.png")}
const MACRO := preload("res://textures/macro.png")
var skins := {}                           # colour -> [skin, repeats a metre, joints, wear, dust]
var _worn := {}

func finish_(color: Color, shape := 0) -> Material:
	var from := coat(color)
	if from.emission_enabled:
		return from
	var key := [color, mini(shape, 1)]
	if not _worn.has(key):
		_worn[key] = aged(color, from.roughness, from.metallic, shape, skins.get(color, []))
	return _worn[key]

static func aged(color: Color, rough: float, metal: float, shape := 0, skin: Array = []) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Worn
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("shape", float(shape))
	m.set_shader_parameter("macro", MACRO)
	m.set_shader_parameter("detail", SKINS[skin[0] if skin.size() > 0 else "plate"])
	m.set_shader_parameter("tile", skin[1] if skin.size() > 1 else 0.55)
	m.set_shader_parameter("joint", skin[2] if skin.size() > 2 else 1.0)
	m.set_shader_parameter("wear", skin[3] if skin.size() > 3 else 1.0)
	m.set_shader_parameter("dusty", skin[4] if skin.size() > 4 else 1.0)
	return m

func piece(at: Vector3, dims: Vector3, color: Color, shape := 0, rot := Vector3.ZERO) -> void:
	if cell > 0.0 and shape == 0 and dims.z > cell * 1.5 and rot == Vector3.ZERO:
		var n := ceili(dims.z / cell)
		for i in n:
			piece(at + Vector3(0, 0, ((i + 0.5) / n - 0.5) * dims.z), Vector3(dims.x, dims.y, dims.z / n), color)
		return
	if cell > 0.0 and shape == 1 and dims.y > cell * 1.5 and rot == Vector3(PI / 2, 0, 0):       # pipes, laid along it
		var n := ceili(dims.y / cell)
		for i in n:
			piece(at + Vector3(0, 0, ((i + 0.5) / n - 0.5) * dims.y), Vector3(dims.x, dims.y / n, dims.z), color, 1, rot)
		return
	var key := [color, shape, floori(at.z / cell) if cell > 0.0 else 0]
	if not _batches.has(key):
		var poses: Array[Transform3D] = []
		_batches[key] = poses
	_batches[key].append(Transform3D(Basis.from_euler(rot)*Basis.from_scale(dims),at))

func batch(parent: Node3D, reach := 65.0) -> void:
	for k: Array in _batches:
		Props.many(parent, _shapes[k[1]], finish_(k[0], k[1]), _batches[k], reach, false)
	_batches.clear()

func dynamic(parent: Node3D, pos: Vector3, dims: Vector3, col: Color, shape := 0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _shapes[shape]
	m.material_override = finish_(col, shape)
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
