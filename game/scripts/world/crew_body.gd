class_name CrewBody
extends Node3D
## One of the crew as you see them from outside: the suit, the glass, and a head that blinks, looks and talks.
## Bodies move on twos (twelve poses a second) while the world moves every frame, so they feel drawn.

const INFO := {"ares": [0.265, 1.0], "zebra": [0.262, 0.9215], "kepler": [0.262, 1.2544], "buttons": [0.262, 0.7936], "reg": [0.24, 0.924], "nibs": [0.225, 0.6], "gary": [0.235, 0.858], "human": [0.2, 1.03], "spokes": [0.2, 1.04]}
const LID := {"ares": 0.14, "zebra": 0.38, "kepler": 0.3, "buttons": 0.62, "reg": 0.42, "nibs": -0.06, "gary": 0.5, "human": 0.0, "spokes": 0.0}
const OPEN := {"A": 1.0, "O": 0.8, "E": 0.6, "I": 0.4, "W": 0.35, "K": 0.3, "R": 0.3, "L": 0.35, "T": 0.25, "S": 0.12, "F": 0.08, "M": 0.0, "-": 0.0}

static var _mats := {}
static var _mouths := {}
static var _bares := {}

var who := ""
var anim: AnimationPlayer
var skel: Skeleton3D
var lids := LID
var droop := 0.0                          # extra eyelid, 0 to 1
var gaze: Variant = null                  # Node3D or Vector3 to look at
var speed := 1.0
var twos := true
var mouth := 0.0
var glass: MeshInstance3D
var bare := false                         # helmet off
var shiver := 0.0                         # Nibs, mostly
var neck := 0.0                           # Kepler, indoors: how far forward the neck folds
var adrift := 0.0                         # weightless: how much the whole body wanders
var aims := {}                            # "l" or "r" -> [which way the upper arm goes, and the lower, how much]: directions as the body sees them
var _home := Transform3D.IDENTITY
var _legs := {}                           # held still, for someone who only talks with his hands
var _jaw: Node3D
var _eyes: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _t := 0.0
var _acc := 0.0
var _blink := randf_range(1.0, 5.0)
var _track := ""
var _track_t := 0.0
var _head := -1
var _turn := Vector2.ZERO

static func mat(n: String) -> Material:
	if not _mats.has(n):
		var m := StandardMaterial3D.new()
		var p := "res://models/crew/%s_" % n
		m.albedo_texture = load(p + "col.png")
		m.normal_enabled = true
		m.normal_texture = load(p + "nor.png")
		m.orm_texture = null
		var orm: Texture2D = load(p + "orm.png")
		m.ao_enabled = true
		m.ao_texture = orm
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.ao_light_affect = 0.45
		m.roughness_texture = orm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = 1.0
		m.metallic_texture = orm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.rim_enabled = n.ends_with("_head")
		m.rim = 0.16
		m.rim_tint = 0.6
		_mats[n] = m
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
	s.rotation.y = PI                     # Godot's forward is -z
	anim = s.find_child("AnimationPlayer", true, false)
	skel = s.find_children("*", "Skeleton3D", true, false)[0]
	_head = skel.find_bone("Head")
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		m.set_surface_override_material(0, mat(who + ("_suit" if m.name.begins_with("suit") else "_head")))
		m.visibility_range_end = 220.0
		if not m.name.begins_with("suit") and (not bare or not m.name.begins_with("skull")) and who != "spokes":
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # the helmet's shadow covers it
		if bare and m.name.begins_with("suit"): m.mesh = _hatless(m)
		if m.name.begins_with("jaw"): _jaw = m
		if m.name.begins_with("eye"): _eyes.append(m)
		if m.name.begins_with("lid"): _lids.append(m)
	for a in anim.get_animation_list():
		anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if not bare and who != "spokes":
		_glass()
	_t = randf() * 10.0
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
	if anim.has_animation(a) and anim.current_animation != a:
		anim.play(a, blend)
		anim.seek(randf() * anim.current_animation_length)

