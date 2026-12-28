extends Level
## Walkabout 13. Buttons can change the set, but only while he can't see it.
const SetPiece := preload("res://scripts/world/dream_stage.gd")
enum { INTERVIEW, AISLE, ECHO, SWITCH, TWIN, HOME, OUT }
const STEPS := ["The press conference","Behind the cameras","Two voices","Dead air","The last question","Wake up"]
const CLUES := [
	"PRESS PASS   /   A reporter's notes. ‘He shut his eyes at the exact moment the little one started shaking.’",
	"TEA ROTA   /   In Nibs’s handwriting. ‘When I got to worry number 86, he was still awake. When I got to 87, he made tea.’",
	"EXPOSURE 13   /   Kepler left the shutter open all night. Seven trails of light. Two of them never leave the same window."
]
const FIRST := {
	"send":"The diner whistle comes out of the kettle. A leaf in the front row raises its hand. Nobody else thinks this is odd.",
	"keep":"Reg’s blank tape is running. A leaf in the front row asks to go off the record.",
	"free":"Warm air pours out of the grille. Every leaf in the audience leans towards the microphone."
}
const ENDS := {
	"stay":"Nibs takes the next watch. Buttons wakes with a blanket on his shoulders. Two cups beside him. His is still warm.",
	"call":"Buttons calls the roll. Six different voices answer. Someone at the back asks for the name of the fellow with the kettle.",
	"ask":"‘Who stays awake for you?’ Nothing answers for a whole minute. Then, from very far away, a chair scrapes closer."
}
var set_: SetPiece
var book: Dictionary
var run: Dictionary
var stage := 0
var phase := 0
var mode := "walk"
var rostrum: Thing
var clock: Thing
var other: Thing
var stations: Array[Thing] = []
var notes: Array[Thing] = []
var hosts: Array[Host] = []
var line := 0
var echo := 0.0
var _refresh := 0.0
var _started := false
var _were_close := false
var _back_gate := 2
var _caller := -1

func _ready() -> void:
	chapter = "dream"
	Game.progress.walkabout_current = chapter
	book = Game.progress.get_or_add(chapter,{})
	var fresh := not book.has("run")
	if fresh:
		var lanes := [0,1,2]
		lanes.shuffle()
		if lanes[0]==book.get("last",-1):
			lanes.reverse()
		var friend := 1-int(book.get("friend",randi_range(0,1)))
		var d: Dictionary = Game.progress.done
		book.run = {"lanes":lanes, "need":[1,2,0], "friend":friend, "pad":randi_range(0,1),
			"step":0, "phase":0, "blinks":0, "misses":0, "rescues":0, "line":false, "weight":false,
			"opening":"", "answer":"", "found":[], "evidence":[], "back":2,
			"old":Game.progress.get("bird",{}).get("answer","keep"), "night":Game.progress.get("bird",{}).get("evidence",[]).any(func(s):return s.begins_with("DELACROIX")),
			"lost":d.get("lost_nibs",false), "dozed":int(d.get("dozed",0))>int(d.get("awake",0))}
	run = book.run
	stage = int(run.step)
	phase = int(run.phase)
	_back_gate = int(run.back)
	Game.returning = false
	base("buttons")
	set_ = SetPiece.new()
	add_child(set_)
	set_.build(run.lanes)
	set_.watching = player
	hud.playing = true
	hud.claims = {}
	hud.display = 1
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[3] = false
	player.surface = "hull"
	rostrum = Thing.put(self,SetPiece.PODIUM,"Take a question",_press,2.7)
	clock = Thing.put(self,SetPiece.CLOCK,"Wake up",_wake,3.3)
	other = Thing.put(self,SetPiece.TWIN+Vector3.UP*0.93,"Ask who's dreaming",_meet,3.2)
	for i in 2:
		stations.append(Thing.put(self,SetPiece.DESKS[i],"Listen to line "+str(i+1),_sample.bind(i),3.0))
	for i in 3:
		notes.append(Thing.put(self,SetPiece.NOTES[i],["Read the press pass","Check the tea rota","Examine the photograph"][i],_read.bind(i),2.8))
	_spawn()
	_restore()
	_checkpoint()
	Game.save()
	Game.fade(0,0.85)
	if fresh:
		_intro()
	else:
		_started = true
		hint()

func _exit_tree() -> void:
	Voice.doze(0.0)

