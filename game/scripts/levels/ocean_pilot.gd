extends RefCounted
## Move on concentric spheres about the same centre used by the orbital drive.
## The tangent frame travels with the ship, including across both poles.
const Orbit := preload("res://scripts/world/return_orbit.gd")
const Drive := preload("res://scripts/levels/orbit_drive.gd")
const R := 695.
const EDGE := 300.
const NAMES := ["Meridian","Gale Array","Keel Sound","High orbit"]
const AXES := [Orbit.ENTRY-Orbit.TIDE,Vector3(.94,.23,-.34),Vector3(-.64,.25,-.73),Orbit.COPY-Orbit.TIDE]
var active := false
var nav := 0
var heading := Vector3.FORWARD
var tilt := 0.

static func normal(i: int) -> Vector3:
	return (AXES[i] as Vector3).normalized()

static func frame(i: int) -> Basis:
	var up := normal(i)
	return Basis.looking_at(Vector3.UP.slide(up).normalized(),up)

static func anchor(i: int) -> Vector3:
	return Orbit.TIDE+normal(i)*(R+2.3)

static func height(p: Vector3) -> float:
	return p.distance_to(Orbit.TIDE)-R

static func distance(p: Vector3,i: int) -> float:
	return (p-Orbit.TIDE).angle_to(normal(i))*R

static func nearest(p: Vector3) -> int:
	var best := 0
	for i in [1,2]:
		if distance(p,i)<distance(p,best): best = i
	return best

func destination() -> Vector3:
	return Orbit.COPY if nav==3 else anchor(nav)+normal(nav)*12.

func enter(d: Drive) -> void:
	active = true
	var up := (d.pos-Orbit.TIDE).normalized()
	heading = -d.attitude.z.slide(up)
	if heading.length_squared()<.001: heading = d.attitude.y.slide(up)
	heading = heading.normalized()
	tilt = asin(clampf(-d.attitude.z.dot(up),-.999,.999))
	d.bank = 0.

func leave(d: Drive) -> void:
	active = false
	var e := d.attitude.get_euler()
	d.yaw = e.y
	d.pitch = e.x
	d.bank = e.z

# Deck structures rise on the north side of each landing pad.
static func terrain(up: Vector3) -> float:
	for i in 3:
		if up.dot(normal(i))<.945: continue
		var local := frame(i).transposed()*up*R
		var north := -local.z
		var tower := smoothstep(14.,51.,north)*(1.-smoothstep(133.,194.,north))*(1.-smoothstep(68.,108.,absf(local.x)))
		return 14.+48.*tower
	return 14.

func step(d: Drive,dt: float,move: Vector2,look: Vector2,climb: bool) -> void:
	dt = minf(dt,.067)
	var up := (d.pos-Orbit.TIDE).normalized()
	var alt := height(d.pos)
	var reach := distance(d.pos,nav)
	var easing := 1.-exp(-dt*4.6)
	var tangent := d.velocity.slide(up)
	var vertical := d.velocity.dot(up)
	if look.length()>.003 or climb or absf(move.x)>.12 or move.y<-.1: d.assist = false
	if move.y<-.1: d.cruise = false
	var turn := -look.x
	var aim := normal(nav).slide(up)
	if aim.length_squared()<.000001: aim = heading
	aim = aim.normalized()
	var throttle := 1. if d.cruise else move.y
	var rate := 55. if d.cruise else 39.
	var target := Vector3.ZERO
	var lift := 0.
	if d.brake:
		tilt = 0.
	elif d.assist:
		if reach>1.:
			turn = clampf(heading.signed_angle_to(aim,up),-dt*2.4,dt*2.4)
		var desired := clampf(14.+reach*.36,14.,73.)
		if nav==3: desired = 420. if reach<225. else 103.
		var slope := clampf((desired-alt)/maxf(36.,reach),-2.2,2.2)
		tilt = lerpf(tilt,clampf(atan(slope),-.94,1.),easing)
		target = aim*minf(rate,reach*.84)*throttle
		lift = clampf((desired-alt)*.94,-53.,65.)*throttle
	else:
		tilt = clampf(tilt-look.y,-1.39,1.39)
		if climb: tilt = lerpf(tilt,0.,easing)
	heading = heading.rotated(up,turn).normalized()
	if not d.brake and not d.assist:
		target = (heading*cos(tilt)*throttle+heading.cross(up)*move.x).limit_length()*rate
		lift = 49. if climb else rate*sin(tilt)*throttle
	var accel := 225. if d.brake else 97.
	tangent = tangent.move_toward(target,dt*accel)
	vertical = move_toward(vertical,lift,dt*accel)
	if d.brake and tangent.length_squared()<.01 and absf(vertical)<.1: d.brake = false
	var sweep := Quaternion.IDENTITY
	if tangent.length_squared()>.00001:
		sweep = Quaternion(up.cross(tangent).normalized(),dt*tangent.length()/(R+alt))
	up = (sweep*up).normalized()
	heading = (sweep*heading).slide(up).normalized()
	var floor_ := terrain(up)
	alt += vertical*dt
	if alt<floor_:
		alt = floor_
		vertical = maxf(0.,vertical)
		if tilt<0. and not d.assist: tilt = 0.
	d.pos = Orbit.TIDE+up*(R+alt)
	d.velocity = sweep*tangent+up*vertical
	d.bank = lerpf(d.bank,clampf(turn*.14/maxf(.003,dt)-move.x*.22,-.42,.42)*float(Game.settings.sway),easing)
	var pose := Basis.looking_at(heading,up)*Basis.from_euler(Vector3(tilt,0,d.bank))
	d.attitude = d.attitude.slerp(pose,easing).orthonormalized()
	d.power = lerpf(d.power,minf(d.velocity.length()/55.,1.),easing)
	d.impulse = maxf(0.,d.impulse-dt)
	d.closing = d.velocity.dot((destination()-d.pos).normalized())
	if alt>EDGE+12. and vertical>0.: leave(d)