## Sit so that the hips are at a place, whatever size the body is.
func sit(at: Vector3, yaw := 0.0, a := "Sitting_Idle") -> void:
	play(a, 0.7 + randf() * 0.3, 0.0)
	anim.advance(0.01)
	var h := skel.get_bone_global_pose(skel.find_bone("pelvis")).origin
	rotation = Vector3(0, yaw, 0)
	position = at - Basis(Vector3.UP, yaw + PI) * h
	_home = transform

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
		skel.set_bone_global_pose(q[0], p)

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

func _process(dt: float) -> void:
	_t += dt
	_acc += dt
	var tick := 1.0 / 12.0 if twos else 0.0
	if _acc < tick:
		return
	var d := _acc
	_acc = 0.0
	anim.advance(d * speed)
	for i: int in _legs:
		skel.set_bone_pose_position(i, _legs[i][0])
		skel.set_bone_pose_rotation(i, _legs[i][1])
	if adrift > 0.0:
		var pivot := Vector3(0, skel.get_bone_global_rest(skel.find_bone("spine_02")).origin.y, 0)
		var q := Basis.from_euler(Vector3(sin(_t * 0.23) * 0.22, sin(_t * 0.11) * 0.5, sin(_t * 0.17 + 1.0) * 0.26) * adrift)
		transform = Transform3D(_home.basis * q, _home.origin + _home.basis * (pivot - q * pivot) + Vector3(sin(_t * 0.31) * 0.06, sin(_t * 0.27 + 2.0) * 0.07, sin(_t * 0.19) * 0.06) * adrift)
	_blink -= d
	var shut := clampf(float(LID[who]) + droop, -0.1, 1.0)
	if _blink < 0.12:
		shut = 1.0
		if _blink < 0.0:
			_blink = randf_range(1.6, 5.5) * (0.5 if who == "nibs" else (2.5 if who == "gary" else 1.0))
	for l in _lids:
		l.rotation.x = 0.0
		l.rotate_object_local(Vector3.RIGHT, lerpf(-1.25, 0.55, shut))
	# where it's looking, a little with the eyes and the rest with the neck
	var want := Vector2(sin(_t * 0.4) * 0.12, sin(_t * 0.27) * 0.05)
	if who == "nibs":
		want = Vector2(signf(sin(_t * 1.7)) * 0.5, sin(_t * 3.1) * 0.12)
	if gaze != null and (gaze is Vector3 or is_instance_valid(gaze)):
		var p: Vector3 = gaze if gaze is Vector3 else gaze.global_position
		var l := (skel.global_transform * skel.get_bone_global_pose(_head)).origin
		var v := global_basis.inverse() * (p - l)
		want = Vector2(clampf(atan2(-v.x, -v.z), -1.1, 1.1), clampf(atan2(v.y, Vector2(v.x, v.z).length()), -0.6, 0.6))
	_turn = _turn.lerp(want, 1.0 - exp(-d * (9.0 if who == "nibs" else (1.2 if who == "gary" else 4.0))))
	if neck != 0.0:
		var nb := skel.find_bone("neck_01")
		var np := skel.get_bone_global_pose(nb)
		np.basis = Basis(Vector3.RIGHT, neck) * np.basis
		skel.set_bone_global_pose(nb, np)
	for k: String in aims:
		_reach(k, aims[k])
	var pose := skel.get_bone_global_pose(_head)
	if neck != 0.0:
		pose.basis = Basis(Vector3.RIGHT, -neck * 0.9) * pose.basis
	pose.basis = Basis(Vector3.UP, _turn.x * 0.75) * Basis(Vector3.RIGHT, -_turn.y * 0.75) * pose.basis
	skel.set_bone_global_pose(_head, pose)
	if shiver > 0.0:
		skel.position = Vector3(randf() - 0.5, 0, randf() - 0.5) * shiver
	for e in _eyes:
		e.rotation = Vector3(-_turn.y * 0.5, _turn.x * 0.45, 0)
	# the mouth follows the sounds
	var open := 0.0
	if _track.length() > 1:
		_track_t += d * 100.0
		var acc := 0.0
		var i := 1
		while i + 1 < _track.length():
			acc += _track.unicode_at(i + 1) - 35
			if acc > _track_t:
				open = OPEN.get(_track[i], 0.3)
				break
			i += 2
		if i + 1 >= _track.length():
			_track = ""
	mouth = lerpf(mouth, open, 0.75)
	if _jaw:
		_jaw.rotation = Vector3(mouth * 0.34, 0, 0)
