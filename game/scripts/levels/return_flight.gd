extends Level
## One flight model and four independent chapter journals. Checkpoints use
## safe positions in the sector, so reloading never depends on the camera.
const Jobs := preload("res://scripts/levels/tide_jobs.gd")
const Pilot := preload("res://scripts/levels/ocean_pilot.gd")
const Shore := preload("res://scripts/world/littoral.gd")
const Field := preload("res://scripts/world/impact_field.gd")
const Vessel := preload("res://scripts/world/return_cabin.gd")
const Orbit := preload("res://scripts/world/return_orbit.gd")
const Canister := preload("res://scripts/world/drift_recorder.gd")
const Drive := preload("res://scripts/levels/orbit_drive.gd")
const Console := preload("res://scripts/ui/return_panel.gd")
const Film := preload("res://scripts/world/return_reel.gd")
const Desk := preload("res://scripts/world/return_desk.gd")
const Pursuit := preload("res://scripts/levels/pursuit.gd")
const Glide := preload("res://scripts/levels/glide.gd")
const Guests := preload("res://scripts/world/guests.gd")
const KEYS := ["sender","coast","double","homeward"]
const TASKS := {
	"field":"Salvage the pump, cell and lens","board":"Climb into the wreck",
	"cool":"Set coolant pressure","bus":"Restore the drive circuit","lens":"Collimate the sight",
	"seat":"Take the pilot seat","beacon":"Scan two beacons in Mars orbit",
	"warp":"Trace the distress call","nine":"Answer the knocks in reverse",
	"out":"Leave the ninth dimension","fall":"Brake above the ocean",
	"listen":"Trace the three coastal signals","roam":"Explore the quiet side",
	"pier":"Answer the night phone","depart":"Return to your ship","dock":"Match the other ship",
	"book":"Recover page forty","box":"Find the flight recorder",
	"escape":"Bring the recorder back","run":"Lose the other ship",
	"fork":"Identify the real return","mars":"Bring her down at the lift",
	"free":"Explore the flight sectors"}
const CACHE := ["Coolant pump","Power cell","Stellar lens"]
const SITE := Vector3(0,-160,0)
const END := ["RETURN TO SENDER","THE QUIET SIDE","THE SHIP NEXT DOOR","HOME BY EAR"]
const GROUND := ["field","board"]
const SERVICE := ["cool","bus","lens","seat"]
const VISIT := ["book","box","escape"]
const STEP := ["field","listen","book","run"]
const EARTH := Vector3(-590,193,-2950)
const HOME := Vector3(754,-194,-3010)
const NOTES := [
	"The Meridian played our warning nineteen minutes before we made it. The ship left seven places for us.",
	"The hotel called us by name. The ship that rose from the sea had a place for every one of us.",
	"Page forty was back in the binder. Okafor knew what the recording could never copy.",
	"The lift was still waiting. Earth has two receipts for seven passengers."]
@export var leg := 0
@export var practice := false
var stage := ""
var mode := "film"
var book: Dictionary
var run: Dictionary
var shore: Shore
var ocean := Pilot.new()
var tides: Jobs
var settling := false
var _air_save := 0.
var ports: Array[Shore] = []
var _locks := 0
var _wrong := 0.
var field: Field
var cabin := Vessel.new()
var orbit := Orbit.new()
var drive := Drive.new()
var panel := Console.new()
var film
var targets: Dictionary = {}
var visitors: Array[Host] = []
var snags: Array[Vector3] = []
var _refresh := .0
var _cool := .0
var _call := .0
var _grace := .0
var _siren := 0
var _clock := .0
var _limit := .0
var _knock := -1
var _cue := .0
var _side := 0
var _stable := .0
var _turn := -1
var _sound: AudioStreamPlayer
var _ending := false
var _signal := false
var _district := 0
var _cans: Array[Canister] = []
var _can: Canister
var _captured: Array = []
var _scan := 0.
var _channel := 0
var _echo_player: AudioStreamPlayer
var _held_for := .0
var _received := 0
var _late := 0
var _mistakes := 0
var _aboard := false
var pursuit := Pursuit.new()
var glide := Glide.new()
var guests: Guests

func _new_trip() -> Dictionary:
	var wake: Dictionary = Game.progress.get("wake",{})
	var first := int(wake.get("first",randi()%3))
	var order: Array = wake.get("call",[]).duplicate()
	if order.size()<3:
		var rest := [0,1,2]
		rest.erase(first)
		rest.shuffle()
		order = [first]+rest
	var seed_ := randi_range(0,9999999)
	if seed_%2==int(book.get("seed",-1))%2: seed_ += 1
	return {"step":"free" if practice else STEP[leg],"opened":false,"seed":seed_,
		"old":wake.get("answer","keep"),"order":order,"parts":[],"tapes":[],"evidence":[],
		"time":0.,"rescues":0,"hits":0,"slips":0,"index":0,"pos":[],"hull":100,
		"sound":Game.progress.get("double",{}).get("answer","knock"),"replied":false}

func _ready() -> void:
	chapter = KEYS[leg]
	Game.returning = false
	if not practice:
		Game.progress.walkabout_current = chapter
		book = Game.progress.get_or_add(chapter,{})
	if not book.has("run"): book.run = _new_trip()
	run = book.run
	for k in ["order","parts","tapes"]:
		run[k] = run[k].map(func(i): return int(i))
	for k in ["seed","index","hits","rescues","slips","hull"]: run[k] = int(run[k])
	stage = run.step
	# Migrate small-globe checkpoints by surface normal, preserving port progress.
	if not run.get("large_globe",false):
		if stage in ["listen","dock"] and run.pos.size()==3:
			var old := Vector3(run.pos[0],run.pos[1],run.pos[2])-Vector3(0,0,-1830)
			var n := old.normalized()
			if n.distance_to(Vector3(-120,50,780).normalized())<.08: n = Pilot.normal(0)
			var at := Orbit.COPY+Vector3.RIGHT*520. if stage=="dock" else Orbit.TIDE+n*(Pilot.R+maxf(65.,old.length()-695.))
			run.pos = [at.x,at.y,at.z]
		run.large_globe = true
	# A saved approach from the old descent starts above the same coast.
	if stage=="descent":
		stage = "listen"
		run.pos = [Orbit.ENTRY.x,Orbit.ENTRY.y,Orbit.ENTRY.z]
	run.site = clampi(int(run.get("site",0)),0,2)
	run.poles = run.get("poles",[])
	run.sites = run.get("sites",[0] if stage=="depart" else ([0,1,2] if stage=="dock" else [])).map(func(i): return int(i))
	run.raised = clampi(int(run.get("raised",0)),0,2)
	ocean.nav = clampi(int(run.get("nav",0)),0,Pilot.PIN)
	if run.has("pin"): ocean.pin = Jobs.Walk.read(run.pin)
	# Old saves may be halfway around the planet or on a retired ring.
	if stage in ["listen","run"] and not run.has("approach"):
		run.index = 0
		run.pos = []
	run.approach = true
	base("ares")
	player.speed_scale = 1.15
	player.cam.far = 1200
	hud.claims = {}
	hud.touch.buttons.land = ["LAND",Vector2(.92,.313),43.,false]
	panel.level = self
	hud.add_child(panel)
	# Let the board receive taps before the stick, with controls drawn on top.
	hud.draw_.z_index = 1
	hud.touch.z_index = 2
	add_child(cabin)
	cabin.build()
	add_child(orbit)
	orbit.build(cabin.pilot.position)
	if practice or leg==1: _build_ports()
	if not practice and (leg==0 or leg==3):
		field = Field.new()
		add_child(field)
		field.position = SITE
		field.build(run.seed)
		field.impact(1.)
		field.hide()
	if practice: _salvage()
	if not practice and leg==0: _field_set()
	if leg==2: _mirror_set()
	else:
		targets.helm = Thing.put(cabin,Vessel.FLIGHT,"Take the helm",_buckle,2.55)
		targets.patch = Thing.put(cabin,Vessel.STATIONS[0],"Repressurise the hull",_patch,2.68)
		targets.helm.on = false
		targets.patch.on = false
	_hold("film")
	_checkpoint(stage)
	_reset()
	Game.fade(0,.5)
	if not run.opened and not practice:
		await hud.chapter_title(chapter,3.1)
		match leg:
			0:
				field.impact(0.)
				await _movie("crash")
				field.impact(1.)
				chat(["arc13","arc14"])
			1:
				orbit.update_view(drive.pos,drive.attitude,0.)
				await _movie("night")
			2: await _movie("egg")
			3:
				await _movie("fold")
				cabin.arms[0].rotation.x = .72
		run.opened = true
		_save()
	_resume()

func _save() -> void:
	if not practice: Game.save()

func _checkpoint(next: String, index := 0, keep := false) -> void:
	if next!=stage:
		run.index = index
		if not keep: run.pos = []
		stage = next
	elif keep:
		run.index = index
	if keep:
		run.pos = [drive.pos.x,drive.pos.y,drive.pos.z]
		run.hull = drive.hull
	run.step = stage
	run.task = TASKS[stage]
	if stage=="pier": run.task = _ground_task()
	if stage=="listen":
		run.nav = ocean.nav
		run.task = "Fly to "+Pilot.NAMES[ocean.nav]
	_save()
	_refresh = 0.
	_stable = 0.

func _field_set() -> void:
	for i in 5:
		var at: Vector3 = field.stations[i]
		var label := "Recover "+str(CACHE[i]) if i<3 else "Play the Providence log"
		targets[i] = Thing.put(field,field.to_global(at+Vector3.UP*1.26),label,_recover.bind(i),2.81)
		snags.append(Vector3(at.x,at.z,1.26))
	targets.board = Thing.put(field,field.to_global(Field.HATCH),"Open the boarding hatch",_enter,3.13)
	for i in 3:
		targets[SERVICE[i]] = Thing.put(cabin,Vessel.STATIONS[i],["Prime the pump","Connect the bus","Align the stars"][i],_fix.bind(i),2.52)
	targets.seat = Thing.put(cabin,Vessel.FLIGHT,"Fly the ship",_launch,2.64)
	for i in (4 if int(Game.settings.difficulty)==2 else 3):
		_host(field,i,Rect2(-37,-14,74,53),1.34)