func _intro() -> void:
	await hud.chapter_title(chapter,3.3)
	_started = true
	if stage!=INTERVIEW or mode!="walk":
		return
	Sfx.ui("kettle_start",-10,0.88)
	Voice.speak("o10",null,"Suit")
	hud.tell(FIRST[run.old],6.3)
	await wait(6.35)
	if stage==INTERVIEW and mode=="walk":
		hud.tell("NIBS   /   Buttons? It's been five minutes. I can't wake him up.",5)
		_guide()

func _spawn() -> void:
	for i in 2:
		var host := Host.new()
		host.level = self
		host.id = ["marsh","pruitt"][i]
		host.zone = Rect2(-7.65,-42.8,15.3,18.6)
		host.pace = 1.14
		add_child(host)
		host.body = HostBody.new()
		host.add_child(host.body)
		hosts.append(host)

func _checkpoint() -> void:
	var z: float = [6.0,1.8,-11.0,-25.4,-47.1,-51.1][stage]
	if stage==HOME:
		z = [-19.9,-39.9,-51.1][_back_gate] if _back_gate>=0 else -6.5
	player.position = Vector3(0,0.06,z)
	player.face(PI if stage==HOME else 0.0,-0.015)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	for i in 2:
		var h := hosts[i]
		h.position = Vector3(-3.7 if i==0 else 3.7,0,-40.1 if stage!=HOME else -31.8)
		h.rotation.y = PI if stage==HOME else 0
		h.reset_physics_interpolation()
	echo = 6.8 if stage!=HOME else 3.7
	_caller = -1
	_were_close = false

func _found(i: int) -> bool:
	return run.found.any(func(n):return int(n)==i)

func _restore() -> void:
	rostrum.on = stage==INTERVIEW
	other.on = stage==TWIN
	clock.on = stage==HOME
	set_.returning = stage==HOME
	set_.change(phase)
	set_.clock.text = "07   :   00" if stage==HOME else "06   :   55"
	set_.gates(run.lanes,run.need,[stage>=AISLE,run.line,run.weight])
	set_.mark_plate(int(run.pad),run.weight)
	for i in 3:
		notes[i].on = stage<TWIN+1 and not _found(i) and i==phase
		set_.flags[i].material_override = set_.coat(SetPiece.AMBER if notes[i].on else SetPiece.BLACK)
	for station in stations:
		station.on = stage==ECHO and not run.line and phase==SetPiece.CABIN
	for h in hosts:
		h.awake = stage>=SWITCH
		h.visible = stage>=ECHO
	set_.twin.gaze = player
	air_of(["air_hall","air_capsule","air_high"][phase],-3,0.45)
	_refresh = 0.0

func _save() -> void:
	run.step = stage
	run.phase = phase
	run.back = _back_gate
	Game.save()

func _step(n: int) -> void:
	stage = n
	hud.point_t = 0
	_restore()
	_save()

func _entry(text: String, secs := 6.0) -> void:
	if text not in run.evidence:
		run.evidence.append(text)
	hud.tell(text,secs)
	_save()

func _read(i: int) -> void:
	if mode!="walk" or not notes[i].on:
		return
	run.found.append(i)
	_restore()
	Sfx.ui("paper",-4)
	var message: String = CLUES[i]
	if i==1 and run.night:
		message = "TEA ROTA   /   Two dents in the spoon. Just like Delacroix’s. Nibs wrote, ‘Two taps means don’t go yet.’"
	_entry(message,7)
	if run.found.size()==3:
		Patches.give("off_air")

func _question(which: String, prompt: String) -> void:
	mode = which
	player.free = false
	hud.list = []
	hud.point_t = 0
	hud.tell(prompt,90)
	hud.choose(radio_choices().map(func(q):return q[0]))

func _resume() -> void:
	mode = "walk"
	player.let_go()
	player.free = true
	hud.choices = []
	hud.choice_rects = []
	hud.note_t = 0
	_refresh = 0

func _press() -> void:
	if mode!="walk" or stage!=INTERVIEW:
		return
	set_.react()
	Voice.speak("ba81",null,"Suit")
	var start := "You slept through the launch announcement." if run.dozed else "You kept those eyes open for the cameras."
	_question("press","LEAF   /   "+start+" When you're pretending to sleep, who are you listening for?")

