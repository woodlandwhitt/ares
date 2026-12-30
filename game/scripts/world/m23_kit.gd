class_name M23Kit
extends RefCounted
## Off the Dial: 1923 put together out of blocks. Boxes, cylinders and gables are gathered by what they're made of and
## merged into one mesh a material, so a whole street front is a handful of draws. The materials are Ashfall's
## (shaders/m23_city.gdshader), and every one of them has some of Mars on it (its `dust`).

## What 1923 is made of: [the shader's mode, its colour, a second one]. From Ashfall: Meridian's dream_facade.gd.
const CITY := {"ashlar": [0, Color(0.71, 0.66, 0.56)], "ashlar_brown": [0, Color(0.45, 0.31, 0.24)], "ashlar_grey": [0, Color(0.6, 0.6, 0.58)],
	"limestone": [1, Color(0.74, 0.7, 0.61)], "brownstone": [1, Color(0.46, 0.32, 0.25)], "creamstone": [1, Color(0.83, 0.79, 0.68)],
	"stucco": [5, Color(0.8, 0.74, 0.61)], "stucco_rose": [5, Color(0.72, 0.52, 0.42)], "stucco_grey": [5, Color(0.66, 0.68, 0.64)],
	"enam_green": [2, Color(0.12, 0.25, 0.17)], "enam_red": [2, Color(0.38, 0.09, 0.075)], "enam_navy": [2, Color(0.11, 0.16, 0.28)], "black": [2, Color(0.075, 0.075, 0.08)],
	"enam_brown": [2, Color(0.33, 0.2, 0.12)], "enam_cream": [2, Color(0.84, 0.8, 0.68)], "enam_buff": [2, Color(0.76, 0.6, 0.36)],
	"copper": [2, Color(0.35, 0.55, 0.46)], "brass": [2, Color(0.62, 0.45, 0.18)], "iron": [2, Color(0.11, 0.115, 0.12)], "steel": [2, Color(0.36, 0.2, 0.13)],
	"lawn": [13, Color(0.17, 0.25, 0.085)], "hedge": [13, Color(0.05, 0.09, 0.03)],
	"setts": [6, Color(0.4, 0.38, 0.35)], "flags": [7, Color(0.56, 0.54, 0.49)], "herring": [8, Color(0.41, 0.29, 0.235)],
	"deck": [9, Color(0.7, 0.58, 0.42)], "timber": [10, Color(0.46, 0.38, 0.29)], "mahogany": [11, Color(0.33, 0.175, 0.105)], "oak": [11, Color(0.52, 0.35, 0.19)],
	"marble": [14, Color(0.72, 0.68, 0.6), Color(0.15, 0.17, 0.15)], "room_red": [3, Color(0.5, 0.17, 0.14), Color(0.3, 0.17, 0.1)],
	"brick": [15, Color(0.52, 0.24, 0.17)], "brick_dark": [15, Color(0.36, 0.17, 0.13)], "brick_tan": [15, Color(0.64, 0.48, 0.33)],
	"hull": [1, Color(0.55, 0.53, 0.5)]}
## How much of Mars has settled on each, at the start: streets most, polished things least.
const SETTLED := {"setts": 0.62, "flags": 0.5, "herring": 0.55, "lawn": 0.85, "hedge": 0.4, "deck": 0.45, "timber": 0.5, "copper": 0.25, "brass": 0.15, "marble": 0.2, "room_red": 0.0}

static var _mats := {}
static var _prims := {}
var parts := {}                          # material -> Array[[Mesh, Transform3D]]
var solids: Array[AABB] = []             # what you can't walk through
var far := 0.0                           # nothing drawn from further than this (0: always)
var shadows := true

static func mat(k: String) -> ShaderMaterial:
	if _mats.has(k):
		return _mats[k]
	var s: Array = CITY[k]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/m23_city.gdshader")
	m.set_shader_parameter("mode", s[0])
	m.set_shader_parameter("base", s[1])
	if s.size() > 2:
		m.set_shader_parameter("alt", s[2])
	m.set_shader_parameter("dust", float(SETTLED.get(k, 0.32)))
	_mats[k] = m
	return m

