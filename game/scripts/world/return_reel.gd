extends "res://scripts/world/reel.gd"
## Every shot uses the physical seats, stage and flight instruments.
const Vessel := preload("res://scripts/world/return_cabin.gd")
const Orbit := preload("res://scripts/world/return_orbit.gd")
const Field := preload("res://scripts/world/impact_field.gd")
var cabin: Vessel
var orbit: Orbit
var field: Field
var section := ""
var run: Dictionary
var cast := {}
var focus := {}
var origin := Vector3.ZERO
var insert := -1
var _hit := false
var _from := Vector3.ZERO

func _ready() -> void:
	cam.near = .028
	cam.far = 410000.
	# Let the script route the hotel warning and the recorder through their own speakers.
	channel = ""
	cast = cabin.crew
	for k in cast:
		focus[k] = cabin.belts[k].eye_position()
	match section:
		"crash","land": _ground()
		"enter":
			header = "THE WRECK    /    PRESSURE RISING"
			_shot(Vector3(0,1.64,7.67),Vector3(0,1.62,4.17),Vector3(.3,1.37,-2.94),64,22)
			_line(23)
			_shot(Vector3(-.2,1.52,-1.93),Vector3(-.04,1.52,-2.73),focus.gary,53,24)
			_line(25)
			_shot(Vector3(-.24,1.85,-5.38),Vector3(0,1.9,-4.91),Vector3(0,1.13,1.29),72,26)
			_line(27)
		"launch":
			header = "CABIN SEALED    /    SEVEN ABOARD"
			_lines(34,38)
			insert = shots.size()
			origin = field.global_position
			_shot(Vector3(28,3,-13),Vector3(31,6,-3),Field.CENTER+Vector3.UP*5.,59,0,3.62)
		"warp":
			header = "MARS    /    TRANSMITTER IN RANGE"
			_line(46)
			_line(47)
			_lever(48)
			_window(49,3.8)
			_line(50)
			_line(51)
			_line(52)
			_window(53,3.9)
			_lines(54,57)
			_shot(Vector3(-.63,1.34,.13),Vector3(-1.45,1.29,.19),focus.buttons,42,58)
			_line(59)
		"exit":
			header = "NINE    /    THE LAST KNOCK"
			_window(60,3.9)
		"coast":
			header = "UNKNOWN    /    NO CARRIER"
			_line(62)
			_window(63,2.2)
			_window(64,2.44)
			_line(65,2.91)
			_shot(Vector3(-.13,1.39,-4.72),Vector3(-.42,1.45,-4.62),focus.ares,39,66)
			_line(67)
			_line(68)
		"night":
			header = "THE QUIET SIDE    /    TERMINATOR"
			_window(69,3.7)
			_line(70)
		"rise":
			header = "NIGHT SIDE    /    SECOND CONTACT"
			_from = Orbit.TIDE+(Orbit.COPY-Orbit.TIDE).normalized()*(Orbit.Globe.R-13.)
			orbit.twin.show()
			orbit.twin.position = _from
			_window(74,3.42)
			_window(75,3.)
			_line(76)
			_shot(Vector3(-.3,1.54,-1.88),Vector3(-.3,1.44,-2.43),focus.kepler,44,77)
			_line(78)
		"dock":
			header = "HARD SEAL    /    NO RESPONSE"
			_shot(Vector3(0,1.67,3.83),Vector3(0,1.51,6.34),Vector3(0,1.39,8.23),54,79,3.5)
		"egg":
			header = "PRESSURE EQUAL    /    SEVEN EMPTY SEATS"
			_shot(Vector3(.02,1.55,7.39),Vector3(-.06,1.59,4.5),Vector3(-.11,1.26,-3.87),64,0,1.87)
			_shot(Vector3(-2.51,1.62,3.04),Vector3(-2.93,1.29,3.21),Vector3(-3.53,.94,3.05),42,80)
			_shot(Vector3(-2.97,1.27,3.61),Vector3(-3.17,1.14,3.44),Vector3(-3.53,.94,3.05),37,81)
		"tape":
			header = "THE OTHER CABIN    /    LOCAL PLAYBACK"
			_shot(Vector3(-2.22,1.46,-3.91),Vector3(-2.47,1.36,-4.02),Vessel.BLACK_BOX,44,85)
			_line(86)
			_line(87,2.7)
			_shot(Vector3(-2.91,1.44,-3.92),Vector3(-2.73,1.33,-4.03),Vessel.BLACK_BOX,38,88)
			_lines(89,92)
		"fold":
			header = "THE FIRST CABIN    /    COURSE SET"
			_lines(95,97)
			_lever(98)
			_window(0,2.44)
		"fork":
			header = "THE FORK    /    TWO RETURNS"
			_window(99,2.8)
			_line(100)
			_line(101 if run.sound=="snore" else 102)
	roll()

