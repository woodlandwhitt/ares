extends Level
## Walkabout 12. Reg follows the one voice the flight recorder never caught.
const Gallery := preload("res://scripts/world/song_gallery.gd")
enum { INTAKE, WIND, WARD, LISTEN, NEST, RETURN, OUT }
const STEPS := ["Find the rising call","Cross the duct","Inspect the cage","Trace the call","Behind the grille","Get back to the diner"]
const LETTERS := ["A","B","C"]
const WITNESS := [
	"REG   /   Exhibit one. Where were you on day fifty-two? I see. Sedentary. An excellent alibi.",
	"REG   /   Exhibit two has a seed under it. Whoever cleaned this place swept round the evidence.",
	"REG   /   Exhibit three was holding a door open. Scratches underneath. Someone small kept trying to get out.",
	"REG   /   Exhibit four. Same green paint as the perch. They took the cage apart to let her choose."
]
const TRAIL := [
	"The water dish is dry. A feather is caught in the valve. Someone kept filling it after the crew stopped eating.",
	"A ration tin with six sets of initials. A seventh line is made of little dents along the lid.",
	"A square of blanket wired across the grille. A tiny door in the middle, hinged both ways.",
	"Under the night-light, a child's drawing. Six people and a yellow bird. The bird is bigger than the ship."
]
const MEMORY := {
	"soup":"Reg puts down his spoon. Two chirps from the service hatch. The spoon answers on its own.",
	"wait":"A whistle from the empty booth. The reservation slip flutters towards the air return.",
	"claim":"Reg brings the empty cage. Something whistles inside it. The duct whistles back."
}
const REPLY := {
	"send":"Reg opens the line. The diner hears her. A second shutter lifts, and every suit in the ward turns his way.",
	"keep":"Reg pulls the tape. ‘They've had enough of being played back.’ He can keep the line quiet if he stands still.",
	"free":"Every shutter lifts. Reg sends his own voice down a side pipe. The suits can follow it. She gets the rest of the sky."
}
const ENDING := {
	"send":"The diner speaker whistles. A spoon taps twice at every empty table. Reg takes a seat.",
	"keep":"Reg slips the blank tape into his pocket. For once, the empty seats stay empty.",
	"free":"A warm draft lifts the napkins. The bird whistles all the way up to camp. Reg whistles back."
}
var gallery: Gallery
var book: Dictionary
var run: Dictionary
var stage := INTAKE
var mode := "walk"
var ports: Array[Thing] = []
var stones: Array[Thing] = []
var cage: Thing
var nest: Thing
var exit_pad: Thing
var fourth: Thing
var switch_time := -1.0
var knocks := 0
var hosts: Array[Host] = []
var snags := [Vector3(0,-46,1.6),Vector3(-10.6,-46,1.2),Vector3(10.6,-46,1.2)]
var folded := false
var blasting := false
var wind_time := 0.0
var echo := 0.0
var dwell := 0.0
var _repeat := 0.0
var _fake := false
var _direction := -1
var _direction_t := 0.0
var _refresh := 0.0
var _voice: AudioStreamPlayer3D
var _wind: Node
var _near_grille := false
var _briefed := false
var _cold := false
var _chase := false
var _home_stretch := false

