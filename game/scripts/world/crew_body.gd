class_name CrewBody
extends Node3D
## One of the crew as you see them from outside: the suit, the glass, and a head that blinks, looks and talks.
## Whatever a level does with a body (put it here, turn it there, slide it across the floor), what you see is somebody
## doing it on two legs: turns and starts are eased, strides match the ground covered, and boots are put down on things.

const INFO := {"ares": [0.265, 1.0], "zebra": [0.262, 0.9215], "kepler": [0.262, 1.2544], "buttons": [0.262, 0.7936], "reg": [0.24, 0.924], "nibs": [0.225, 0.6], "gary": [0.235, 0.858], "human": [0.2, 1.03], "spokes": [0.2, 1.04], "cub": [0.25, 0.70], "ian": [0.2, 1.3728], "shelby": [0.2, 1.3068]}
const LID := {"ares": 0.14, "zebra": 0.38, "kepler": 0.3, "buttons": 0.62, "reg": 0.42, "nibs": -0.06, "gary": 0.5, "human": 0.0, "spokes": 0.0, "cub": 0.0, "ian": 0.24, "shelby": 0.14}
const BODY := {"ares": [1.0, 1.14], "zebra": [0.97, 0.92], "kepler": [1.12, 0.95], "buttons": [0.62, 1.22], "reg": [0.88, 1.0], "nibs": [0.4, 0.92], "gary": [0.78, 1.1], "human": [1.03, 0.98], "spokes": [1.04, 0.96], "cub": [0.46, 1.02], "ian": [1.04, 0.94], "shelby": [0.99, 0.82]}      # size, girth
# iris, the ring round it, how big it is, how big the pupil is, how wide the pupil is for its height, how much bigger than life
const EYES := {"ares": [Color("c98a1e"), Color("5a2c08"), 0.70, 0.40, 1.0, 1.24], "zebra": [Color("6b4423"), Color("1c0f07"), 0.74, 0.50, 1.35, 1.28], "kepler": [Color("7a4d22"), Color("2a1408"), 0.72, 0.50, 1.3, 1.12],
	"buttons": [Color("a8692c"), Color("3a1d0a"), 0.72, 0.42, 1.0, 1.30], "reg": [Color("e0b83a"), Color("6e3a10"), 0.66, 0.34, 1.0, 1.26], "nibs": [Color("8a5526"), Color("2c1508"), 0.74, 0.44, 1.0, 1.10], "gary": [Color("5d4128"), Color("1e110a"), 0.76, 0.52, 1.0, 1.24],
	"cub": [Color("d0902a"), Color("6a3408"), 0.80, 0.52, 1.0, 1.16], "ian": [Color("6d8a55"), Color("2a3a20"), 0.72, 0.46, 1.0, 1.0], "shelby": [Color("6b4526"), Color("2a180a"), 0.76, 0.48, 1.0, 1.0]}
# how big the head was made, where the jaw's hung, how far open it was sculpted, how far it goes
const FACE := {"ares": [1.0, Vector3(0, -0.045, 0.02), 0.173, 0.34], "zebra": [0.9215, Vector3(0, -0.03, 0.01), 0.101, 0.34], "kepler": [1.2544, Vector3(0, -0.025, 0.01), 0.113, 0.34], "buttons": [0.7936, Vector3(0, -0.05, 0.02), 0.276, 0.34], "reg": [0.924, Vector3(0, 0.012, 0.03), 0.0, 0.34], "nibs": [0.6, Vector3(0, -0.005, 0.02), 0.214, 0.34], "gary": [0.858, Vector3(0, -0.035, 0.015), 0.251, 0.34], "cub": [0.94, Vector3(0, -0.04, 0.018), 0.214, 0.34], "ian": [1.3728, Vector3(0, -0.016, 0.004), 0.207, 0.42], "shelby": [1.3068, Vector3(0, -0.016, 0.004), 0.218, 0.42]}
const PEOPLE := ["spokes", "ian", "shelby"]              # skin, not fur, and nothing on their heads but hair
const STILL := ["Idle", "Idle_Talking", "Idle_Lantern", "Idle_FoldArms", "Idle_No", "Zombie_Idle"]
const STRIDE := ["Walk", "Jog_Fwd", "Zombie_Walk_Fwd"]
const LOOSE := ["Swim_Idle", "Sitting_Idle", "Sitting_Talking", "Driving", "Dance"]        # not standing on anything
# how each sound looks: how far open, how wide, how round
const LIPS := {"A": [0.95, 0.15, 0.0], "O": [0.70, 0.0, 0.85], "E": [0.50, 0.75, 0.0], "I": [0.32, 0.85, 0.0], "W": [0.22, 0.0, 1.0], "U": [0.30, 0.0, 0.95], "K": [0.30, 0.25, 0.0], "R": [0.28, 0.0, 0.45], "L": [0.36, 0.25, 0.0], "T": [0.24, 0.35, 0.0], "S": [0.12, 0.60, 0.0], "F": [0.10, 0.20, 0.1], "M": [-0.10, 0.0, 0.1], "-": [0.0, 0.0, 0.0]}
# what a face does when it's being said like that: smile, brows up, worried, cross
const MOODS := {"bright": [0.7, 0.5, 0.0, 0.0], "glad": [1.0, 0.7, 0.0, 0.0], "calm": [0.30, 0.1, 0.0, 0.0], "patient": [0.40, 0.25, 0.15, 0.0], "flat": [0.0, 0.0, 0.0, 0.15], "quiet": [0.1, 0.1, 0.30, 0.0], "hushed": [0.0, 0.25, 0.55, 0.0], "whisper": [0.0, 0.3, 0.6, 0.0], "awe": [0.25, 1.0, 0.35, 0.0], "dreamy": [0.45, 0.45, 0.2, 0.0], "afraid": [-0.4, 0.6, 1.0, 0.0], "panic": [-0.3, 0.9, 1.0, 0.0], "scream": [-0.3, 1.0, 1.0, 0.0], "plea": [-0.2, 0.5, 1.0, 0.0], "sharp": [-0.2, 0.0, 0.0, 0.9], "shout": [0.2, 0.3, 0.0, 0.6], "brave": [0.55, 0.2, 0.2, 0.3], "sleepy": [0.1, -0.35, 0.2, 0.0], "slow": [0.35, 0.05, 0.0, 0.0], "tired": [-0.1, -0.2, 0.5, 0.0], "smooth": [0.8, 0.2, 0.0, 0.0], "awake": [0.2, 0.6, 0.0, 0.0]}
# what it does the rest of the time
const RESTS := {"ares": [0.55, 0.15, 0.0, 0.0], "zebra": [0.0, 0.1, 0.25, 0.1], "kepler": [0.45, 0.35, 0.0, 0.0], "buttons": [0.05, -0.3, 0.1, 0.0], "reg": [0.2, 0.1, 0.0, 0.0], "nibs": [-0.3, 0.7, 0.9, 0.0], "gary": [0.45, 0.0, 0.0, 0.0], "cub": [0.25, 0.55, 0.35, 0.0], "ian": [0.50, 0.25, 0.0, 0.0], "shelby": [0.45, 0.25, 0.05, 0.0]}
const OPEN := {"A": 1.0, "O": 0.8, "E": 0.6, "I": 0.4, "W": 0.35, "K": 0.3, "R": 0.3, "L": 0.35, "T": 0.25, "S": 0.12, "F": 0.08, "M": 0.0, "-": 0.0}