func _mirror_set() -> void:
	targets.book = Thing.put(cabin,Vector3(1.73,1.04,1.15),"Read the missing page",_page,2.36)
	targets.box = Thing.put(cabin,Vessel.BLACK_BOX,"Pull the flight recorder",_recorder,2.49)
	targets.escape = Thing.put(cabin,Vessel.COLLAR,"Cross the cable",_cross,2.51)
	_host(cabin,0,Rect2(-.47,-4.,.94,11.4),.62)
	guests = Guests.new()
	cabin.mirror.add_child(guests)
	guests.build(Vessel.CHAIRS)
	guests.clear()
	if stage=="box": guests.seat(3)
	if stage=="escape": guests.seat(7)

func _host(parent: Node3D,i: int,zone: Rect2,pace: float) -> void:
	var h := Host.new()
	h.id = ["marsh","hale","lindqvist","okafor"][i]
	h.level = self
	h.zone = zone
	h.hears = 118.
	h.awake = false
	h.pace = pace
	parent.add_child(h)
	h.body = HostBody.new()
	h.add_child(h.body)
	visitors.append(h)

func path(a: Vector3,b: Vector3) -> PackedVector3Array:
	return PackedVector3Array([a,b])

func open_at(p: Vector3) -> bool:
	if leg==2: return true
	for v in snags:
		if Vector2(p.x-v.x,p.z-v.y).length()<v.z+.11: return false
	return true

func _hold(next: String) -> void:
	mode = next
	silence()
	Controls.release_all()
	player.free = false
	player.looking = false
	player.seated = true
	player.target = null
	player.velocity = Vector3.ZERO
	hud.choices = []
	hud.choice_rects = []
	hud.note_t = 0.
	hud.point_t = 0.
	hud.list = []
	hud.action = ""
	hud.touch.stick = false
	panel.mode = ""
	panel.queue_redraw()
	for h in visitors: h.awake = false
	if _sound: _sound.volume_db = -70.
	_sync()

func _sync() -> void:
	var helm := mode=="helm"
	var fix := mode=="fix"
	var danger := mode=="walk" and (stage in GROUND or stage in ["box","escape"])
	var b := hud.touch.buttons
	var flying := helm
	b.jump[3] = flying or mode=="walk" or (fix and panel.task==0)
	b.jump[0] = "BRAKE" if flying else ("PUMP" if fix else "JUMP")
	b.radio[3] = flying or danger
	b.radio[0] = "AIM" if flying else "CUT"
	b.ability[3] = helm or danger or fix
	b.ability[0] = "CRUISE" if helm else ("BACK" if fix else ("PA" if leg==0 else "THROW"))
	b.thumb[3] = helm
	b.thumb[0] = "CAM"
	b.kit[0] = "RISE"
	b.kit[3] = false
	b.land[3] = false
	hud.low_prompt = stage=="roam"
	if stage=="roam" and mode=="walk":
		b.radio[3] = true
		b.radio[0] = "SCAN"
		b.ability[3] = true
		b.ability[0] = "PACK"
	if stage in ["pier","depart"] and mode=="walk":
		b.ability[0] = "SWIM"
		b.ability[3] = true
	hud.helmet = mode=="walk" and stage not in ["pier","depart","roam"]
	hud.touch.stick = flying or mode=="walk" or (fix and panel.task==2)
	hud.playing = mode!="film"
	_refresh = 0.

func _movie(which: String) -> void:
	_hold("film")
	player.hide()
	hud.draw_.hide()
	hud.visor.hide()
	cabin.visible = which not in ["land","crash","earth"]
	orbit.ours.hide()
	if which=="earth":
		orbit.outside.hide()
		field.hide()
		film = Desk.new()
	else:
		var reel := Film.new()
		reel.field = field
		reel.cabin = cabin
		reel.orbit = orbit
		reel.section = which
		reel.run = run
		film = reel
	add_child(film)
	await film.finished
	film.queue_free()
	film = null
	if which=="tape": cabin.change(true,false)
	for a: CrewBody in cabin.crew.values():
		a.stop_speaking()
		a.aims.clear()
		a.gaze = null
	orbit.transit(0.)
	hud.subs.clear()
	hud.caps.clear()
	hud.draw_.show()
	hud.visor.show()
	player.show()
	player.cam.current = true
	Controls.release_all()

func pause_now() -> void:
	if stage=="roam" and tides: tides.save()
	if stage=="listen" and mode=="helm": _checkpoint(stage,0,true)
	if film and not get_tree().paused and not over:
		var reel = film
		reel.card.hide()
		super()
		_pause.tree_exited.connect(func():
			if is_instance_valid(reel): reel.card.show())
	else:
		super()

func _reset() -> void:
	_clock = .0
	_grace = 1.9
	_cool = 0.
	_call = 6.1
	_stable = 0.
	_signal = false
	for h in visitors:
		h.hide()
		h.awake = false
	if field: field.visible = stage in GROUND
	if stage in ["pier","depart","roam"]: return
	if stage in GROUND:
		orbit.surface(true)
		cabin.hide()
		player.position = SITE+Field.HOTEL+Vector3.UP*.07
		player.surface = "dust"
		for i in visitors.size():
			var h := visitors[i]
			h.position = [Vector3(-13,0,27),Vector3(12,0,9),Vector3(-10,0,-9),Vector3(18,0,25)][i]
			h.show()
			h.reset_physics_interpolation()
		air_of("air_mars")
	elif stage in SERVICE or stage in VISIT:
		orbit.surface(false)
		orbit.outside.hide()
		cabin.show()
		cabin.change(leg==2,false)
		cabin.set_power(3 if leg==2 else SERVICE.find(stage))
		player.position = Vector3(0,.069,7.27)
		player.surface = "metal"
		if leg==2:
			var h := visitors[0]
			h.position = Vector3(0,.012,6.73)
			h.visible = stage!="book"
			if stage in ["box","escape"]:
				player.position = Vector3(-2.49,.063,-3.57) if stage=="escape" else Vector3(0,.063,-.47)
			h.reset_physics_interpolation()
			cabin.recorder.visible = stage!="escape"
			_limit = [38.,27.,18.][int(Game.settings.difficulty)]+mini(3,int(run.rescues))*3.
		air_of("air_duct" if leg==2 else "air_ship")
	else:
		_start_flight()
		return
	player.velocity = Vector3.ZERO
	player.face(PI if stage=="escape" else 0.,-.058)
	player.reset_physics_interpolation()
	player.cam.current = true
	_update_items()

func _resume() -> void:
	if stage=="roam":
		tides.begin()
		air_of("air_high")
	elif stage in ["pier","depart"]:
		_surface_start()
	elif stage in GROUND or stage in VISIT or stage in SERVICE:
		mode = "walk"
		panel.mode = "escape" if stage=="escape" else ""
		panel.queue_redraw()
		player.free = true
		player.seated = false
		player.looking = true
		player.let_go()
		player.cam.current = true
		for h in visitors: h.awake = h.visible and stage!="book"
		_update_items()
		_sync()
		hint()
	else:
		_helm()

func _update_items() -> void:
	for k in targets:
		if k is int:
			var taken: bool = k in (run.parts if k<3 else run.tapes)
			targets[k].on = stage in GROUND and not taken
			if k<3:
				field.loads[k].visible = not taken
				field.tags[k].material_override = field.coat(Field.JADE if taken else Field.ICE)
			else:
				field.flags[k-3].material_override = field.coat(Field.JADE if taken else Field.AMBER)
		else:
			targets[k].on = k==stage
	if stage in SERVICE: cabin.set_power(SERVICE.find(stage))
	_refresh = 0.
func goal() -> Variant:
	if mode!="walk": return null
	if stage=="roam": return tides.goal()
	if _aboard: return targets.patch if targets.patch.on else targets.helm
	if stage=="pier" and run.site==2 and run.raised<2: return targets["winch"+str(run.raised)]
	if stage!="field": return targets.get(stage)
	var best: Thing
	var d := INF
	for i in 3:
		if not targets[i].on: continue
		var dst := player.position.distance_to(targets[i].global_position)
		if dst<d:
			d = dst
			best = targets[i]
	return best

func hint() -> void:
	var touch := Controls.on_phone()
	if _aboard:
		hud.tell("Use the aft pump to repair the hull. Return to the left seat to fly." if drive.hull<100 else "Take the left seat when you're ready to fly.",4.2)
		return
	var message: String = TASKS[stage]
	match stage:
		"field": message = "Follow the blue lamps. PA draws suits away. CUT kills the call." if touch else "Blue lamps mark parts. F draws suits away. R cuts the call."
		"board": message = "The hatch is open. Two amber radios hold the staff logs."
		"seat": message = "Take the left seat. Gary's in the right one."
		"beacon","free": message = "Left stick to fly. Drag to turn. AIM tracks. BRAKE stops." if touch else "WASD to fly. Mouse to steer. R tracks. Space brakes. T changes view."
		"warp": message = "Brake near the amber transmitter to cut the signal."
		"nine": return
		"run": message = "Get up speed. Keep to the open doors. Brake when it’s right beside you." if run.index else "That ship followed us. Cut thrust before it learns our heading."
		"roam": message = "SCAN for loot. PACK opens jobs, crafting, building and ship return." if touch else "R scans for supplies. F opens your pack."
		"pier": message = _ground_task()
		"depart": message = "Follow the lamps back to the ship. The pilot seat is yours."
		"out": message = "The glass is opening. Fly toward the break in the sky."
		"fall": message = "BRAKE    /    Hold above the water" if touch else "SPACE    /    Brake above the water"
		"listen": message = "Fly through the clouds. AIM and CRUISE track the coast." if touch else "Fly through the clouds. R tracks the coast. F engages cruise."
		"dock": message = "Come to a stop beside the copy. Open the pressure collar."
		"book": message = "Check Zebra's seat. What did the ship put back?"
		"box": message = "The recorder is on the left side of the flight deck."
		"escape": message = "Lure it forward with THROW. Return to the aft collar." if touch else "F to lure it forward. R to cut the tape. Escape aft."
		"fork": message = "Which opening waited for your answer?"
		"mars": message = "One hoop for each of you. Then brake at the lift and hold steady."
	hud.tell(message,5.)

