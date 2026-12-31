extends Node3D
## The other cabin's laid for seven. While the tape's playing, and you aren't looking, somebody sits down.
const ORDER := ["reg", "zebra", "buttons", "nibs", "kepler", "gary", "ares"]
var chairs: Dictionary
var sat: Array[CrewBody] = []
var most := 0
var glow := 0.0
var _bodies: Array[CrewBody] = []
var _visors: Array[ShaderMaterial] = []
var _next := 1.4
var _heads := {}

func build(from: Dictionary) -> void:
	chairs = from
	for k: String in ORDER:
		var r: Array = chairs[k]
		var b := CrewBody.make("human")
		b.treads = false
		add_child(b)
		b.fit_seat(Vector3(r[0], r[2], r[1]), 0.0, 0.28 * r[3] + 0.05, r[2], r[3], "Sitting_Idle")
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/void_glass.gdshader")
		b.glass.material_override = m
		_visors.append(m)
		b.hide()
		b.set_process(false)
		_bodies.append(b)

func clear() -> void:
	sat.clear()
	for b in _bodies:
		b.hide()
		b.set_process(false)

## Everybody who ought to be here by now.
func seat(n: int) -> void:
	for i in mini(n, _bodies.size()):
		if not _bodies[i] in sat:
			_sit(_bodies[i])

func _sit(b: CrewBody) -> void:
	sat.append(b)
	b.show()
	b.set_process(true)
	b.anim.advance(randf() * 2.0)
	get_tree().create_timer(0.2).timeout.connect(func():
		if is_instance_valid(b): b.set_process(false))

func seen(cam: Camera3D, b: CrewBody) -> bool:
	var at := b.global_position
	for y in [0.5, 1.0, 1.5]:
		if cam.is_position_in_frustum(at + Vector3.UP * y):
			return true
	return false

## Sits one more down behind you, and turns the rest to look. Nothing here moves in the quiet.
func tick(dt: float, cam: Camera3D, live: bool) -> bool:
	glow = move_toward(glow, 1.0 if live else 0.0, dt * 3.0)
	for i in _bodies.size():
		if _bodies[i] in sat:
			_visors[i].set_shader_parameter("glow", glow)
			_bodies[i].set_process(live)
			if live:
				_bodies[i].gaze = cam.global_position
	if not live:
		return false
	_next -= dt
	if _next > 0.0 or sat.size() >= most:
		return false
	for b in _bodies:
		if not b in sat and not seen(cam, b) and b.global_position.distance_to(cam.global_position) > 1.5:
			_next = 1.9
			_sit(b)
			return true
	return false

## One you can see, near enough to notice.
func noticed(cam: Camera3D) -> bool:
	for b in sat:
		if b.global_position.distance_to(cam.global_position) < 7.0 and seen(cam, b):
			return true
	return false
