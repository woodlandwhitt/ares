class_name Host
extends Node3D
## An empty suit that walks on your words. It stands perfectly still while the air is quiet. While anyone is
## transmitting it walks toward the nearest voice, and it takes hold of anyone it reaches on the way.

const REACH := 0.95

var level: Node                         # needs path(from, to) -> PackedVector3Array
var awake := true                       # false: hasn't noticed anything yet (behind a closed door)
var walking := false
var wake := 0.0                         # the moment between hearing and moving
var glow := 0.0
var id := ""
var hears := 45.0                       # metres. Outdoors there's nothing in the way
var pace := 1.0                         # sand is slower going than a deck
var zone := Rect2()                     # the part of the ship it can get to
var body: Node3D
var stuck := 0.0
var speaking := false                   # it's the one doing the talking
var _path: PackedVector3Array
var _next := 0
var _goal := Vector3.INF
var _solid: AnimatableBody3D
var _turn := 0.0
var _step := 0.0
var _was: Radio.Tx
var _mercy := 1.0
var _grip := 0.0                        # how long it's had you

func _ready() -> void:
	add_to_group("hosts")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_solid = AnimatableBody3D.new()
	_solid.sync_to_physics = false
	_solid.collision_layer = 4
	_solid.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.36
	s.height = 1.95
	c.shape = s
	c.position.y = 0.98
	_solid.add_child(c)
	add_child(_solid)
	_turn = rotation.y
	_mercy = Game.mercy()

func _physics_process(dt: float) -> void:
	var t: Radio.Tx = Radio.nearest(global_position, hears) if awake and not Game.has_meta("no_hosts") else null
	glow = move_toward(glow, 1.0 if t or speaking else 0.0, dt * (5.0 if t or speaking else 1.2))
	if t == null:
		var stirred := walking or _was != null
		_was = null
		_grip = 0.0
		wake = 0.0
		if stirred:
			walking = false
			if body and body.has_method("freeze"):
				body.freeze()
		return
	if t != _was:
		_was = t
		_goal = Vector3.INF
	wake += dt
	var to := t.where()
	if body and body.has_method("listen"):
		body.listen(to, glow)
	if wake < float(Game.difficulty().wake) / _mercy:
		return
	# find the way again if the voice has moved
	var flat := Vector3(to.x, 0, to.z)
	if zone.has_area():
		flat.x = clampf(flat.x, zone.position.x + 0.3, zone.end.x - 0.3)
		flat.z = clampf(flat.z, zone.position.y + 0.3, zone.end.y - 0.3)
	if _goal == Vector3.INF or _goal.distance_to(flat) > 0.6:
		_goal = flat
		_path = level.path(global_position, flat)
		_next = 1
	walking = true
	if _next < _path.size():
		var p := _path[_next]
		var d := Vector3(p.x - global_position.x, 0, p.z - global_position.z)
		# the longer it hears a voice, the surer it gets of it: short words are safer than long ones
		var sp := pace * float(Game.difficulty().host) * _mercy * minf(1.9, 1.0 + 0.13 * maxf(0.0, wake - 1.0))
		if d.length() < 0.18:
			_next += 1
		else:
			var dir := d.normalized()
			var push := Vector3.ZERO
			for h: Host in get_tree().get_nodes_in_group("hosts"):
				if h != self:
					var a := global_position - h.global_position
					a.y = 0
					if a.length() < 0.95 and a.length() > 0.01:
						push += a.normalized() * (0.95 - a.length()) * 1.6
			for s: Vector3 in level.get("snags") if level.get("snags") else []:       # x, z, and how wide: things to go round
				var a := Vector2(global_position.x - s.x, global_position.z - s.y)
				var r := s.z + 0.35
				if a.length() < r and a.length() > 0.01:
					var side := Vector2(-a.y, a.x).normalized()
					side *= signf(side.dot(Vector2(dir.x, dir.z)) + 0.001)
					a = a.normalized() * (r - a.length()) * 2.2 + side * 0.5
					push += Vector3(a.x, 0, a.y)
			var mv := (dir + push).limit_length(1.0) * sp * dt
			if level.open_at(global_position + mv) and (not zone.has_area() or zone.has_point(Vector2(global_position.x + mv.x, global_position.z + mv.z))):
				global_position += mv
			elif level.open_at(global_position + dir * sp * dt) and not zone.has_area():
				global_position += dir * sp * dt
			else:
				_goal = Vector3.INF          # nudged off its line: look again
			_turn = lerp_angle(_turn, atan2(-dir.x, -dir.z), 1.0 - exp(-dt * 5.0))
			rotation.y = _turn
			_step += sp * dt
			if _step > 0.72:
				_step = 0.0
				Sfx.at("host_step_%d" % (randi() % 3), global_position, -4.0, randf_range(0.85, 1.0), 4.0)
				var on: String = level.floor_at(global_position) if level.has_method("floor_at") else ""
				Sfx.at("step_%s_%d" % [on if on != "" else level.player.surface, randi() % 4], global_position, -7.0, randf_range(0.68, 0.78), 4.0)
			if body and body.has_method("walk"):
				body.walk(sp)
	elif body and body.has_method("reach_out"):
		body.reach_out()
	for pl: Player in get_tree().get_nodes_in_group("player"):
		var a := pl.global_position - global_position
		var d := Vector2(a.x, a.z).length()
		if body and body.has_method("near"):
			body.near(pl, d)
		if pl.free and absf(a.y)<1.5 and d<3.35 and level is Level and level.hud:
			var jump: Array = level.hud.touch.buttons.jump
			if jump[3] and jump[0]=="JUMP" and level.hud.choices.is_empty():
				pl.warn_grab(a,d)
		if absf(a.y) < 1.5 and d < REACH and pl.slip_time<=0 and (pl.free or Game.testing):          # never while you can't do anything about it
			# a hand on your shoulder: there's just long enough to shut up, or to be somewhere else
			_grip += dt
			pl.shake = maxf(pl.shake, 0.5)
			pl.strain = 1.0
			if _grip <= dt:
				Controls.buzz(70, 0.9)
				Sfx.at("suit_move", global_position, 2.0, 0.7)
			if _grip > float([0.55, 0.30, 0.12][int(Game.settings.difficulty)]):
				level.caught(self)
		else:
			_grip = 0.0