func _recover(i: int) -> void:
	if mode!="walk" or not targets[i].on: return
	if i<3:
		run.parts.append(i)
		chat([["arc17","arc18"],["arc19","arc20"],["arc21"]][i])
		Sfx.ui("pack",-6)
		if run.parts.size()==3:
			_checkpoint("board")
			hint()
	else:
		run.tapes.append(i)
		var id := "arc%02d"%(i+29)
		run.evidence.append(transcript(id))
		chat([id])
		if run.tapes.size()==2: Patches.give("spares")
	_update_items()
	_save()

func _enter() -> void:
	if mode!="walk" or stage!="board": return
	_hold("film")
	_checkpoint("cool")
	_reset()
	await _movie("enter")
	_resume()
	chat(["arc28"])

func _fix(i: int) -> void:
	if mode!="walk" or SERVICE[i]!=stage: return
	_hold("fix")
	panel.open(i,run.seed)
	hud.action = ["LOCK","TURN","SET"][i]
	_sync()
	Sfx.ui("switch",-5)

func _repaired() -> void:
	if _aboard:
		drive.hull = 100
		run.hull = 100
		_save()
		Sfx.ui("power_up",-8)
		_wander(false)
		hud.tell("Hull pressure restored",2.3)
		return
	var done := panel.task
	_checkpoint(SERVICE[done+1])
	_hold("walk")
	_resume()
	if done==0: chat(["arc29"])
	if done==1: chat(["arc30","arc31"])
	if done==2: Sfx.ui("power_up",-7)

func _launch() -> void:
	if mode!="walk" or stage!="seat": return
	cabin.crew.ares.show()
	cabin.belts.ares.show()
	await _movie("launch")
	_checkpoint("beacon")
	_reset()
	_resume()
	chat(["arc39","arc40"])

func _page() -> void:
	if mode!="walk" or stage!="book": return
	run.evidence.append(transcript("arc82"))
	var letter: String = Game.progress.get("coast",{}).get("tide_log",{}).get("post","")
	if letter!="":
		var stamp := "The postmark says Mars, yesterday. Our warning got there before we left." if letter=="send" else "Brass kept the letter. Why is its shadow pressed into page forty?"
		run.evidence.append(stamp)
		_letter(stamp)
	var light: String = Game.progress.get("coast",{}).get("light","")
	if light!="":
		var margin := "In the margin, in your handwriting. “Thanks for leaving the light on.”" if light=="lamp" else "A wet thumbprint. Under it, “I found you in the dark.”"
		run.evidence.append(margin)
		hud.tell(margin,5.)
	var reel: String = Game.progress.get("coast",{}).get("reel","")
	if reel!="":
		var line := "On the back, a little girl has drawn Marsh calling her to supper." if reel=="send" else "A spoon falls out of the binding. Marsh scratched his name into it."
		run.evidence.append(line)
		_page_back(line)
	_checkpoint("box")
	_update_items()
	_sync()
	chat(["arc82","arc83","arc84"])
	_call = 8.
	visitors[0].show()
	visitors[0].awake = true
	Sfx.ui("paper",-5)

func _letter(stamp: String) -> void:
	await wait(10.45)
	if stage=="box" and mode=="walk": hud.tell(stamp,5.)

func _page_back(line: String) -> void:
	await wait(5.15)
	if stage=="box" and mode=="walk": hud.tell(line,5.)

func _recorder() -> void:
	if mode!="walk" or stage!="box": return
	visitors[0].show()
	visitors[0].position = Vector3(0,.012,5.96)
	await _movie("tape")
	mode = "answer"
	player.cam.current = true
	_sync()
	hud.tell("Give it a return signal without coordinates.",5.)
	hud.choose(radio_choices().map(func(o):return o[0]))

func radio_choices() -> Array:
	if mode=="journal": return tides.options
	if mode=="villages":
		var names := []
		for i in 4: names.append([Pilot.NAMES[i+4]+"   /   "+Jobs.Folk.NAMES[i],_course.bind(i+4)])
		names.append(["Back to story ports",_open_chart.bind(false)])
		return names
	if mode=="atlas":
		var choices := []
		for i in 4:
			var title: String = Pilot.NAMES[i]
			if i in run.sites: title += "   /   cleared"
			if i==3 and not practice and run.sites.size()==3: title = "Follow the signal into orbit"
			choices.append([title,_course.bind(i)])
		choices.append(["Settlements and jobs",_open_chart.bind(true)])
		choices.append(["Choose anywhere on globe",_map])
		return choices
	if mode=="salvage":
		return [["Send Marsh’s supper tape home",_reel.bind("send")],["Keep it off the air",_reel.bind("keep")]]
	if mode=="light":
		return [["Leave a light for Okafor",_switch_light.bind("lamp")],["Cut the line",_switch_light.bind("dark")]]
	if mode=="echo":
		return [["1    Port glass",_reply.bind(0)],["2    Windshield",_reply.bind(1)],["3    Starboard glass",_reply.bind(2)]]
	if mode=="sample" and _held_for>=2.74:
		return [["Keep channel A",_compare.bind(0)],["Keep channel B",_compare.bind(1)],["Listen again",_sample]]
	if mode=="answer":
		return [["Record Buttons snoring",_answer.bind("snore")],["Wait for Gary's knock",_answer.bind("knock")]]
	return []

func _answer(which: String) -> void:
	if mode!="answer": return
	run.sound = which
	run.evidence.append(transcript("arc88"))
	run.evidence.append(transcript("arc90" if which=="snore" else "arc92"))
	_received = 0
	_mistakes = 0
	_late = (run.seed+int(which=="knock"))%2
	_sample()

func _sample() -> void:
	_hold("sample")
	panel.mode = "record"
	panel.step = _received
	panel.side = _late
	panel.bar = 0.
	_channel = 0
	_held_for = 0.
	_send_click()
	hud.tell("Okafor said the copy never waits. Keep the channel that answers late.",2.65)

func _compare(which: int) -> void:
	if mode!="sample": return
	if which!=_late:
		_mistakes += 1
		run.slips += 1
		visitors[0].position.z = maxf(-1.42,visitors[0].position.z-2.1)
		_sample()
		Sfx.ui("creak",-5,.61)
		hud.tell("That answer started with us. Listen for a gap.",2.55)
		return
	_received += 1
	if _received==1:
		_late = int((run.seed%7)>2)
		_sample()
		return
	_hold("walk")
	_checkpoint("escape")
	_reset()
	visitors[0].position.z -= minf(4.2,_mistakes*2.1)
	_return_sound()
	_resume()
	_call = 3.51
	chat(["arc93"])

func _send_click() -> void:
	Sfx.ui("click_on",-6,1.,"Suit",self)
	Controls.buzz(23,.42)

func _sample_tick(dt: float) -> void:
	_held_for += dt
	var pass_time := _held_for/Console.PASS_SECONDS
	panel.bar = minf(1.,pass_time*.5)
	# Each row gets its own click and answer. The screen, controller
	# and audio all follow the same playhead, including on a replay.
	if _channel==1 and pass_time>=1.:
		_channel = 2
		_send_click()
	if _channel in [0,2]:
		var row := 0 if _channel==0 else 1
		var delay := Console.DELAYED if row==_late else Console.IMMEDIATE
		if pass_time>=row+delay:
			_channel += 1
			_return_sound(.31*Console.PASS_SECONDS)
	if _held_for>=2.74 and hud.choices.is_empty():
		hud.choose(radio_choices().map(func(o):return o[0]))

func _return_sound(length_ := 1.72) -> void:
	if is_instance_valid(_echo_player): _echo_player.queue_free()
	_echo_player = Sfx.ui("purr" if run.sound=="snore" else "knock",-4,.71,"Suit",self)
	if _echo_player:
		var fade := _echo_player.create_tween()
		fade.tween_interval(length_-.115)
		fade.tween_property(_echo_player,"volume_db",-60.,.115)
		fade.tween_callback(_echo_player.queue_free)
	Controls.buzz(62,.53)

func _cross() -> void:
	if mode!="walk" or stage!="escape": return
	_hold("crossing")
	Sfx.ui("hatch",-4)
	cabin.door_light.material_override = cabin.coat(Vessel.ICE)
	await say("arc94")
	_finish(run.sound)

func ability() -> void:
	match mode:
		"helm":
			drive.cruise = not drive.cruise
			drive.brake = false
			Sfx.ui("switch",-12,1.15 if drive.cruise else .88)
		"fix":
			if _aboard:
				_wander(false)
				return
			_hold("walk")
			_resume()
		"walk":
			if stage in ["pier","depart"]:
				_swim()
				return
			if stage=="roam":
				tides.pack()
				return
			if _cool>0. or not (stage in GROUND or stage in ["box","escape"]): return
			_cool = 3.95
			_call = 6.
			Radio.cut()
			if stage in GROUND:
				var n := _siren%2
				_siren += 1
				var at: Vector3 = field.to_global(Field.HORN[n])
				field.horns[n].material_override = field.coat(Field.ICE)
				hud.tell("WEST SPEAKER" if n==0 else "EAST SPEAKER",1.73)
				Radio.say("arc15",at,{"loud":true,"world":true,"tape":false})
			else:
				Sfx.ui("throw",-7)
				Radio.say("arc85",Vessel.BLACK_BOX,{"world":true,"loud":true,"tape":false})