static var _mats := {}
static var _mouths := {}
static var _bares := {}
static var _facts := {}                   # who + animation -> [lowest it goes, how high the ankles stay, metres a second]
static var _eye_mats := {}
static var _ball: SphereMesh
static var _blob: PlaneMesh
static var _blob_mat: ShaderMaterial

var who := ""
var anim: AnimationPlayer
var skel: Skeleton3D
var lids := LID
var droop := 0.0                          # extra eyelid, 0 to 1
var gaze: Variant = null                  # Node3D or Vector3 to look at
var speed := 1.0
var smooth := true                        # false while something else is steering every frame
var mouth := 0.0
var glass: MeshInstance3D
var reflector: CrewBody
var bare := false                         # helmet off
var shiver := 0.0                         # Nibs, mostly
var neck := 0.0                           # Kepler, indoors: how far forward the neck folds
var adrift := 0.0                         # weightless: how much the whole body wanders
var treads := true                        # their boots make a noise
var _trod := 0.0
var aims := {}                            # "l" or "r" -> [which way the upper arm goes, and the lower, how much]: directions as the body sees them
var _home := Transform3D.IDENTITY
var _legs := {}                           # held still, for someone who only talks with his hands
var _jaw: Node3D
var _skull: MeshInstance3D                # the face: it's bent by a shader, from what's painted on its corners
var _fluff: MultiMeshInstance3D           # and the fur that stands off it, close up
var _lips := Vector3.ZERO                 # open, wide, round
var mood := ""                            # how the last thing they said was said. It wears off
var _mood_t := 0.0
var _face := [0.0, 0.0, 0.0, 0.0]
var _quirk := 0.0
static var _strands: Texture2D
var _eyes: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _t := 0.0
var _acc := 0.0
var _blink := randf_range(1.0, 5.0)
var _track := ""
var _track_t := 0.0
var _head := -1
var _turn := Vector2.ZERO
var _look := Vector2.ZERO                 # the eyes: quicker than the head
var _dart := Vector2.ZERO
var _dart_t := 0.0
var _under: Array[Node3D] = []            # the lower lids
var _rest := {}                           # eyes and lids, as they were made
var _root: Node3D
var _was := Vector3.INF                   # where the level had it last
var _ease := Vector3.ZERO                 # how far behind that it's still seen to be
var _ease_v := Vector3.ZERO
var _yaw := 0.0
var _seen := Vector3.INF
var _vel := 0.0
var _hold := 0.0
var _over := ""                           # an animation the legs have asked for
var _base := "Idle"
var _low := 0.0
var _floor := NAN
var _floor_at := Vector3.INF
var _feet := {"l": 0.0, "r": 0.0}
var _tilt := {"l": Vector3.UP, "r": Vector3.UP}       # which way the ground faces under each boot
var _under_feet := Vector3.INF             # where the boots of somebody sitting are
var _lean := Vector3.UP                    # and under the whole of somebody kneeling on it
var _slump := 0.0
var _lifted := {"l": false, "r": false}
var perched := false
var _seat_rise := -1.0
var _seated_hip := Vector3.ZERO
var neck_yaw := 0.0
# Distance from the pelvis to the back of the bent shin, the compressed
# padding under the suit, and clearance behind the life support pack.
# Measured in metres on the skinned sitting and driving poses.
const FIT := {
	"gary": Vector3(.126,.012,.195), "ares": Vector3(.287,.016,.142),
	"zebra": Vector3(.298,.008,.102), "nibs": Vector3(.076,.004,0),
	"kepler": Vector3(.456,.006,.125), "reg": Vector3(.204,.009,.112),
	"buttons": Vector3(.088,.005,.109), "human": Vector3(.28,.009,.1),
	"ian": Vector3(.28,.029,.0)}

var patch: MeshInstance3D                 # where they shut out the light
var _slope := Vector3.UP
var _bones := {}

