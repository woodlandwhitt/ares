extends "res://scripts/world/reel.gd"
## Reverse angles from the Meridian. The voices stay on Zebra's closed line.
const Hotel := preload("res://scripts/world/night_hotel.gd")
var set_: Hotel
var section: String
var run: Dictionary
var cast: Dictionary
var motor := false

func _ready() -> void:
	channel = "Suit"
	cast = {"zebra":set_.zebra,"gary":set_.pilot,"nibs":set_.guide}
	set_.zebra.visible = true
	set_.pilot.visible = section!="entry"
	set_.guide.visible = section=="entry"
	if section=="entry":
		header = "THE MERIDIAN    /    SERVICE ENTRANCE"
		set_.zebra.position = Vector3(-1.04,0,0.82)
		set_.zebra.rotation.y = 2.1
		set_.guide.gaze = set_.zebra
		set_.zebra.gaze = set_.guide
		shots = [
			[Vector3(3.8,2,-0.5),Vector3(2.9,1.7,0.2),Vector3(-0.4,2,3.1),54,2.6,"inn01",""],
			[Vector3(-1.72,1.12,0.32),Vector3(-1.57,0.86,0.58),Vector3(-2.3,0.61,2.3),32,2,"inn02",""],
			[Vector3(-2.03,1.38,2.5),Vector3(-2,1.5,2.44),Vector3(-1.04,1.59,0.82),34,1.45,"inn03",""],
			[Vector3(0,1.82,-38),Vector3(0,1.82,-40),Vector3(0,1.83,-47.5),56,3.2,"inn04",""],
			[Vector3(-1.68,1.69,2.31),Vector3(-1.6,1.6,2.31),Vector3(-1.04,1.64,0.82),33,2.2,"inn05",""],
			[Vector3(0.6,0.23,-8),Vector3(0.5,0.53,-7),Vector3(0,1.13,-4),43,3.3,"inn06",""],
			[Vector3(4,3.2,-10.3),Vector3(3,2.9,-11),Vector3(0,1,-16),63,3,"inn07",""],
			[Vector3(0.58,0.18,-2),Vector3(0.37,0.16,-2.46),Vector3(0,0.28,-4),37,2.7,"inn08",""]]
	elif section=="room":
		header = "ROOM EIGHT    /    04.10"
		var x: float = Hotel.DOORS[int(run.door)]
		var memory: Array = {"seat":["inn24","inn25"],"tap":["inn47","inn48"]}.get(run.fare,["inn49","inn50"])
		set_.hatch[int(run.door)].position.y = 4.8
		set_.panels[int(run.door)].visible = false
		set_.lamps[int(run.door)].visible = false
		set_.pilot.position = Vector3(x,0,-46.48)
		set_.pilot.rotation.y = PI
		set_.zebra.position = Vector3(x-0.66,0,-44.46)
		set_.zebra.rotation.y = -0.32
		set_.zebra.gaze = set_.pilot
		set_.pilot.gaze = set_.zebra
		set_.pilot.reflector = set_.zebra
		shots = [
			[Vector3(x+1.43,1.17,-44.21),Vector3(x+1.1,1.04,-44.2),Vector3(x-0.22,1.26,-45.68),49,2.6,memory[0],""],
			[Vector3(x-0.4,1.57,-44.87),Vector3(x-0.37,1.49,-45.12),Vector3(x,1.09,-46.48),31,2.8,memory[1],""],
			[Vector3(0.85,1.76,2.53),Vector3(0.32,1.85,2.89),Vector3(0,1.09,3.71),41,3.6,"inn26",""],
			[Vector3(x+1.1,1.04,-44.2),Vector3(x+1,1.02,-44.2),Vector3(x,1.15,-46.48),23,1.3,"inn27",""],
			[Vector3(x-0.47,1.23,-46),Vector3(x-0.48,1.4,-45.84),Vector3(x-0.66,1.64,-44.46),29,2.65,"inn28",""],
			[Vector3(1.4,1.9,-20.5),Vector3(1.4,1.5,-21.5),Vector3(0,1.7,-30),39,3.25,"inn29",""],
			[Vector3(5.5,0.3,-36),Vector3(5.5,0.27,-37.8),Vector3(5.5,0.3,-44.8),38,2.1,"inn30",""],
			[Vector3(x-0.87,1.21,-45.15),Vector3(x-0.64,1.12,-45.29),Vector3(x,1.07,-46.48),30,1.4,"inn31",""]]
	else:
		header = "RECEPTION    /    LATE CHECKOUT"
		set_.zebra.position = Vector3(-0.75,0,2.2)
		set_.zebra.rotation.y = -1.88
		set_.pilot.position = Vector3(1.14,0,2.45)
		set_.pilot.rotation.y = 1.43
		set_.zebra.gaze = set_.pilot
		set_.pilot.gaze = set_.zebra
		var action: String = {"key":"inn35","stay":"inn36","bill":"inn37"}[run.answer]
		shots = [[Vector3(1.18,2.8,-2.1),Vector3(0,2.34,-2),Vector3(0,1.78,3.1),54,3.5,action,""]]
		if run.answer=="bill":
			shots.append([Vector3(0,1.38,2.38),Vector3(0.35,1.23,2.74),Vector3(0.84,1.17,3.55),39,2.4,"inn38",""])
		var banter := ["inn45","inn46","inn41","inn42"] if run.first else ["inn39","inn40","inn51","inn52"]
		shots.append_array([
			[Vector3(-0.1,1.44,1.55),Vector3(-0.03,1.3,1.56),Vector3(1.14,1.05,2.45),39,1.6,banter[0],""],
			[Vector3(0.65,1.41,1.7),Vector3(0.61,1.42,1.8),Vector3(-0.75,1.6,2.2),38,1.9,banter[1],""],
			[Vector3(-0.33,1.65,1.98),Vector3(-0.24,1.56,2),Vector3(1.14,1.06,2.45),30,2.5,banter[2],""],
			[Vector3(0.6,1.33,1.8),Vector3(0.48,1.37,1.79),Vector3(-0.75,1.6,2.2),35,3.2,banter[3],""],
			[Vector3(-0.4,1.64,2.76),Vector3(0,1.7,3.16),Vector3(0,1.09,3.73),39,3.5,"inn43",""],
			[Vector3(-0.32,1.36,3.02),Vector3(-0.1,1.39,3.24),Vector3(0.1,1.35,2.2),55,3.1,"inn44",""]])
	roll()

