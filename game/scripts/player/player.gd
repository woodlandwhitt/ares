class_name Player
extends CharacterBody3D
## One body for the whole crew. Everything that makes Ares different from Gary is in data/crew/*.json.

signal landed(speed: float)
signal used(t: Thing)
signal rescued(at: Vector3)

const CONE := deg_to_rad(40.0)            # how far you can look around while the story has hold of the camera

static var cheat := {"speed": 1.0, "jump": 1.0, "fall": 1.0, "fly": false, "pack": false}      # the developer menu
var _fov0 := 70.0                         # how wide this one sees, before the setting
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
var weight := 3.71                        # metres a second, every second. It's a third of what you're used to
var pack := false                         # two fire extinguishers and a harness. Out in the Basin, and nowhere else
var tank := 1.0                           # how much more they hold than they did
var fuel := 1.0
var thrust := 0.0
var above := 0.0                          # how far up you are, while you're up
var _dry := false
var _hiss: Node
signal ran_dry(high: float)
var fall_cap := 99.0                      # a parachute
var roll := 0.0
var seated := false
var seat_lean := 0.0                       # how far the eyes come forward over the suit collar
const NECK := Vector2(-1.75, 2.6)         # as low as it goes, and as high
var long := false                         # Kepler: the eyes go up and down on their own
var neck := 0.0
var neck_want := 0.0
var pilot: Object                         # whatever's flying
var slide := false                        # going down something on your back
var _ball: CollisionShape3D
var _stand: CollisionShape3D
var _aim := Vector2.ZERO
var _aim_speed := 0.0
var _loose := Vector2.ZERO
var _phase := 0.0
var _fall := 0.0
# A walking suit offers a very brief dodge. The host refreshes this only
# while it's listening. Idle mannequins can't be used for a speed boost.
var slip_time := 0.0
var slip_recovery := 0.0
var _threat := Vector3.ZERO
var _distance := INF
var _warning_frame := -20
var _coyote := 0.0
var _climb: Tween
var _climbing := false
var _lean := Vector3.ZERO
var _dip := 0.0
var _dip_v := 0.0
var _foot := 1
var _soft := NAN                          # how high the eyes think the floor is: it follows the real one, a moment behind
var _pace := 0.0                          # how fast the body's going, smoothed
var _rush := 0.0                          # between a walk and a run, 0 to 1
var _hop := 0.0                           # a jump asked for a moment before the boots came down still counts
var _aloft := 0.0
var _safe := Vector3.INF                  # the last good place to stand
var _safe_t := 0.0
var _saving := false
var crowd: Array[Node3D] = []             # the others. You can lean past them, but not through them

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
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	collision_layer = 2
	collision_mask = 1 | 4 | 8
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.35
	floor_constant_speed = true
	wall_min_slide_angle = 0.02                  # slide along a wall you brush against, and don't stick to it
	max_slides = 6
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	head = Node3D.new()
	head.top_level = true                       # placed every frame, so looking is never a physics tick behind
	head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(head)
	cam = Camera3D.new()
	_fov0 = float(who.fov)
	who = who.duplicate()
	who.fov = _fov0 * float(Game.settings.fov)
	cam.fov = who.fov
	Game.settings_changed.connect(_eyes)
	cam.near = 0.04
	cam.far = 6000.0
	head.add_child(cam)
	cam.current = true
	add_to_group("player")

## The same place, on somebody else's legs. Only from the developer menu.
func turn_into(id: String) -> void:
	who = (Game.crew[id] as Dictionary).duplicate()
	_fov0 = float(who.fov)
	who.fov = _fov0 * float(Game.settings.fov)
	cam.fov = who.fov
	long = id == "kepler"
	neck = 0.0
	neck_want = 0.0
	var s := _stand.shape as CapsuleShape3D
	s.radius = who.radius
	s.height = float(who.eye) + 0.14
	_stand.position.y = s.height * 0.5

## The field of view's a setting, and it can change while you're standing there.
func _eyes() -> void:
	var was := float(who.fov)
	who.fov = _fov0 * float(Game.settings.fov)
	if not is_equal_approx(was, who.fov):
		cam.fov *= who.fov / was