## What anybody's covered in: their own three pictures, and what it's made of when you get close.
static func skin(p: String, grain: String, tile: float, much: float, ao: float, flip := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/skin_flip.gdshader" if flip else "res://shaders/skin.gdshader")
	m.set_shader_parameter("albedo", load(p + "col.png"))
	m.set_shader_parameter("nor", load(p + "nor.png"))
	m.set_shader_parameter("orm", load(p + "orm.png"))
	m.set_shader_parameter("grain", load("res://textures/g_%s.png" % grain))
	m.set_shader_parameter("tile", tile)
	m.set_shader_parameter("much", much)
	m.set_shader_parameter("occluded", ao)
	return m

# The bind-pose atlas stores thread coverage, so a helmetless double and a
# fully suited actor share one material, even during a camera cut.
const DYES := {
	"ares": Color("d85a2d"), "buttons": Color("347591"), "zebra": Color("167770"),
	"kepler": Color("d99428"), "nibs": Color("bd7418"), "gary": Color("788e3e"),
	"reg": Color("a43e30"), "human": Color("763c31")}
const FLIGHT := 1
const CLOTH := 2
const GRIP := 3

static func mat(n: String) -> Material:
	if not _mats.has(n):
		var face := n.ends_with("_head")
		var id := n.trim_suffix("_head" if face else "_suit")
		var fur := face and not id in PEOPLE
		var grain := "fur" if fur else ("cloth" if face else "weave")
		var relief := (0.62 if id == "reg" else 1.05) if fur else (0.16 if face else 0.98)
		var coat := skin("res://models/crew/%s_" % n, grain, 2.8 if fur else 4.6, relief, 0.55)
		coat.set_shader_parameter("fuzz", 0.29 if fur else (0.025 if face else 0.07))
		if not face:
			if DYES.has(id):
				coat.set_shader_parameter("textile", FLIGHT)
				coat.set_shader_parameter("livery", load("res://textures/flight_"+id+".png"))
				coat.set_shader_parameter("dye", DYES[id])
			elif id in PEOPLE:
				coat.set_shader_parameter("textile", CLOTH)
		_mats[n] = coat
	return _mats[n]

static func make(id: String, bare_ := false) -> CrewBody:
	var b := CrewBody.new()
	b.bare = bare_
	b.who = id
	b.name = id.capitalize()
	return b

func _ready() -> void:
	var s: Node3D = (load("res://models/crew/%s.glb" % who) as PackedScene).instantiate()
	add_child(s)
	_root = s
	add_to_group("crew")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # it does its own, better
	s.rotation.y = PI                     # Godot's forward is -z
	anim = s.find_child("AnimationPlayer", true, false)
	skel = s.find_children("*", "Skeleton3D", true, false)[0]
	_head = skel.find_bone("Head")
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		m.set_surface_override_material(0, mat(who + ("_suit" if m.name.begins_with("suit") else "_head")))
		m.visibility_range_end = 220.0
		if not m.name.begins_with("suit") and (not bare or not m.name.begins_with("skull")) and not who in PEOPLE:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # the helmet's shadow covers it
		if bare and m.name.begins_with("suit"): m.mesh = _hatless(m)
		if m.name.begins_with("jaw"): _jaw = m
		if m.name.begins_with("skull"): _skull = m
		if m.name.begins_with("eye"): _eyes.append(m)
		if m.name.begins_with("lid"): _lids.append(m)
	for a in anim.get_animation_list():
		anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for n in ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r", "spine_02"]:
		_bones[n] = skel.find_bone(n)
	_sight()
	_learn()
	_faces()
	if not bare and not who in PEOPLE:
		_glass()
	_t = randf() * 10.0
	if who != "human" and who != "spokes":
		_patch()
	play("Idle")
	if who == "spokes":
		anim.advance(0.1)
		for n in ["pelvis", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]:
			var i := skel.find_bone(n)
			_legs[i] = [skel.get_bone_pose_position(i), skel.get_bone_pose_rotation(i)]

## The suit without its helmet: every triangle whose corners were marked as helmet is left out.
func _hatless(m: MeshInstance3D) -> Mesh:
	if _bares.has(who):
		return _bares[who]
	var a := m.mesh.surface_get_arrays(0)
	var out: Mesh = m.mesh
	if a[Mesh.ARRAY_COLOR] != null:
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0, f.size(), 3):
			if c[f[i]].r < 0.5:
				keep.append_array([f[i], f[i + 1], f[i + 2]])
		a[Mesh.ARRAY_INDEX] = keep
		a[Mesh.ARRAY_COLOR] = null
		var n := ArrayMesh.new()
		n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		n.surface_set_material(0, m.mesh.surface_get_material(0))
		out = n
	_bares[who] = out
	return out

static var _hats := {}

## Just the helmet, centred on itself, with nobody in it.
static func hat(id: String) -> Mesh:
	if _hats.has(id):
		return _hats[id]
	var s: Node3D = (load("res://models/crew/%s.glb" % id) as PackedScene).instantiate()
	var out: Mesh = null
	for m: MeshInstance3D in s.find_children("suit*", "MeshInstance3D", true, false):
		var a := m.mesh.surface_get_arrays(0)
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		var box := AABB()
		var first := true
		for i in range(0, f.size(), 3):
			if c[f[i]].r >= 0.5:
				keep.append_array([f[i], f[i + 1], f[i + 2]])
				box = AABB(v[f[i]], Vector3.ZERO) if first else box.expand(v[f[i]])
				first = false
		var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
		var mid := sk.get_bone_global_rest(sk.find_bone("Head")).origin
		for i in v.size():
			v[i] -= mid
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_INDEX] = keep
		a[Mesh.ARRAY_COLOR] = null
		a[Mesh.ARRAY_BONES] = null
		a[Mesh.ARRAY_WEIGHTS] = null
		var n := ArrayMesh.new()
		n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out = n
	s.free()
	_hats[id] = out
	return out

func _patch() -> void:
	if _blob == null:
		_blob = PlaneMesh.new()
		_blob.size = Vector2(1.0, 1.0)
		_blob_mat = ShaderMaterial.new()
		_blob_mat.shader = load("res://shaders/patch.gdshader")
		_blob_mat.set_shader_parameter("dark", 0.82)
		_blob_mat.render_priority = -1
	patch = MeshInstance3D.new()
	patch.mesh = _blob
	patch.material_override = _blob_mat
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = 40.0
	patch.visible = false
	add_child(patch)

func _shade_floor() -> void:
	if patch == null:
		return
	var y := _floor
	var here := _root.global_position
	if perched and is_nan(y):
		y = _down(here + Vector3.UP * 0.25, 0.0, 0.9)
		_floor = y
	patch.visible = not is_nan(y) and visible
	if patch.visible:
		var k: float = BODY[who][0]
		var hip := skel.global_transform * skel.get_bone_global_pose(_bones.pelvis).origin
		if perched and _under_feet != Vector3.INF:
			hip = hip.lerp(_under_feet, 0.7)
			y = _under_feet.y
		patch.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, _slope)) * Basis.from_scale(Vector3(1.05, 1.0, 1.05) * (0.45 + 0.75 * k)), Vector3(hip.x, y, hip.z) + _slope * 0.022)

func _glass() -> void:
	var at := BoneAttachment3D.new()
	at.bone_name = "neck_01"
	skel.add_child(at)
	glass = MeshInstance3D.new()
	var sm := SphereMesh.new()
	var r: float = INFO[who][0] * INFO[who][1]
	sm.radius = r * 0.995
	sm.height = r * 1.99
	sm.radial_segments = 40
	sm.rings = 20
	glass.mesh = sm
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/helmet_glass.gdshader")
	glass.material_override = m
	at.add_child(glass)
	# the glass sits where the head does, and turns with the neck
	var neck := skel.get_bone_global_rest(skel.find_bone("neck_01"))
	glass.transform = neck.affine_inverse() * Transform3D(Basis(), skel.get_bone_global_rest(_head).origin)

func play(a: String, sp := 1.0, blend := 0.35) -> void:
	speed = sp
	a = a.trim_suffix("_Loop")
	if not anim.has_animation(a):
		return
	_base = a
	_over = ""
	perched = perched and a in ["Sitting_Idle","Sitting_Talking","Driving"]
	_run(a, blend)