func _ready() -> void:
	chapter = "bird"
	Game.progress.walkabout_current = chapter
	book = Game.progress.get_or_add(chapter,{})
	var fresh := not book.has("run")
	if fresh:
		var previous: Dictionary = Game.progress.get("street",{})
		var route := [0,1,2,3]
		route.shuffle()
		if route.front()==book.get("last_pipe",-1):
			route.reverse()
		var lane := (int(book.get("last_gate", randi_range(0,2)))+randi_range(1,2))%3
		book.run = {"gate":lane,"route":route.slice(0,3),"step":0,"tracks":0,"found":[],
			"rescues":0,"errors":0,"time":0.0,"evidence":[],"answer":"",
			"meal":previous.get("answer","soup"),"link":previous.get("link","silent"),
			"found_bird":Game.progress.done.get("bird",false),"lost":Game.progress.done.get("lost_reg",false),
			"ride":Game.progress.get("road",{}).get("answer","")}
	run = book.run
	stage = int(run.step)
	base("reg")
	Game.returning = false
	Game.save()
	gallery = Gallery.new()
	add_child(gallery)
	gallery.build()
	player.surface = "grate"
	var beam := SpotLight3D.new()
	player.cam.add_child(beam)
	beam.spot_angle = 37
	beam.spot_range = 18
	beam.light_color = Color("ffe3be")
	beam.light_energy = 4.7
	hud.playing = true
	hud.claims = {}
	hud.display = 1
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[3] = true
	air_of("air_hall" if stage in [WARD,LISTEN,NEST] else "air_duct",-4)
	if not Game.testing:
		_wind = Sfx.loop("wind",self,-60,"World")
	for i in 3:
		ports.append(Thing.put(self,Gallery.MOUTH[i],"Try duct "+LETTERS[i],_try_gate.bind(i),2.65))
	for i in Gallery.ROCKS.size():
		stones.append(Thing.put(self,gallery.witnesses[i],"Interview rock %d"%(i+1),_interview.bind(i),2.9))
	cage = Thing.put(self,Gallery.CAGE,"Read the patient card",_inspect,3.2)
	nest = Thing.put(self,Gallery.NEST,"Look inside the nest",_meet,3.2)
	exit_pad = Thing.put(self,Gallery.HOME,"Return to the diner",_finish,3.0)
	# Only three outlets sing. The last one shares a circuit with the night desk.
	var unused := 6 - int(run.route[0]) - int(run.route[1]) - int(run.route[2])
	fourth = Thing.put(self,Gallery.PIPES[unused],"Call the night desk",_dial,2.85)
	_spawn()
	_restore()
	_checkpoint()
	if stage==RETURN:
		_escape_state()
	Game.fade(0,0.9)
	if fresh:
		_intro()
	else:
		_briefed = true
		hint()

func _intro() -> void:
	await hud.chapter_title(chapter,3.35)
	if stage != INTAKE or over:
		return
	_briefed = true
	if run.found.is_empty():
		hud.tell(MEMORY.get(run.meal,MEMORY.soup),5.4)
	_repeat = 0
	await wait(5.5)
	if stage==INTAKE and run.found.is_empty():
		hud.tell("The real call ends on a rising whistle. Turn to listen. The other vents play it backwards.",6.8)

func _spawn() -> void:
	for i in (1 if Game.settings.difficulty==0 else 2):
		var h := Host.new()
		h.level = self
		h.id = ["hale","lindqvist"][i]
		h.pace = 0.89
		h.zone = Rect2(-12.7,-58.8,25.4,25.4)
		h.awake = false
		add_child(h)
		h.body = HostBody.new()
		h.add_child(h.body)
		hosts.append(h)

func _lane() -> float:
	return Gallery.MOUTH[int(run.gate)].x

func _return_lane() -> int:
	return (int(run.gate)+1)%3 if run.answer=="send" else int(run.gate)

func _reset_hosts() -> void:
	for i in hosts.size():
		var h := hosts[i]
		h.position = Vector3(-7 if i==0 else 7,0,-52 if i==0 else -40)
		h.rotation.y = 0 if i==0 else PI
		h.reset_physics_interpolation()

func _checkpoint() -> void:
	_reset_hosts()
	var at := Vector3(0,0,6.2)
	var yaw := 0.0
	match stage:
		WIND: at = Vector3(_lane(),0,-11.5)
		WARD: at = Vector3(_lane(),0,-34)
		LISTEN: at = Vector3(0,0,-42)
		NEST: at = Vector3(0,0,-56)
		RETURN:
			at = Vector3(0,0,-62.5)
			yaw = PI
	player.position = at+Vector3.UP*0.06
	player.velocity = Vector3.ZERO
	player.face(yaw,-0.035)
	player.reset_physics_interpolation()
	echo = 7.0
	_repeat = 0.5
	dwell = 0
	_fake = false

