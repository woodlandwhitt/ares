class_name M23Kit
extends RefCounted
## Off the Dial: 1923 put together out of blocks. Boxes, cylinders and gables are gathered by what they're made of and
## merged into one mesh a material and a stretch of street, so a whole street front is a handful of draws. The materials
## are Ashfall's (shaders/m23_city.gdshader). `on` is which stations a thing's there on: what's made while it's set to one
## of them is only drawn there, and only in the way there.
const THEN := 1                           # WMRD: Meridian, June 1923
const AFTER := 2                          # Meridian Free Radio: Ashfall
const MARS := 4                           # Channel 8
const ALL := 7
const CELL := 44.0                        # how much of the street goes in one mesh

## What 1923 is made of: [the shader's mode, its colour, a second one]. From Ashfall: Meridian's dream_facade.gd.
const CITY := {"ashlar": [0, Color(0.71, 0.66, 0.56)], "ashlar_brown": [0, Color(0.45, 0.31, 0.24)], "ashlar_grey": [0, Color(0.6, 0.6, 0.58)],
	"limestone": [1, Color(0.74, 0.7, 0.61)], "brownstone": [1, Color(0.46, 0.32, 0.25)], "creamstone": [1, Color(0.83, 0.79, 0.68)],
	"stucco": [5, Color(0.8, 0.74, 0.61)], "stucco_rose": [5, Color(0.72, 0.52, 0.42)], "stucco_grey": [5, Color(0.66, 0.68, 0.64)],
	"enam_green": [2, Color(0.12, 0.25, 0.17)], "enam_red": [2, Color(0.38, 0.09, 0.075)], "enam_navy": [2, Color(0.11, 0.16, 0.28)], "black": [2, Color(0.075, 0.075, 0.08)],
	"enam_brown": [2, Color(0.33, 0.2, 0.12)], "enam_cream": [2, Color(0.84, 0.8, 0.68)], "enam_buff": [2, Color(0.76, 0.6, 0.36)],
	"copper": [2, Color(0.35, 0.55, 0.46)], "brass": [2, Color(0.62, 0.45, 0.18)], "iron": [2, Color(0.11, 0.115, 0.12)], "steel": [2, Color(0.36, 0.2, 0.13)],
	"lawn": [13, Color(0.17, 0.25, 0.085)], "hedge": [13, Color(0.07, 0.125, 0.042)], "leafage": [13, Color(0.13, 0.205, 0.075)],
	"setts": [6, Color(0.4, 0.38, 0.35)], "flags": [7, Color(0.56, 0.54, 0.49)], "herring": [8, Color(0.41, 0.29, 0.235)],
	"deck": [9, Color(0.7, 0.58, 0.42)], "timber": [10, Color(0.46, 0.38, 0.29)], "mahogany": [11, Color(0.33, 0.175, 0.105)], "oak": [11, Color(0.52, 0.35, 0.19)],
	"marble": [14, Color(0.72, 0.68, 0.6), Color(0.15, 0.17, 0.15)], "room_red": [3, Color(0.5, 0.17, 0.14), Color(0.3, 0.17, 0.1)],
	"brick": [15, Color(0.52, 0.24, 0.17)], "brick_dark": [15, Color(0.36, 0.17, 0.13)], "brick_tan": [15, Color(0.64, 0.48, 0.33)],
	"hull": [1, Color(0.55, 0.53, 0.5)], "canvas": [5, Color(0.72, 0.66, 0.52)], "paper": [5, Color(0.86, 0.82, 0.7)], "char": [10, Color(0.085, 0.075, 0.065)],
	"rubble": [17, Color(0.5, 0.46, 0.4)], "rubble_brick": [17, Color(0.42, 0.22, 0.16)], "bark": [10, Color(0.12, 0.105, 0.09)], "gold": [2, Color(0.8, 0.56, 0.2)],
	"far_stone": [16, Color(0.7, 0.66, 0.57), Color(0.12, 0.15, 0.18)], "far_brick": [16, Color(0.5, 0.27, 0.2), Color(0.1, 0.13, 0.16)], "far_tan": [16, Color(0.66, 0.53, 0.39), Color(0.12, 0.14, 0.16)],
	"lantern": [18, Color(1.0, 0.80, 0.50)], "concrete": [5, Color(0.46, 0.45, 0.41)]}
