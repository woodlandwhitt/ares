class_name M23Addie
extends Node3D
## Off the Dial: Addie, who's nine, in her yellow dress. In Ashfall: Meridian the 1923 city is her dream, and she stopped
## its clocks herself. She's here on her own account: the same head, the same dress, and her mouth moves to the same marks
## the crew's do.

const LIPS := {"A": {"jaw": 0.62, "lower": 0.3}, "O": {"jaw": 0.4, "round": 0.75}, "E": {"jaw": 0.3, "wide": 0.55}, "I": {"jaw": 0.18, "wide": 0.65}, "W": {"round": 1.0, "jaw": 0.08},
	"U": {"round": 0.85, "jaw": 0.14}, "K": {"jaw": 0.18}, "R": {"round": 0.4, "jaw": 0.16}, "L": {"jaw": 0.22, "upper": 0.2}, "T": {"jaw": 0.12, "upper": 0.2, "wide": 0.2}, "S": {"wide": 0.4, "jaw": 0.05, "upper": 0.15},
	"F": {"funnel": 0.3, "upper": 0.3, "jaw": 0.06}, "M": {"press": 0.9}, "-": {}}
var dial: M23Dial
var anim: AnimationPlayer
var head: MeshInstance3D
var skel: Skeleton3D
var gaze: Variant = null
var mood := {}                            # shape -> how much, held while she feels like it
var _shapes := {}
var _track := ""
var _track_t := 0.0
var _blink := 2.0
var _turn := Vector2.ZERO
var _asleep := 0.0
var sleepy := 0.0                         # 1: she's gone off

static func make(d: M23Dial) -> M23Addie:
	var a := M23Addie.new()
	a.dial = d
	return a

func _ready() -> void:
	var m := (load("res://models/m23/addie.scn") as PackedScene).instantiate() as Node3D
	add_child(m)
	m.rotation.y = PI
	M23People.dress(m, M23Kit.ALL, null, 60.0)
	anim = m.get_node("AnimationPlayer")
	skel = m.get_node("Armature/Skeleton3D")
	head = m.find_child("Head", true, false)
	for i in head.mesh.get_blend_shape_count():
		_shapes[String(head.mesh.get_blend_shape_name(i))] = i
	play("Idle")

func play(a: String, blend := 0.4) -> void:
	if anim.has_animation(a):
		anim.play(a, blend)

func say(id: String) -> void:
	_track = Game.read_json("res://voice/mouths.json").get(id, "")
	_track_t = 0.0

func hush() -> void:
	_track = ""

## Which shape her mouth's in: pairs of a sound and how many hundredths it lasts (from "#"), as tools/voice/mix.py writes them.
func _lips() -> String:
	var acc := 0.0
	var i := 0
	while i + 1 < _track.length():
		acc += _track.unicode_at(i + 1) - 35
		if acc > _track_t * 100.0:
			return _track[i]
		i += 2
	return ""

func _process(dt: float) -> void:
	# her face: what she's saying, how she's feeling, and a blink
	var want := {}
	for k: String in mood:
		want[k] = float(mood[k])
	if _track != "":
		_track_t += dt
		var l := _lips()
		if l == "":
			_track = ""
		else:
			for k: String in LIPS.get(l, {}):
				want[k] = maxf(want.get(k, 0.0), LIPS[l][k])
	_asleep = move_toward(_asleep, sleepy, dt * 0.5)
	_blink -= dt
	if _blink < 0.0:
		_blink = randf_range(2.0, 5.5)
	want["blink"] = maxf(1.0 if _blink < 0.12 else 0.0, _asleep)
	for k: String in _shapes:
		var i: int = _shapes[k]
		var now := head.get_blend_shape_value(i)
		head.set_blend_shape_value(i, lerpf(now, want.get(k, 0.0), 1.0 - exp(-dt * (30.0 if k == "blink" else 17.0))))
	# and she looks at whoever she's talking to
	var aim := Vector2(0.0, 0.32 * _asleep)
	if gaze != null and _asleep < 0.5:
		var at: Vector3 = gaze if gaze is Vector3 else (gaze as Node3D).global_position
		var d := global_basis.inverse() * (at - (global_position + Vector3.UP * 1.1))
		aim = Vector2(clampf(atan2(-d.x, -d.z), -1.0, 1.0), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.6))
	_turn = _turn.lerp(aim, 1.0 - exp(-dt * 4.0))
	var b := skel.find_bone("Head")
	var pg := skel.get_bone_global_pose(skel.get_bone_parent(b)).basis.orthonormalized()
	var g := skel.get_bone_global_pose(b).basis.orthonormalized()
	skel.set_bone_pose_rotation(b, (pg.inverse() * Basis(Vector3.UP, _turn.x) * Basis(Vector3.RIGHT, _turn.y) * g).get_rotation_quaternion())