func _restore() -> void:
	for i in ports.size():
		ports[i].on = stage==INTAKE
		if (stage>=WIND and i==int(run.gate)) or (stage==RETURN and i==_return_lane()):
			gallery.open_gate(i,true)
	for i in stones.size():
		stones[i].on = not _found(i) and stage<RETURN
	cage.on = stage==WARD
	nest.on = stage==NEST
	_desk_light()
	exit_pad.on = stage==RETURN
	if stage>=NEST:
		gallery.open_gate(3,true)
	if stage==RETURN:
		gallery.emergency(true)
	for h in hosts:
		h.awake = stage in [LISTEN,NEST,RETURN]
		h.visible = stage>=WIND
	_refresh = 0

func _step(next: int) -> void:
	stage = next
	run.step = stage
	if stage==WIND:
		gallery.open_gate(int(run.gate))
	if stage==NEST:
		gallery.open_gate(3)
	if stage==RETURN and _return_lane()!=int(run.gate):
		gallery.open_gate(_return_lane())
	_stop_call()
	_fake = false
	_direction = -1
	_repeat = 0.4
	hud.point_t = 0
	_briefed = true
	Game.save()
	_restore()

func _found(i: int) -> bool:
	return run.found.any(func(x):return int(x)==i)

func _record(line: String, seconds := 6.0) -> void:
	if not line in run.evidence:
		run.evidence.append(line)
	hud.tell(line,seconds)
	Game.save()

func _interview(i: int) -> void:
	if mode!="walk" or not stones[i].on or switch_time>=0:
		return
	run.found.append(i)
	stones[i].on = false
	Sfx.ui("paper",-7)
	_record(WITNESS[i])
	if run.found.size()==4:
		Patches.give("witness")
		_fourth()
	if not Radio.busy():
		Voice.speak(["q19","q20","q21","ba78"][i],null,"Suit")
	_refresh = 0

func _fourth() -> void:
	await wait(5.85)
	if mode=="walk" and stage<RETURN and hud.note==WITNESS[int(run.found.back())]:
		hud.tell("Four witnesses agree. The little door swung both ways. Reg can open the air return.",6)

func _try_gate(i: int) -> void:
	if stage!=INTAKE or mode!="walk":
		return
	if i!=int(run.gate):
		run.errors = int(run.errors)+1
		Game.save()
		Sfx.at("palm",Gallery.MOUTH[i],-3,0.76)
		hud.tell("A palm strikes the other side. That whistle fell. Listen for the one that rises.",5)
		_sound(int(run.gate),true)
		return
	_step(WIND)
	_record("Tiny claw marks on the inside latch. Reg puts one talon in the groove. Someone pushed this open every day." if not run.lost else "A cry for help in Reg’s own voice. The last time he heard that, he got separated from Gary. This time he keeps walking.",6.5)
	Voice.speak("q26",null,"Suit")

func _in_wind() -> bool:
	return player.position.z < -12.0 and player.position.z > -31.8

func _wings(close: bool) -> void:
	folded = close
	player.speed_scale = 0.18 if close else 1.0
	_refresh = 0

func _draft(dt: float) -> void:
	wind_time = fposmod(wind_time+dt,7.0)
	var active := wind_time>4.2 and stage==WIND
	if active!=blasting:
		blasting = active
		gallery.gust(active)
		if _wind:
			_wind.volume_db = -12 if active else -60
		if active and _in_wind():
			Controls.buzz(60,0.45)
			if not _cold:
				_cold = true
				hud.tell("Tap FOLD to brace. Your wings open again when the fan slows down.",5)
	if not active and folded:
		_wings(false)
	if stage==WIND and player.position.z < -32.5:
		_wings(false)
		_step(WARD)
		_record("WARD 07. Reg counts the places again. The humans had six bunks. The seventh patient had a perch.")
		Voice.speak("q15",null,"Suit")
		air_of("air_hall",-4)
	if stage==WIND and _in_wind() and not _near_grille:
		_near_grille = true
		hud.tell("Red lights mean headwind. Tap FOLD to hold your ground. Your wings open when it passes.",6)