func _admit(reply: String) -> void:
	run.opening = reply
	_resume()
	_step(AISLE)
	set_.react()
	if reply=="nibs":
		_entry("BUTTONS   /   Nibs. When he gets to the bottom of his list he starts again. I give him something to listen to between numbers.",7)
	else:
		_entry("BUTTONS   /   Me. If I'm asleep I can't be the one who missed a call. You can print that. Leave my name off it.",7)
	Voice.speak("n119",null,"Suit")
	_guide()
	await wait(6.7)
	if stage==AISLE and phase==0 and mode=="walk":
		hint()

func _door(i: int,back := false) -> Vector3:
	return Vector3((int(run.lanes[i])-1)*6,1.0,SetPiece.DIVIDES[i]+(1.9 if back else -1.9))

func _at_door() -> bool:
	for z: float in SetPiece.DIVIDES:
		if absf(player.position.z-z)<1.05:
			return true
	return false

func ability() -> void:
	if over or not _started or mode!="walk" or stage==INTERVIEW or not hud.choices.is_empty():
		return
	if Radio.busy():
		silence()
		_caller = -1
		echo = 7.5
		Sfx.ui("cutoff",-5)
		_refresh = 0
		return
	if _at_door():
		hud.tell("Step clear of the doorway to blink.",2.4)
		return
	mode = "blink"
	player.free = false
	player.velocity = Vector3.ZERO
	hud.point_t = 0
	Controls.buzz(28,0.32)
	Sfx.ui("leaves_1",-7,0.9)
	var pace := 0.29 if Game.settings.reduced_flash else 0.17
	var close := create_tween()
	close.tween_property(hud,"lids",1.0,pace)
	await close.finished
	Voice.doze(0.9)
	await wait(0.12)
	phase = (phase+1)%3
	run.blinks = int(run.blinks)+1
	_restore()
	_save()
	await wait(0.10)
	Voice.doze(0)
	var open := create_tween()
	open.tween_property(hud,"lids",0.0,pace)
	await open.finished
	mode = "walk"
	player.free = true
	if stage==AISLE and phase==SetPiece.CABIN and not run.get("seen",false):
		run.seen = true
		hud.tell("Twenty-four reporters. Twenty-four bedside lamps. The teal doorway just opened.",4.5)
	_guide()

func _sample(i: int) -> void:
	if mode!="walk" or not stations[i].on:
		return
	mode = "listen"
	player.free = false
	hud.point_t = 0
	line = i
	var true_line := i==int(run.friend)
	var id := "n105" if run.lost else "n97"
	if not true_line:
		id = "n105" if id=="n97" else "n97"
	Sfx.ui("click_on",-10)
	await Voice.speak(id,null,"Radio")
	if true_line:
		Sfx.at("click",stations[i].position,-1)
		Controls.buzz(55,0.5)
	var detail := "A metallic click as the switch springs back." if true_line else "The last word runs straight into the hiss. No click."
	_question("line","LINE %d   /   "%(i+1)+detail+" Which Nibs do you let in?")

func _listen_again() -> void:
	_resume()
	_sample(line)

func _trust() -> void:
	_resume()
	if line!=int(run.friend):
		run.misses = int(run.misses)+1
		Sfx.at("palm",player.position+player.cam.global_basis.z*1.9,-2)
		Voice.speak("a51",null,"Suit")
		hud.tell("A palm hits the glass behind you. That was the copy. The real switch clicks when Nibs lets go.",6)
		_save()
		return
	run.line = true
	_restore()
	Sfx.ui("power_up",-5)
	Voice.speak("a66",null,"Suit")
	var memory := "I got lost. I thought I was talking to myself out there." if run.lost else "I never got to 87. You always brought the tea at 86."
	_entry("NIBS   /   "+memory+" You were counting with me. Blink to DISH.",7)
	_guide()

func path(a: Vector3,b: Vector3) -> PackedVector3Array:
	return PackedVector3Array([a,b])

func open_at(p: Vector3) -> bool:
	return absf(p.x)<7.7 and p.z>-43 and p.z< -24

func _lure(which: int) -> void:
	if not stage in [SWITCH,HOME]:
		return
	silence()
	_caller = which
	echo = 9.0
	var source: Vector3 = SetPiece.PLATES[which]+Vector3.UP*4.5
	Radio.say("n81",source,{"loud":true,"world":true,"tape":false})
	hud.tell("Nibs’s voice plays above the "+("left" if which==0 else "right")+" plate. The suits turn to listen.",3)
	_refresh = 0