func _cut() -> void:
	Radio.cut()
	Sfx.ui("cutoff",-7)
	_call = 2.68
	hud.tell("Carrier off",1.04)

func _walk_tick(dt: float) -> void:
	if stage in ["roam","pier","depart"]:
		player.breathing_out = false
		player.air = minf(1.,player.air+dt*.27)
		player.strain = maxf(0.,player.strain-dt*.35)
	if stage=="roam":
		tides.tick(dt)
		return
	if stage in ["pier","depart"]:
		_shore_walk()
		return
	if _aboard:
		_refresh -= dt
		if _refresh<=0.:
			_refresh = .14
			hud.point_at = goal()
			hud.point_t = .58
		return
	_grace = maxf(0.,_grace-dt)
	_cool = maxf(0.,_cool-dt)
	_call -= dt
	if stage in GROUND:
		field.plume(idle)
		if player.position.z<7. and once("scar"): chat(["arc16"])
		if player.position.y<SITE.y-4.:
			caught(null)
			return
		if _cool<.7:
			for m in field.horns: m.material_override = field.coat(Field.AMBER)
	if stage=="book" and player.position.z<4.7 and once("laid"): chat(["hb34"])
	if guests and stage!="book": _table(dt)
	if stage=="escape":
		_limit -= dt
		panel.bar = _limit
		for i in cabin.ceiling.size():
			cabin.ceiling[i].light_energy = .14+.48*pow(.5+sin(_limit*3.4+i)*.5,2.)
		player.shake = maxf(player.shake,.047*float(Game.settings.sway))
		if _limit<=0.:
			caught(null)
			return
		if int(_limit*2.)!=int((_limit+dt)*2.) and floori(_limit*2.)%5==0: Sfx.ui("strain",-9,.78)
	if (stage in GROUND or stage in ["box","escape"]) and _call<=0. and quiet() and not Radio.busy():
		_call = 4.48 if leg==0 else 3.63
		var msg := ("p02" if _signal else "p01") if leg==0 else ("arc87" if _signal else "arc85")
		_signal = not _signal
		Radio.say(msg,player,{"world":true,"tape":false})
	_refresh -= dt
	if _refresh>0.: return
	_refresh = .13
	hud.point_at = goal()
	hud.point_t = .48
	if stage in GROUND:
		hud.list = []
		for i in 3: hud.list.append([CACHE[i].to_upper(),"OK" if i in run.parts else "—",i in run.parts])
		hud.list.append(["STAFF LOGS","%d / 2"%run.tapes.size(),run.tapes.size()==2])
		hud.list.append(["DISTRESS","LIVE" if Radio.busy() else "QUIET",false,Radio.busy()])
	elif stage in SERVICE:
		hud.list = []
		for i in 3:
			var online := i<SERVICE.find(stage)
			hud.list.append([["COOLANT","DRIVE","OPTICS"][i],"OK" if online else ("SET" if i==SERVICE.find(stage) else "—"),online])
	else:
		hud.list = [["PAGE 40","FOUND" if stage!="book" else "MISSING",stage!="book"],
			["RECORDER","SAFE" if stage=="escape" else "LIVE",stage=="escape"]]

# Breakfast for seven. They only move while the tape's playing, like everything else in a suit.
func _table(dt: float) -> void:
	guests.most = 5 if stage=="box" else 7
	if guests.tick(dt,player.cam,Radio.busy()):
		Sfx.ui("creak",-15,.86+randf()*.3)
	if stage=="box" and guests.sat.size()>=2 and guests.noticed(player.cam) and quiet() and once("table"):
		chat(["hb31","hb32"])
	if stage=="escape" and player.position.z>-1.6 and once("excuse"):
		chat(["hb33"])

func caught(_by: Node) -> void:
	if over or mode not in ["walk","helm"] or _grace>0. or Game.has_meta("safe"): return
	_hold("rescue")
	Controls.buzz(120,.74)
	Sfx.ui("slam",-4,.63)
	run.rescues += 1
	run.hull = 100
	_save()
	Game.fade(1.,.24)
	await wait(.41)
	_reset()
	_resume()
	Game.fade(0.,.36)
	hud.tell("Back at the last safe point. Your progress is intact.",3.3)
# Optional archive expedition. These recordings were made on the
# Providence and are the same voices you can hear on the ship.
func _salvage() -> void:
	var records := ["six3","six4","six2","six1","six5","six6"]
	var sector := [0,0,1,1,2,3]
	var pos := [Vector3(730,230,-887),Vector3(-577,371,282),Vector3(-992,112,-340),
		Vector3(-1224,-173,372),Vector3(347,527,-985),Vector3(742,-219,-1386)]
	_captured = Game.progress.get_or_add("flight_log",[])
	var rng := RandomNumberGenerator.new()
	rng.seed = run.seed
	for i in records.size():
		var can := Canister.new()
		orbit.sector.add_child(can)
		var offset := Vector3(rng.randf_range(-56.,56.),rng.randf_range(-40.,40.),rng.randf_range(-66.,66.))
		can.build(sector[i],i,pos[i]+offset,records[i])
		_cans.append(can)

func _select_can() -> void:
	_can = null
	_scan = 0.
	for can in _cans:
		can.visible = can.system==_district and can.code not in _captured
		if can.visible and not _can: _can = can

func _listen_can(dt: float,use: bool) -> void:
	var count := _captured.size()
	var touch := Controls.on_phone()
	panel.caption = ["MARS","OCEAN","NINE","FOLD"][_district]
	panel.aux = "PROVIDENCE   /   %d OF 6"%count
	panel.ok = panel.speed<5.
	panel.note = "Stop anywhere to change sector"
	if _can:
		panel.caption = "PRV %02d"%(_can.serial+1)
		if panel.range_m<91.:
			panel.ok = panel.speed<7.
			panel.fault = not panel.ok
			panel.note = "Brake below 7 m/s"
			if panel.ok:
				panel.note = "Hold position to receive"
				_scan += dt
				panel.bar = clampf(_scan/2.4,0.,1.)
				if _scan>2.4:
					Sfx.ui("click_on",-7)
					var code := _can.code
					_captured.append(code)
					_select_can()
					_markers()
					chat([code])
					Game.save()
					if _captured.size()==6: Patches.give("blackboxes")
					hud.tell("Providence recording recovered   /   %d of 6"%_captured.size(),3.)
			else: _scan = 0.
			return
		_scan = 0.
		if panel.range_m<200.: panel.note = "Brake near the drifting recorder"
	if panel.ok:
		hud.action = "JUMP"
		panel.note = "AIM for recorder   /   JUMP to change sector" if touch else "R tracks recorder   /   E jumps to next sector"
		if not _can: panel.note = "Tap JUMP to change sector" if touch else "E to change sector"
		if _district==1: panel.note = "Fly into the clouds to explore   /   JUMP to leave" if touch else "Fly into the clouds   /   E to jump"
		if use:
			run.pos = []
			_district = (_district+1)%4
			_hold("helm")
			_reset()
			_resume()
			Sfx.ui("power_up",-5)

func _system() -> String:
	match stage:
		"nine","out": return "nine"
		"fall","listen","dock": return "tide"
		"run","fork": return "fold"
		"mars": return "return"
		"free": return ["mars","tide","nine","fold"][_district]
	return "mars"

func _echo() -> int:
	return int(run.order[run.order.size()-1-int(run.index)])

func _point() -> Vector3:
	if ocean.active: return ocean.destination()
	match stage:
		"beacon": return Orbit.BUOYS[run.index]
		"nine": return Orbit.EXIT
		"out": return Orbit.EXIT
		"fall": return Orbit.TIDE
		"listen":
			if ocean.nav==3 and run.sites.size()==3 and Pilot.distance(drive.pos,3)<500.: return Orbit.COPY
			return Orbit.ENTRY
		"dock": return Orbit.COPY
		"run": return pursuit.goal() if pursuit.doors else HOME
		"fork": return EARTH if _side==0 else HOME
		"mars": return glide.goal(Orbit.AIRFIELD)
		"free":
			if _can: return _can.position
			return [Orbit.GATE,Orbit.ENTRY,Orbit.EXIT,HOME][_district]
	return Orbit.GATE

func _start_flight() -> void:
	ocean.active = false
	var sys := _system()
	orbit.select(sys)
	if practice: _select_can()
	cabin.change(false,true)
	cabin.set_power(3)
	var p := Vector3.ZERO
	if stage=="listen": p = Vector3(0,0,-388)
	if stage=="mars": p = Glide.FROM
	if run.pos.size()==3: p = Vector3(run.pos[0],run.pos[1],run.pos[2])
	_side = 0
	pursuit.end()
	glide.end()
	drive.pos = p
	drive.start(p,_point())
	if stage=="mars" and run.pos.size()!=3:
		glide.begin(self)
		drive.start(p,_point())
		drive.limit = Glide.FAST
	if sys=="tide" and Pilot.height(p)<Pilot.EDGE and stage in ["listen","free"]:
		var up := (p-Orbit.TIDE).normalized()
		var forward := ocean.bearing().slide(up)
		if forward.length()<.01: forward = -Jobs.G.basis_at(up,Vector3.UP).z
		drive.attitude = Basis.looking_at(forward.normalized(),up)
		drive.third = run.get("chase",false)
		ocean.enter(drive)
		drive.assist = true
	drive.radius = 0.
	drive.rocks = orbit.rocks
	drive.hull = int(run.hull)
	if sys in ["mars","return"]:
		drive.center = Orbit.MARS
		drive.radius = 810.
	if sys=="tide":
		drive.center = Orbit.TIDE
		drive.radius = Pilot.R
	if sys=="fold":
		drive.center = orbit.space.earth.position
		drive.radius = 430.
	if leg==3: cabin.arms[0].rotation.x = .72 if run.opened else -.136
	if stage=="dock":
		drive.rocks = orbit.rocks.duplicate()
		drive.rocks.append(Vector4(Orbit.COPY.x,Orbit.COPY.y,Orbit.COPY.z,17))
	if leg==1 or stage in ["nine","out","fall"]: cabin.arms[1].rotation.x = .72
	if stage=="run":
		if run.index==0: drive.velocity = -drive.attitude.z*113.
		else: pursuit.begin(self)
	if stage=="fall": drive.velocity = Vector3(0,0,-138)
	if stage=="mars": drive.velocity = -drive.attitude.z*72.
	_turn = -1
	_knock = -1
	_cue = .32
	air_of("air_capsule")
	if not Game.testing and not _sound:
		_sound = Sfx.loop("hum",self,-32.,"Suit") as AudioStreamPlayer
	_markers()
	orbit.update_view(drive.pos,drive.attitude,0.)
	_view()

