extends RefCounted
## Compressed sector coordinates are independent of either camera.
var pos := Vector3.ZERO
var velocity := Vector3.ZERO
var attitude := Basis.IDENTITY
var yaw := .0
var pitch := .0
var bank := .0
var power := .0
var drag := .0
var assist := false
var cruise := false
var brake := false
var third := false
var hull := 100
var hits := 0
var invulnerable := 0.
var impulse := .0
var closing := .0
var radius := .0
var center := Vector3.ZERO
var rocks: Array[Vector4] = []
var limit := .0                          # how fast the air allows

func start(at: Vector3, aim: Vector3) -> void:
	pos = at
	velocity = Vector3.ZERO
	var d := (aim-pos).normalized()
	yaw = atan2(-d.x,-d.z)
	pitch = asin(clampf(d.y,-1,1))
	attitude = Basis.from_euler(Vector3(pitch,yaw,0))
	assist = false
	third = false
	cruise = false
	brake = false
	impulse = 0.
	invulnerable = .64
	bank = 0.
	power = 0.
	closing = 0.
	hull = 100
	hits = 0
	limit = 0.

func stop() -> void:
	cruise = false
	brake = true

func guide(point: Vector3) -> void:
	var d := (point-pos).normalized()
	var want := atan2(-d.x,-d.z)
	yaw += wrapf(want-yaw,-PI,PI)*drag
	pitch = lerpf(pitch,asin(clampf(d.y,-1,1)),drag)

func step(dt: float,move: Vector2,look: Vector2,goal: Vector3) -> void:
	dt = minf(dt,.067)
	invulnerable = maxf(0.,invulnerable-dt)
	impulse = maxf(0.,impulse-dt*1.29)
	drag = 1.-exp(-dt*4.8)
	if look.length()>.003: assist = false
	var last := yaw
	if assist and pos.distance_to(goal)>1.:
		guide(goal)
	else:
		yaw -= look.x
		pitch = clampf(pitch-look.y,-1.53,1.53)
	bank = lerpf(bank,clampf((yaw-last)*.158/maxf(.003,dt)-move.x*.27,-.48,.48)*float(Game.settings.sway),drag)
	attitude = Basis.from_euler(Vector3(pitch,yaw,bank))
	if move.y<-.1: cruise = false
	if brake:
		velocity = velocity.move_toward(Vector3.ZERO,dt*217.)
		brake = not velocity.is_zero_approx()
		power = lerpf(power,0.,drag)
	else:
		var thrust := 1. if cruise else move.y
		power = lerpf(power,maxf(absf(thrust),absf(move.x)),drag)
		var dv := (-attitude.z*thrust+attitude.x*move.x).limit_length()
		var speed := 165. if cruise else 103.
		if limit>0.: speed = minf(speed,limit)
		if dv.length_squared()>.002:
			velocity = velocity.move_toward(dv*speed,dt*(103. if cruise else 77.))
		else:
			velocity *= exp(-.055*dt)
	var count := maxi(1,ceili(velocity.length()*dt/4.))
	for part in count:
		pos += velocity*dt/count
		if radius>0.: _bounce(center,radius+13.)
		for rock in rocks:
			if absf(pos.x-rock.x)>rock.w+9.: continue
			_bounce(Vector3(rock.x,rock.y,rock.z),rock.w+9.)
	closing = velocity.dot((goal-pos).normalized())

func _bounce(point: Vector3,r: float) -> void:
	var delta := pos-point
	if delta.length_squared()>=r*r: return
	var normal := delta.normalized() if delta.length_squared()>.001 else Vector3.UP
	pos = point+normal*(r+.15)
	var impact := -velocity.dot(normal)
	if impact<=0.: return
	velocity = velocity.slide(normal)*.76+normal*clampf(impact*.38,6.,48.)
	cruise = false
	brake = false
	if impact>8. and invulnerable<=0.:
		hits += 1
		impulse = .7
		invulnerable = 1.1
		hull = maxi(0,hull-ceili(clampf(impact*.33,9.,47.)*[.63,1.,1.3][int(Game.settings.difficulty)]))