func _guards(dt: float) -> void:
	if not stage in [SWITCH,HOME] or player.position.z> -23.8 or player.position.z< -43.6:
		return
	if not run.weight:
		for h in hosts:
			if h.position.distance_to(SetPiece.PLATES[int(run.pad)])<1.38:
				run.weight = true
				silence()
				_caller = -1
				echo = 8
				_restore()
				Sfx.ui("shutter",-3)
				_entry("The lock weighs its visitor. ‘Passenger present. Pulse absent.’ Blink back to PRESS and go through.",6.7)
				_guide()
				return
	echo -= dt
	if echo<=0 and not Radio.busy():
		_caller = -1
		Radio.say("a10",player,{"copy":true,"tape":false})
		echo = 5.3 if stage==HOME and run.answer=="call" else 10.0
		if run.opening=="nibs" or Game.settings.difficulty==0:
			echo += 3.0
		_refresh = 0
	var near := hosts.any(func(h):return h.position.distance_to(player.position)<3.0)
	if near and not _were_close:
		Controls.buzz(54,0.5)
		Sfx.ui("heart",-6)
	_were_close = near

func caught(_by: Node) -> void:
	if mode!="walk" or over or Game.has_meta("safe") or not stage in [SWITCH,HOME]:
		return
	mode = "caught"
	run.rescues = int(run.rescues)+1
	player.free = false
	silence()
	hud.choices = []
	hud.choice_rects = []
	hud.point_t = 0
	_save()
	Sfx.ui("caught",-5)
	await Game.fade(1,0.32)
	await wait(0.45)
	_checkpoint()
	_resume()
	Game.fade(0,0.8)
	hud.tell("NIBS   /   Still here. Cut your mic, then send my voice to a speaker away from you.",5.6)
	_guide()

func _meet() -> void:
	if mode!="walk" or stage!=TWIN:
		return
	silence()
	mode = "story"
	player.free = false
	player.watch(other.position,0.6)
	hud.list = []
	hud.point_t = 0
	if not run.get("heard",false):
		_entry("Another Buttons is standing in the light. He has the same little tear in his glove. He turns his palm up before you do.",6)
		Voice.speak("m34",null,"Suit")
		await wait(6.0)
		_entry("THE OTHER BUTTONS   /   I know how you take your tea. I know the names of all your fears. Why do you pretend you're asleep?",6.6)
		await wait(6.6)
		var confession := "If I tell him I'm awake, he'll apologise for keeping me up. Then he won't tell me about number 87." if run.opening=="nibs" else "I listened to every second of that call. I was scared that the second I fell asleep I'd miss somebody asking for help."
		_entry("BUTTONS   /   "+confession,7.3)
		await wait(7.3)
		Sfx.at("knock",other.position,-2)
		set_.twin.play("Idle_Talking")
		hud.tell("THE OTHER BUTTONS   /   Then who stays up for you? I don't know that one.",5)
		await wait(4.9)
		set_.twin.play("Idle")
		run.heard = true
		_save()
	_question("answer","His mouth has stopped moving. The question is still coming out of the kettle." if run.found.size()==3 else "The kettle is asking. Three OFF AIR desks hold a question of your own. You can go back for them.")

func radio_choices() -> Array:
	match mode:
		"press": return [["I listen for Nibs.",_admit.bind("nibs")],["I'm afraid I'll miss a call.",_admit.bind("call")]]
		"line": return [["Let this voice in.",_trust],["Play it again.",_listen_again],["Check the other line.",_resume]]
		"answer":
			var items := [["Let Nibs keep watch.",_answer.bind("stay")],["Call the whole crew.",_answer.bind("call")]]
			if run.found.size()==3:
				items.append(["Ask it the same question.",_answer.bind("ask")])
			items.append(["Step away.",_resume])
			return items
		"walk":
			if _can_call():
				return [["Send Nibs left.",_lure.bind(0)],["Send Nibs right.",_lure.bind(1)]]
	return []

func _can_call() -> bool:
	return stage in [SWITCH,HOME] and player.position.z< -23.6 and player.position.z> -43.8

