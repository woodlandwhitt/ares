class_name M23People
extends RefCounted
## Off the Dial: the people of Meridian, June 1923, from Ashfall: Meridian (their heads, their tailoring, their hats and
## the trees they stand under are its own: head_hd.gd, dream_dress.gd, hats.gd, dream_life.gd). Baked in that project by
## tools/m23/baker.gd into models/m23, each piece carrying what it's painted with. Here they get their paint back, with
## the dial in it, so they come and go with the ring.

const TEX := {"face_m": "m23_face", "face_n": "m23_face_n", "T_Regular_Male_Dark_BaseColor": "m23_body", "T_Regular_Male_Normal": "m23_body_n",
	"T_Hair_1_BaseColor": "m23_hair_1", "T_Hair_1_Normal": "m23_hair_1_n", "T_Hair_2_BaseColor": "m23_hair_2", "T_Hair_2_Normal": "m23_hair_2_n"}
const SHADER := {"skin.gdshader": "m23_skin", "dream_cloth.gdshader": "m23_cloth", "hair.gdshader": "m23_hair", "hat.gdshader": "m23_hat"}
const TOWN := 10
static var _mats := {}
static var _hats: Node3D
static var _trees: Node3D

# These template scenes live outside the tree. The town uses duplicates
# of the hats and shares only the tree mesh resources.
static func release_templates() -> void:
	if is_instance_valid(_hats):
		_hats.free()
	_hats = null
	if is_instance_valid(_trees):
		_trees.free()
	_trees = null

static func paint(d: Dictionary, stations: int, more := {}) -> Material:
	if d.get("_class", "") != "":
		d = {"_shader": "dream_cloth.gdshader", "coat": Color(0.42, 0.42, 0.44)}        # what a Warden has for a face
		more = {"blank": true}
	var key := str(d) + str(stations) + str(more)
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % ("m23_blank" if more.has("blank") else SHADER[String(d._shader)]))
	for k: String in d:
		if k in ["_shader", "_class"]:
			continue
		if k.begins_with("_"):
			m.set_shader_parameter(k.substr(1), load("res://textures/%s.png" % TEX[String(d[k]).get_file().get_basename()]))
		else:
			m.set_shader_parameter(k, d[k])
	for k: String in more:
		if k != "blank":
			m.set_shader_parameter(k, more[k])
	m.set_shader_parameter("only", M23Kit.mask(stations))
	_mats[key] = m
	return m

## Give everything under n its paint, on these stations, and put it on the dial's list.
static func dress(n: Node, stations: int, dial: M23Dial = null, far := 60.0, more := {}) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("mat"):
			continue
		var a: Array = mi.get_meta("mat")
		for i in mini(a.size(), mi.mesh.get_surface_count()):
			if a[i].has("_shader") and a[i]._shader == "":
				continue
			mi.set_surface_override_material(i, paint(a[i], stations, more))
		if far > 0.0:
			mi.visibility_range_end = far
			mi.visibility_range_end_margin = 4.0
		if String(mi.name) in ["Hair", "Head"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if dial:
			dial.add_only(mi, stations)

## Somebody standing about: which of the ten, 0 to 9 (8 sits at a switchboard, 9 on a bench).
static func stander(i: int, stations: int, dial: M23Dial) -> Node3D:
	var n := (load("res://models/m23/town_%d.scn" % (i % TOWN)) as PackedScene).instantiate() as Node3D
	dress(n, stations, dial, 48.0)
	return n

const HATS := ["fedora", "cloche", "boater", "cloche", "bowler", "cloche", "cap", "flatcap", "", "fedora"]       # who wears what

## A hat from the same hatter: its own size, its crown up, the front toward +Z.
static func hat(kind: String, stations := 7, dial: M23Dial = null, worn := 0.0) -> Node3D:
	if _hats == null:
		_hats = (load("res://models/m23/hats.scn") as PackedScene).instantiate()
	var n := Node3D.new()
	n.name = "Hat"
	var h := _hats.get_node_or_null(kind)
	if h == null:
		h = _hats.get_child(0)
	var mi := h.duplicate() as MeshInstance3D
	n.add_child(mi)
	mi.position = -Vector3(0, mi.mesh.get_aabb().position.y, 0)
	dress(n, stations, dial, 40.0, {"worn": worn, "old": worn})
	return n

static func tree(i: int, far := false) -> Mesh:
	if _trees == null:
		_trees = (load("res://models/m23/trees.scn") as PackedScene).instantiate()
	return (_trees.get_node("%s%d" % ["far" if far else "tree", 1 + i % 4]) as MeshInstance3D).mesh

static func leaves() -> ShaderMaterial:
	if not _mats.has("leaves"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/m23_leaf.gdshader")
		m.set_shader_parameter("leaves", load("res://textures/m23_leaf.png"))
		m.set_shader_parameter("only", M23Kit.mask(M23Kit.THEN))
		_mats["leaves"] = m
	return _mats["leaves"]