func _view() -> void:
	cabin.visible = not drive.third
	orbit.ours.visible = drive.third
	if drive.third: orbit.chase.current = true
	else: cabin.pilot.current = true

func _helm() -> void:
	mode = "helm"
	panel.mode = "helm"
	panel.aux = ""
	panel.note = ""
	player.hide()
	_view()
	if stage=="nine":
		mode = "echo"
		panel.mode = "echo"
		panel.bar = 0.
		_sequence(0.)
	_sync()
	hint()

# Once the drive is cold, unbuckle and examine the same cabin in
# free fall. The helm is still in exactly the sector we left it in.
func _wander(stand := true) -> void:
	_hold("walk")
	_aboard = true
	drive.velocity = Vector3.ZERO
	drive.power = 0.
	orbit.ours.hide()
	cabin.show()
	cabin.change(false,true)
	cabin.crew.ares.hide()
	cabin.belts.ares.hide()
	cabin.instruments(0,drive.hull,roundi(drive.pos.distance_to(_point())),"PARK")
	player.show()
	player.seated = false
	player.free = true
	player.looking = true
	player.surface = "metal"
	if stand:
		player.position = Vector3(0,.07,-2.88)
		player.face(.59,-.11)
		player.reset_physics_interpolation()
		Sfx.ui("latch",-6)
	player.cam.far = 18000.
	player.cam.current = true
	targets.helm.on = true
	targets.patch.on = drive.hull<100
	hud.list = [["DRIVE","PARK",true],["HULL","%d / 100"%drive.hull,drive.hull==100]]
	_sync()
	hint()

func _patch() -> void:
	if not _aboard or drive.hull==100: return
	_hold("fix")
	panel.open(0,run.seed)
	hud.action = "LOCK"
	_sync()

func _buckle() -> void:
	if not _aboard: return
	targets.helm.on = false
	targets.patch.on = false
	_aboard = false
	_hold("helm")
	cabin.change(false,true)
	Sfx.ui("latch",-6,.81)
	_helm()

func _markers() -> void:
	for m in orbit.marks: m.hide()
	orbit.gauge.hide()
	orbit.twin.visible = stage in ["dock","run"]
	orbit.twin.position = Orbit.COPY
	if stage in ["fall","nine","run","listen"] or _can or (practice and _district==1): return
	if stage=="fork":
		for i in 2:
			var m := orbit.marks[i]
			m.position = [EARTH,HOME][i]
			m.show()
	elif stage in ["warp","out","mars","free"]:
		orbit.gauge.position = Orbit.AIRFIELD if stage=="mars" else _point()
		orbit.gauge.show()
	elif stage!="dock":
		var index := mini(2,int(run.index))
		orbit.marks[index].position = _point()
		orbit.marks[index].show()

func _lock() -> void:
	if stage=="fork" and drive.assist:
		_side = 1-_side
		_stable = 0.
		if _side: _return_sound()
		else: Sfx.ui("click_on",-7)
	else:
		drive.assist = not drive.assist
		Sfx.ui("ping",-13,1.11 if drive.assist else .91)

func _fly(dt: float) -> void:
	_grace = maxf(0.,_grace-dt)
	if Controls.tapped("thumb"):
		drive.third = not drive.third
		_view()
	if Controls.tapped("jump"): drive.stop()
	if practice:
		for can in _cans:
			if can.visible: can.move(dt)
	var dest := _point()
	var hits := drive.hits
	if orbit.system=="tide" and stage in ["listen","dock","free"] and not ocean.active and Pilot.height(drive.pos)<Pilot.EDGE:
		if stage=="dock":
			orbit.twin.hide()
			_checkpoint("listen",0,true)
		if practice or ocean.nav==3: ocean.nav = Pilot.nearest(drive.pos)
		ocean.enter(drive)
		air_of("air_high",-3.)
		if once("underclouds"): hud.tell("Steer to take over. LAND below you or open MAP to choose a bearing.",4.)
	if ocean.active:
		dest = ocean.destination()
		ocean.step(drive,dt,Controls.move(),Controls.look(dt),Controls.held("kit"))
		if not ocean.active:
			air_of("air_capsule")
			if drive.assist:
				drive.stop()
				drive.assist = false
			if ocean.nav==3 and run.sites.size()<3:
				for j in 3:
					if j not in run.sites:
						ocean.nav = j
						break
			if stage=="listen" and run.sites.size()==3 and Pilot.distance(drive.pos,3)<520.:
				_rise()
				return
	else:
		drive.step(dt,Controls.move(),Controls.look(dt),dest)
	if drive.hits!=hits:
		Sfx.ui("crash",-7,.85)
		Controls.buzz(88,.69)
		run.hits += 1
		hud.tell("Impact   /   Hull %d"%drive.hull,1.2)
	if drive.hull<=0 or (orbit.system!="tide" and drive.pos.length()>7450.):
		_grace = .0
		caught(null)
		return
	if _sound:
		_sound.pitch_scale = .65+minf(drive.velocity.length()*.0049,1.09)
		_sound.volume_db = -36.+drive.power*15.
	orbit.update_view(drive.pos,drive.attitude,drive.power)
	var shake := (drive.impulse+(ocean.heat*.22 if ocean.active else .0))*float(Game.settings.sway)
	cabin.pilot.h_offset = sin(idle*62.)*.085*shake
	cabin.pilot.v_offset = cos(idle*44.)*.056*shake
	orbit.chase.v_offset = sin(idle*48.)*.68*shake
	cabin.wheel.rotation.z = drive.bank*1.24
	panel.range_m = drive.pos.distance_to(dest)
	panel.speed = drive.velocity.length()
	panel.shield = drive.hull
	panel.locked = drive.assist
	panel.target = orbit.sector.to_global(dest)
	panel.status = "BRAKE" if drive.brake else ("CRUISE" if drive.cruise else ("TRACK" if drive.assist else "MANUAL"))
	panel.bar = 0.
	panel.ok = false
	panel.aux = ""
	panel.fault = false
	panel.note = ""
	hud.action = ""
	var can_rise := stage in ["beacon","warp","listen","dock","mars","free"] and panel.speed<.5 and not drive.cruise
	hud.touch.buttons.kit[0] = "CLIMB" if ocean.active else "RISE"
	hud.touch.buttons.kit[3] = can_rise or ocean.active
	panel.mode = "air" if ocean.active else "helm"
	if ocean.active:
		_air_tick(dt,Controls.tapped("use"))
		return
	if can_rise and Controls.tapped("kit"):
		_wander()
		return
	var use := Controls.tapped("use")
	var touch := Controls.on_phone()
	if orbit.system!="tide" and drive.pos.length()>5900.:
		panel.aux = "TURN BACK   /   TELEMETRY"
		panel.fault = true
		drive.stop()
		drive.assist = true
		if drive.velocity.length()<3.:
			drive.pos = drive.pos.normalized()*5750.
			drive.brake = false
		return
	match stage:
		"listen":
			panel.caption = "MERIDIAN"
			panel.aux = "OCEAN    /    %d m ALT"%roundi(Pilot.height(drive.pos))
			panel.note = "AIM and CRUISE to enter the atmosphere" if touch else "R to aim   /   F to cruise into the atmosphere"
		"mars":
			glide.step(dt)
			dest = _point()
			panel.range_m = drive.pos.distance_to(dest)
			panel.target = orbit.sector.to_global(dest)
			_approach(dt,use)
		"beacon","warp","dock":
			_approach(dt,use)
		"out":
			panel.caption = "EXIT"
			panel.ok = true
			if panel.range_m<53.: _breakout()
		"fall":
			panel.caption = "OCEAN"
			panel.range_m -= Pilot.R+Pilot.EDGE
			panel.fault = panel.speed>12.
			panel.aux = "BRAKE   /   %.1f S"%(panel.range_m/maxf(1.,drive.closing)) if drive.closing>12. else "HOLD POSITION"
			panel.note = "Tap BRAKE now" if touch else "Press SPACE to brake"
			if panel.range_m<55. or drive.pos.length()>1780.:
				_grace = .0
				caught(null)
			elif panel.speed<12. and _clock>2.1:
				_stable += dt
				panel.bar = minf(1.,_stable/.8)
				if _stable>.8: _interlude()
			else: _stable = 0.
		"run": _evade(dt)
		"fork": _fork_tick(dt,use)
		"free": _listen_can(dt,use)
	if mode!="helm": return
	if can_rise and not practice and not touch and panel.range_m>168. and hud.note_t<=0.:
		panel.note = "TAB to walk inside   /   F to cruise"
	if hud.note_t>0.: panel.aux = ""
	_refresh -= dt
	if _refresh<=0.:
		_refresh = .112
		cabin.instruments(roundi(panel.speed),drive.hull,roundi(panel.range_m),panel.status)

