class_name Wings
extends Node3D
## Reg's wings, from between them: how they beat, how they fold, and what they do when there's nothing to do but glide.

var open := 0.0                           # 0 folded away, 1 all the way out
var want := 0.0
var beat := -1.0                          # 0 to 1 through a flap; below 0, gliding
var speed := 0.0                          # metres a second, for the wind in them
var bank := 0.0                           # -1 to 1
var tuck := 0.0                           # 0 spread, 1 pulled in for a dive
var flare := 0.0                          # 1 = braking, tips up
var _sides := []                          # [root, arm, fore, hand, sign]
var _mats: Array[ShaderMaterial] = []
var _lift := 0.0
var _t := 0.0
var _up := 0.0

func _ready() -> void:
	for s in [1.0, -1.0]:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/feather.gdshader")
		mat.set_shader_parameter("flip", 1.0 if s < 0.0 else 0.0)
		_mats.append(mat)
		var w := (load("res://models/wing.glb") as PackedScene).instantiate() as Node3D
		var hold := Node3D.new()
		add_child(hold)
		hold.scale = Vector3(s, 1, 1)
		hold.position = Vector3(0.23 * s, -0.43, 0.10)
		hold.add_child(w)
		for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sides.append([hold, w.find_child("arm", true, false), w.find_child("fore", true, false), w.find_child("hand", true, false), s])
	visible = false

func flap() -> void:
	beat = 0.0

func _process(dt: float) -> void:
	_t += dt
	open = lerpf(open, want, 1.0 - exp(-dt * (3.4 if want > open else 5.0)))
	visible = open > 0.02
	if not visible:
		return
	var up := 0.0                             # -1 all the way down, 1 all the way up
	var air := 0.16 + clampf(speed * 0.045, 0.0, 0.55)
	if beat >= 0.0:
		beat += dt / 0.62
		if beat < 0.30:
			up = smoothstep(0.0, 0.30, beat)
			air = -0.35
		elif beat < 0.72:
			up = lerpf(1.0, -1.0, smoothstep(0.30, 0.72, beat))
			air = 1.25
		else:
			up = lerpf(-1.0, 0.0, smoothstep(0.72, 1.0, beat))
			air = 0.15
		if beat >= 1.0:
			beat = -1.0
	else:
		up = sin(_t * 0.9) * 0.05 + sin(_t * 2.3) * 0.02 * minf(1.0, speed * 0.1)
	_up = lerpf(_up, up, 1.0 - exp(-dt * 22.0))
	_lift = lerpf(_lift, air + flare * 0.5, 1.0 - exp(-dt * 14.0))
	for m in _mats:
		m.set_shader_parameter("lift", _lift)
		m.set_shader_parameter("flutter", clampf(speed * 0.10 + flare, 0.1, 1.6))
	var shut := 1.0 - open
	for q: Array in _sides:
		var s: float = q[4]
		var lean := bank * s                     # the wing on the inside of a turn drops
		# a vulture's wings make a shallow V, with the wrists ahead of the shoulders
		q[1].rotation = Vector3(-0.16 - tuck * 0.15, 0.99 - shut * 1.16 - tuck * 0.35 + flare * 0.1, 0.20 + (_up * 0.42 if _up > 0.0 else _up * 0.24) - lean * 0.20 - shut * 0.85)
		q[2].rotation = Vector3(0, -0.40 + shut * 2.05 + tuck * 0.95, 0.02 + (_up * 0.05 if _up > 0.0 else _up * 0.16))
		q[3].rotation = Vector3(0.0, -0.10 - shut * 1.75 - tuck * 0.85, 0.06 + _up * 0.22 + flare * 0.25 - minf(0.0, _up) * 0.1)
		q[0].position = Vector3(0.23 * s, -0.43 - shut * 0.35 + _up * 0.03, 0.10 + shut * 0.1)