func _physics_process(_dt: float) -> void:
	if not over and stage==WIND and blasting and not folded and _in_wind() and mode=="walk":
		player.velocity.z = 3.8 if int(Game.settings.difficulty)>0 else 2.2

func _inspect() -> void:
	if stage!=WARD or mode!="walk":
		return
	_step(LISTEN)
	_record("PATIENT 07   /   Released to Delacroix. She could fly to the hold and back. Find her rising call and stand still beside it.",7)
	if run.link=="call":
		_transmit()
	else:
		Voice.speak("v29" if run.found_bird else "q15",null,"Suit")
	echo = 7.5
	_repeat = 3.4

func _pipe() -> int:
	return int(run.route[int(run.tracks)])

func _stop_call() -> void:
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.queue_free()
	_voice = null
	_direction_t = 0

func _sound(index: int, real: bool) -> void:
	_stop_call()
	var at: Vector3 = Gallery.MOUTH[index] if stage==INTAKE else Gallery.PIPES[index]
	_direction = index
	_direction_t = 3.15
	_fake = not real
	_repeat = 4.05
	gallery.pulse(index if stage==INTAKE else 3+index)
	# A physical whistle is never a radio transmission. Parent it to the level
	# so pausing freezes sound and subtitles together, and leaving stops it.
	_voice = AudioStreamPlayer3D.new()
	_voice.stream = Sfx.get_stream("bird_call" if real else "bird_copy")
	_voice.unit_size = 13
	_voice.volume_db = -1
	_voice.bus = "World"
	_voice.panning_strength = 1.7
	add_child(_voice)
	_voice.global_position = at
	if not Game.testing:
		_voice.play()
	_refresh = 0

func _listen(dt: float) -> void:
	_repeat -= dt
	_direction_t = maxf(0,_direction_t-dt)
	if _repeat<=0:
		var target := int(run.gate) if stage==INTAKE else _pipe()
		var mimic: bool = not _fake and _direction>=0 and Game.settings.difficulty!=0
		var count := 3 if stage==INTAKE else 4
		_sound((target+1)%count if mimic else target,not mimic)
	if stage!=LISTEN:
		return
	var p: Vector3 = Gallery.PIPES[_pipe()]
	var at_pipe := player.position.distance_to(p)<3.25
	var still := player.velocity.slide(Vector3.UP).length()<0.52
	dwell = minf(dwell+dt,1.3) if at_pipe and still else maxf(0,dwell-2*dt)
	hud.ring = dwell/1.3 if dwell>0 else -1.0
	if dwell<1.3:
		return
	_record(TRAIL[_pipe()])
	silence()
	Sfx.at("flap_0",p,-4,1.3)
	Controls.buzz(55,0.42)
	run.tracks = int(run.tracks)+1
	dwell = 0
	hud.ring = -1
	_stop_call()
	_direction = -1
	_repeat = 1.4
	echo = 5.0
	if int(run.tracks)==1 and run.ride=="knock":
		# On the road Gary taught a passenger to knock. Here it buys Reg time.
		echo += 6.0
		_warning(p)
	if int(run.tracks)==3:
		_step(NEST)
		_reveal()
	else:
		Game.save()

func _warning(p: Vector3) -> void:
	Sfx.at("knock",p,-4)
	await wait(0.4)
	Sfx.at("knock",p,-4)
	await wait(4.7)
	if stage==LISTEN and mode=="walk" and int(run.tracks)==1:
		hud.tell("Two taps. Gary's hitchhiker is holding the line quiet. Move now.",4.3)