func _run(a: String, blend: float) -> void:
	if anim.current_animation != a:
		anim.play(a, blend)
		anim.seek(randf() * anim.current_animation_length)

## Watch each animation once, and write down how low the body goes, how high the ankles stay, and how fast a stride is.
func _learn() -> void:
	if _facts.has(who):
		return
	_facts[who] = {}
	var k: float = BODY[who][0]
	for a in anim.get_animation_list():
		if a == "RESET" or a in LOOSE:
			continue
		var n := 24
		var len_ := anim.get_animation(a).length
		anim.play(a)
		var low := 9.0
		var ankle := 9.0
		var at := {"l": [], "r": []}
		for i in n:
			anim.seek(len_ * i / n, true)
			for q in ["l", "r"]:
				var f := skel.get_bone_global_pose(_bones["foot_" + q]).origin
				at[q].append(f)
				ankle = minf(ankle, f.y - 0.104 * k)
				low = minf(low, minf(f.y - 0.104 * k, minf(skel.get_bone_global_pose(_bones["ball_" + q]).origin.y - 0.02 * k, skel.get_bone_global_pose(_bones["calf_" + q]).origin.y - 0.085 * k * float(BODY[who][1]))))
		var sp := 0.0
		var sn := 0.0
		for q in ["l", "r"]:
			var lo := 9.0
			for v: Vector3 in at[q]:
				lo = minf(lo, v.y)
			for i in n:
				var u: Vector3 = at[q][i]
				var w: Vector3 = at[q][(i + 1) % n]
				if maxf(u.y, w.y) < lo + 0.03 * k:
					sp += absf(w.z - u.z) / (len_ / n)
					sn += 1.0
		_facts[who][a] = [low, ankle, sp / sn if sn > 0.0 else 1.0]
	anim.stop()

## Eyes that are wet, with a shape to them, and a lid above and below.
func _sight() -> void:
	if not EYES.has(who) or _eyes.is_empty():
		return
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radius = 1.0
		_ball.height = 2.0
		_ball.radial_segments = 28
		_ball.rings = 18
	var k: Array = EYES[who]
	if not _eye_mats.has(who):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/eye.gdshader")
		m.set_shader_parameter("iris", k[0])
		m.set_shader_parameter("ring", k[1])
		m.set_shader_parameter("size", k[2])
		m.set_shader_parameter("pupil", k[3])
		m.set_shader_parameter("wide", k[4])
		_eye_mats[who] = m
	for e: MeshInstance3D in _eyes:
		var r := e.mesh.get_aabb().size.x * 0.5
		e.mesh = _ball
		e.set_surface_override_material(0, null)
		e.material_override = _eye_mats[who]
		e.basis = e.basis.orthonormalized().scaled_local(Vector3.ONE * r * float(k[5]))
		_rest[e] = e.basis
	var more: Array[Node3D] = []
	for l: MeshInstance3D in _lids:
		l.basis = l.basis.scaled_local(Vector3.ONE * float(k[5]))
		_rest[l] = l.basis
		var u := MeshInstance3D.new()
		u.mesh = l.mesh
		u.set_surface_override_material(0, l.get_surface_override_material(0))
		u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.get_parent().add_child(u)
		u.transform = l.transform
		_rest[u] = l.basis * Basis(Vector3.BACK, PI)
		more.append(u)
	_under = more

## A face that bends, and fur you can see the edge of.
func _faces() -> void:
	if _skull == null or not RESTS.has(who):
		return
	var k := who + "_face"
	if not _mats.has(k):
		var m := mat(who + "_head").duplicate() as ShaderMaterial
		m.shader = load("res://shaders/face.gdshader")
		_shape(m)
		m.set_shader_parameter("flesh", 1.0 if who in PEOPLE else 0.0)
		_mats[k] = m
	_skull.set_surface_override_material(0, _mats[k])
	_face = (RESTS[who] as Array).duplicate()
	if who in PEOPLE or who == "reg" or not Game.settings.get("fur", true):
		return
	var q := clampi(int(Game.settings.quality), 0, 2)
	if q == 0:
		return
	if not _mats.has(who + "_fluff"):
		var f := ShaderMaterial.new()
		f.shader = load("res://shaders/fluff.gdshader")
		f.set_shader_parameter("albedo", load("res://models/crew/%s_head_col.png" % who))
		f.set_shader_parameter("strands", load("res://textures/strands.png"))
		f.set_shader_parameter("reach", [0.0, 4.0, 6.5][q])
		_shape(f)
		_mats[who + "_fluff"] = f
	var n: int = [0, 7, 12][q]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _skull.mesh
	mm.instance_count = n
	var order: Array = range(n - 1, -1, -2)            # the first half of them are spread all the way up it, so half's still a coat
	order.append_array(range(n - 2, -1, -2))
	for i in n:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color((order[i] + 1.0) / n, 0, 0, 0))
	_fluff = MultiMeshInstance3D.new()
	_fluff.multimesh = mm
	_fluff.material_override = _mats[who + "_fluff"]
	_fluff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fluff.visibility_range_end = [0.0, 4.2, 6.8][q]
	_skull.add_child(_fluff)

func _shape(m: ShaderMaterial) -> void:
	var made: Array = FACE[who]
	m.set_shader_parameter("head", made[0])
	m.set_shader_parameter("hinge", made[1])
	m.set_shader_parameter("ajar", made[2])
	m.set_shader_parameter("gape", made[3])

## Sit so that the hips are at a place, whatever size the body is.
func sit(at: Vector3, yaw := 0.0, a := "Sitting_Idle") -> void:
	_seat_rise = -1.0
	perched = false
	play(a, 0.7 + randf() * 0.3, 0.0)
	anim.advance(0.01)
	var h := skel.get_bone_global_pose(skel.find_bone("pelvis")).origin
	rotation = Vector3(0, yaw, 0)
	position = at - Basis(Vector3.UP, yaw + PI) * h
	_seated_hip = h
	# An actor who has just walked here must not glide through the backrest.
	_was = position
	_yaw = yaw
	_ease = Vector3.ZERO
	_ease_v = Vector3.ZERO
	_slump = 0.0
	_feet = {"l":0.0,"r":0.0}
	_under_feet = Vector3.INF
	_floor = NAN
	_floor_at = Vector3.INF
	_slope = Vector3.UP
	skel.position = Vector3.ZERO
	_home = transform