func _approach(dt: float,use: bool) -> void:
	var radius := 105. if stage in ["warp","mars"] else 84.
	var speed := 6. if stage in ["dock","mars"] else 13.
	var near := panel.range_m<radius and (stage!="mars" or glide.done())
	var slow := panel.speed<speed
	var touch := Controls.on_phone()
	var action := "SCAN"
	match stage:
		"beacon":
			panel.caption = "BEACON %d"%int(run.index+1)
			panel.aux = "ORBIT   /   %d OF 2"%int(run.index+1)
		"warp":
			panel.caption = "CARRIER"
			action = "CUT"
		"dock":
			panel.caption = "TWIN"
			action = "DOCK"
		"mars":
			panel.caption = "LIFT" if glide.done() else str(Glide.NAMES[glide.next])
			action = "LAND"
	if near and slow: _stable += dt
	else: _stable = 0.
	var wait_for := 1.42 if stage in ["dock","mars"] else .0
	panel.ok = near and slow and _stable>=wait_for
	var stop_at := panel.speed*panel.speed/434.
	panel.fault = panel.range_m<radius+stop_at+24. and not slow and (stage!="mars" or glide.done())
	if panel.ok:
		hud.action = action
		panel.note = ("Tap " if touch else "E   /   ")+action
	elif panel.fault: panel.note = "BRAKE   /   Below %d m/s"%int(speed)
	elif near and slow and _stable<wait_for:
		panel.note = "Hold steady"
		panel.bar = minf(1.,_stable/wait_for)
		panel.aux = "MATCHING VELOCITY" if stage=="dock" else "GEAR DOWN"
	else: panel.note = "AIM tracks   /   CRUISE flies" if touch else "R to track    F to cruise    SPACE to brake"
	if stage=="mars" and not glide.done():
		panel.aux = "SOUND OFF    /    %d OF 7"%mini(7,glide.next)
		panel.note = "Through the hoops. The air’s thick, so hold her straight."
	if not use: return
	if not panel.ok:
		Sfx.ui("alarm",-18)
		return
	Sfx.ui("button",-6)
	match stage:
		"beacon":
			if run.index==0:
				_next_mark("beacon",1)
				chat(["arc41","arc42","arc43"])
			else:
				_next_mark("warp",0)
				chat(["arc44","arc45"])
				hint()
		"warp": _warp()
		"dock": _dock()
		"mars": _land()

func _next_mark(next: String,i: int) -> void:
	_checkpoint(next,i,true)
	_markers()
	_clock = 0.
	_turn = -1

func _sequence(dt: float) -> void:
	var n: int = run.order.size()
	_cue -= dt
	panel.bar = maxf(0.,panel.bar-dt)
	if _cue<=0.:
		_knock = wrapi(_knock+1,0,n+1)
		_cue = .84 if _knock<n else 3.2
		if _knock<n:
			var j := int(run.order[_knock])
			Sfx.ui("knock",-5,.83+.2*j)
			Controls.buzz(36+j*14,.34)
	panel.side = _knock
	panel.step = int(run.index)
	if hud.choices.is_empty(): hud.choose(radio_choices().map(func(o):return o[0]))

func _reply(i: int) -> void:
	if mode!="echo": return
	if i!=_echo():
		run.slips += 1
		panel.bar = 1.65
		Sfx.ui("feedback",-13)
		return
	panel.bar = 0.
	Sfx.ui("knock",-4,.83+.2*i)
	if run.index+1==run.order.size():
		_checkpoint("out")
		_reset()
		_resume()
	else:
		_checkpoint("nine",run.index+1,true)

func _evade(dt: float) -> void:
	# The pursuer mimics our engines. Go dark first, then find out what it can't hear.
	if run.index>0:
		if not pursuit.doors: pursuit.begin(self)
		pursuit.step(dt)
		return
	var t := clampf(_stable/2.2,0.,1.)
	var delta := Vector3(42.-64.*t,9.+sin(_clock)*5.,-83.)
	orbit.twin.position = drive.pos+drive.attitude*delta
	orbit.twin.basis = drive.attitude*Basis(Vector3.FORWARD,sin(_clock*.78)*.38)
	var touch := Controls.on_phone()
	panel.caption = "PURSUIT"
	panel.target = orbit.twin.global_position
	panel.range_m = delta.length()
	panel.fault = true
	panel.aux = "COPY TRACKING OUR ENGINES"
	panel.note = "BRAKE and release stick" if touch else "Space to brake. Release thrust."
	_stable = _stable+dt if panel.speed<3. and drive.power<.07 else 0.
	panel.bar = clampf(_stable/2.2,0.,1.)
	if _stable<2.2: return
	_checkpoint("run",1,true)
	_return_sound()
	hud.tell("It stopped too. Go, while it’s still listening!",2.4)
	chat(["hb01","hb02","hb03"])
	pursuit.begin(self)

func _fork_tick(dt: float,use: bool) -> void:
	var touch := Controls.on_phone()
	var home := drive.pos.distance_to(HOME)
	var earth := drive.pos.distance_to(EARTH)
	if not drive.assist: _side = 0 if earth<home else 1
	panel.caption = "EARTH" if _side==0 else "REPLY"
	panel.aux = "01  EARTH    /    02  ECHO"
	panel.note = "Tap AIM to switch gates" if touch else "R to lock and switch gates"
	if earth<104.:
		if _turn!=0:
			run.slips += 1
			_turn = 0
			drive.stop()
			_side = 1
			drive.assist = true
			hud.tell("The Earth channel is transmitting our position. Ares cut it.",4.)
			Sfx.ui("cutoff",-4)
		return
	if home<106.:
		panel.ok = panel.speed<12.
		panel.note = "Brake below 12 m/s"
		if panel.ok:
			_stable += dt
			panel.bar = minf(1.,_stable/1.8)
			panel.aux = "WAIT FOR THE ANSWER"
			panel.note = "Keep still"
			if _stable>1.8:
				if not run.replied:
					_return_sound()
					run.replied = true
				panel.aux = "ONE LONG KNOCK" if run.sound=="knock" else "BUTTONS   /   ASLEEP"
				hud.action = "REPLY"
				panel.note = "Tap REPLY" if touch else "Press E to answer"
				if use: _home()
		else: _stable = 0.
	else: _stable = 0.
func _warp() -> void:
	drive.stop()
	orbit.gauge.hide()
	await _movie("warp")
	cabin.arms[1].rotation.x = .72
	_checkpoint("nine")
	_reset()
	_resume()

func _breakout() -> void:
	orbit.gauge.hide()
	await _movie("exit")
	_checkpoint("fall")
	_reset()
	_resume()
	chat(["arc61"])

func _interlude() -> void:
	orbit.update_view(drive.pos,Basis.looking_at((Orbit.TIDE-drive.pos).normalized(),Vector3.UP),0.)
	await _movie("coast")
	_finish("ocean")

func _rise() -> void:
	mode = "listening"
	drive.velocity = Vector3.ZERO
	drive.cruise = false
	await settled()
	await _movie("rise")
	_checkpoint("dock",0,true)
	_reset()
	_resume()

func _dock() -> void:
	await _movie("dock")
	_finish("cable")

func _fork() -> void:
	orbit.update_view(drive.pos,Basis.IDENTITY,0.)
	await _movie("fork")
	_checkpoint("fork",0,true)
	_reset()
	_resume()

func _home() -> void:
	_hold("transit")
	orbit.transit(.99)
	Sfx.ui("ignition",-14,1.13)
	await wait(1.42)
	orbit.transit(0.)
	_checkpoint("mars")
	_reset()
	_resume()
	chat(["arc103","hb20"])

func _land() -> void:
	glide.end()
	field.show()
	field.impact(1.)
	field.hatch.hide()
	orbit.surface(true)
	await _movie("land")
	await _movie("earth")
	_finish("mars")

func _finish(answer: String) -> void:
	if _ending or practice: return
	_ending = true
	_hold("end")
	book.answer = answer
	book.seed = run.seed
	book.best = mini(int(book.get("best",999999)),ceili(run.time))
	book.evidence = run.evidence.duplicate()
	book.evidence.append(NOTES[leg])
	if leg==1:
		book.light = run.get("light","")
		book.reel = run.get("reel","")
	if leg==0: book.order = run.order.duplicate()
	if leg==2:
		var replies: Array = book.get_or_add("replies",[])
		if answer not in replies: replies.append(answer)
	book.erase("run")
	_save()
	Patches.give(chapter)
	if leg==3 and run.hits==0 and run.rescues==0: Patches.give("testpilot")
	if leg==0:
		mode = "chart"
		cabin.pilot.current = true
		panel.mode = "chart"
		hud.action = "NEXT"
		_sync()
		return
	if leg==3:
		cabin.hide()
		field.show()
		field.impact(1.)
		orbit.surface(true)
		var closing_view := Camera3D.new()
		add_child(closing_view)
		closing_view.look_at_from_position(SITE+Vector3(23,6,-9),SITE+Field.CENTER)
		closing_view.current = true
		air_of("air_mars")
	elif leg==2:
		cabin.change(false,false)
		cabin.set_power(3)
		visitors[0].hide()
		player.position = Vector3(0,.06,7.11)
		player.face(0.,-.04)
		player.cam.current = true
	else:
		cabin.pilot.current = true
	hud.list = [["TIME","%d s"%ceili(run.time),false],["BEST","%d s"%book.best,ceili(run.time)==book.best],
		["RESCUES",str(run.rescues),run.rescues==0],["IMPACTS",str(run.hits),run.hits==0]]
	if leg==3:
		await wait(3.8)
		hud.list = []
		if not Game.testing:
			var roll := Credits.new()
			roll.ending = ["SEVEN HOME",NOTES[leg]]
			roll.page = false
			roll.tune = "music_fly"
			await Game.fade(1.,.8)
			add_child(roll)
			Game.fade(0.,.4)
			await roll.finished
	else:
		await wait(3.8)
		hud.list = []
	_next_chapter()

