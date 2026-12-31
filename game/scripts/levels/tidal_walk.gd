extends Node
const Pilot := preload("res://scripts/levels/ocean_pilot.gd")
const G := Pilot.Globe
const R := G.R
const BASE := Vector3(0,-480,0)
var level
var world
var player: Player
var orbit
var parked := Vector3.UP
var berth := Basis.IDENTITY
var height := 0.
var here := Vector3.UP
var pose := Basis.IDENTITY
var swim := false
var hatch: Thing
var pontoon := Node3D.new()
var _vy := 0.
var _jump := 0.
var _pulse := 0.
var _stride := 0.
var _speed := Vector2.ZERO
var _timer := 0.
var _error := Vector3.ZERO

func setup(l,w) -> void:
	level = l
	orbit = l.orbit
	player = l.player
	world = w
	orbit.ours.add_child(pontoon)
	for s in [-1.,1.]:
		var p := Vector3(s*6.8,-3.08,0)
		orbit.piece(p,Vector3(2.35,1.72,18.7),orbit.BRONZE,2)
		orbit.piece(p+Vector3.UP*.38,Vector3(2.39,1.52,17.2),orbit.PORCELAIN,2)
		for z in [-4.,0.,4.]:
			orbit.beam(p+Vector3.BACK*z,p+Vector3(0,2.5,z),.53,orbit.STEEL)
	orbit.batch(pontoon,400.)
	world.layers(pontoon)
	pontoon.hide()

static func read(v: Array) -> Vector3:
	return Vector3(v[0],v[1],v[2]).normalized()

