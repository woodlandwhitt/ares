class_name Player
extends CharacterBody3D
## One body for the whole crew. Everything that makes Ares different from Gary is in data/crew/*.json.

signal landed(speed: float)
signal used(t: Thing)

const CONE := deg_to_rad(40.0)            # how far you can look around while the story has hold of the camera

var who: Dictionary
var cam: Camera3D
var head: Node3D
var arms: Node3D
var yaw := 0.0
var pitch := 0.0
var free := true                          # may walk
var looking := true                       # may look
var scripted := false                     # the story is pointing the camera; looking is limited to a cone
var sitting := false
var air := 1.0                            # oxygen, 0 to 1
var breathing_out := false                # true where the suit's tank is in use
var target: Thing
var strain := 0.0                         # how scared or out of breath: drives breathing and the edge of the visor
var surface := "metal"
var speed_scale := 1.0
var shake := 0.0
var duck := 0.0                           # how far below standing the eyes are
var look_scale := 1.0                     # Gary looks at things slowly
var limit := Vector2.ZERO                 # when strapped in: how far left and right, and up and down, the head goes
var limit_at := 0.0
var afloat := false                       # no gravity: the stick goes where you're looking
var fall_cap := 99.0                      # a parachute
var roll := 0.0
var seated := false
const NECK := Vector2(-1.75, 2.6)         # as low as it goes, and as high
var long := false                         # Kepler: the eyes go up and down on their own
var neck := 0.0
var neck_want := 0.0
var slide := false                        # going down something on your back
var _ball: CollisionShape3D
var _stand: CollisionShape3D
var _aim := Vector2.ZERO
var _aim_speed := 0.0
var _loose := Vector2.ZERO
var _phase := 0.0
var _fall := 0.0
var _coyote := 0.0
var _climb: Tween
var _climbing := false
var _lean := Vector3.ZERO
var _dip := 0.0
var _foot := 1

func setup(id: String) -> void:
	who = Game.crew[id]
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = who.radius
	s.height = float(who.eye) + 0.14
	c.shape = s
	c.position.y = s.height * 0.5
	add_child(c)
	_stand = c
	collision_layer = 2
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.35
	head = Node3D.new()
	head.top_level = true                       # placed every frame, so looking is never a physics tick behind
	head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(head)
	cam = Camera3D.new()
	cam.fov = who.fov
	cam.near = 0.04
	cam.far = 6000.0
	head.add_child(cam)
	cam.current = true
	add_to_group("player")

func face(y: float, p := 0.0) -> void:
	reset_physics_interpolation()
	yaw = y
	pitch = p
	_loose = Vector2.ZERO
	_apply()

func eye() -> Vector3:
	return head.global_position

## The story turns the camera toward a place; the player can still look a little either side of it.
func watch(at: Vector3, secs := 1.2) -> void:
	var d := (at - eye())
	_aim = Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	_aim_speed = 1.0 / maxf(0.05, secs)
	if not scripted:
		_loose = Vector2.ZERO
	scripted = true

func let_go() -> void:
	yaw += _loose.x
	pitch += _loose.y
	_loose = Vector2.ZERO
	scripted = false

func _process(dt: float) -> void:
	if looking:
		var l := Controls.look(dt) * look_scale
		if scripted:
			_loose.x = clampf(_loose.x - l.x, -CONE, CONE)
			_loose.y = clampf(_loose.y - l.y, -CONE, CONE)
		else:
			yaw -= l.x
			pitch = clampf(pitch - l.y, -1.45, 1.45)
			if limit != Vector2.ZERO:
				yaw = limit_at + clampf(wrapf(yaw - limit_at, -PI, PI), -limit.x, limit.x)
				pitch = clampf(pitch, -limit.y, limit.y)
	if scripted:
		var k := 1.0 - exp(-dt * _aim_speed * 3.2)
		yaw = lerp_angle(yaw, _aim.x, k)
		pitch = lerpf(pitch, _aim.y, k)
	if long:
		_stretch(dt)
	_bob(dt)
	_apply()
	_find()
	if air > 0.0 and breathing_out:
		air = maxf(0.0, air - dt * float(Game.difficulty().air) * (1.0 + strain) / 480.0)
	strain = maxf(0.0, strain - dt * 0.12)