func _reveal() -> void:
	await wait(4.8)
	if stage==NEST and mode=="walk" and switch_time<0 and fourth.on:
		Sfx.at("bird_call",Gallery.NEST,-2,1,17)
		hud.tell("RETURN is open. One speaker never sang. Its amber lamp is calling the night desk.",6.4)

func _desk_light() -> void:
	fourth.on = stage==NEST and not run.get("night",false) and switch_time<0
	gallery.desk(Gallery.PIPES.find(fourth.position),fourth.on)

func _dial() -> void:
	if not fourth.on or mode!="walk":
		return
	silence()
	switch_time = 0
	knocks = 0
	_desk_light()
	hud.point_t = 0
	hud.tell("CUT MIC after two knocks to unlock the log. The suits can hear this too.",5)
	# Only replay a full archive tape the player already found in the ship.
	var clip := "tp1" if "tp1" in Game.progress.heard else "q76"
	Radio.say(clip,fourth.position,{"world":true,"loud":true,"bus":"Ship","tape":false})
	_refresh = 0

func _night_shift(dt: float) -> void:
	switch_time += dt
	if not Radio.busy() or switch_time>=3.5:
		_hang_up(false)
		return
	if knocks<2 and switch_time>=0.9+knocks*1.0:
		knocks += 1
		Sfx.at("knock",fourth.position,0,0.86)
		Controls.buzz(80,0.55)
		gallery.pulse(3+Gallery.PIPES.find(fourth.position))
		hud.tell("First knock. CUT MIC on the next." if knocks==1 else "Second knock! CUT MIC now.",2)
		_refresh = 0

func _hang_up(cut: bool) -> void:
	silence()
	switch_time = -1
	echo = 8
	Sfx.ui("cutoff",-6)
	if cut and knocks==2:
		run.night = true
		echo = 17.0
		Sfx.at("spoons",fourth.position,-3)
		_record("DELACROIX   /   03.58. I tap twice with the good spoon. She answers. I told the others she was scared of the dark.",8)
		_record_after()
		Patches.give("night_desk")
	else:
		hud.tell("The log stayed locked. Try again. Cut the mic just after the second knock.",5)
	_desk_light()
	_refresh = 0

func _record_after() -> void:
	var reply := "REG   /   She was watching over you, wasn’t she? I did the same for Gary. Told him I was checking his pulse."
	run.evidence.append(reply)
	Game.save()
	await wait(7.9)
	if stage==NEST and mode=="walk" and hud.note.begins_with("DELACROIX"):
		Sfx.at("bird_call",Gallery.CAGE,-3,1,17)
		hud.tell(reply,7.5)

func _meet() -> void:
	if stage!=NEST or mode!="walk" or switch_time>=0:
		return
	mode = "story"
	silence()
	player.free = false
	player.watch(Gallery.NEST+Vector3.UP*0.56,0.7)
	hud.point_t = 0
	hud.list = []
	if not run.get("met",false):
		_record("Delacroix kept a flight log in the nest. ‘Day 52. She flew back to the hold to be with us. Left the little door open.’",6)
		await wait(5.7)
		Voice.speak("q24",null,"Suit")
		await wait(3.8)
		Sfx.at("bird_call",Gallery.NEST,-2.0,1,8)
		await wait(1.7)
		_record("Two chirps. A little rising ‘hello’. Her own voice. Reg turns the recorder over. It has no microphone.",6.0)
		await wait(5.9)
		if run.found_bird:
			_record("REG   /   I called you an interesting bone. I'm sorry. It's easier to write that down than to say I was too late.",7)
		else:
			_record("REG   /   I counted six patients in that hold. I went right past you. I'm sorry, small one. Seven. I'll write seven.",7)
		await wait(6.5)
		Sfx.at("flap_2",player.position+player.cam.global_basis.z*1.6,-3)
		Controls.buzz(44,0.45)
		run.met = true
		Game.save()
	mode = "answer"
	_prompt()