static func write(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func choose(n: Vector3,heading: Vector3) -> void:
	parked = n
	var frame := G.basis_at(n,heading)
	if not world.clear(n,15.):
		for step in range(3,184,3):
			for j in 24:
				var a := TAU*j/24.
				var candidate := (n*R+frame*Vector3(sin(a),0.,cos(a))*step).normalized()
				if world.clear(candidate,15.):
					parked = candidate
					break
			if parked!=n: break
	var forward := heading
	for i in 4:
		var npc := (G.axis(i+4)*R-Pilot.frame(i+4).z*24.).normalized()
		if parked.distance_to(npc)*R<120.: forward = (npc-parked).normalized()
	berth = G.basis_at(parked,forward)
	for j in 32:
		var u := berth*Basis(Vector3.UP,j*TAU/32.)
		if world.clear((parked*R-u.z*16.65).normalized(),.5) and world.clear((parked*R-u.z*14.4).normalized(),.44):
			berth = u
			break
	level.run.berth = [write(parked),write(-berth.z)]
	level.run.erase("walker")
	_support()

func _support() -> void:
	if level.run.get("mooring",false):
		height = 2.3
		pontoon.hide()
		return
	height = maxf(.26,G.height(parked))
	for j in 12:
		var n := (parked*R+berth*Vector3(sin(j*PI/6.),0.,cos(j*PI/6.))*11.).normalized()
		height = maxf(height,G.height(n)-.13)
	pontoon.visible = height<.72

func position_at(landed: bool) -> Vector3:
	return G.TIDE+parked*(R+height+(3.51 if landed else 46.))

func start() -> void:
	if orbit.system!="tide": orbit.select("tide")
	parked = read(level.run.berth[0])
	berth = G.basis_at(parked,read(level.run.berth[1]))
	_support()
	level.cabin.hide()
	orbit.ours.show()
	orbit.ours.power(0.)
	orbit.ours.gear.show()
	orbit.ours.reparent(world,false)
	orbit.ours.transform = Transform3D(berth,position_at(true)-G.TIDE)
	var ramp := (parked*R-berth.z*14.4).normalized()
	if level.run.get("mooring",false):
		ramp = (parked*R+berth.x*19.94).normalized()
		hatch = Thing.put(world,world.to_global(G.point(ramp)+ramp*.95),"Climb onto the pier",level._ladder,4.4)
	else:
		hatch = Thing.put(world,world.to_global(G.point(ramp)+ramp*.95),"Board and take off",level._depart,4.2)
	level.drive.pos = position_at(true)
	level.drive.attitude = berth
	level.drive.hull = level.run.hull
	level.drive.third = level.run.get("chase",false)
	level.drive.center = G.TIDE
	level.drive.radius = R
	level.drive.rocks = orbit.rocks
	player.show()
	player.cam.current = true
	player.cam.far = 90000.
	player.pilot = self
	player.let_go()
	player.velocity = Vector3.ZERO
	spawn()
	if level.run.has("walker"):
		var info: Array = level.run.walker
		here = read(info[0])
		pose = G.basis_at(here,read(info[1]))
		_view()
		player.face(info[2],info[3])
	orbit.sector.reset_physics_interpolation()
	player.reset_physics_interpolation()

func spawn() -> void:
	here = (parked*R-berth.z*16.65).normalized()
	pose = G.basis_at(here,-berth.z)
	if level.run.get("mooring",false):
		here = (parked*R+berth.x*22.35).normalized()
		pose = G.basis_at(here,berth.x)
	_jump = 0.
	_vy = 0.
	_speed = Vector2.ZERO
	_error = Vector3.ZERO
	_view()
	player.face(0.,-.068)
	player.reset_physics_interpolation()

func record() -> void:
	if player.pilot==self: level.run.walker = [write(here),write(-pose.z),player.yaw,player.pitch]

func stop() -> void:
	player.pilot = null
	player.velocity = Vector3.ZERO
	hatch.on = false
	hatch.queue_free()
	hatch = null
	orbit.ours.reparent(orbit.outside,false)
	orbit.ours.transform = Transform3D(Basis.IDENTITY,orbit.origin)
	level.run.erase("walker")
	level.drive.pos = position_at(true)
	level.drive.attitude = berth
	orbit.update_view(level.drive.pos,berth,0.)
	orbit.sector.reset_physics_interpolation()

func _move(dx: Vector3) -> bool:
	if dx.length_squared()<.00000001: return false
	var step := (dx+_error).slide(here)
	var next := (here+step/R).normalized()
	if next.distance_to(parked)*R<13.65:
		var away := (here-parked).slide(here).normalized()
		step = step.slide(away)
		if step.length_squared()<.0000001: return false
		next = (here+step/R).normalized()
	if not world.clear(next,.36): return false
	# Carry rounding residuals so slow movement still works near a pole.
	_error = (step-(next-here)*R).slide(next).limit_length(.03)
	pose = G.basis_at(next,-pose.z)
	here = next
	return true

func tick(dt: float) -> void:
	if not player.free: return
	_pulse += dt
	_timer += dt
	var pace := 5.9 if not swim else (8.9 if level.tides.data.fins else 4.1)
	if Controls.held("run"): pace *= 1.25
	_speed = _speed.lerp(Controls.move()*pace,1.-exp(-dt*(5.2 if swim else 14.)))
	var drift := Vector2(_speed.x,-_speed.y).rotated(-player.yaw)*dt
	if not _move(pose.x*drift.x+pose.z*drift.y):
		_move(pose.x*drift.x)
		_move(pose.z*drift.y)
	_stride += _speed.length()*dt
	if Controls.tapped("jump") and _jump<=0.:
		_vy = 3.6 if swim else 5.8
		Sfx.ui("suit_move",-16.)
	_vy -= dt*10.
	_jump = maxf(.0,_jump+_vy*dt)
	if _jump<=0.: _vy = .0
	if not swim and _jump<=0. and _stride>2.15:
		_stride = 0.
		player.step(_speed.length())
	_view()
	if _timer>14.:
		_timer = 0.
		level.tides.save()

func _view() -> void:
	var altitude := G.height(here)
	swim = altitude<-.25
	player.surface = "dust"
	var boots := maxf(altitude,-.53)+_jump
	if swim: boots += sin(_pulse*2.5)*.084
	else: boots += absf(sin(_stride*1.46))*.047*float(Game.settings.bob)
	player.position = BASE+Vector3.UP*(boots+.08)
	orbit.update_view(G.TIDE+here*R,pose,0.)
	orbit.sector.position += BASE-orbit.origin