func _apply() -> void:
	rotation.y = yaw + _loose.x
	var o := get_global_transform_interpolated().origin if is_inside_tree() else Vector3.ZERO
	head.global_transform = Transform3D(Basis.from_euler(Vector3(clampf(pitch + _loose.y, -1.5, 1.5), yaw + _loose.x, 0)), o + Vector3.UP * (float(who.eye) - duck))

func _bob(dt: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	var amount := float(Game.settings.bob) * float(who.bob)
	if is_on_floor() and v > 0.3:
		var was := _phase
		_phase += dt * v * (1.55 if v > 3.2 else 1.9)
		if int(was / PI) != int(_phase / PI):
			_foot = -_foot
			step(v)
	var y := absf(sin(_phase)) * 0.045 * minf(1.0, v / 2.5)
	var x := sin(_phase) * 0.022 * minf(1.0, v / 2.5)
	_dip = lerpf(_dip, 0.0, 1.0 - exp(-dt * 5.0))
	shake = maxf(0.0, shake - dt * 1.4)
	var j := Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * 0.08
	cam.position = Vector3(x, y - _dip, 0) * amount + j
	if long and neck > 0.2:                        # it's a long way up, and it isn't stiff
		var t := Time.get_ticks_msec() * 0.001
		cam.position += Vector3(sin(t * 0.9) * 0.05 + sin(t * 1.7) * 0.02, sin(t * 1.3) * 0.02, 0) * neck * float(Game.settings.bob)
	_lean.z = lerpf(_lean.z, -Controls.move().x * 0.012 * amount if free else 0.0, 1.0 - exp(-dt * 6.0))
	roll = lerpf(roll, -Controls.move().x * 0.10 if afloat and free else 0.0, 1.0 - exp(-dt * 1.6))
	cam.rotation.z = _lean.z + sin(_phase) * 0.004 * amount + roll

func step(v: float) -> void:
	Sfx.at("step_%s_%d" % [surface, randi() % 4], global_position, -13.0 + minf(6.0, v * 1.4), randf_range(0.92, 1.08))
	get_tree().call_group("level", "stepped", global_position, rotation.y, _foot)

## Up over a wall, or down under an arch. It won't go up through anything.
func _stretch(dt: float) -> void:
	if looking and not scripted:
		neck_want = clampf(neck_want + Controls.neck(dt), NECK.x, NECK.y)
	var go := neck_want
	if go > neck + 0.01:
		var e := global_position + Vector3.UP * (float(who.eye) + neck)
		if _ray(e - Vector3.UP * 0.1, e + Vector3.UP * 0.42):
			go = neck
			neck_want = minf(neck_want, neck + 0.05)
	neck = lerpf(neck, go, 1.0 - exp(-dt * (4.2 if go > neck else 6.0)))
	duck = -neck
	var h := float(who.eye) + minf(neck, 0.0) + 0.14
	var s := _stand.shape as CapsuleShape3D
	if absf(s.height - h) > 0.02:
		s.height = h
		_stand.position.y = h * 0.5

## Let go of the floor, or find it again.
func float_free(on: bool) -> void:
	afloat = on
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING if on else CharacterBody3D.MOTION_MODE_GROUNDED
	if _ball == null:
		_ball = CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.26
		_ball.shape = s
		add_child(_ball)
	_ball.position.y = float(who.eye) - duck - 0.05
	_ball.disabled = not on
	_stand.disabled = on
	velocity = Vector3.ZERO

func _drift(dt: float) -> void:
	var m := Controls.move() if free else Vector2.ZERO
	var b := cam.global_basis
	var want := (b.x * m.x - b.z * m.y) * 1.15
	if free and Controls.held("jump"):
		want.y += 0.7
	velocity = velocity.lerp(want, 1.0 - exp(-dt * (2.4 if want.length() > 0.05 else 0.9)))
	var v := velocity
	move_and_slide()
	if get_slide_collision_count() > 0:
		var n := get_slide_collision(0).get_normal()
		if v.dot(n) < -0.45:
			Sfx.ui("suit_move", -14.0, randf_range(0.8, 1.0))
			Controls.buzz(12, 0.3)
		velocity = v.bounce(n) * 0.35

func _physics_process(dt: float) -> void:
	if _climbing or seated or slide:
		return
	if afloat:
		_drift(dt)
		return
	var g := 3.71
	var m := Controls.move() if free else Vector2.ZERO
	var run := m.length() > 0.92 and (Controls.held("run") or Controls.on_phone())
	var top := float(who.run if run else who.walk) * speed_scale * (lerpf(1.0, 0.55, clampf(absf(neck) / 1.6, 0.0, 1.0)) if long else 1.0)
	var want := (transform.basis * Vector3(m.x, 0, -m.y)) * top
	want.y = 0
	var h := Vector3(velocity.x, 0, velocity.z)
	h = h.lerp(want, 1.0 - exp(-dt * (9.0 if is_on_floor() else 1.3)))
	velocity.x = h.x
	velocity.z = h.z
	if is_on_floor():
		_coyote = 0.14
		if _fall < -2.2:
			_dip = minf(0.3, -_fall * 0.05)
			Sfx.at("land_%s" % surface, global_position, -8.0 + minf(8.0, -_fall))
			Controls.buzz(int(minf(60.0, -_fall * 9.0)), 0.6)
			landed.emit(-_fall)
		_fall = 0.0
	else:
		_coyote -= dt
		velocity.y = maxf(velocity.y - g * dt, -fall_cap)
		_fall = velocity.y
	if free and Controls.tapped("jump") and _coyote > 0.0:
		velocity.y = who.jump
		_coyote = 0.0
		Sfx.ui("suit_move", -16.0, randf_range(0.9, 1.1))
	if free and m.y > 0.35 and (not is_on_floor() or Controls.held("jump")):
		_try_climb()
	if not _climbing:
		move_and_slide()
		# a low lip shouldn't stop a boot
		if is_on_floor() and is_on_wall() and m.length() > 0.2:
			_step_up(want, dt)

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	return get_world_3d().direct_space_state.intersect_ray(q)

func _step_up(want: Vector3, _dt: float) -> void:
	var d := want.normalized() * (float(who.radius) + 0.12)
	var hit := _ray(global_position + d + Vector3.UP * 0.5, global_position + d - Vector3.UP * 0.05)
	if hit and hit.normal.y > 0.7:
		var up: float = hit.position.y - global_position.y
		if up > 0.03 and up < 0.45:
			global_position.y += up + 0.02

## Anything up to chest height can be climbed by walking into it off the ground.
func _try_climb() -> void:
	var f := -transform.basis.z
	var r := float(who.radius)
	var chest := (float(who.eye) + minf(neck, 0.0)) * 0.92
	var wall := _ray(global_position + Vector3.UP * 0.35, global_position + Vector3.UP * 0.35 + f * (r + 0.35))
	if not wall:
		wall = _ray(global_position + Vector3.UP * chest * 0.7, global_position + Vector3.UP * chest * 0.7 + f * (r + 0.35))
	if not wall or wall.normal.y > 0.6:
		return
	var top := {}
	for reach in ([0.3, 0.7, 1.1, 1.5] if long else [0.3]):          # a long body can get a boot further in
		var over: Vector3 = wall.position + f * reach
		top = _ray(Vector3(over.x, global_position.y + chest + 0.25, over.z), Vector3(over.x, global_position.y + 0.3, over.z))
		if top and top.normal.y >= 0.6 and top.position.y - global_position.y > 0.4:
			break
	if not top or top.normal.y < 0.6:
		return
	var rise: float = top.position.y - global_position.y
	if rise < 0.4 or rise > chest + 0.2:
		return
	if _ray(top.position + Vector3.UP * 0.1, top.position + Vector3.UP * (float(who.eye) + minf(neck, 0.0) + 0.1)):
		return
	_climbing = true
	velocity = Vector3.ZERO
	Sfx.ui("suit_move", -8.0)
	Controls.buzz(18, 0.4)
	_climb = create_tween()
	_climb.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_climb.tween_property(self, "global_position:y", top.position.y + 0.03, 0.16 + rise * 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_climb.tween_property(self, "global_position", top.position + Vector3.UP * 0.03 + f * 0.05, 0.16)
	_climb.tween_callback(func(): _climbing = false; _fall = 0.0)

func _find() -> void:
	target = null
	if not free:
		return
	var best := 0.0
	var e := cam.global_position
	var f := -cam.global_basis.z
	for t: Thing in get_tree().get_nodes_in_group("things"):
		if not t.on or not t.is_visible_in_tree():
			continue
		var d := t.global_position - e
		var l := d.length()
		if l > t.reach + 0.6:
			continue
		var s := f.dot(d / maxf(0.01, l))
		if s > 0.78 - (0.25 if l < 1.2 else 0.0) and s > best:
			best = s
			target = t
	if target and Controls.tapped("use"):
		used.emit(target)
		target.used.call()