func _answer(reply: String) -> void:
	if reply=="ask" and run.found.size()!=3:
		return
	run.answer = reply
	# Going home rewrites the route without ever closing a door on the player.
	if reply=="call":
		run.need = [2,0,1]
	elif reply=="ask":
		run.need = [phase,phase,phase]
	else:
		run.need = [0,1,2]
	_back_gate = 2
	_resume()
	_step(HOME)
	# Turn towards the doors without snapping Buttons or the suits to a new spot.
	player.watch(_door(2,true),0.5)
	_face_home()
	echo = 3.7
	set_.react()
	Sfx.ui("power_down",-6)
	_entry({"stay":"NIBS   /   You've done enough. Let me count this time. Follow the door signs back to the clock.",
		"call":"Six voices answer together. So do the suits. Follow the signs, blink and cut your mic on the way back.",
		"ask":"For once, it has to think. Every door opens at once. Keep your eyes open all the way to the clock."}[reply],7)
	_guide()

func _face_home() -> void:
	await wait(0.65)
	if not over and stage==HOME:
		player.let_go()

func _advance() -> void:
	var z := player.position.z
	if stage==HOME and z> -5.8 and once("final_audience"):
		if phase==SetPiece.PRESS:
			Sfx.ui("leaves_0",-6,0.64)
			hud.tell("Twenty-four reporters turn to follow you. None of them blink.",4.5)
		elif phase==SetPiece.DISH:
			Sfx.ui("static",-9,0.72)
			hud.tell("All twenty-four receivers point to the kettle. Your own voice is counting backwards.",4.5)
		else:
			Sfx.ui("breath",-7)
			hud.tell("The bedside lamps are still lit. Someone has turned down every blanket.",4.5)
	if stage==AISLE and z < -10.2:
		_step(ECHO)
		Sfx.at("kettle",stations[int(run.friend)].position,-7)
		Voice.speak("a68",null,"Suit")
		_entry("Two receivers ring. Nibs lost his way once. Buttons remembers the one thing the copy misses. Listen for the click after the words." if run.lost else "Two receivers ring at once. Both say Nibs. His switch clicks when he lets go. Listen to either line.",7)
	elif stage==ECHO and run.line and z< -24.2:
		_step(SWITCH)
		echo = 10.0
		_entry("A plate marked WAKE needs a suit's weight. Use RADIO to send Nibs’s voice to the lit side. CUT MIC freezes them.",7.2)
		Voice.speak("ba67",null,"Suit")
	elif stage==SWITCH and run.weight and z< -45.3:
		silence()
		_step(TWIN)
		_entry("The voice on the other side belongs to someone who never left the press conference. You.",5.0)
		_guide()
	elif stage==HOME:
		var index := 2
		while index>=0 and z>float(SetPiece.DIVIDES[index])+1.12:
			index -= 1
		if index!=_back_gate and not _at_door():
			_back_gate = index
			_save()
			_guide()
			if index==1 and run.answer=="ask":
				_lure(1-int(run.pad))
			if index==0:
				silence()
				Voice.speak("f44",null,"Suit")
			if index<0:
				Sfx.ui("kettle_start",-4)
				hud.tell("Seven o'clock. The clock is behind the microphones. Go around the desk to wake up.",6)

func _wake() -> void:
	if mode!="walk" or stage!=HOME or over:
		return
	over = true
	stage = OUT
	player.free = false
	silence()
	hud.playing = false
	hud.list = []
	hud.point_t = 0
	book.answer = run.answer
	book.last = int(run.lanes[0])
	book.friend = int(run.friend)
	book.best = mini(int(run.blinks),int(book.get("best",999999)))
	book.evidence = run.evidence.duplicate()
	book.evidence.append(ENDS[run.answer])
	var replies: Array = book.get_or_add("replies",[])
	if not run.answer in replies:
		replies.append(run.answer)
	book.erase("run")
	Game.save()
	Patches.give("alarm")
	if int(run.rescues)==0 and int(run.misses)==0:
		Patches.give("forty_winks")
	if replies.size()==3:
		Patches.give("sleep_talk")
	Sfx.ui("kettle",-8)
	hud.tell(ENDS[run.answer],6.8)
	await wait(6.8)
	await hud.title("FIVE MORE MINUTES    /    %d BLINKS"%int(run.blinks),"07   :   00",3.0)
	Sfx.ui("click",-3)
	hud.tell("Kepler circles a speck in the photograph. It's the big dish on the far side. In the second picture it’s pointing at camp.",7)
	await wait(7.0)
	if not Game.testing:
		Game.go("res://scenes/title.tscn")

func _gate_index() -> int:
	if stage==HOME:
		return _back_gate
	for i in range(mini(stage-1,3)):
		if player.position.z>SetPiece.DIVIDES[i]+0.5:
			return i
	if stage==AISLE:
		return 0
	if stage==ECHO and run.line:
		return 1
	if stage==SWITCH and run.weight:
		return 2
	return -1