func cut() -> void:
	for c: CrewBody in cast.values():
		c.stop_speaking()
		c.play("Idle")
	if line=="":
		return
	var who: String = Voice.lines[line].who
	if cast.has(who):
		var speaker: CrewBody = cast[who]
		speaker.play("Idle_Talking",0.8)
		speaker.say(line)
	match line:
		"inn02": cue("knock",-4,0.7)
		"inn06": cue("listen",-6,0.77)
		"inn08": cue("creak",-8,0.75)
		"inn24","inn47","inn49": cue("hatch",-6,0.74)
		"inn26": cue("page_0",-6)
		"inn28": cue("heart",-4,0.79)
		"inn29":
			set_.emergency = true
			cue("alarm",-13)
		"inn35":
			cue("power_down",-5)
			set_.clock.text = "CLOSED"
		"inn36":
			cue("page_1",-5)
			set_.clock.text = "08   /   ZEBRA"
		"inn37":
			cue("printer",-5)
			set_.clock.text = "REVERSE CHARGES"
		"inn38": cue("switch",-9)
		"inn43":
			motor = true
			cue("clock_ring",-11,0.8)
			for c: CrewBody in [set_.pilot,set_.zebra]:
				c.gaze = Hotel.DESK
		"inn44": cue("page_1",-5)

func _process(dt: float) -> void:
	super(dt)
	if motor and not done:
		set_.bell.rotation.z = sin(elapsed*43.0)*0.14
