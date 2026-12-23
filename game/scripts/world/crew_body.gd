class_name CrewBody
extends Node3D
## One of the crew as you see them from outside: the suit, the glass, and a head that blinks, looks and talks.
## Bodies move on twos (twelve poses a second) while the world moves every frame, so they feel drawn.

const INFO := {"ares": [0.265, 1.0], "zebra": [0.262, 0.9215], "kepler": [0.262, 1.2544], "buttons": [0.262, 0.7936], "reg": [0.24, 0.924], "nibs": [0.225, 0.6], "gary": [0.235, 0.858], "human": [0.2, 1.03]}
const LID := {"ares": 0.14, "zebra": 0.38, "kepler": 0.3, "buttons": 0.62, "reg": 0.42, "nibs": -0.06, "gary": 0.5, "human": 0.0}
const OPEN := {"A": 1.0, "O": 0.8, "E": 0.6, "I": 0.4, "W": 0.35, "K": 0.3, "R": 0.3, "L": 0.35, "T": 0.25, "S": 0.12, "F": 0.08, "M": 0.0, "-": 0.0}

static var _mats := {}
static var _mouths := {}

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

static func make(id: String) -> CrewBody:
	var b := CrewBody.new()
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
		if m.name.begins_with("jaw"): _jaw = m
		if m.name.begins_with("eye"): _eyes.append(m)
		if m.name.begins_with("lid"): _lids.append(m)
	for a in anim.get_animation_list():
		anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_glass()
	_t = randf() * 10.0
	play("Idle")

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
	var pose := skel.get_bone_global_pose(_head)
	pose.basis = Basis(Vector3.UP, _turn.x * 0.75) * Basis(Vector3.RIGHT, -_turn.y * 0.75) * pose.basis
	skel.set_bone_global_pose(_head, pose)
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
