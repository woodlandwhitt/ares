extends "res://scripts/world/reel.gd"
## The phone call, the interview through the glass and the first time
## Buttons admits what he hears at night. Keep the actors in the live set.
const Exchange := preload("res://scripts/world/exchange.gd")
var hall: Exchange
var section := ""
var run: Dictionary
var cast: Dictionary
var _home := Vector3(1.22,0,1.69)

func _place(k: String, at: Vector3, yaw: float) -> void:
	var actor: CrewBody = cast[k]
	actor.position = at
	actor.rotation.y = yaw
	actor.reset_physics_interpolation()
	actor.aims.clear()
	actor.gaze = null
	actor.show()
	actor.play("Idle")

func _shot(id: String, from: Vector3, focus: Vector3, angle: float, secs := .0) -> void:
	shots.append([from,from.lerp(focus,.075),focus,angle,secs,id,""])

func _face(k: String, id: String, offset: Vector3, angle := 41., seconds := 0.) -> void:
	var actor: CrewBody = cast[k]
	var h: float = {"zebra":1.56,"buttons":.87,"nibs":.56}[k]
	var at := actor.position+Vector3.UP*h
	_shot(id,at+offset,at,angle,seconds)

func _book(id: String) -> void:
	_shot(id,Vector3(.35,1.47,2.29),Exchange.BOOK,38.,.95)

func _glass() -> void:
	_place("buttons",Vector3(2.28,0,Exchange.KEYS.z+.03),-PI*.5)
	_place("nibs",Vector3(4.41,Exchange.STOOL,Exchange.KEYS.z),PI*.5)
	hall.nibs.reflector = hall.buttons
	hall.buttons.reflector = hall.nibs

func _ready() -> void:
	cam.near = .034
	cast = {"nibs":hall.nibs,"buttons":hall.buttons,"zebra":hall.zebra}
	var left := Vector3(-.84,.108,.39)
	var right := Vector3(.88,.07,-.23)
	match section:
		"entry":
			header = "THE MERIDIAN    /    LOWER EXCHANGE"
			_place("buttons",Vector3(.9,0,2.25),1.45)
			_place("zebra",Vector3(-1.55,0,2.8),-1.28)
			hall.buttons.reflector = hall.zebra
			_book("bell01")
			_face("buttons","bell02",Vector3(-.92,.17,-.43))
			_face("zebra","bell03",Vector3(1.04,-.14,-.49))
			_face("buttons","bell04",Vector3(-.81,.045,.31))
			_face("zebra",{"key":"bell05","stay":"bell06","bill":"bell07"}[run.old],Vector3(1.21,-.14,.23))
			_shot("bell08",Vector3(-1,1.32,-3),Vector3(2.34,.81,-45),45.)
			_face("buttons","bell09",Vector3(-.78,.066,-.48))
			_face("nibs","bell10",Vector3(-.73,.038,.29))
			_face("zebra","bell11",Vector3(.87,-.09,-.51),46.)
			_face("buttons","bell12",Vector3(-.82,.045,-.17),38.)
		"signal":
			header = "LINE 08    /    TWO CALLERS"
			_glass()
			hall.copy.show()
			hall.copy.position = Vector3(2.9,0,Exchange.KEYS.z-1.53)
			hall.copy.rotation.y = -PI*.52
			_shot("bell19",Vector3(4.98,1.12,-50.63),Vector3(2.78,.84,-52.33),51.)
			_face("buttons","bell20",right)
		"mum":
			header = "LINE 08    /    PRIVATE"
			_glass()
			_face("nibs","bell21",left)
			_face("buttons","bell22",right,43.)
			_face("nibs","bell24",Vector3(-.85,.053,-.36),36.)
			_face("buttons","bell25",Vector3(.84,.04,.31),38.)
			_face("nibs","bell26",Vector3(-.72,.015,.19),34.)
			_shot("",Vector3(1.59,1.41,-53.12),Vector3(3.38,.78,-51.6),42.,1.28)
			_face("buttons","bell27",right,43.)
			_face("nibs","bell28",left,36.,1.4)
			_face("buttons","bell29",Vector3(.84,-.02,.22))
			_face("nibs","bell30",Vector3(-.76,.06,-.33))
		"hand":
			header = "CABLE WALK    /    MIDPOINT"
			_place("buttons",Vector3(2.64,0,-25.4),-.81)
			_place("nibs",Vector3(4.57,0,-26.41),1.57)
			hall.palm.show()
			hall.countdown(0.)
			_face("nibs","bell37",Vector3(-.75,.065,-.38))
			_face("buttons","bell38",Vector3(.54,.08,-.69),44.)
			_shot("bell39",Vector3(2.04,1.28,-26.35),hall.palm.position+Vector3.UP*.064,42.)
			_shot("",Vector3(2.43,1.12,-26.3),hall.palm.position+Vector3.UP*.05,43.,1.82)
		"home","out":
			header = "THE LIFT    /    ROOM FOR TWO"
			_place("buttons",Vector3(-.39,0,1.64),-1.6)
			_place("nibs",_home,1.59)
			hall.nibs.reflector = hall.buttons
			hall.buttons.reflector = hall.nibs
			if section=="home":
				_shot("",Vector3(2.26,1.02,-1.47),Vector3(2.74,.68,1.7),49.,2.64)
				_face("nibs","bell40",left,35.)
				_face("buttons","bell41",right,39.,1.46)
				_face("nibs","bell42",Vector3(-.78,.024,-.23),35.)
				_face("buttons","bell43",Vector3(.83,-.034,.31))
				_shot("",Vector3(.45,.64,-.57),Vector3(.37,.58,1.65),45.,1.7)
				_book("bell44")
			else:
				match run.answer:
					"erase": _face("buttons","bell45",right)
					"keep":
						_face("nibs","bell46",left,36.)
						_face("buttons","bell47",right)
					"send": _face("buttons","bell48",right)
				_face("nibs","bell49",Vector3(-.72,.085,-.34),35.)
				_face("buttons","bell50",Vector3(.88,.097,-.36))
				_face("nibs","bell51",left,37.)
				_face("buttons","bell52",right)
				_book("bell56")
	roll()