func _prompt() -> void:
	var all: bool = run.found.size()==4
	hud.tell("The vane turns to face you. The vent can carry her call home." if all else "Four witnesses know another way. Stay to question them, or decide what to do with her call.",45)
	hud.choose(radio_choices().map(func(q):return q[0]))

func radio_choices() -> Array:
	if mode!="answer":
		return []
	var choices := [["Let camp hear her.",_reply.bind("send")],["Keep it between us.",_reply.bind("keep")]]
	if run.found.size()==4:
		choices.append(["Open the air return.",_reply.bind("free")])
	choices.append(["Step away.",_back])
	return choices

func _back() -> void:
	player.let_go()
	player.free = true
	mode = "walk"
	hud.note_t = 0
	_refresh = 0

func _reply(answer: String) -> void:
	if mode!="answer" or (answer=="free" and run.found.size()!=4):
		return
	run.answer = answer
	_back()
	_step(RETURN)
	_record(REPLY[answer])
	air_of("air_duct",-2)
	Sfx.ui("power_down",-5)
	Controls.buzz(110,0.5)
	_escape_state()
	if answer=="send":
		_transmit()
	elif answer=="free":
		Sfx.at("bird_call",Gallery.NEST,-4,1,8)
		# The side pipe starts transmitting as Reg enters the ward.

func _escape_state() -> void:
	run.diverted = false
	echo = {"send":4.5,"keep":11.0,"free":15.0}[run.answer]
	if run.answer=="free":
		for i in 3:
			gallery.open_gate(i)
	if run.answer=="send":
		gallery.open_gate(_return_lane())

func _finish() -> void:
	if stage!=RETURN or mode!="walk" or over:
		return
	over = true
	stage = OUT
	silence()
	hud.playing = false
	player.free = false
	hud.point_t = 0
	hud.list = []
	book.answer = run.answer
	book.last_gate = int(run.gate)
	book.last_pipe = int(run.route[0])
	book.evidence = run.evidence.duplicate()
	book.best = minf(float(run.time),float(book.get("best",INF)))
	var endings: Array = book.get_or_add("replies",[])
	if not run.answer in endings:
		endings.append(run.answer)
	book.erase("run")
	Game.save()
	Patches.give("pretty")
	if int(run.errors)==0 and int(run.rescues)==0:
		Patches.give("by_ear")
	if endings.size()==3:
		Patches.give("flock")
	Sfx.ui("door",-4)
	if run.answer=="send":
		Sfx.ui("spoons",-6)
	elif run.answer=="free":
		Sfx.ui("bird_call",-6)
	hud.tell(ENDING[run.answer],6)
	await wait(6)
	await hud.title("PRETTY BIRD    /    %d OF 4 WITNESSES"%run.found.size(),"CASE CLOSED",3.1)
	Sfx.ui("kettle_start",-9,0.84)
	hud.tell("Back at camp, Buttons asks for five more minutes. His eyes are closed. The voice comes from inside the kettle.",7)
	await wait(7.0)
	if not Game.testing:
		Game.go("res://scenes/title.tscn")

func _transmit() -> void:
	if Radio.busy():
		return
	Radio.say("q75" if stage==RETURN else "q76",player,{"copy":true,"tape":false})
	echo = 5.4 if stage==RETURN and run.answer=="send" else 8.2
	if Game.settings.difficulty==0:
		echo += 4.0