func _ground() -> void:
	var landing := section=="land"
	header = "MERIDIAN    /    SERVICE LIFT" if not landing else "MARS    /    NINETEEN MINUTES EARLY"
	origin = field.global_position
	cast = {}
	var keys := ["nibs","buttons","zebra","ares","gary","reg","kepler"]
	for i in keys.size():
		var k: String = keys[i]
		var a := CrewBody.make(k)
		add_child(a)
		cast[k] = a
		var dx := (i-3)*1.12
		a.position = origin+Vector3(dx,0,43.-absf(dx)*.22)
		a.rotation.y = dx*.09
		a.treads = false
		focus[k] = a.skel.global_transform*a.skel.get_bone_global_pose(a.skel.find_bone("Head")).origin
	if landing:
		insert = 0
		_shot(Vector3(-28,2,-10),Vector3(-21,4,-9),Field.CENTER+Vector3.UP*4,62,0,3.64)
		_lines(105,109)
	else:
		_line(1)
		_line({"erase":2,"keep":3,"send":4}.get(run.old,3))
		_shot(Vector3(-1.23,1.5,41.6),Vector3(-1.58,1.32,41.82),focus.buttons-origin,39,5)
		_lines(6,7)
		insert = shots.size()
		_shot(Vector3(0,1.69,38),Vector3(2,1.73,36),Vector3(-74,24,-58),59,8,2.8)
		_shot(Vector3(21,3.1,-7),Vector3(24,2.92,-7),Vector3(-10,4,-35),56,0,2.63)
		_lines(9,11)
		_shot(Vector3(-2.77,1.51,41.3),Vector3(-1.27,1.63,40.92),Vector3(0,2.6,-30),51,12)

func _shot(a: Vector3,b: Vector3,at: Vector3,fov: float,n: int,secs := .0) -> void:
	shots.append([a+origin,b+origin,at+origin,fov,secs,"arc%02d"%n if n else "",""])

func _lines(first: int,last: int) -> void:
	for i in range(first,last+1): _line(i)

func _line(n: int,pad := .0) -> void:
	var who: String = Voice.lines["arc%02d"%n].who
	var eye: Vector3 = focus[who]-origin
	var dx := -.53 if eye.x>0. else .53
	var d := Vector3(dx,.113,-.81)
	if who!="nibs": d *= 1.16
	if origin!=Vector3.ZERO:
		d = Vector3(dx,.04,-1.36)
		if who=="nibs": d *= .73
	_shot(eye+d,eye+d*.9,eye-Vector3.UP*.067,46 if n%2 else 41,n,pad)

func _window(n: int,secs: float) -> void:
	_shot(Vector3(-.53,1.62,-4.91),Vector3(-.81,1.75,-5.33),Vector3(-1.,1.78,-14.),63,n,secs)

func _lever(n: int) -> void:
	_shot(Vector3(2.06,1.36,-4.58),Vector3(1.94,1.21,-4.51),Vector3(1.377,1.03,-4.07),53,n,2.74)