func _next_chapter() -> void:
	if over: return
	over = true
	Controls.release_all()
	if leg<3:
		Game.carry_on(KEYS[leg+1],"","",NOTES[leg])
	elif not Game.testing:
		Game.go("res://scenes/title.tscn")

func _process(dt: float) -> void:
	if mode=="helm" and Controls.tapped("radio"):
		_lock()
	elif mode=="walk" and hud.touch.buttons.radio[3] and Controls.tapped("radio"):
		if stage=="roam": tides.scan()
		else: _cut()
	super(dt)
	if over or get_tree().paused: return
	if mode in ["walk","fix","helm","sample","sonar","echo"]:
		if tides: tides.homes.tick(dt)
		run.time += dt
		_clock += dt
	match mode:
		"walk": _walk_tick(dt)
		"sample": _sample_tick(dt)
		"helm": _fly(dt)
		"sonar": _sonar_tick(dt)
		"echo": _sequence(dt)
		"fix":
			if panel.advance(dt): _repaired()
		"worldmap": panel.chart_input(dt)
		"answer","light","atlas","villages","journal","salvage":
			if hud.choices.is_empty(): hud.choose(radio_choices().map(func(o):return o[0]))
		"chart":
			if Controls.tapped("use"): _next_chapter()

func _build_ports() -> void:
	for i in 3:
		var port := Shore.new()
		orbit.ports.add_child(port)
		port.build(i)
		ports.append(port)
	ports[0].lit = run.get("light","")!="dark"
	ports[0].heard = 0 in run.sites
	ports[2].raised = run.raised
	tides = Jobs.new()
	add_child(tides)
	tides.build(self)

func _air_tick(dt: float,use: bool) -> void:
	var i := Pilot.nearest(drive.pos)
	var h := Pilot.height(drive.pos)
	var close := Pilot.distance(drive.pos,i)<18. and h<32.
	var n := (drive.pos-Orbit.TIDE).normalized()
	var ground := maxf(0.,Jobs.G.height(n))
	if ocean.nav>=4 and ocean.remaining(drive.pos)<18. and h-ground<33.:
		close = true
		i = ocean.nav
	if settling and ocean.remaining(drive.pos)<17. and panel.speed<8. and h<Pilot.terrain(n)+5.: close = true
	if settling and (not drive.assist or not drive.cruise or drive.brake): settling = false
	_air_save += dt
	if _air_save>16. and not practice:
		_air_save = 0.
		run.chase = drive.third
		_checkpoint(stage,0,true)
	var latitude := (drive.pos-Orbit.TIDE).normalized().y
	if absf(latitude)>.929 and h-ground<126.:
		var pole := "north" if latitude>0. else "south"
		if pole not in run.poles:
			run.poles.append(pole)
			var north := pole=="north"
			var clue := "North pole. A door in the ice. Three handprints on the inside." if north else "South pole. Two minutes of a call that never reached Earth."
			run.evidence.append(clue)
			hud.tell(clue,5.2)
			chat(["y1" if north else "six6"])
			_save()
	var touch := Controls.on_phone()
	panel.range_m = Pilot.distance(drive.pos,i) if close and i<4 else ocean.remaining(drive.pos)
	if close and i<4: panel.target = orbit.sector.to_global(Pilot.anchor(i))
	panel.caption = Pilot.NAMES[ocean.nav].to_upper()
	panel.ok = close and panel.speed<8.
	panel.fault = close and not panel.ok
	if not practice and ocean.descent>12.:
		if h<12600. and h>9300. and once("thin_air"):
			hud.tell("Gary  /  The windshield’s glowing. Is that on our side?",4.8)
		elif h<5300. and h>3200. and once("seed"):
			hud.tell("Kepler  /  Oxygen, pollen… Wait. Somebody farms down there.",5.)
		elif h<1750. and h>850. and once("visitor"):
			hud.tell("Unknown  /  Please keep your voices down. The ice learns them.",4.8)
	var band := "SURFACE" if h-ground<140. else ("CLOUD BANK" if absf(h-Jobs.G.CLOUD)<750. else ("UPPER AIR" if h>6000. else "LOW AIR"))
	panel.aux = "%s   •   %d m/s %s"%[band,abs(roundi(ocean.descent)),"DOWN" if ocean.descent>=0. else "UP"]
	hud.action = "LAND" if panel.ok else "MAP"
	hud.touch.buttons.land[3] = not panel.ok
	hud.touch.buttons.land[0] = "ABORT" if settling else "LAND"
	if panel.ok:
		panel.caption = Pilot.NAMES[i].to_upper()
		panel.note = "LAND to set down" if touch else "E to set down"
	elif settling: panel.note = "Landing below   /   Steer or brake to cancel"
	elif drive.assist: panel.note = "Steer for manual flight   /   LAND to descend" if touch else "Steer to take over   /   L to descend"
	else: panel.note = "LAND anywhere   /   MAP for routes" if touch else "L to land   /   E for map   /   Tab to climb"
	if hud.note_t>0.: panel.aux = ""
	var land := Controls.tapped("land")
	if land and settling:
		settling = false
		drive.stop()
		return
	if land or (use and panel.ok) or (settling and panel.ok):
		if h-ground>maxf(42.,Pilot.terrain(n)+6.-ground) or panel.speed>20.:
			_pin(n)
			settling = true
			drive.cruise = true
		else:
			settling = false
			var port := Pilot.nearest(drive.pos)
			if Pilot.distance(drive.pos,port)<19.: _touch_down(port)
			else: _set_down()
		return
	if use:
		_open_chart(false)
		return
	_refresh -= dt
	if _refresh<=0.:
		_refresh = .15
		cabin.instruments(roundi(panel.speed),drive.hull,roundi(h),"ALT")

func _open_chart(villages: bool) -> void:
	settling = false
	_hold("villages" if villages else "atlas")
	panel.mode = mode
	hud.choose(radio_choices().map(func(o):return o[0]))

func _map() -> void:
	_hold("worldmap")
	panel.open_map()

func _pin(n: Vector3) -> void:
	ocean.pin = n.normalized()
	run.pin = Jobs.Walk.write(ocean.pin)
	_course(Pilot.PIN)

func _course(i: int) -> void:
	if not ocean.active: return
	ocean.nav = i
	run.nav = i
	run.chase = drive.third
	drive.assist = true
	drive.brake = false
	_checkpoint(stage,0,true)
	_hold("helm")
	_helm()
	hud.tell("Course set for "+Pilot.NAMES[i]+". "+("Steer to release." if drive.cruise else "Engage cruise to follow."),3.)

func _gear(i: int,landing: bool) -> void:
	var start := drive.pos
	var orientation := drive.attitude
	var goal := tides.walk.position_at(landing) if i<0 else Pilot.anchor(i)+Pilot.normal(i)*(3.5 if landing else 32.)
	var target_pose := tides.walk.berth if i<0 else Pilot.frame(i)
	var duration := maxf(2.47,start.distance_to(goal)/19.)
	drive.velocity = Vector3.ZERO
	drive.cruise = false
	drive.brake = false
	orbit.ours.show()
	orbit.ours.gear.show()
	orbit.chase.current = true
	cabin.hide()
	var t := 0.
	while t<1.:
		await get_tree().process_frame
		if get_tree().paused: continue
		t = minf(1.,t+get_process_delta_time()/duration)
		var f := smoothstep(0.,1.,t)
		drive.pos = start.lerp(goal,f)
		drive.attitude = orientation.slerp(target_pose,f).orthonormalized()
		orbit.update_view(drive.pos,drive.attitude,(1.-f if landing else f)*.57)

func _set_down() -> void:
	_hold("landing")
	run.hull = drive.hull
	run.chase = drive.third
	tides.walk.choose((drive.pos-Orbit.TIDE).normalized(),ocean.heading)
	Sfx.ui("latch",-7)
	await _gear(-1,true)
	ocean.active = false
	Sfx.ui("slam",-13,.62)
	Controls.buzz(52,.37)
	_checkpoint("roam")
	_resume()

func _touch_down(i: int) -> void:
	_hold("landing")
	run.site = i
	run.hull = drive.hull
	run.chase = drive.third
	Sfx.ui("latch",-6)
	await _gear(i,true)
	ocean.active = false
	Controls.buzz(52,.37)
	Sfx.ui("slam",-13,.64)
	_checkpoint("depart" if i in run.sites else "pier")
	_surface_start(true)

func _surface_start(on_pad := false) -> void:
	var i: int = run.site
	shore = ports[i]
	if orbit.system!="tide": orbit.select("tide")
	cabin.hide()
	drive.pos = Pilot.anchor(i)+Pilot.normal(i)*3.5
	drive.attitude = Pilot.frame(i)
	drive.hull = run.hull
	drive.third = run.get("chase",false)
	drive.center = Orbit.TIDE
	drive.radius = Pilot.R
	drive.rocks = orbit.rocks
	orbit.update_view(drive.pos,drive.attitude,0.)
	# Rebase the floating origin for walking. The globe, ship and pier keep
	# their relative transforms. Only the local deck has active colliders.
	orbit.sector.position += Vector3(0,-480,0)-shore.global_position
	orbit.ours.position = shore.to_global(Vector3.UP*3.5)
	orbit.ours.show()
	orbit.ours.gear.show()
	orbit.ours.power(0.)
	shore.walkable(true)
	orbit.sector.reset_physics_interpolation()
	for k in targets: targets[k].on = false
	for key in ["pier","depart","winch0","winch1"]:
		if targets.has(key):
			targets[key].queue_free()
			targets.erase(key)
	targets.depart = Thing.put(shore,shore.to_global(Shore.HATCH),"Take off",_depart,3.1)
	var jobs := [_phone,_array_listen,_salvage_case]
	targets.pier = Thing.put(shore,shore.to_global(Shore.STATION),["Answer the night phone","Tune the hydrophones","Open the salvage cage"][i],jobs[i],2.98)
	if i==2:
		for j in 2:
			targets["winch"+str(j)] = Thing.put(shore,shore.to_global(Shore.WINCH[j]),"Haul "+("port" if j==0 else "starboard")+" cable",_winch.bind(j),2.77)
	_port_targets()
	air_of("air_high")
	panel.mode = ""
	panel.queue_redraw()
	player.show()
	player.free = true
	player.looking = true
	player.seated = false
	player.let_go()
	player.cam.far = 4500.
	player.cam.current = true
	player.velocity = Vector3.ZERO
	player.surface = "metal"
	var forward := on_pad or stage=="pier"
	player.position = shore.to_global(Vector3(0,.07,-16.7 if forward else -43.))
	player.face(0. if forward else PI,-.027)
	player.reset_physics_interpolation()
	mode = "walk"
	_sync()
	hint()
	if on_pad and i==0 and stage=="pier": chat(["arc71"])