func _warden(dt: float) -> void:
	if not stage in [LISTEN,NEST,RETURN]:
		return
	if switch_time>=0:
		_night_shift(dt)
		return
	if stage==RETURN and player.position.z > -32.5 and not _home_stretch:
		_home_stretch = true
		if Radio.busy():
			silence()
		Sfx.at("air_out",player.position,-7)
		hud.tell("The diner is straight through. Push the orange door.",4.2)
	if player.position.z > -32.5 or player.position.z < -59.8:
		return
	if stage==RETURN:
		if not _chase:
			_chase = true
			Sfx.at("palm",player.position+Vector3(0,1,-2),-2)
			match run.answer:
				"send": hud.tell("The line is live. CUT MIC freezes the suits. Watch for blue above the diner passages.",6)
				"keep": hud.tell("Hold still to keep the line quiet. CUT MIC if you hear your voice.",6)
				"free": hud.tell("Your voice is coming from a side pipe. Slip past while they follow it.",6)
		if run.answer=="keep" and player.velocity.slide(Vector3.UP).length()<0.5:
			echo = minf(11.0,echo+dt*1.35)
			return
		if run.answer=="free":
			if not run.get("diverted",false):
				run.diverted = true
				Radio.say("q24",Gallery.PIPES[0],{"loud":true,"world":true,"tape":false})
			return
	echo -= dt
	if echo<=0:
		_transmit()

func path(a: Vector3,b: Vector3) -> PackedVector3Array:
	# The central cage is solid. Walk first to a corner on this side of it.
	var route := PackedVector3Array([a])
	var mid := Vector3(0,0,-46)
	var p := Geometry3D.get_closest_point_to_segment(mid,a,b)
	if mid.distance_to(p)<1.85:
		var side := 1.0 if a.x+b.x>=0 else -1.0
		if absf(a.z-b.z)>=absf(a.x-b.x):
			if absf(a.z+46)>1.9:
				route.append(mid+Vector3(side*2.2,0,signf(a.z+46)*2.2))
			route.append(mid+Vector3(side*2.2,0,signf(b.z+46)*2.2))
		else:
			side = 1 if a.z+b.z>=-92 else -1
			if absf(a.x)>1.9:
				route.append(mid+Vector3(signf(a.x)*2.2,0,side*2.2))
			route.append(mid+Vector3(signf(b.x)*2.2,0,side*2.2))
	route.append(b)
	return route

func open_at(p: Vector3) -> bool:
	return absf(p.x)>1.35 or absf(p.z+46)>1.35

func caught(_by: Node) -> void:
	if mode!="walk" or over or Game.has_meta("safe"):
		return
	mode = "rescued"
	switch_time = -1
	_desk_light()
	run.rescues = int(run.rescues)+1
	Game.save()
	player.free = false
	silence()
	_stop_call()
	Sfx.ui("caught",-5)
	hud.ring = -1
	await Game.fade(1,0.32)
	await wait(0.5)
	_checkpoint()
	mode = "walk"
	player.free = true
	Game.fade(0,0.75)
	hud.tell("A wing brushes your cheek. You're clear. CUT MIC when your own voice comes back.",5)

func ability() -> void:
	if over or mode!="walk":
		return
	if switch_time>=0:
		_hang_up(true)
	elif Radio.busy():
		silence()
		Sfx.ui("cutoff",-6)
		echo = 7.5
	elif stage==WIND:
		if blasting:
			_wings(not folded)
		else:
			hud.tell("The air is calm. Cross now. Fold your wings when the lights turn red.",3.8)
	elif stage==INTAKE or stage==LISTEN:
		_briefed = true
		_sound(int(run.gate) if stage==INTAKE else _pipe(),true)
	elif stage in [WARD,NEST]:
		var nearest := INF
		var witness: Thing
		for t in stones:
			if t.on and player.position.distance_to(t.position)<nearest:
				nearest = player.position.distance_to(t.position)
				witness = t
		hud.point_at = witness if witness else (fourth if fourth.on else goal())
		hud.point_t = 6
		if witness:
			hud.tell("Reg requests a statement. Follow the arrow to the next witness.",4)
		elif fourth.on:
			hud.tell("Optional call. The amber speaker leads to Delacroix’s night log. Or take the open grille to the nest.",6)
	else:
		help_out()