func cut() -> void:
	for actor: CrewBody in cast.values():
		actor.stop_speaking()
		actor.play("Idle")
	if line!="" and cast.has(Voice.lines[line].who):
		var a: CrewBody = cast[Voice.lines[line].who]
		a.gaze = shots[shot][0]
		a.play("Idle_Talking",.85)
		a.say(line)
	match line:
		"bell01","bell44","bell56":
			hall.line_light.material_override = hall.coat(RED)
			cue("click_on",-8)
		"bell02":
			hall.buttons.droop = .32
			hall.line_light.material_override = hall.coat(AMBER)
		"bell08":
			hall.buttons.droop = -.42
			cue("knock",-4,.72)
		"bell19":
			hall.nibs.gaze = hall.copy
			cue("knock",-3,.9)
		"bell20","bell38":
			hall.buttons.aims.r = [Vector3(.53,-.11,-.89),Vector3(.15,.87,-.32),1.]
		"bell26": hall.nibs.gaze = Exchange.KEYS
		"bell29": hall.buttons.droop = -.26
		"bell39": cue("creak",-6,.72)
		"bell40":
			hall.nibs.position = _home
			hall.lift_door.position.y = 0
		"bell43": hall.buttons.droop = .21
		"bell49": hall.nibs.gaze = Exchange.BOOK
		"":
			if section=="home" and shot==0:
				hall.nibs.position.x = 4.47
				hall.nibs.play("Jog_Fwd")
				hall.buttons.gaze = hall.nibs
				cue("hatch",-7,.78)
			elif section=="hand": cue("heart",-5,.7)
			elif section=="home":
				hall.buttons.gaze = hall.nibs
				hall.nibs.gaze = hall.buttons
				cue("breath",-8,.85)

func _process(dt: float) -> void:
	super(dt)
	if done:
		return
	if section=="home" and shot==0:
		hall.lift_door.position.y = 3.*(smoothstep(.0,.53,elapsed)-smoothstep(1.94,2.62,elapsed))
		hall.nibs.position.x = lerpf(4.47,_home.x,clampf((elapsed-.36)/1.98,0,1))
	elif section=="hand" and shot>=2:
		var t := .6*elapsed/duration if shot==2 else .6+.4*elapsed/duration
		hall.countdown(t)