## How much of Mars has settled on each, at the start: streets most, polished things least.
const SETTLED := {"setts": 0.62, "flags": 0.5, "herring": 0.55, "lawn": 0.85, "hedge": 0.4, "leafage": 0.4, "deck": 0.45, "timber": 0.5, "copper": 0.25, "brass": 0.15, "marble": 0.2, "room_red": 0.0, "lantern": 0.2}

static var _mats := {}
static var _prims := {}
var on := ALL                            # which stations what's made next is on
var ruin := false                        # what's made next is part of a building: Ashfall's had the top off it
var parts := {}                          # [material, stations, ruin, stretch] -> Array[[Mesh, Transform3D]]
var solids: Array = []                   # what you can't walk through: [middle, size, basis, stations]
var dial: M23Dial                        # what comes and goes with the dial goes on its list
var far := 0.0                           # nothing drawn from further than this (0: always)
var shadows := true

static func mat(k: String, stations := ALL, ruined := false) -> ShaderMaterial:
	var key := "%s@%d%s" % [k, stations, "r" if ruined else ""]
	if _mats.has(key):
		return _mats[key]
	var s: Array = CITY[k]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/m23_city%s.gdshader" % ("_ruin" if ruined else ("" if stations == ALL else "_only")))
	m.set_shader_parameter("mode", s[0])
	m.set_shader_parameter("base", s[1])
	if s.size() > 2:
		m.set_shader_parameter("alt", s[2])
	m.set_shader_parameter("dust", float(SETTLED.get(k, 0.32)))
	if stations != ALL:
		m.set_shader_parameter("only", mask(stations))
	_mats[key] = m
	return m

static func mask(stations: int) -> Vector3:
	return Vector3(float(stations & 1), float((stations >> 1) & 1), float((stations >> 2) & 1))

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
	var k: Array = [m, on, ruin, int(floorf(t.origin.z / CELL))]
	if not parts.has(k):
		parts[k] = []
	parts[k].append([mesh, t])

## A block: its middle, its size, turned about the vertical by yaw.
func box(m: String, c: Vector3, s: Vector3, yaw := 0.0) -> void:
	_put(m, _prim("box"), Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(s), c))

## A block turned any way at all.
func box_b(m: String, c: Vector3, s: Vector3, b: Basis) -> void:
	_put(m, _prim("box"), Transform3D(b * Basis.from_scale(s), c))

## A block that's in the way, too.
func wall(m: String, c: Vector3, s: Vector3, yaw := 0.0) -> void:
	box(m, c, s, yaw)
	solid(c, s, Basis(Vector3.UP, yaw))

## A block turned any way at all, that you can stand on or bump into.
func wall_b(m: String, c: Vector3, s: Vector3, b: Basis) -> void:
	box_b(m, c, s, b)
	solid(c, s, b)

## Something in the way that isn't drawn.
func solid(c: Vector3, s: Vector3, b := Basis()) -> void:
	solids.append([c, s, b, on])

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

## Everything, as one mesh a material and stretch of street, under parent. Returns the meshes made.
func commit(parent: Node3D, nm := "Kit") -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for k: Array in parts:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in parts[k]:
			st.append_from(p[0], 0, p[1])
		var mi := MeshInstance3D.new()
		mi.name = "%s_%s_%d_%d" % [nm, k[0], k[1], int(k[3]) + 9]
		mi.mesh = st.commit()
		mi.material_override = mat(k[0], k[1], k[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far > 0.0:
			mi.visibility_range_end = far
		parent.add_child(mi)
		if dial and int(k[1]) != ALL:
			dial.add_only(mi, k[1])
		out.append(mi)
	parts.clear()
	var bodies := {}
	for q: Array in solids:
		if not bodies.has(q[3]):
			var body := StaticBody3D.new()
			body.name = "%sSolid%d" % [nm, q[3]]
			bodies[q[3]] = body
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = q[1]
		c.shape = s
		c.transform = Transform3D(q[2], q[0])
		bodies[q[3]].add_child(c)
	for k: int in bodies:
		parent.add_child(bodies[k])
		if k != ALL:
			dial.add_solid(bodies[k], k)
	solids.clear()
	return out