func goal() -> Variant:
	match stage:
		INTAKE: return ports[int(run.gate)]
		WIND: return Vector3(_lane(),1,-33.4)
		WARD: return cage
		LISTEN: return Gallery.PIPES[_pipe()]
		NEST: return nest
		RETURN:
			if player.position.z < -32:
				return Vector3(Gallery.MOUTH[_return_lane()].x,1,-31)
			if player.position.z < -10:
				return Vector3(player.position.x,1,-8.2)
			return exit_pad
	return null

func hint() -> void:
	if stage>=OUT:
		return
	hud.tell(["Find the vent with a rising whistle. Tap LISTEN to hear the real call again.",
		"Walk forward while the lights are blue. Tap FOLD when the lights turn red.",
		"Look at the open cage in the middle of the ward. Use the patient card.",
		"Follow the rising whistle. Stand still by its speaker until the circle fills. CUT MIC freezes the suits.",
		"The grille marked RETURN is open. Inspect the little bird behind it.",
		"Take duct "+LETTERS[_return_lane()]+" to the diner. Keep moving and cut the microphone."][stage],7)

func _ear() -> String:
	var pos: Vector3 = Gallery.MOUTH[_direction] if stage==INTAKE else Gallery.PIPES[_direction]
	var d := player.cam.to_local(pos)
	var angle := rad_to_deg(atan2(d.x,-d.z))
	if absf(angle)>145:
		return "Behind"
	if absf(angle)<13:
		return "Ahead"
	return "Left" if angle<0 else "Right"

func _display() -> void:
	var btn := "GUIDE"
	var line: String = ["Vent A, B or C","Cross duct "+LETTERS[int(run.gate)],"Patient card","Stand still","Return grille","Diner"][stage]
	hud.list = [["REG",line,false],["ROCKS","%d / 4"%run.found.size(),run.found.size()==4]]
	if stage in [INTAKE,LISTEN]:
		btn = "LISTEN"
		if _direction_t>0:
			hud.list.append(["FALLING" if _fake else "RISING",_ear(),false,_fake])
		else:
			hud.list.append(["CALL","Listen…",false])
	if stage==WIND:
		btn = "OPEN" if folded else "FOLD"
		hud.list.append(["FAN","Braced" if folded else ("Fold wings" if blasting else "Cross now"),false,blasting])
	if stage in [WARD,NEST]:
		btn = "WITNESS" if run.found.size()<4 else "GUIDE"
	if stage==NEST and fourth.on and run.found.size()==4:
		btn = "NIGHT LOG"
	if switch_time>=0:
		hud.list.append(["KNOCKS","%d / 2"%knocks,knocks==2])
	if stage==LISTEN:
		hud.list.append(["TRAIL","%d / 3"%int(run.tracks),false])
	if stage in [LISTEN,NEST,RETURN]:
		if Radio.busy():
			btn = "CUT MIC"
		hud.list.append(["VOICE","On air" if Radio.busy() else "Quiet",false,Radio.busy()])
	if stage==RETURN:
		if run.answer=="free" and Radio.busy():
			hud.list[-1] = ["VOICE","Side pipe",false]
		hud.point_at = goal()
		hud.point_t = 0.6
	hud.touch.buttons.ability[0] = btn

func _process(dt: float) -> void:
	super(dt)
	if over:
		return
	if mode=="answer" and hud.choices.is_empty():
		_prompt()
	hud.touch.buttons.ability[3] = mode=="walk"
	hud.touch.buttons.jump[3] = mode=="walk" and not folded
	if mode!="walk":
		return
	run.time = float(run.time)+dt
	if stage==WIND or blasting:
		_draft(dt)
	if stage in [INTAKE,LISTEN] and _briefed:
		_listen(dt)
	_warden(dt)
	_refresh -= dt
	if _refresh<=0:
		_refresh = 0.1
		_display()