## Sit on something: `top` is the middle of the seat, right on its surface.
func perch(top: Vector3, yaw := 0.0, a := "Sitting_Idle") -> void:
	sit(top + Vector3.UP * 0.108 * float(BODY[who][0]) * float(BODY[who][1]), yaw, a)
	perched = true

## front is the distance from the seat datum to its front lip. The steel
## frame projects another two centimetres beyond the upholstered cushion.
func fit_seat(top: Vector3, yaw: float, front: float, rise: float, size_: float = 1.0, a := "Sitting_Idle", backed := true) -> void:
	var fit: Vector3 = FIT.get(who, Vector3(.28,0,0))
	var forward := maxf(0.0,front + .023*size_ + .006 - fit.x)
	if backed:
		forward = maxf(forward,fit.z)
	var offset := Vector3(0,fit.y,-forward)
	perch(top + Basis(Vector3.UP,yaw)*offset,yaw,a)
	_seat_rise = rise + fit.y
	_floor = global_position.y + _seated_hip.y - _seat_rise - .108*float(BODY[who][0])*float(BODY[who][1])
	_seated_legs()

## Come loose. The body turns slowly about its own middle.
func float_at(at: Vector3, yaw := 0.0) -> void:
	play("Swim_Idle", 0.35 + randf() * 0.2, 0.8)
	adrift = 1.0
	rotation = Vector3(0, yaw, 0)
	position = at - Basis(Vector3.UP, yaw + PI) * skel.get_bone_global_rest(skel.find_bone("spine_02")).origin
	_home = transform

## Point an arm somewhere. x is the body's own right, y up, -z ahead.
func _reach(k: String, a: Array) -> void:
	var w := float(a[2])
	if w <= 0.001:
		return
	var up := skel.find_bone("upperarm_" + k)
	var lo := skel.find_bone("lowerarm_" + k)
	var hd := skel.find_bone("hand_" + k)
	for q: Array in [[up, lo, a[0]], [lo, hd, a[1]]]:
		var p := skel.get_bone_global_pose(q[0])
		var now := (skel.get_bone_global_pose(q[1]).origin - p.origin).normalized()
		var want: Vector3 = (Basis(Vector3.UP, PI) * (q[2] as Vector3)).normalized()
		var turn := Quaternion.IDENTITY.slerp(Quaternion(now, want), w)
		p.basis = Basis(turn) * p.basis
		_set_bone(q[0], p)

## Something to hold, or wear.
func give(n: Node3D, bone: String, t: Transform3D) -> void:
	var at := BoneAttachment3D.new()
	at.bone_name = bone
	skel.add_child(at)
	if n.get_parent():
		n.get_parent().remove_child(n)
	at.add_child(n)
	n.transform = t

func say(id: String) -> void:
	if _mouths.is_empty():
		_mouths = Game.read_json("res://voice/mouths.json")
	_track = _mouths.get(id, "")
	_track_t = 0.0
	mood = String(Voice.lines.get(id, {}).get("mood", "")) if Voice.lines.has(id) else ""
	_mood_t = 1.6

func stop_speaking() -> void:
	_track = ""
	_mood_t = 0.0

## Something moved this body. Was it a step, or did the story pick it up and put it down somewhere else?
func _travel(d: float) -> void:
	var p := position
	if _was == Vector3.INF or not smooth or d > 0.3:
		_was = p
		_ease = Vector3.ZERO
		_ease_v = Vector3.ZERO
		_yaw = rotation.y
	var by := p - _was
	_was = p
	if by.length() > 1.4:                         # put down somewhere else
		_ease = Vector3.ZERO
		_ease_v = Vector3.ZERO
		_yaw = rotation.y
		_floor = NAN
		_new = 4
		_seen = Vector3.INF
	else:
		_ease -= by
	# a soft spring: starts and stops take a moment, the way they do for anyone with weight
	var w := 11.0
	var e := exp(-w * d)
	var j := (_ease_v + _ease * w) * d
	_ease_v = (_ease_v - j * w) * e
	_ease = (_ease + j) * e
	var upright := absf(rotation.x) < 0.05 and absf(rotation.z) < 0.05
	var off := wrapf(rotation.y - _yaw, -PI, PI)
	_yaw += off * (1.0 - exp(-d * (2.2 if who == "gary" else 6.5)))
	off = wrapf(rotation.y - _yaw, -PI, PI)
	if not upright:
		off = 0.0
		_yaw = rotation.y
	_root.basis = Basis(Vector3.UP, PI - off)
	_root.position = basis.inverse() * _ease if upright else Vector3.ZERO
	# how fast is it really going?
	var at := global_position
	var v := 0.0
	if _seen != Vector3.INF and _seen.distance_to(at) < 1.4:
		v = Vector2(at.x - _seen.x, at.z - _seen.z).length() / maxf(d, 0.001)
	_seen = at
	_vel = lerpf(_vel, v, 1.0 - exp(-d * 9.0))
	var want := ""
	if _base in STILL and anim.has_animation("Walk"):
		if _vel > 0.28 or (_over != "" and _vel > 0.12) or absf(off) > 0.5 or (_over != "" and absf(off) > 0.12):
			want = "Walk"
	elif _base in ["Walk", "Jog_Fwd"]:
		_hold = _hold + d if _vel < 0.05 else 0.0
		if _hold > 0.25:
			want = "Idle"
	if want != _over:
		_over = want
		_run(want if want != "" else _base, 0.28)

