class_name Flight
extends RefCounted
## What it is to have wings in a third of a gravity. You go where you're looking. Down is faster and up is slower, and
## there's nothing you have to do and nothing you can do wrong: hit something and you slide off it, stop and you come down gently.

const G := 3.71
var p: Player
var wings: Wings
var on := false
var speed := 0.0
var dir := Vector3.FORWARD
var heat: Array[Vector3] = []             # places where warm air comes up
var ceiling := 17.6
var flapped := 0                          # how many beats, ever
var up_time := 0.0                        # seconds in the air, all told
var _roll := 0.0
var _rest := 0.0
var _held := 0.0
var _yaw := 0.0
var _skim := 0.0
var _low := 0.0
var bumped := 0.0
var highest := 0.0

func start(player: Player, w: Wings) -> void:
	p = player
	wings = w

func take_off(v := 4.2) -> void:
	if on:
		return
	on = true
	p.pilot = self
	p.float_free(true)
	dir = -(p.cam.global_basis.z)
	dir.y = maxf(dir.y, 0.25)
	dir = dir.normalized()
	speed = maxf(v, p.velocity.length())
	wings.want = 1.0
	_yaw = p.yaw
	_low = 0.0
	flap(1.25)

func land() -> void:
	if not on:
		return
	on = false
	p.pilot = null
	p.float_free(false)
	p.velocity = Vector3(dir.x, 0, dir.z).normalized() * minf(2.0, speed * 0.4)
	p.roll = 0.0
	wings.want = 0.0
	Sfx.ui("land_metal" if p.surface == "metal" else "land_dust", -9.0)
	Sfx.ui("feathers", -10.0, 0.9)
	Controls.buzz(24, 0.4)

func flap(k := 1.0) -> void:
	if _rest > 0.0:
		return
	_rest = 0.52
	flapped += 1
	wings.flap()
	speed = minf(speed + 2.1 * k, maxf(speed, 11.5))
	dir = (dir * maxf(speed, 1.0) + Vector3.UP * 1.5 * k).normalized()
	Sfx.ui("flap_%d" % (flapped % 3), -7.0, randf_range(0.93, 1.06))
	Controls.buzz(16, 0.35)

func tick(dt: float) -> void:
	up_time += dt
	_rest -= dt
	var m := Controls.move() if p.free else Vector2.ZERO
	if p.free and (Controls.tapped("jump") or (Controls.held("jump") and _rest <= -0.10)):
		flap()
	# where you look is where you go, a moment later
	var turn := wrapf(p.yaw - _yaw, -PI, PI) / maxf(dt, 0.001)
	_yaw = p.yaw
	p.yaw -= m.x * dt * 1.25
	var want := -(Basis.from_euler(Vector3(p.pitch + p._loose.y, p.yaw + p._loose.x, 0)).z)
	var tuck := maxf(0.0, m.y)
	var flare := maxf(0.0, -m.y)
	wings.tuck = lerpf(wings.tuck, tuck * 0.9, 1.0 - exp(-dt * 5.0))
	wings.flare = lerpf(wings.flare, flare, 1.0 - exp(-dt * 6.0))
	var agile := 1.7 + 1.5 * smoothstep(9.0, 3.0, speed) + flare
	dir = dir.slerp(want, 1.0 - exp(-dt * agile)).normalized() if dir.dot(want) > -0.98 else dir.rotated(Vector3.UP, dt)
	# falling's how you get speed, and speed's how you climb
	speed += -G * dir.y * dt * (1.25 + tuck * 0.9)
	speed -= speed * speed * (0.0125 + 0.034 * flare - 0.004 * tuck) * dt
	speed = clampf(speed, 0.6, 19.0)
	var sink := maxf(0.0, 3.6 - speed) * 0.62 + 0.22 * (1.0 - tuck)
	var v := dir * speed + Vector3.DOWN * sink
	for h in heat:                                # the old heat's still coming up
		var d := Vector2(p.global_position.x - h.x, p.global_position.z - h.z).length()
		var k := smoothstep(2.6, 0.6, d) * smoothstep(15.5, 9.0, p.global_position.y)
		v.y += k * 4.6
		if k > 0.3:
			wings.flare = maxf(wings.flare, 0.25)
	if p.global_position.y > ceiling - 1.5:
		v.y -= maxf(0.0, p.global_position.y - ceiling + 1.5) * 3.0
	p.velocity = v
	var going := v
	p.move_and_slide()
	bumped = maxf(0.0, bumped - dt * 2.0)
	if p.get_slide_collision_count() > 0:
		var n := p.get_slide_collision(0).get_normal()
		var into := -going.dot(n)
		if into > 1.2:
			speed = maxf(1.6, speed - into * 0.55)
			if bumped <= 0.0:
				Sfx.ui("feathers", -8.0, randf_range(0.8, 1.0))
				Controls.buzz(int(minf(60.0, into * 9.0)), 0.5)
				p.shake = maxf(p.shake, minf(0.35, into * 0.05))
			bumped = 1.0
		dir = (dir - n * minf(0.0, dir.dot(n)) + n * 0.12).normalized()
		if n.y > 0.7 and (speed < 3.4 or flare > 0.4 or _low > 0.6):
			land()
			return
		_low = _low + dt if n.y > 0.7 else 0.0
	else:
		_low = 0.0
	highest = maxf(highest, p.global_position.y)
	wings.speed = speed
	var lean := clampf(-turn * 0.16 + m.x * 0.55, -1.0, 1.0)
	_roll = lerpf(_roll, lean, 1.0 - exp(-dt * 2.6))
	wings.bank = _roll
	p.roll = -_roll * 0.34 * clampf(float(Game.settings.bob) + 0.25, 0.25, 1.0)
	p.cam.fov = lerpf(p.cam.fov, float(p.who.fov) + clampf((speed - 4.0) * 1.5, 0.0, 16.0), 1.0 - exp(-dt * 2.0))
