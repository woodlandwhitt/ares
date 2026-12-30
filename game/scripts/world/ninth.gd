extends MeshInstance3D
## One dynamic surface, 512 corners and all 2,304 edges of the nine-cube.
const SIDES := 9
var phase := .0
var _clock := .0
var _points := PackedVector3Array()

func _ready() -> void:
	_points.resize(1<<SIDES)
	_project()
	var edges := PackedInt32Array()
	for i in _points.size():
		for d in SIDES:
			if (i&(1<<d))==0:
				edges.append(i)
				edges.append(i|(1<<d))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _points
	data[Mesh.ARRAY_INDEX] = edges
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,data,[],{},Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	mesh = m
	custom_aabb = AABB(Vector3.ONE*-4,Vector3.ONE*8.)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.albedo_color = Color(.29,.58,.93,.23)
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _project() -> void:
	var axes: Array[Vector3] = [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
	for j in 6:
		var d := j%3
		var a := phase*(.17+.064*j)+.512+j*.41
		axes.append(axes[d]*sin(a))
		axes[d] *= cos(a)
	var v := Vector3.ZERO
	for axis in axes: v -= axis
	_points[0] = v
	for d in SIDES:
		var mask := 1<<d
		for i in mask: _points[mask|i] = _points[i]+2.*axes[d]

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	phase += dt
	_clock -= dt
	if _clock>0.: return
	_clock = .05
	_project()
	mesh.surface_update_vertex_region(0,0,_points.to_byte_array())