func _port_targets() -> void:
	targets.pier.on = stage=="pier" and (run.site!=2 or run.raised==2)
	targets.depart.on = true
	if run.site==2:
		for j in 2: targets["winch"+str(j)].on = stage=="pier" and run.raised==j

func _ground_task() -> String:
	match int(run.site):
		1: return "Tune the three hydrophones at the end of the jetty."
		2:
			if run.raised==0: return "A cage is caught under the wreck. Start the port winch."
			if run.raised==1: return "Take up the slack on the starboard cable."
			return "Open the cage from the end of the pier."
	return "Someone’s calling from the end of the pier. Follow the lamps."

func _winch(j: int) -> void:
	if mode!="walk" or j!=run.raised: return
	run.raised += 1
	shore.raised = run.raised
	Sfx.ui("strain",-6,.85)
	Controls.buzz(81,.4)
	_port_targets()
	_checkpoint("pier")
	hint()

func _salvage_case() -> void:
	if mode!="walk" or run.raised<2: return
	_hold("receiver")
	shore.cam.look_at_from_position(shore.to_global(Vector3(3.3,2.5,-48.)),shore.to_global(Vector3(-1,2.3,-56.)))
	shore.cam.current = true
	player.hide()
	Sfx.ui("latch",-6)
	await Voice.speak("six2",null,"Radio")
	await Voice.speak("six4",null,"Radio")
	_hold("salvage")
	panel.mode = mode
	hud.choose(radio_choices().map(func(o):return o[0]))

func _reel(answer: String) -> void:
	if mode!="salvage": return
	_hold("reply")
	run.reel = answer
	if answer=="send":
		run.evidence.append("We sent Marsh’s supper call to the address inside the lid. A child asked us to play it again.")
		await Voice.speak("bell17",null,"Radio")
	else:
		run.evidence.append("We kept Marsh’s tape. The cage held one bent spoon, still warm.")
		await Voice.speak("tp4",null,"Radio")
	_complete_port()

func _array_listen() -> void:
	if mode!="walk" or stage!="pier": return
	_hold("receiver")
	shore.cam.look_at_from_position(shore.to_global(Vector3(0,2.4,-45.)),shore.to_global(Vector3(0,22.,-89.)))
	shore.cam.current = true
	player.hide()
	await Voice.speak("arc72",null,"Ship")
	await Voice.speak("arc73",null,"Ship")
	_hold("sonar")
	_locks = 0
	_wrong = 0.
	panel.bar = 0.
	panel.mode = mode
	hud.action = "PING"

func _sonar_tick(dt: float) -> void:
	_wrong = maxf(0.,_wrong-dt)
	panel.bar = fposmod(panel.bar+dt*(.32+.054*_locks),1.)
	panel.sight.x = [.37,.74,.51][_locks]
	panel.sight.y = [.125,.103,.082][_locks]
	panel.step = _locks
	panel.ok = absf(panel.bar-panel.sight.x)<=panel.sight.y
	panel.fault = _wrong>0.
	if not Controls.tapped("use"): return
	if not panel.ok:
		_wrong = .49
		Sfx.ui("alarm",-18)
		return
	Sfx.ui("ping",-7,.84+_locks*.13)
	_locks += 1
	panel.bar = 0.
	_wrong = 0.
	if _locks==3:
		_hold("receiver")
		run.evidence.append("Three echoes came back from the sea. The third had a pulse and our hull number. It was climbing.")
		hud.tell("The third echo is moving. It’s broadcasting our hull number.",5.)
		await Voice.speak("y2",null,"Radio")
		_complete_port()

func _complete_port() -> void:
	if run.site not in run.sites: run.sites.append(run.site)
	_checkpoint("depart")
	_surface_start()
	if run.sites.size()==3: hud.tell("All three bearings agree. Follow the signal into high orbit when ready.",6.)

func _phone() -> void:
	if mode!="walk" or stage!="pier": return
	_hold("receiver")
	shore.heard = true
	shore.cam.look_at_from_position(shore.to_global(Vector3(.4,2.18,-43.)),shore.to_global(Vector3(0,6.4,-106.)))
	shore.cam.current = true
	player.hide()
	Sfx.ui("click_on",-4)
	await Voice.speak("bell56",null,"Ship")
	await Voice.speak({"erase":"bell45","send":"bell48","keep":"bell46"}.get(run.old,"bell46"),null,"Radio")
	Sfx.ui("knock",-4)
	await Voice.speak("six5",null,"Radio")
	mode = "light"
	panel.mode = "light"
	_sync()
	hud.choose(radio_choices().map(func(o):return o[0]))

func _switch_light(how: String) -> void:
	if mode!="light": return
	_hold("reply")
	run.light = how
	shore.lit = how=="lamp"
	var record := "The hotel played our call from Mars. "
	if shore.lit:
		record += "We left a lamp on for Okafor. Something was waiting outside."
	else:
		record += "We cut the line. A guest in room eight tapped on the glass."
	run.evidence.append(record)
	Sfx.ui("breaker",-5)
	await wait(.65)
	await Voice.speak("far25" if shore.lit else "bell37",null,"Radio")
	_complete_port()

func _depart() -> void:
	if mode!="walk" or stage not in ["depart","pier","roam"]: return
	var wild := stage=="roam"
	_hold("liftoff")
	player.hide()
	Sfx.ui("ignition",-9)
	if wild: tides.end()
	else: shore.walkable(false)
	for key in targets: targets[key].on = false
	orbit.ours.position = orbit.origin
	orbit.update_view(drive.pos,drive.attitude,0.)
	await _gear(-1 if wild else run.site,false)
	tides.walk.pontoon.hide()
	orbit.ours.gear.hide()
	ocean.nav = 3
	for offset in range(1,4):
		var j := (int(run.site)+offset)%3
		if j not in run.sites:
			ocean.nav = j
			break
	if wild and tides.data.active>=0: ocean.nav = 4+int(tides.data.active)
	if wild and tides.data.active==-2:
		ocean.nav = Pilot.PIN
		run.pin = tides.data.sites[tides.data.home].n
		ocean.pin = Jobs.Walk.read(run.pin)
	run.nav = ocean.nav
	ocean.enter(drive)
	drive.assist = true
	drive.bank = 0.
	_checkpoint("free" if practice else "listen",0,true)
	cabin.change(false,true)
	cabin.set_power(3)
	if practice: _select_can()
	if not Game.testing and not _sound: _sound = Sfx.loop("hum",self,-32.,"Suit") as AudioStreamPlayer
	_helm()
	hud.tell("Next course    /    "+Pilot.NAMES[ocean.nav]+"    •    Cruise to follow or steer to explore.",4.4)

func _swim() -> void:
	if mode!="walk" or stage not in ["pier","depart"]: return
	_hold("swim")
	shore.walkable(false)
	for k in targets: targets[k].on = false
	var i := int(run.site)
	run.mooring = true
	run.berth = [Jobs.Walk.write(Pilot.normal(i)),Jobs.Walk.write(-Pilot.frame(i).z)]
	run.erase("walker")
	_checkpoint("roam")
	_resume()
	hud.tell("Off the starboard ladder. PACK can guide you back.",4.)

func _ladder() -> void:
	if mode!="walk" or not run.get("mooring",false): return
	_hold("ladder")
	tides.end()
	run.erase("mooring")
	_checkpoint("depart" if run.site in run.sites else "pier")
	_surface_start()

func _shore_walk() -> void:
	if player.position.y<shore.global_position.y-1.:
		_swim()
		return
	hud.point_at = goal()
	hud.point_t = .4
	if stage=="pier" and player.position.z< -30. and once("pier"+str(run.site)):
		Sfx.ui("knock",-6,.84)
		hud.tell(["The footprints go both ways. Yours are still dry.","Each dish points at a different patch of empty sky.","Something in the cage is tapping a spoon against the bars."][run.site],4.)

func music_now() -> Array:
	if stage in ["run", "escape"] and mode != "film":
		return ["music_chase", -13.0]
	if stage in ["nine", "out", "book", "box", "dock"]:
		return ["music_twin", -13.0]
	if stage in ["listen", "roam", "pier", "depart"]:
		return ["music_ocean", -13.0]
	if stage in ["field", "board", "cool", "bus", "lens"]:
		return ["music_dish", -15.0]
	return ["music_fly", -14.0]

## For the developer menu.
func showpieces() -> Array:
	match leg:
		2: return [["Breakfast",_jump_to.bind("box",0)],["The way out",_jump_to.bind("escape",0)]]
		3: return [["The chase",_jump_to.bind("run",1)],["The last round",_jump_to.bind("run",3)],["The way down",_jump_to.bind("mars",0)]]
	return []

func _jump_to(where: String,i: int) -> void:
	if film or practice: return
	_hold("film")
	_checkpoint(where,i)
	run.index = i
	if guests:
		guests.clear()
		guests.seat(7 if where=="escape" else 3)
	_reset()
	_resume()