func face(y: float, p := 0.0) -> void:
	reset_physics_interpolation()
	_soft = NAN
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
	_level(dt)
	_bob(dt)
	_apply()
	_find()
	if air > 0.0 and breathing_out:
		air = maxf(0.0, air - dt * float(Game.difficulty().air) * (1.0 + strain) / 480.0)
	strain = maxf(0.0, strain - dt * 0.12)

func _apply() -> void:
	rotation.y = yaw + _loose.x
	var o := get_global_transform_interpolated().origin if is_inside_tree() else Vector3.ZERO
	if not is_nan(_soft):
		o.y = _soft
	if seated and seat_lean>0.0:
		o += Basis(Vector3.UP,limit_at)*Vector3.FORWARD*seat_lean*smoothstep(.48,1.28,-pitch-_loose.y)
	head.global_transform = Transform3D(Basis.from_euler(Vector3(clampf(pitch + _loose.y, -1.5, 1.5), yaw + _loose.x, 0)), o + Vector3.UP * (float(who.eye) - duck))

## Steps and stones lift the boots at once and the eyes gradually, the way knees do it.
func _level(dt: float) -> void:
	var y := get_global_transform_interpolated().origin.y
	if is_nan(_soft) or absf(y - _soft) > 1.1 or afloat or seated or slide:
		_soft = y
	else:
		_soft = lerpf(_soft, y, 1.0 - exp(-dt * (15.0 if is_on_floor() or _climbing else 45.0)))