func _process(dt: float) -> void:
	_t += dt
	_acc += dt
	# full speed near the camera; far away, or behind you, nobody can tell
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(global_position) if cam else 0.0
	if _acc < (0.0 if far < 28.0 else (0.03 if far < 70.0 else 0.08)):
		return
	var d := _acc
	_acc = 0.0
	if glass and far<10.0 and is_instance_valid(reflector) and reflector.glass:
		var other := reflector.glass
		var sphere := Vector4.ZERO
		if other.is_visible_in_tree():
			var center := other.global_position
			var radius := (other.mesh as SphereMesh).radius*other.global_basis.x.length()
			sphere = Vector4(center.x,center.y,center.z,radius)
		(glass.material_override as ShaderMaterial).set_shader_parameter("companion",sphere)
	if _fluff:
		var every := _fluff.multimesh.instance_count
		var some := every if far < 1.7 else ceili(every * (0.5 if far < 4.0 else 0.3))
		if _fluff.multimesh.visible_instance_count != some:
			_fluff.multimesh.visible_instance_count = some
	if adrift <= 0.0:
		_travel(d)
	var now := anim.current_animation
	var rate := speed
	var fact: Array = (_facts.get(who, {}) as Dictionary).get(now, [0.0, 0.0, 1.0])
	if now in STRIDE:
		rate = clampf(_vel / maxf(0.2, fact[2]), 0.35 if absf(wrapf(rotation.y - _yaw, -PI, PI)) < 0.1 else 0.8, 2.6)
	elif _over != "":
		rate = 1.0
	anim.advance(d * rate)
	if treads and now in STRIDE and _vel > 0.35 and far < 20.0:
		_trod += _vel * d
		if _trod > (1.05 if now == "Jog_Fwd" else 0.66) * float(INFO.get(who, [0.0, 1.0])[1]):
			_trod = 0.0
			var l := get_tree().get_first_node_in_group("level")
			var on: String = l.floor_at(global_position) if l and l.has_method("floor_at") else ""
			if on == "" and l and l.get("player"):
				on = l.player.surface
			if on != "":
				Sfx.at("step_%s_%d" % [on, randi() % 4], global_position, -15.0, randf_range(0.94, 1.1) / sqrt(float(INFO.get(who, [0.0, 1.0])[1])), 3.0)
	for i: int in _legs:
		skel.set_bone_pose_position(i, _legs[i][0])
		skel.set_bone_pose_rotation(i, _legs[i][1])
	if adrift > 0.0:
		var pivot := Vector3(0, skel.get_bone_global_rest(skel.find_bone("spine_02")).origin.y, 0)
		var q := Basis.from_euler(Vector3(sin(_t * 0.23) * 0.22, sin(_t * 0.11) * 0.5, sin(_t * 0.17 + 1.0) * 0.26) * adrift)
		transform = Transform3D(_home.basis * q, _home.origin + _home.basis * (pivot - q * pivot) + Vector3(sin(_t * 0.31) * 0.06, sin(_t * 0.27 + 2.0) * 0.07, sin(_t * 0.19) * 0.06) * adrift)
	elif who != "spokes" and far < 75.0:
		_low = lerpf(_low, 0.0 if now in LOOSE else float(fact[0]), 1.0 - exp(-d * 9.0))
		_stand_on(d, now, float(fact[1]) - float(fact[0]), far)
	_blink -= d
	var shut := clampf(float(LID[who]) + droop, -0.1, 1.0)
	var closing := 0.0
	if _blink < 0.20:                             # down fast, up slower
		closing = smoothstep(0.20, 0.13, _blink) * (1.0 - smoothstep(0.10, 0.0, _blink))
		if _blink < 0.0:
			_blink = 0.32 if randf() < 0.16 else randf_range(1.6, 5.5) * (0.5 if who == "nibs" else (2.5 if who == "gary" else 1.0))
	shut = lerpf(shut, 1.0, closing)
	# Kepler has already bent down to fit inside the cabin. Aim from her
	# seated eye level and counter the neck bend at the base of the skull.
	if neck != 0.0:
		var nb := skel.find_bone("neck_01")
		var np := skel.get_bone_global_pose(nb)
		np.basis = Basis(Vector3.UP,neck_yaw) * Basis(Vector3.RIGHT,neck) * np.basis
		_set_bone(nb, np)
	# where it's looking: the eyes get there first, and the head comes round after them
	var want := Vector2(sin(_t * 0.4) * 0.12, sin(_t * 0.27) * 0.05)
	if who == "nibs":
		want = Vector2(signf(sin(_t * 1.7)) * 0.5, sin(_t * 3.1) * 0.12)
	if gaze != null and (gaze is Vector3 or is_instance_valid(gaze)):
		var p: Vector3 = gaze if gaze is Vector3 else gaze.global_position
		var l := (skel.global_transform * skel.get_bone_global_pose(_head)).origin
		var v := Basis(Vector3.UP, -(global_rotation.y + _root.rotation.y - PI)) * (p - l) if adrift <= 0.0 else global_basis.inverse() * (p - l)
		want = Vector2(clampf(atan2(-v.x, -v.z), -1.1, 1.1), clampf(atan2(v.y, Vector2(v.x, v.z).length()), -0.6, 0.6))
	if mouth > 0.02:                              # nobody holds their head still while they talk
		want += Vector2(sin(_t * 2.3) * 0.05, sin(_t * 3.7) * 0.05 + mouth * 0.05)
	_turn = _turn.lerp(want, 1.0 - exp(-d * (8.0 if who == "nibs" else (1.1 if who == "gary" else 3.6))))
	_dart_t -= d
	if _dart_t < 0.0:
		_dart_t = randf_range(0.5, 2.6) * (0.4 if who == "nibs" else (2.0 if who == "gary" else 1.0))
		_dart = Vector2(randf_range(-0.10, 0.10), randf_range(-0.05, 0.05)) if randf() < 0.75 else Vector2(randf_range(-0.30, 0.30), randf_range(-0.12, 0.08))
	var glance := Vector2(clampf(want.x - _turn.x * 0.75, -0.55, 0.55), clampf(want.y - _turn.y * 0.75, -0.35, 0.35)) + _dart * (0.45 if gaze != null else 1.0)
	_look = _look.lerp(glance, 1.0 - exp(-d * (30.0 if who != "gary" else 5.0)))
	for k: String in aims:
		_reach(k, aims[k])
	var pose := skel.get_bone_global_pose(_head)
	if neck != 0.0:
		pose.basis = Basis(Vector3.RIGHT, -neck * 0.9) * Basis(Vector3.UP, -neck_yaw) * pose.basis
	pose.basis = Basis(Vector3.UP, _turn.x * 0.75) * Basis(Vector3.RIGHT, -_turn.y * 0.75) * pose.basis
	_set_bone(_head, pose)
	if shiver > 0.0:
		skel.position = Vector3(randf() - 0.5, 0, randf() - 0.5) * shiver
	if _rest.is_empty():
		for l in _lids:
			l.rotation.x = 0.0
			l.rotate_object_local(Vector3.RIGHT, lerpf(-1.25, 0.55, shut))
		for e in _eyes:
			e.rotation = Vector3(-_turn.y * 0.5, _turn.x * 0.45, 0)
	else:
		var toe := 0.05                            # both looking at the same thing
		for i in _eyes.size():
			var e := _eyes[i]
			e.basis = _rest[e] * Basis.from_euler(Vector3(-_look.y, _look.x - toe * signf(e.position.x), 0))
		# lids ride with the eye: looking down half closes them
		var ride := -_look.y * 0.55
		for l in _lids:
			l.basis = _rest[l] * Basis(Vector3.RIGHT, lerpf(-1.05, 0.62, clampf(shut, -0.15, 1.0)) + ride * (1.0 - closing))
		for u in _under:
			u.basis = _rest[u] * Basis(Vector3.RIGHT, lerpf(-1.22, -0.55, maxf(closing, droop * 0.5)) - ride * 0.4 * (1.0 - closing))
	# the mouth follows the sounds
	var open := 0.0
	var shape := Vector3.ZERO
	if _track.length() > 1:
		_track_t += d * 100.0
		var acc := 0.0
		var i := 1
		while i + 1 < _track.length():
			acc += _track.unicode_at(i + 1) - 35
			if acc > _track_t:
				open = OPEN.get(_track[i], 0.3)
				var l: Array = LIPS.get(_track[i], LIPS["K"])
				shape = Vector3(l[0], l[1], l[2])
				break
			i += 2
		if i + 1 >= _track.length():
			_track = ""
	mouth = lerpf(mouth, open, 0.75)
	if _jaw:
		_jaw.rotation = Vector3(mouth * 0.34, 0, 0)
	if _skull and far < 40.0:
		_lips = _lips.lerp(shape, 1.0 - exp(-d * 26.0))
		if _track == "":
			_mood_t -= d
			if _mood_t < 0.0:
				mood = ""
		var want_f: Array = MOODS.get(mood, RESTS.get(who, [0.0, 0.0, 0.0, 0.0]))
		for n in 4:
			_face[n] = lerpf(_face[n], want_f[n], 1.0 - exp(-d * 6.0))
		# brows jump a little on the loud parts, and now and then one goes up by itself
		var hop := maxf(0.0, _lips.x - 0.45) * 0.7
		_quirk = move_toward(_quirk, 1.0 if mood in ["flat", "patient", "sharp"] and fposmod(_t, 7.0) < 1.6 else 0.0, d * 5.0)
		var sy := Vector4(maxf(_lips.x, -0.1), _lips.y, _lips.z, float(_face[0]) * (1.0 - _lips.z * 0.6))
		var br := Vector4(float(_face[1]) + hop - closing * 0.35, _face[2], _face[3], _quirk)
		_skull.set_instance_shader_parameter("say", sy)
		_skull.set_instance_shader_parameter("brows", br)
		if _fluff:
			_fluff.set_instance_shader_parameter("say", sy)
			_fluff.set_instance_shader_parameter("brows", br)

