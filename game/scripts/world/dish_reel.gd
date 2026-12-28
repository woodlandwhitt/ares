extends "res://scripts/world/reel.gd"
## Shoot on the playable set. Kepler only has an exterior body while the camera is out.
const DishArray := preload("res://scripts/world/dish_array.gd")
var set_: DishArray
var section := "out"
var trip: Dictionary
var visitor: HostBody
var tapped := false

func _ready() -> void:
	channel = "Suit"
	set_.kepler.visible = section!="listen"
	if section=="out":
		header = "FAR SIDE    /    PRIVATE SUIT LOOP"
		var first := {"stay":"Buttons slept till lunch. I watched. That's a thing I can do for him.",
			"call":"I checked the roll again. Whoever asked about the kettle isn't on it.",
			"ask":"I heard that chair too. It scraped twice. Like someone getting up."}
		shots = [
			[Vector3(-6,5.5,4),Vector3(-5,4.7,3.6),Vector3(0,1.8,0),44,4.7,"","NIBS    /    "+first[trip.old]],
			[Vector3(-1.4,1.4,0.72),Vector3(-1.13,1.82,0.86),Vector3(0.58,3.16,-0.86),35,3.5,"ba38",""],
			[Vector3(0.1,1.6,-0.52),Vector3(-0.1,1.35,-0.35),Vector3(-1.38,0.6,1),35,1.7,"ba39",""],
			[Vector3(-2.4,2.67,1.9),Vector3(-2.4,2.67,1.9),Vector3(0.58,3.22,-0.86),26,2.0,"ba40",""],
			[Vector3(-0.88,3.94,3.65),Vector3(0.04,4.46,2.87),Vector3(0,14,-79),49,4.1,"","NIBS    /    Marvellous. The dish turned in its sleep. It’s listening to our bunks."],
			[Vector3(1.96,1.83,1.81),Vector3(1.52,1.74,1.95),Vector3(0,1.85,0),59,4.4,"","KEPLER    /    Then I’ll turn it round. Nibs? If I say I’m fine, ask me what colour tomorrow is."]]
	elif section=="listen":
		header = "FAR SIDE    /    RAW FEED    •    TRANSMITTER OFF"
		shots = [
			[Vector3(30,17,-45),Vector3(22,18,-46),Vector3(0,30,-117),63,4.1,"","KEPLER    /    I used to tell the telescope what I could see. Silly. I know."],
			[Vector3(2,3.3,-71),Vector3(1.8,3.14,-71.6),Vector3(0,2.1,-74.4),38,3.5,"","NIBS    /    Did you ever let it get a word in?"],
			[Vector3(-23,32,-50),Vector3(-20,29,-49),Vector3(0,29,-117),57,4.2,"","KEPLER    /    There’s a little light on a porch. Somebody’s left it on for…"],
			[Vector3(0,2.18,-72.4),Vector3(0,2.21,-72.8),Vector3(0,2.15,-74.4),40,3.1,"kid17",""],
			[Vector3(-0.5,3,-72),Vector3(-1.4,3,-72),Vector3(0,2.8,-40),44,4.2,"","NIBS    /    It’s trying to say that back. Listen. It hasn’t got her voice yet."],
			[Vector3(-1.4,3,-72),Vector3(-1.4,3,-72),Vector3(0,2.8,-40),33,4.2,"x11",""]]
	else:
		header = "FAR SIDE    /    AIRLOCK 07"
		var reply := {"dark":"You turned off the porch light. How did you find me?",
			"open":"I heard you describing every star. Twice. You ran out, didn’t you?",
			"wire":"The private line worked. It didn’t hear a word. I did."}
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
			[Vector3(0.36,1.63,-0.35),Vector3(0.0,1.4,-0.3),Vector3(-1.38,0.64,1),32,2.7,"","NIBS    /    What colour’s tomorrow?"],
			[Vector3(-1.3,2,1.56),Vector3(-1.11,2.27,1.36),Vector3(0.58,3.2,-0.86),29,2.6,"","KEPLER    /    I don’t know. I was scared to look."],
			[Vector3(2.1,1.92,2.8),Vector3(2.2,1.97,2.9),Vector3(0,1.58,0),56,4.5,"","NIBS    /    Oh, thank goodness. It’s you. "+reply[trip.answer]],
			[Vector3(-3,1.44,2.85),Vector3(-2.8,1.45,3.1),Vector3(0,1.68,-4.05),26,3.7,"","KEPLER’S VOICE   /   I’m okay.    [ Two knocks. This time it waits. ]"],
			[Vector3(-2.8,1.45,3.1),Vector3(-2.82,1.49,3.12),Vector3(0,1.68,-4.05),19,3.8,"","ZEBRA    /    Nobody open that door. I want to know who taught it manners."]]
	set_.kepler.gaze = set_.nibs
	set_.nibs.gaze = set_.kepler.position+Vector3.UP*3.4
	roll()

func cut() -> void:
	if section=="listen":
		if shot==3:
			caption = "UNKNOWN    /    Give him a minute." if Game.settings.subtitles else ""
			Sfx.ui("static",-13)
		if shot==4:
			Sfx.ui("feedback",-16,0.62)
		return
	if shot>=3 and section=="in":
		if shot==3:
			Radio.say("x9",Vector3(0,1.8,-3.41),{"copy":true,"tape":false})
			for actor: CrewBody in [set_.kepler,set_.nibs]:
				actor.play("Idle")
				actor.gaze = visitor.position+Vector3.UP*1.75
		return
	var nibs_turn: bool = caption.begins_with("NIBS") or (line!="" and Voice.lines[line].who=="nibs")
	var speaker := set_.nibs if nibs_turn else set_.kepler
	var other := set_.kepler if speaker==set_.nibs else set_.nibs
	speaker.play("Idle_Talking",0.81)
	other.play("Idle")
	if line!="":
		speaker.say(line)
	elif caption.contains("/"):
		speaker.mime(caption.get_slice("/",1).strip_edges(),duration,"afraid" if section=="in" else "patient")
	if section=="out" and shot==4:
		Sfx.ui("rumble",-8,0.72)
		set_.kepler.gaze = Vector3(0,30,-117)

func _process(dt: float) -> void:
	super(dt)
	if section=="in" and shot==3:
		# The glove can only move while the borrowed voice is on air.
		if Radio.busy():
			visitor.glow = 0.84
			visitor.reach_out()
			if elapsed>0.42 and not tapped:
				tapped = true
				Sfx.ui("knock",-2,0.86)
		else:
			visitor.glow = 0.0
			visitor.freeze()

func finish() -> void:
	if section=="in" and Radio.busy():
		Radio.cut()
		Voice.shush("x9")
	super()