func cut() -> void:
	_hit = false
	for a: CrewBody in cast.values():
		a.stop_speaking()
		if section in ["crash","land"]: a.play("Idle")
	var playback := line in ["arc85","arc88"]
	if section=="tape":
		# Both ships share a set. The voices on the live link are across the cable.
		cabin.change(playback,false)
		if not playback:
			cabin.crew.ares.show()
			cabin.belts.ares.show()
		header = "RECORDER    /    LOCAL PLAYBACK" if playback else "OUR CABIN    /    LIVE LINK"
	if line!="" and not playback and line!="arc05":
		var actor: CrewBody = cast.get(Voice.lines[line].who)
		if actor:
			actor.gaze = shots[shot][0]
			if section in ["crash","land"]: actor.play("Idle_Talking",.88)
			actor.say(line)
	match line:
		"arc05","arc85": cue("click_on",-6)
		"arc08": cue("entry",-8)
		"arc22","arc79": cue("hatch",-9)
		"arc47": cabin.crew.gary.gaze = cabin.arms[1]
		"arc49","arc60": cue("ignition",-10,1.15)
		"arc53":
			header = "NO FIX    /    AXES  09"
			orbit.select("nine")
			orbit.update_view(Vector3.ZERO,Basis.IDENTITY,0)
			cue("feedback",-18,.46)
		"arc58","arc87": cue("creak",-13,.63)
		"arc59": cue("knock",-6,.82)
		"arc65": cabin.crew.gary.gaze = cabin.arms[0]
		"arc66","arc97","arc107":
			cast.gary.gaze = focus[Voice.lines[line].who]
			cast[Voice.lines[line].who].gaze = focus.gary
		"arc74": cue("strain",-8,.62)
		"arc88": cue("click_on",-7)
		"arc101": cue("purr",-8,.73)
		"arc102": cue("knock",-3,.71)
	if section=="launch" and shot==insert:
		cabin.hide()
		field.show()
		orbit.surface(true)
		cue("ignition",-6)
	if section=="fold" and line=="": cue("power_up",-6)

func _process(dt: float) -> void:
	super(dt)
	if done: return
	var t := elapsed/maxf(.1,duration)
	if section=="crash" and shot>=insert:
		var f := minf(1.,(shot-insert+t)*.5)
		field.impact(f)
		if f<.5: cam.look_at(field.disc.global_position)
		if f>.765 and f<1.:
			if not _hit:
				_hit = true
				cue("crash",-3,.78)
				Controls.buzz(123,.85)
			cam.position.y += sin(t*124.)*(1.-f)*.5*float(Game.settings.sway)
	elif section in ["launch","land"] and shot==insert:
		var rise := pow(t if section=="launch" else 1.-t,2.7)
		field.disc.position = Field.CENTER+Vector3(4,38,-21)*rise
		field.disc.power(minf(1.,rise*14.))
		field.disc.rotation.y = rise*1.54
		field.hatch.visible = rise<.005
		field.plume(t*5.3,1.-rise)
		cam.look_at(field.disc.global_position)
		if section=="land" and t>.86 and not _hit:
			_hit = true
			cue("land_metal",-6,.67)
	if line=="arc48" or line=="arc98":
		var frac := smoothstep(.26,.71,t)
		var reach := smoothstep(.01,.21,t)*(1.-smoothstep(.79,.98,t))
		cabin.lever(1 if line=="arc48" else 0,frac,reach)
		if not _hit and frac>.72:
			_hit = true
			cue("lever",-2)
	if line=="arc49" or line=="arc60" or (section=="fold" and line==""):
		orbit.transit(smoothstep(.09,.84,t))
		cam.rotation.z = (.04+.22*t*t)*sin(t*9.)*float(Game.settings.sway)
	if section=="rise" and shot<2:
		var travel := smoothstep(.0,1.,(shot+t)*.5)
		var p := _from.lerp(Orbit.COPY,travel)
		orbit.twin.position = p
		var world := orbit.sector.to_global(p)
		var away := (Orbit.COPY-Orbit.TIDE).normalized()
		var along := away.cross(Vector3.UP).normalized()
		var delta := away*(57.+14.*t)+along*24.+Vector3.UP*16. if shot==0 else away*28.-along*(37.+t*8.)+Vector3.UP*9.
		var off := orbit.sector.basis*delta
		cam.look_at_from_position(world+off,world)
		orbit.twin.power(1.-travel)
	if section=="tape" and shot==3: cabin.ceiling[1].light_energy = .08+absf(sin(9*t))*.61
