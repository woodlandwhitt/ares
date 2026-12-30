class_name M23Double
extends Node3D
## Off the Dial: whoever comes when somebody's talking. In 1923 it's a Warden, one of the grey men without a face who look
## after Ashfall's dream city; on Mars it's one of the first crew's suits, with his hat on. It's the same walk, and the
## same place on the street. In Ashfall there's nobody, only the hat.

var dial: M23Dial
var suit: HostBody
var man: Node3D
var anim: AnimationPlayer
var hat: Node3D
var kind := "fedora"
var glow := 0.0
var _blank: ShaderMaterial
var _moving := false
var _lift := 0.0                          # how far up the arms are

static func make(d: M23Dial, i: int) -> M23Double:
	var b := M23Double.new()
	b.dial = d
	b.kind = ["fedora", "bowler", "fedora", "boater"][i % 4]
	return b

func _ready() -> void:
	suit = HostBody.new()
	add_child(suit)
	dial.add_fade(suit, M23Kit.MARS)
	_hat.call_deferred()
	man = (load("res://models/m23/warden.scn") as PackedScene).instantiate()
	add_child(man)
	man.rotation.y = PI
	M23People.dress(man, M23Kit.THEN, dial, 90.0)
	anim = man.get_node("AnimationPlayer")
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.play("Idle")
	anim.advance(randf() * 2.0)
	var f := man.find_child("NoFace", true, false) as MeshInstance3D
	if f:
		_blank = f.get_surface_override_material(0).duplicate()
		f.set_surface_override_material(0, _blank)
	# and in Ashfall there's his hat, where he'd be standing
	hat = M23People.hat(kind, M23Kit.AFTER, dial, 1.0)
	add_child(hat)
	hat.position = Vector3(0.1, 0.03, 0)
	hat.rotation = Vector3(0.18, 1.1, 0.1)

func _hat() -> void:
	if not suit.is_node_ready():
		await suit.ready
	M23Hats.top(suit.suit, kind, dial)

func walk(sp: float) -> void:
	if dial.at == M23Dial.MARS:
		suit.walk(sp)
		return
	_moving = true
	if anim.current_animation != "Walk_Formal":
		anim.play("Walk_Formal", 0.2)
	anim.speed_scale = clampf(sp / 1.25, 0.55, 2.2)

func near(who: Node3D, d: float) -> void:
	if dial.at == M23Dial.MARS:
		suit.near(who, d)
		return
	_lift = move_toward(_lift, smoothstep(3.2, 1.2, d), 0.05)

func reach_out() -> void:
	if dial.at == M23Dial.MARS:
		suit.reach_out()
	elif anim.current_animation != "Interact":
		anim.play("Interact", 0.25)
		anim.speed_scale = 0.6

func freeze() -> void:
	_moving = false
	suit.freeze()
	anim.pause()

func listen(at: Vector3, g: float) -> void:
	glow = g
	suit.listen(at, g)
	if not anim.is_playing():
		anim.play()

func _process(dt: float) -> void:
	var h := get_parent() as Host
	glow = h.glow if h else glow
	suit.glow = glow
	# (HostBody asks its parent, and its parent's this)
	suit._mat.set_shader_parameter("glow", glow)
	suit._light.light_energy = glow * 0.8
	suit._light.visible = glow > 0.02
	if _blank:
		_blank.set_shader_parameter("glow", glow)
	if dial.at == M23Dial.THEN or dial.was == M23Dial.THEN:
		if h == null or h.walking or glow > 0.5:
			anim.advance(dt)
		_lift = maxf(0.0, _lift - dt * 0.6)
		if _lift > 0.05:
			_reach()

## His arms come up, both together, the way they'd come up to measure you for a suit.
func _reach() -> void:
	var sk := man.get_node("Armature/Skeleton3D") as Skeleton3D
	for s: String in ["l", "r"]:
		var i := sk.find_bone("upperarm_" + s)
		var g := sk.get_bone_global_pose(i)
		var along := g.basis.y.normalized()
		var want := Vector3(0.18 if s == "l" else -0.18, -0.12, 1.0).normalized()
		var q := Quaternion(along, along.slerp(want, _lift * 0.85).normalized())
		var pg := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized()
		sk.set_bone_pose_rotation(i, (pg.inverse() * Basis(q) * g.basis.orthonormalized()).get_rotation_quaternion())