func _bob(dt: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length() if is_on_floor() and not _climbing else 0.0
	_pace = lerpf(_pace, v, 1.0 - exp(-dt * 7.0))
	var amount := float(Game.settings.bob) * float(who.bob)
	if is_on_floor() and v > 0.3:
		var was := _phase
		_phase += dt * v * lerpf(1.9, 1.45, smoothstep(1.6, 4.2, v))
		if int(was / PI) != int(_phase / PI):
			_foot = -_foot
			step(v)
	# a figure of eight, with no corner in it at the bottom of each step
	var y := (0.5 - 0.5 * cos(_phase * 2.0)) * 0.040 * minf(1.0, _pace / 2.5)
	var x := sin(_phase) * 0.022 * minf(1.0, _pace / 2.5)
	var h := minf(dt, 0.05)                         # knees: a soft spring that doesn't bounce
	_dip_v += (-_dip * 90.0 - _dip_v * 16.0) * h
	_dip += _dip_v * h
	shake = maxf(0.0, shake - dt * 1.4)
	var j := Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * 0.08
	cam.position = Vector3(x, y - _dip, 0) * amount + j
	if long and neck > 0.2:                        # it's a long way up, and it isn't stiff
		var t := Time.get_ticks_msec() * 0.001
		cam.position += Vector3(sin(t * 0.9) * 0.05 + sin(t * 1.7) * 0.02, sin(t * 1.3) * 0.02, 0) * neck * float(Game.settings.sway)
	_lean.z = lerpf(_lean.z, -Controls.move().x * 0.012 * amount if free else 0.0, 1.0 - exp(-dt * 6.0))
	if pilot == null:
		roll = lerpf(roll, -Controls.move().x * 0.10 if afloat and free else 0.0, 1.0 - exp(-dt * 1.6))
	cam.rotation.z = _lean.z + sin(_phase) * 0.004 * amount * minf(1.0, _pace) + roll

## What's under your boots: whatever you're standing on, if it's a thing, or else what the place says.
func underfoot() -> String:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.6 and c.get_collider() is Loose:
			return "hull"
	var k := ""
	var l := get_tree().get_first_node_in_group("level")
	if l and l.has_method("floor_at"):
		k = l.floor_at(global_position)
	return k if k != "" else surface

func step(v: float) -> void:
	Sfx.at("step_%s_%d" % [underfoot(), randi() % 4], global_position, -13.0 + minf(6.0, v * 1.4), randf_range(0.92, 1.08))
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

func warn_grab(delta_: Vector3, distance: float) -> void:
	var frame := Engine.get_physics_frames()
	if frame!=_warning_frame or distance<_distance:
		_warning_frame = frame
		_distance = distance
		_threat = Vector3(delta_.x,0,delta_.z).normalized()

func can_evade() -> bool:
	return free and not (afloat or _climbing or seated or slide or pilot or cheat.fly) and (is_on_floor() or _coyote>0) and Engine.get_physics_frames()-_warning_frame<=1

func _evade(wish: Vector3) -> void:
	# No input backs off. Jumping directly at a chest slips past its shoulder.
	var steer := wish.normalized() if wish.length_squared()>0.04 else _threat
	if steer.dot(_threat)<-0.35:
		var side := _threat.cross(Vector3.UP)
		steer = -side if steer.dot(side)<0 else side
	var speed := clampf(float(who.run)*1.48,4.2,6.4)
	velocity.x = steer.x*speed
	velocity.z = steer.z*speed
	slip_time = 0.87
	slip_recovery = 5.0
	Controls.buzz(42,0.72)
	Sfx.ui("suit_move",-4.0,0.72)

func _physics_process(dt: float) -> void:
	slip_time = maxf(0,slip_time-dt)
	slip_recovery = maxf(0,slip_recovery-dt)
	if cheat.fly:
		_ghost(dt)
		return
	if _climbing or seated or slide:
		return
	if pilot:
		pilot.tick(dt)
		return
	if afloat:
		_drift(dt)
		return
	var g := weight * float(cheat.fall)
	var m := Controls.move() if free else Vector2.ZERO
	var push := m.length()
	# a thumb gives any speed from a creep to a run; there's no one place on the stick where a walk turns into one
	var phone := Controls.on_phone()
	var rush := smoothstep(0.74, 0.97, push) if phone else 0.0
	if Controls.held("run") and push > 0.1:
		rush = 1.0
	_rush = move_toward(_rush, rush, dt * 3.4)
	if phone and push > 0.001:
		m = m / push * minf(1.0, push / 0.74)
	var top := lerpf(float(who.walk), float(who.run), _rush) * speed_scale * float(cheat.speed) * (lerpf(1.0, 0.55, clampf(absf(neck) / 1.6, 0.0, 1.0)) if long else 1.0)
	var want := Basis(Vector3.UP, yaw + _loose.x) * Vector3(m.x, 0, -m.y) * top
	want = _past(want, dt)
	if pack or cheat.pack:
		want *= _push(dt)
	var h := Vector3(velocity.x, 0, velocity.z)
	var grip := (8.0 if want.length() > h.length() - 0.05 else 10.5) if is_on_floor() else (2.4 if pack else 1.6)
	h = h.lerp(want, 1.0 - exp(-dt * grip))
	velocity.x = h.x
	velocity.z = h.z
	if is_on_floor():
		_coyote = 0.16
		_aloft = 0.0
		if _fall < -2.2:
			_dip_v += minf(5.2, -_fall * 0.85)
			Sfx.at("land_%s" % underfoot(), global_position, -8.0 + minf(8.0, -_fall))
			Controls.buzz(int(minf(60.0, -_fall * 9.0)), 0.6)
			landed.emit(-_fall)
			get_tree().call_group("level", "puffed", global_position, clampf(-_fall * 0.2, 0.3, 1.3))
		_fall = 0.0
		_footing(dt)
	else:
		_coyote -= dt
		_aloft += dt
		velocity.y = maxf(velocity.y - g * dt, -(12.0 if pack else fall_cap))
		_fall = velocity.y
		if _aloft > 0.35 and fall_cap > 90.0:
			_net()
	_hop -= dt
	if free and Controls.tapped("jump"):
		_hop = 0.14
	if free and _hop > 0.0 and _coyote > 0.0:
		if slip_recovery<=0 and can_evade():
			_evade(want)
		velocity.y = float(who.jump) * float(cheat.jump)
		_coyote = 0.0
		_hop = 0.0
		if slip_time<=0:
			Sfx.ui("suit_move", -16.0, randf_range(0.9, 1.1))
	if free and m.y > 0.35 and (not is_on_floor() or Controls.held("jump")):
		_try_climb()
	if not _climbing:
		var going := Vector3(velocity.x, 0, velocity.z)
		move_and_slide()
		# a low lip shouldn't stop a boot
		if is_on_floor() and is_on_wall() and push > 0.2:
			if _step_up(want, dt):
				velocity.x = going.x
				velocity.z = going.z
		_shove(going)
		_squeeze(want, dt)

## Not there at all, as far as the walls are concerned. Only from the developer menu.
func _ghost(dt: float) -> void:
	var m := Controls.move()
	var b := cam.global_basis
	velocity = Vector3.ZERO
	_fall = 0.0
	_soft = NAN
	global_position += (-b.z * m.y + b.x * m.x + Vector3.UP * float(Controls.held("jump"))) * 6.0 * float(cheat.speed) * (3.0 if Controls.held("run") else 1.0) * dt

## Hold JUMP in the air. It's four seconds of push and then it needs the ground. Returns how much further you can reach while you're up.
func _push(dt: float) -> float:
	if is_on_floor():
		above = 0.0
		fuel = minf(1.0, fuel + dt * 0.8 / tank)
		_dry = _dry and fuel < 0.25
		thrust = move_toward(thrust, 0.0, dt * 8.0)
		_noise()
		return 1.0
	if _aloft > 0.05 and Engine.get_physics_frames() % 4 == 0:
		var r := _ray(global_position + Vector3.UP * 0.2, global_position - Vector3.UP * 90.0)
		above = global_position.y - (r.position as Vector3).y if r else 90.0
	var on := free and Controls.held("jump") and _aloft > 0.16 and fuel > 0.0 and not _dry
	thrust = move_toward(thrust, 1.0 if on else 0.0, dt * 7.0)
	if thrust > 0.01:
		# past a certain height there's less and less for it to push on. It says so on the label
		var bite := smoothstep(34.0, 20.0, above)
		velocity.y = minf(velocity.y + (weight + 7.4 * bite) * thrust * dt, maxf(velocity.y, 5.4))
		if on:
			fuel = maxf(0.0, fuel - dt / (3.8 * tank))
			shake = maxf(shake, 0.10)
			if fuel <= 0.0:
				_dry = true
				Sfx.ui("pack_out", -5.0)
				Controls.buzz(60, 0.7)
				ran_dry.emit(above)
	_noise()
	return 1.0 + 1.1 * clampf(_aloft * 2.0, 0.0, 1.0) * (0.55 + 0.45 * thrust)

func _noise() -> void:
	if Game.testing:
		return
	if _hiss == null and thrust > 0.02:
		_hiss = Sfx.loop("pack", self, -60.0, "Suit")
	if _hiss:
		_hiss.volume_db = lerpf(-46.0, -9.0, sqrt(thrust)) if thrust > 0.02 else -80.0
		_hiss.pitch_scale = 0.92 + 0.16 * thrust - 0.12 * (1.0 - smoothstep(0.0, 0.25, fuel))

## A thing you've kicked into a corner never pens you in. Lean on it for a moment and you get past.
var _pinned := 0.0
var _passing: Array[RigidBody3D] = []

func _squeeze(want: Vector3, dt: float) -> void:
	var v := get_real_velocity()
	v.y = 0.0
	_pinned = _pinned + dt if want.length() > 0.4 and v.length() < want.length() * 0.35 else maxf(0.0, _pinned - dt * 3.0)
	if _pinned > 0.3:
		for i in get_slide_collision_count():
			var b := get_slide_collision(i).get_collider() as RigidBody3D
			if b and not b in _passing:
				add_collision_exception_with(b)
				_passing.append(b)
				b.sleeping = false
				b.apply_central_impulse((b.global_position - global_position).normalized() * b.mass * 0.7 + Vector3.UP * b.mass * 0.5)
	for b: RigidBody3D in _passing.duplicate():
		if not is_instance_valid(b):
			_passing.erase(b)
		elif b.global_position.distance_to(global_position + Vector3.UP * 0.4) > 1.5:
			remove_collision_exception_with(b)
			_passing.erase(b)

## Remember somewhere solid, with ground on every side of it.
func _footing(dt: float) -> void:
	_safe_t -= dt
	if _safe_t > 0.0:
		return
	_safe_t = 0.4
	for d: Vector3 in [Vector3(0.45, 0, 0), Vector3(-0.45, 0, 0), Vector3(0, 0, 0.45), Vector3(0, 0, -0.45)]:
		if not _ray(global_position + d + Vector3.UP * 0.5, global_position + d - Vector3.UP * 0.7):
			return
	_safe = global_position

## Nobody falls out of the world. If there's nothing at all underneath, it goes dark for a blink and you're back.
func _net() -> void:
	if _saving or _safe == Vector3.INF:
		return
	# one look straight down can go through the crack under a door, so look all round
	for d: Vector3 in [Vector3.ZERO, Vector3(0.3, 0, 0), Vector3(-0.3, 0, 0), Vector3(0, 0, 0.3), Vector3(0, 0, -0.3)]:
		if _ray(global_position + d + Vector3.UP * 0.2, global_position + d - Vector3.UP * 400.0):
			return
	_saving = true
	rescued.emit(global_position)
	Game.fade(1.0, 0.0)
	global_position = _safe + Vector3.UP * 0.03
	velocity = Vector3.ZERO
	_fall = 0.0
	_aloft = 0.0
	_soft = NAN
	reset_physics_interpolation()
	await get_tree().create_timer(0.12, false).timeout
	Game.fade(0.0, 0.35)
	_saving = false

## The others have shoulders. You're eased round them, never stopped dead and never trapped behind one.
func _past(want: Vector3, _dt: float) -> Vector3:
	for c in crowd:
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var d := global_position - c.global_position
		if absf(d.y) > 1.2:
			continue
		d.y = 0.0
		var near := float(who.radius) + 0.30
		var l := d.length()
		if l > near or l < 0.01:
			continue
		var n := d / l
		var into := want.dot(n)
		var k := clampf((near - l) / 0.22, 0.0, 1.0)
		if into < 0.0:
			var along := want - n * into
			var side := Vector3(n.z, 0, -n.x)
			if along.length() < 0.25 * want.length():
				along = side * (1.0 if want.dot(side) >= 0.0 else -1.0) * want.length() * 0.6
			want = want.lerp(along, k)
		want += n * k * 0.7
	return want

## Loose things move when they're walked into.
var _kicked := 0.0

func _shove(going: Vector3) -> void:
	_kicked -= get_physics_process_delta_time()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var b := c.get_collider() as RigidBody3D
		if b == null or b.freeze:
			continue
		var n := -c.get_normal()
		n.y = maxf(0.0, n.y)
		var by := maxf(0.0, going.dot(n) - b.linear_velocity.dot(n))
		if by > 0.02:
			b.sleeping = false
			b.apply_impulse(n * by * minf(b.mass, 14.0) * 0.62 + Vector3.UP * by * minf(b.mass, 6.0) * 0.10, c.get_position() - b.global_position)
			if by > 0.7 and _kicked <= 0.0:                 # you feel it in the boot
				_kicked = 0.3
				Controls.buzz(int(clampf(8.0 + by * 7.0 + b.mass, 10.0, 42.0)), clampf(0.2 + b.mass * 0.03, 0.25, 0.7))
				if b is Loose:
					(b as Loose).kicked(by)
				_dip_v += minf(1.1, b.mass * by * 0.05)

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	return get_world_3d().direct_space_state.intersect_ray(q)

func _step_up(want: Vector3, dt: float) -> bool:
	if want.length() < 0.05:
		return false
	var d := want.normalized() * (float(who.radius) + 0.12)
	var hit := _ray(global_position + d + Vector3.UP * 0.5, global_position + d - Vector3.UP * 0.05)
	if hit and hit.normal.y > 0.7:
		var up: float = hit.position.y - global_position.y
		if up > 0.03 and up < 0.45:
			# there has to be room up there, and somewhere to go once you're up
			var rise := Vector3.UP * (up + 0.02)
			if test_move(global_transform, rise) or test_move(global_transform.translated(rise), want.normalized() * 0.08):
				return false
			global_position += rise + want * dt
			return true
	return false

## Is there space for the whole body to go straight up and then over to there? Never through a ceiling, or the top of a door.
func _room(from: Vector3, to: Vector3) -> bool:
	var c := CapsuleShape3D.new()
	c.radius = float(who.radius) * 0.82
	c.height = maxf(c.radius * 2.0 + 0.01, (_stand.shape as CapsuleShape3D).height * 0.94)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var mid := Vector3.UP * (c.height * 0.5 + 0.05)
	var sp := get_world_3d().direct_space_state
	# looked at a hand's breadth at a time: a sweep that starts out touching something says nothing about it
	var top := Vector3(from.x, to.y, from.z)
	for leg: Array in [[from, top], [top, to]]:
		var n := maxi(1, ceili((leg[1] as Vector3).distance_to(leg[0]) / 0.12))
		for i in range(1, n + 1):
			q.transform = Transform3D(Basis(), (leg[0] as Vector3).lerp(leg[1], float(i) / n) + mid)
			if not sp.intersect_shape(q, 1).is_empty():
				return false
	return true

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
	if not _room(global_position, top.position + Vector3.UP * 0.03 + f * 0.05):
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
