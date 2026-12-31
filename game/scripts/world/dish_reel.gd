extends "res://scripts/world/reel.gd"
## Shoot on the playable set. Kepler only has an exterior body while the camera is out.
const DishArray := preload("res://scripts/world/dish_array.gd")
var set_: DishArray
var section := "out"
var trip: Dictionary
var visitor: HostBody
var knocks := 0

func _ready() -> void:
	channel = "Suit"
	set_.kepler.visible = section!="listen"
	if section=="out":
		header = "FAR SIDE    /    PRIVATE SUIT LOOP"
		var first := {"stay":"far01","call":"far02","ask":"far03"}
		shots = [
			[Vector3(-6,5.5,4),Vector3(-5,4.7,3.6),Vector3(0,1.8,0),44,4.7,first[trip.old],""],
			[Vector3(-1.4,1.4,0.72),Vector3(-1.13,1.82,0.86),Vector3(0.58,3.16,-0.86),35,3.5,"ba38",""],
			[Vector3(0.1,1.6,-0.52),Vector3(-0.1,1.35,-0.35),Vector3(-1.38,0.6,1),35,1.7,"ba39",""],
			[Vector3(-2.4,2.67,1.9),Vector3(-2.4,2.67,1.9),Vector3(0.58,3.22,-0.86),26,2.0,"ba40",""],
			[Vector3(-0.88,3.94,3.65),Vector3(0.04,4.46,2.87),Vector3(0,14,-79),49,4.1,"far04",""],
			[Vector3(1.96,1.83,1.81),Vector3(1.52,1.74,1.95),Vector3(0,1.85,0),59,4.4,"far05",""]]
	elif section=="listen":
		header = "FAR SIDE    /    RAW FEED    •    TRANSMITTER OFF"
		shots = [
			[Vector3(30,17,-45),Vector3(22,18,-46),Vector3(0,30,-117),63,4.1,"far08",""],
			[Vector3(2,3.3,-71),Vector3(1.8,3.14,-71.6),Vector3(0,2.1,-74.4),38,3.5,"far09",""],
			[Vector3(-23,32,-50),Vector3(-20,29,-49),Vector3(0,29,-117),57,4.2,"far10",""],
			[Vector3(0,2.18,-72.4),Vector3(0,2.21,-72.8),Vector3(0,2.15,-74.4),40,3.1,"kid17",""],
			[Vector3(-0.5,3,-72),Vector3(-1.4,3,-72),Vector3(0,2.8,-40),44,4.2,"far11",""],
			[Vector3(-1.4,3,-72),Vector3(-1.4,3,-72),Vector3(0,2.8,-40),33,4.2,"x11",""]]
	else:
		header = "FAR SIDE    /    AIRLOCK 07"
		var reply := {"dark":"far20","open":"far21","wire":"far22"}
		# The bridge-side shutter closed behind Kepler. The glove is just
		# outside the pane and the inner door behind the two friends stays shut.
		for x in [-3.1,3.1]:
			piece(Vector3(x,2.6,-3.45),Vector3(0.3,5.2,0.43),HULL)
			piece(Vector3(x,2.6,-3.21),Vector3(0.08,4.9,0.06),RED)
		for y in [0.21,5.0]:
			piece(Vector3(0,y,-3.45),Vector3(6.1,0.42,0.46),STEEL)
		batch(self)
		var window := dynamic(self,Vector3(0,2.6,-3.45),Vector3(6.05,4.46,0.05),ICE)
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color(0.42,0.69,0.75,0.115)
		glass.roughness = 0.13
		window.material_override = glass
		visitor = HostBody.new()
		add_child(visitor)
		visitor.position = Vector3(0,0,-4.05)
		visitor.rotation.y = PI
		visitor.at_glass = true
		shots = [
			[Vector3(0.02,1.12,-0.32),Vector3(-0.28,1.0,-0.1),Vector3(-1.38,0.74,1),34,2.7,"far18",""],
			[Vector3(-1.3,2,1.56),Vector3(-1.11,2.27,1.36),Vector3(0.58,3.2,-0.86),29,2.6,"far19",""],
			[Vector3(2.7,0.85,3.1),Vector3(3.0,0.95,3.0),Vector3(-0.35,1.95,-0.1),62,4.5,reply[trip.answer],""],
			[Vector3(-3,1.44,2.85),Vector3(-2.8,1.45,3.1),Vector3(0,1.68,-4.05),26,3.7,"","KEPLER’S VOICE   /   I’m okay.    [ Two knocks. This time it waits. ]"],
			[Vector3(-2.8,1.45,3.1),Vector3(-2.82,1.49,3.12),Vector3(0,1.68,-4.05),19,3.8,"far23",""]]
	set_.kepler.gaze = set_.nibs
	set_.nibs.gaze = set_.kepler.position+Vector3.UP*3.4
	roll()

func cut() -> void:
	if section=="listen":
		if shot==3:
			caption = "UNKNOWN    /    Give him a minute." if Game.settings.subtitles else ""
			cue("static",-13)
		if shot==4:
			cue("feedback",-16,0.62)
		return
	if shot>=3 and section=="in":
		if shot==3:
			Radio.say("x9",Vector3(0,1.8,-3.41),{"copy":true,"tape":false})
			for actor: CrewBody in [set_.kepler,set_.nibs]:
				actor.play("Idle")
				actor.gaze = visitor.position+Vector3.UP*1.75
		return
	var nibs_turn: bool = Voice.lines[line].who=="nibs"
	var speaker := set_.nibs if nibs_turn else set_.kepler
	var other := set_.kepler if speaker==set_.nibs else set_.nibs
	speaker.play("Idle_Talking",0.81)
	other.play("Idle")
	speaker.say(line)
	if section=="out" and shot==4:
		cue("rumble",-15,0.72)
		set_.kepler.gaze = Vector3(0,30,-117)

func _process(dt: float) -> void:
	super(dt)
	if section=="in" and shot==3:
		# The glove can only move while the borrowed voice is on air.
		if Radio.busy():
			visitor.glow = 0.84
			visitor.reach_out()
			# Two taps inside the 0.73 s borrowed phrase, then absolute stillness.
			if knocks==0 and elapsed>=0.25:
				cue("knock",-6,0.92)
				knocks = 1
			if knocks==1 and elapsed>=0.55:
				cue("knock",-5,0.81)
				knocks = 2
		else:
			visitor.glow = 0.0
			visitor.freeze()

func finish() -> void:
	if section=="in" and Radio.busy():
		Radio.cut()
		Voice.shush("x9")
	super()