func goal() -> Variant:
	var z := player.position.z
	var x := player.position.x
	if stage==HOME:
		if _back_gate>=0:
			return _door(_back_gate,true)
		if z< -6.7 and absf(x)>0.95:
			return Vector3(0,0.94,-7.76)
		if z<0 and absf(x)<1.85:
			return Vector3(0,1,0.35)
		if z<4 and absf(x)<1.6:
			return Vector3(2.3 if x>=0 else -2.3,1,1.8)
		return clock
	# Thread the central aisle before turning to either side door.
	var gate := _gate_index()
	if gate>=0:
		if gate==0 and z>3.5 and absf(x)<1.68:
			return Vector3(2.2 if x>=0 else -2.2,1.0,4.6)
		if gate==0 and z>1.0 and absf(x)>1.3:
			return Vector3(2.2*signf(x),1.0,0.65)
		if gate==0 and int(run.lanes[0])!=1 and z> -7.25 and absf(x)<2.4:
			return Vector3(0,1,-7.84)
		return _door(gate)
	match stage:
		INTERVIEW: return rostrum
		ECHO: return stations[int(player.position.x>0)]
		SWITCH: return SetPiece.PLATES[int(run.pad)]
		TWIN: return other
	return null

func _guide() -> void:
	hud.point_at = goal()
	hud.point_t = 6.5

func hint() -> void:
	if over or mode!="walk":
		return
	var k := _gate_index()
	if k>=0:
		hud.tell("Walk through the teal door." if phase==int(run.need[k]) else "Use BLINK until the room says "+SetPiece.SETS[int(run.need[k])]+". Walk through the teal door.",6)
	elif stage==INTERVIEW:
		hud.tell("Walk to the microphone beside the kettle. Take a question from the press.",6)
	elif stage==ECHO:
		hud.tell("Blink to CABIN. Use a receiver and listen for the click at the end. The visor describes it too.",6)
	elif stage==SWITCH:
		hud.tell("Use RADIO. Send Nibs to the "+("left" if int(run.pad)==0 else "right")+" speaker. Repeat until a suit stands on WAKE.",6)
	elif stage==TWIN:
		hud.tell("Approach the other Buttons. Optional desks glow in PRESS by the stage, CABIN by the phones and DISH by the entrance to the suits.",7)
	else:
		hud.tell("Go around the kettle and wake at the clock.",5)
	_guide()

func _display() -> void:
	hud.touch.buttons.ability[0] = "CUT MIC" if Radio.busy() else "BLINK"
	var rows := [["ROOM",SetPiece.SETS[phase],false]]
	var k := _gate_index()
	if stage==INTERVIEW:
		rows.append(["LIVE","Microphone",false])
	elif k>=0:
		rows.append(["DOOR",SetPiece.SETS[int(run.need[k])],phase==int(run.need[k])])
	elif stage==ECHO:
		rows.append(["CABIN","Two lines",false])
	elif stage==SWITCH:
		rows.append(["WAKE","Left" if int(run.pad)==0 else "Right",false])
	elif stage==TWIN:
		rows.append(["ASK","Buttons",false])
	else:
		rows.append(["WAKE","Clock",false])
	if stage!=HOME:
		rows.append(["OFF AIR","%d / 3"%run.found.size(),run.found.size()==3])
	if _can_call():
		rows.append(["RADIO",("You" if _caller<0 else "Speaker") if Radio.busy() else "Quiet",false,Radio.busy()])
	hud.list = rows
	if stage==HOME or hud.point_t>0.1 or stage==AISLE:
		hud.point_at = goal()
		if stage==HOME or stage==AISLE:
			hud.point_t = 0.5

func _process(dt: float) -> void:
	super(dt)
	if over:
		return
	if mode in ["press","line","answer"] and hud.choices.is_empty():
		hud.choose(radio_choices().map(func(q):return q[0]))
	var walk := mode=="walk"
	hud.touch.buttons.ability[3] = walk and stage>INTERVIEW and _started
	hud.touch.buttons.jump[3] = walk
	hud.touch.buttons.radio[3] = walk and _can_call()
	if not walk:
		return
	_advance()
	_guards(dt)
	_refresh -= dt
	if _refresh<=0:
		_refresh = 0.1
		_display()