# ---- legs -------------------------------------------------------------------------------------------------------------

var _hit_n := Vector3.UP                  # which way the last thing _down found was facing

func _down(at: Vector3, up: float, by: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * up, at - Vector3.UP * by, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h and h.normal.y > 0.4:
		_hit_n = h.normal
		# Two nearly identical floor normals have no reliable rotation axis.
		# Both point up, so their weighted average is always safe to normalize.
		_slope = _slope.lerp(_hit_n, 0.3).normalized()
		return h.position.y
	return NAN

## Find the ground, put the body on it, and then put each boot on it.
var _new := 4                             # the first few looks don't ease into it: they've been standing there all day

func _stand_on(d: float, now: String, tiptoe: float, far: float) -> void:
	if _new > 0:
		_new -= 1
		d = 1.0
	var k: float = BODY[who][0]
	var here := _root.global_position
	var loose := now in LOOSE
	if perched and _seat_rise>=0.0:
		skel.position = Vector3.ZERO
		skel.basis = Basis.IDENTITY
		_seated_legs()
		_shade_floor()
		return
	if absf(rotation.x) > 0.05 or absf(rotation.z) > 0.05:         # lying down
		_floor = NAN
		_plant(d, "", 0.0)
		return
	if not loose and (_floor_at == Vector3.INF or Vector2(here.x - _floor_at.x, here.z - _floor_at.z).length() > 0.02 or absf(here.y - _floor_at.y) > 0.02):
		_floor_at = here
		_floor = _down(here, 0.55 * minf(1.0, k + 0.2), 0.6)
	var lift := 0.0
	if not loose:
		lift = (0.0 if is_nan(_floor) else _floor - here.y) - _low
	_slump = lerpf(_slump, lift, 1.0 - exp(-d * 14.0)) if absf(_slump - lift) < 0.7 else lift
	skel.position.y = _slump
	# on your knees, you lean the way the hill does
	var lean := Vector3.UP
	if now == "Fixing_Kneeling" and not is_nan(_floor):
		var r := 0.42 * k
		var hs := []
		for o: Vector3 in [Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
			var y := _down(here + _root.global_basis.orthonormalized() * o, 0.5, 0.6)
			hs.append(_floor if is_nan(y) else y)
		lean = Vector3((hs[1] - hs[0]) / (2.0 * r), 1.0, (hs[3] - hs[2]) / (2.0 * r)).normalized()
		skel.position.y = _slump + minf(0.0, (hs[0] + hs[1] + hs[2] + hs[3]) * 0.25 - _floor)
	_lean = _lean.lerp(lean, 1.0 - exp(-d * 8.0)).normalized()
	skel.basis = _swing(Vector3.UP, _lean) if _lean.y < 0.9999 else Basis()
	_shade_floor()
	if now in STRIDE and _vel > 0.3 and far < 30.0:                  # they leave tracks, same as you
		for q in ["l", "r"]:
			var h := skel.get_bone_global_pose(_bones["foot_" + q]).origin.y - 0.104 * k
			if h < 0.022 * k and _lifted[q]:
				_lifted[q] = false
				var w := skel.global_transform * skel.get_bone_global_pose(_bones["foot_" + q]).origin
				get_tree().call_group("dust", "track_of", w, global_rotation.y - (PI - _root.rotation.y), 1 if q == "r" else -1, k, _vel)
			elif h > 0.05 * k:
				_lifted[q] = true
	if far > (45.0 if who == "human" else 24.0):
		return
	_plant(d, "sit" if loose else ("stand" if now != "Fixing_Kneeling" else ""), tiptoe)

## Work in the seat frame. A ray from the ankle can hit the seat itself,
## a table, or a collision proxy for the entire chair. Only the deck counts.
func _seated_legs() -> void:
	var pelvis := skel.get_bone_global_pose(_bones.pelvis)
	pelvis.origin = _seated_hip
	_set_bone(_bones.pelvis,pelvis)
	var scale_: float = BODY[who][0]
	var ankle := _seated_hip.y - _seat_rise - .108*scale_*float(BODY[who][1]) + .116*scale_
	_under_feet = Vector3.INF
	for q: String in ["l","r"]:
		var fb: int = _bones["foot_"+q]
		var foot := skel.get_bone_global_pose(fb)
		if foot.origin.y > ankle + .022:
			# The feet hang. Swing the shin forward from the knee without
			# pulling the thigh down through the seat.
			var cb: int = _bones["calf_"+q]
			var knee := skel.get_bone_global_pose(cb)
			var sweep := .08 + .066*sin(_t*2.9 + (PI if q=="l" else 0.0))
			knee.basis = Basis(Vector3.RIGHT,-sweep)*knee.basis
			_set_bone(cb,knee)
			continue
		var target := foot.origin
		target.y = ankle
		_leg(q,target)
		foot = skel.get_bone_global_pose(fb)
		var up := foot.basis.orthonormalized() * (skel.get_bone_global_rest(fb).basis.orthonormalized().inverse() * Vector3.UP)
		foot.basis = _swing(up,Vector3.UP) * foot.basis
		_set_bone(fb,foot)
		var ground := skel.global_transform * (foot.origin - Vector3.UP*.116*scale_)
		_under_feet = ground if _under_feet==Vector3.INF else (_under_feet+ground)*.5

## Two boots, two bends, and a pair of hips that drop when the ground on one side does.
func _plant(d: float, how: String, tiptoe: float) -> void:
	var k: float = BODY[who][0]
	var sole := 0.104 * k
	var t := skel.global_transform
	var goal := {}
	var flat := {"l": false, "r": false}
	var drop := 0.0
	for q in ["l", "r"]:
		var f := skel.get_bone_global_pose(_bones["foot_" + q]).origin
		var w := t * f
		var off := 0.0
		var face := Vector3.UP
		if how == "stand":
			var y := _down(w, 0.45 * k + 0.1, 0.45)
			if not is_nan(y) and not is_nan(_floor):
				# flat on the slope once it's down; in the air it hangs the way it likes
				var up := clampf(1.0 - (f.y - tiptoe - sole) / (0.10 * k), 0.0, 1.0)
				face = Vector3.UP.lerp(_hit_n if _hit_n.y > 0.75 else Vector3.UP, up).normalized()
				# a tilted boot stands with its ankle a little higher, or its edge goes in
				off = clampf(y - _floor, -0.30 * k - 0.06, 0.34 * k + 0.08) + (sole / maxf(0.75, _hit_n.y) - sole) * up
		elif how == "sit":
			var y := _down(w, 0.42 * k + 0.12, 0.16 + 0.22 * k)
			if not is_nan(y):
				off = minf(y + sole - w.y, 0.45 * k)
				if off < -0.05 - 0.26 * k:                     # too short to reach. They swing
					off = 0.0
				flat[q] = off != 0.0 or absf(y + sole - w.y) < 0.01
				if flat[q]:
					_under_feet = Vector3(w.x, y, w.z) if q == "l" else (_under_feet + Vector3(w.x, y, w.z)) * 0.5
				face = _hit_n if _hit_n.y > 0.75 and flat[q] else Vector3.UP
		_tilt[q] = (_tilt[q] as Vector3).lerp(face, 1.0 - exp(-d * 14.0)).normalized()
		_feet[q] = lerpf(_feet[q], off, 1.0 - exp(-d * 13.0))
		goal[q] = f + Vector3.UP * (float(_feet[q]) - (tiptoe if how == "stand" else 0.0))
		drop = minf(drop, float(_feet[q]))
	if not flat.l and not flat.r and absf(_feet.l) < 0.003 and absf(_feet.r) < 0.003 and tiptoe < 0.004 and _tilt.l.y > 0.9999 and _tilt.r.y > 0.9999:
		return
	if how == "stand" and drop < -0.002:
		var pb: int = _bones.pelvis
		var pp := skel.get_bone_global_pose(pb)
		pp.origin.y += drop
		_set_bone(pb, pp)
	for q in ["l", "r"]:
		_leg(q, goal[q])
		var sat: bool = how == "sit" and flat[q]
		if sat or (_tilt[q] as Vector3).y < 0.9999:
			var fb: int = _bones["foot_" + q]
			var p := skel.get_bone_global_pose(fb)
			var n: Vector3 = (t.basis.orthonormalized().inverse() * (_tilt[q] as Vector3)).normalized()
			# sitting down, the whole sole's on the floor; walking, a boot rolls, so it only gets the hill added to it
			var up: Vector3 = (p.basis.orthonormalized() * (skel.get_bone_global_rest(fb).basis.orthonormalized().inverse() * Vector3.UP)).normalized() if sat else Vector3.UP
			p.basis = _swing(up, n) * p.basis
			_set_bone(fb, p)

## The turn that takes one direction to another.
static func _swing(from: Vector3, to: Vector3) -> Basis:
	var a := from.normalized()
	var b := to.normalized()
	var x := a.cross(b)
	var l := x.length()
	if l < 0.00002 or not is_finite(l):
		return Basis()
	return Basis(x / l, atan2(l, a.dot(b)))

func _leg(q: String, to: Vector3) -> void:
	var a := skel.get_bone_global_pose(_bones["thigh_" + q])
	var b := skel.get_bone_global_pose(_bones["calf_" + q])
	var c := skel.get_bone_global_pose(_bones["foot_" + q])
	var l1 := a.origin.distance_to(b.origin)
	var l2 := b.origin.distance_to(c.origin)
	var v := to - a.origin
	var l := clampf(v.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.9995)
	var dir := v.normalized()
	var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l)
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	var bend := b.origin - a.origin
	bend -= dir * bend.dot(dir)
	if bend.length() < 0.004:
		bend = Vector3(0, 0, 1) - dir * dir.z                # knees go forward
	var knee := a.origin + dir * x + bend.normalized() * h
	var foot := a.origin + dir * l
	var a2 := Transform3D(_swing(b.origin - a.origin, knee - a.origin) * a.basis, a.origin)
	var b2 := Transform3D(_swing(c.origin - b.origin, foot - knee) * b.basis, knee)
	if not a2.is_finite() or not b2.is_finite():
		return
	_set_bone(_bones["thigh_" + q], a2.orthonormalized())
	_set_bone(_bones["calf_" + q], b2.orthonormalized())
	_set_bone(_bones["foot_" + q], Transform3D(c.basis, foot))

## Put a bone somewhere, the size it was made. Turning one a little every frame leaves a crumb of scale behind each time,
## nothing ever sweeps it up, and after a minute somebody's head is half as big again.
func _set_bone(i: int, t: Transform3D) -> void:
	t.basis = t.basis.orthonormalized()
	skel.set_bone_global_pose(i, t)
	skel.set_bone_pose_scale(i, Vector3.ONE)