## Mars gets in: 0 is how it was, 1 is twice as much. Everything at once.
static func dusty(by: float) -> void:
	for k: String in _mats:
		(_mats[k] as ShaderMaterial).set_shader_parameter("dust", clampf(float(SETTLED.get(k, 0.32)) * by, 0.0, 1.0))
	M23Facade.dusty(by)

static func _prim(k: String) -> Mesh:
	if not _prims.has(k):
		match k:
			"box": _prims[k] = BoxMesh.new()
			"prism": _prims[k] = PrismMesh.new()
			"sphere":
				var s := SphereMesh.new()
				s.radial_segments = 12
				s.rings = 6
				_prims[k] = s
			_:
				# "cyl8", "cyl16", "cone8"...
				var c := CylinderMesh.new()
				c.radial_segments = maxi(4, int(k.substr(3)) if k.begins_with("cyl") else int(k.substr(4)))
				c.rings = 1
				c.top_radius = 0.0 if k.begins_with("cone") else 0.5
				c.bottom_radius = 0.5
				c.height = 1.0
				_prims[k] = c
	return _prims[k]

func _put(m: String, mesh: Mesh, t: Transform3D) -> void:
	if not parts.has(m):
		parts[m] = []
	parts[m].append([mesh, t])

## A block: its middle, its size, turned about the vertical by yaw.
func box(m: String, c: Vector3, s: Vector3, yaw := 0.0) -> void:
	_put(m, _prim("box"), Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(s), c))

## A block turned any way at all.
func box_b(m: String, c: Vector3, s: Vector3, b: Basis) -> void:
	_put(m, _prim("box"), Transform3D(b * Basis.from_scale(s), c))

## A block that's in the way, too.
func wall(m: String, c: Vector3, s: Vector3) -> void:
	box(m, c, s)
	solids.append(AABB(c - s * 0.5, s))

## A post or a pipe: from its foot a, r wide, L long, up along b's Y.
func cyl(m: String, a: Vector3, r: float, length: float, seg := 8, b := Basis()) -> void:
	_put(m, _prim("cyl%d" % seg), Transform3D(b * Basis.from_scale(Vector3(r * 2.0, length, r * 2.0)), a + b.y * length * 0.5))

## The same from one point to another.
func rod(m: String, a: Vector3, b: Vector3, r: float, seg := 6) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.001:
		return
	var up := d / length
	var bs := Basis(Quaternion(Vector3.UP, up)) if absf(up.y) < 0.9999 else (Basis() if up.y > 0.0 else Basis(Vector3.RIGHT, PI))
	cyl(m, a, r, length, seg, bs)

func cone(m: String, a: Vector3, r: float, h: float, seg := 8) -> void:
	_put(m, _prim("cone%d" % seg), Transform3D(Basis.from_scale(Vector3(r * 2.0, h, r * 2.0)), a + Vector3.UP * h * 0.5))

func ball(m: String, c: Vector3, r: float) -> void:
	_put(m, _prim("sphere"), Transform3D(Basis.from_scale(Vector3.ONE * r * 2.0), c))

## A gable: a triangle w wide and h high, d deep, its foot's middle at c, its face toward +Z turned by yaw.
func gable(m: String, c: Vector3, w: float, h: float, d: float, yaw := 0.0) -> void:
	_put(m, _prim("prism"), Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(w, h, d)), c + Vector3.UP * h * 0.5))

## Everything, as one mesh a material, under parent. Returns the meshes made.
func commit(parent: Node3D, nm := "Kit") -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for m: String in parts:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in parts[m]:
			st.append_from(p[0], 0, p[1])
		var mi := MeshInstance3D.new()
		mi.name = "%s_%s" % [nm, m]
		mi.mesh = st.commit()
		mi.material_override = mat(m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far > 0.0:
			mi.visibility_range_end = far
		parent.add_child(mi)
		out.append(mi)
	parts.clear()
	if not solids.is_empty():
		var body := StaticBody3D.new()
		body.name = nm + "Solid"
		for a in solids:
			var c := CollisionShape3D.new()
			var s := BoxShape3D.new()
			s.size = a.size
			c.shape = s
			c.position = a.get_center()
			body.add_child(c)
		parent.add_child(body)
		solids.clear()
	return out
