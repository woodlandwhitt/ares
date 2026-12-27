class_name Decoy
extends Node3D
## The tape player. It keeps the last thing anybody transmitted. Thrown, it waits three seconds and says it.

var clearance := 0.04
var line := ""
var out := false
var playing := false
var _v := Vector3.ZERO
var _rest := false
var _wait := 0.0
var level: Node

func throw_from(at: Vector3, v: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	global_position = at
	reset_physics_interpolation()
	_v = v
	_rest = false
	out = true
	visible = true
	line = Radio.tape
	_wait = 3.0

func _physics_process(dt: float) -> void:
	if not out:
		return
	if not _rest:
		_v.y -= 3.71 * dt
		var to := global_position + _v * dt
		var q := PhysicsRayQueryParameters3D.create(global_position, to + _v.normalized() * 0.08, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			_v = _v.bounce(hit.normal) * 0.42
			Sfx.at("clunk", global_position, -4.0, randf_range(1.0, 1.3))
			if hit.normal.y > 0.7 and _v.length() < 0.9:
				_rest = true
				global_position = hit.position + Vector3.UP * clearance
				rotation = Vector3(0, rotation.y, 0)
		else:
			global_position = to
			rotate_y(dt * 5.0)
			rotate_object_local(Vector3.RIGHT, dt * 6.0)
	if _wait > 0.0:
		var was := int(ceil(_wait))
		_wait -= dt
		if int(ceil(_wait)) != was and _wait > 0.0:
			Sfx.at("tick", global_position, -2.0)
		if _wait <= 0.0:
			playing = true
			await Radio.say(line, self, {"world": true, "tape": false, "copy": true, "bus": "Ship"})
			playing = false

func take() -> void:
	out = false
	visible = false
	playing = false
	_wait = 0.0
	Voice.hush(self)
	for t in Radio.live.duplicate():
		if t.at is Node and t.at == self:              # some voices come from a place, not a thing
			Radio.live.erase(t)
			Radio.ended.emit(t)
