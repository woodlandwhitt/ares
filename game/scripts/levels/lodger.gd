extends Level
## The Lodger. Zebra checks into a company hotel to get Gary out.
const Hotel := preload("res://scripts/world/night_hotel.gd")
const Take := preload("res://scripts/world/hotel_reel.gd")
enum { LOBBY, LANDING, ROOMS, BELT, DESK, OUT }
const STEPS := ["Borrow a pair of boots","Through the steam","Which room eight?","Race the luggage belt","Settle the bill"]
const RESULTS := {
	"key":"I returned the key. The book keeps trying to ring an empty desk.",
	"stay":"I signed for one night. Gary made up the other bed and sat with me until dawn.",
	"bill":"We transferred six voices a night to Mission Control. The director is on hold."}
const PAGES := ["inn12","inn13","inn14"]
var stage := LOBBY
var mode := "film"
var book: Dictionary
var run: Dictionary
var set_: Hotel
var film: Take
var visitors: Array[Host] = []
var phones: Array[Thing] = []
var rooms: Array[Thing] = []
var desk: Thing
var _side := 1
var _speaker := 0
var _page := 0
var _jet := 0.0
var _refresh := 0.0
var _call := -1.0
var _echo := 0.0
var _grace := 0.0
var _lap := 0.0
var _pilot_home := false
var _wrong_door := -1
var _visitor_time := 0.0
var _lift: Tween
var _say_at := 0.0
var _last := -1
var _pulses: Array = []

func _ready() -> void:
	chapter = "lodger"
	Game.progress.walkabout_current = chapter
	book = Game.progress.get_or_add(chapter,{})
	if not book.has("run"):
		var door := (int(book.get("door",randi()%3))+1+randi()%2)%3
		book.run = {"step":0,"old":Game.progress.get("dish",{}).get("answer","dark"),
			"fare":Game.progress.get("field_notes",{}).get("bones",""),"first":false,
			"side":-int(book.get("side",1 if randi()%2 else -1)),"door":door,
			"delay":randf_range(1.4,2.1),"steam":randf_range(0,4),"answer":"","opened":false,
			"rescues":0,"wrong":0,"pages":0,"tapes":[],"evidence":[],"time":0.0}
	run = book.run
	stage = int(run.step)
	_side = int(run.side)
	Game.returning = false
	base("zebra")
	player.surface = "hull"
	hud.claims = {}
	set_ = Hotel.new()
	add_child(set_)
	set_.build(_side)
	for i in 3:
		var human := Host.new()
		human.level = self
		human.id = ["marsh","okafor","pruitt"][i]
		# Room keys cannot cross the blue reception stripe. You can wait
		# there for the belt, even when you come in ahead of Gary.
		human.zone = Rect2(-5.5,-45.2,11,42.3)
		human.hears = 70
		add_child(human)
		human.body = HostBody.new()
		human.add_child(human.body)
		set_.ground(human,1.2)
		visitors.append(human)
		rooms.append(Thing.put(self,Vector3(Hotel.DOORS[i],1.4,Hotel.END+0.35),"Open 08 "+["A","B","C"][i],_try_room.bind(i),2.85))
	desk = Thing.put(self,Hotel.DESK,"Settle the bill",_ask,3.0)
	for i in 2:
		phones.append(Thing.put(self,Hotel.TAPES[i],"Play staff tape",_listen.bind(i),2.55))
	air_of("air_hall")
	_save()
	_place()
	Game.fade(0,0.55)
	if not run.opened:
		player.free = false
		player.looking = false
		await hud.chapter_title(chapter,3.2)
		await _movie("entry")
		run.opened = true
		_save()
		chat([{"dark":"inn09","open":"inn10","wire":"inn11"}[run.old]])
	_walk()
	hint()

func _save() -> void:
	run.step = stage
	Game.save()

func _step(n: int) -> void:
	stage = n
	_save()
	_restore()

func _position(h: Host, pos: Vector3, active: bool) -> void:
	h.position = pos
	h.rotation.y = PI if stage==BELT else 0.0
	h.reset_physics_interpolation()
	h.visible = active
	h._solid.collision_layer = 4 if active else 0
	h.awake = active and mode=="walk"
	h.pace = 1.36 if stage==BELT else 1.72

func _place() -> void:
	player.position = Vector3(0,0.08,[1.0,-18.9,-36.5,-43.6,0.3][stage])
	player.velocity = Vector3.ZERO
	player.face(PI if stage>=BELT else 0.0,-0.09)
	player.reset_physics_interpolation()
	for i in 2:
		if i<stage:
			set_.open_gate(i,true)
	_speaker = 0
	_grace = 1.3
	_call = -1
	_echo = 3.2
	_lap = 0
	_pilot_home = stage==DESK
	_position(visitors[0],Vector3.ZERO if stage==LOBBY else _pad(0),stage<ROOMS)
	if stage==LOBBY:
		visitors[0].position.z = -4
		visitors[0].reset_physics_interpolation()
	if stage==ROOMS:
		_position(visitors[0],_pad(1),true)
	for i in [1,2]:
		_position(visitors[i],Vector3(5.1,0,3.15+i*0.7),false)
	if stage>=BELT:
		if stage==BELT:
			run.first = false
			set_.race(_side)
		set_.pilot.visible = true
		set_.pilot.gaze = player.cam
		set_.pilot.position = Vector3(5.49,0.066,0.75 if _pilot_home else -43.72)
		set_.pilot.rotation.y = PI
		set_.hatch[int(run.door)].position.y = 4.8
		set_.panels[int(run.door)].visible = false
		set_.lamps[int(run.door)].visible = false
		if stage==BELT:
			for i in 3:
				_position(visitors[i],Vector3((4.48 if i%2 else -4.48)*_side,0,-37+i*14),true)
		else:
			set_.close_valves()

func _restore() -> void:
	for i in 2:
		phones[i].on = stage!=BELT and str(i) not in run.tapes
		set_.seals[i].material_override = set_.coat(Hotel.AMBER if phones[i].on else Hotel.JADE)
	for t in rooms:
		t.on = stage==ROOMS
	desk.on = stage==DESK
	for h in visitors:
		h.awake = mode=="walk" and h.visible and stage!=DESK
	hud.touch.buttons.ability[3] = stage!=DESK
	hud.touch.buttons.radio[3] = stage!=ROOMS and stage!=DESK
	hud.touch.buttons.ability[0] = "KNOCK" if stage==ROOMS else "CUT MIC"
	hud.touch.buttons.radio[0] = "DECOY" if stage==BELT else "PAGE"
	_refresh = 0

func _walk() -> void:
	mode = "walk"
	player.free = true
	player.looking = true
	player.let_go()
	hud.playing = true
	hud.choices = []
	hud.choice_rects = []
	hud.note_t = 0
	_restore()

func _movie(which: String) -> void:
	mode = "film"
	_cut()
	Controls.release_all()
	player.free = false
	player.looking = false
	player.visible = false
	player.velocity = Vector3.ZERO
	for h in visitors:
		h.awake = false
	hud.playing = false
	hud.draw_.visible = false
	hud.visor.visible = false
	hud.note_t = 0
	hud.point_t = 0
	hud.list = []
	film = Take.new()
	film.set_ = set_
	film.section = which
	film.run = run
	add_child(film)
	await film.finished
	film.queue_free()
	film = null
	player.cam.current = true
	player.visible = true
	for c: CrewBody in [set_.zebra,set_.guide,set_.pilot]:
		c.stop_speaking()
		c.play("Idle")
		c.visible = false
		c.reflector = null
	hud.subs.clear()
	hud.caps.clear()
	hud.draw_.visible = true
	hud.visor.visible = true
	Controls.release_all()

func pause_now() -> void:
	if film and not over and not get_tree().paused:
		film.card.visible = false
		super()
		_pause.tree_exited.connect(func():
			if is_instance_valid(film):
				film.card.visible = true)
	else:
		super()

func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	return PackedVector3Array([a,b])

func open_at(p: Vector3) -> bool:
	return absf(p.x)<5.6 and p.z>=-45.3 and p.z<=2.1

func _pad(i: int) -> Vector3:
	return Vector3(3*_side*(1 if i==0 else -1),0,Hotel.PADS[i])

func _listen(i: int) -> void:
	if mode!="walk" or not phones[i].on:
		return
	_cut()
	var id := "inn18" if i==0 else "inn19"
	run.tapes.append(str(i))
	run.evidence.append(transcript(id))
	_restore()
	_save()
	Sfx.ui("button",-6)
	chat([id])
	hud.tell("Both tapes. The guest book accepts a reverse charge." if run.tapes.size()==2 else "A second staff tape is on the far side of the next gate.",5)

func _cut() -> void:
	_speaker = 0
	silence()
	hud.choices = []
	hud.choice_rects = []
	_refresh = 0

func ability() -> void:
	if mode!="walk":
		return
	if stage==ROOMS:
		_knock()
	elif stage!=DESK:
		_cut()
		Sfx.ui("cutoff",-5)
		_echo = 4.0

func radio_choices() -> Array:
	if mode=="bill":
		var options := [["Return the key and close the hotel",_finish.bind("key")],["Stay with the guest",_finish.bind("stay")]]
		if run.tapes.size()==2:
			options.append(["Bill Mission Control",_finish.bind("bill")])
		else:
			options.append(["Go back for both staff tapes",_defer])
		return options
	if mode!="walk" or stage in [ROOMS,DESK]:
		return []
	if stage==BELT:
		return [["Draw them to the west wall",_page_to.bind(-1)],["Draw them to the east wall",_page_to.bind(1)]]
	return [["Page the west speaker",_page_to.bind(-1)],["Page the east speaker",_page_to.bind(1)],["Cut the speakers",ability]]

func _page_to(side: int) -> void:
	if mode!="walk" or stage in [ROOMS,DESK]:
		return
	if stage==LANDING and player.position.z> -17:
		hud.tell("Go through the first gate to reach the second intercom.",3.8)
		return
	_cut()
	run.pages = int(run.pages)+1
	if stage==BELT:
		Radio.say("inn14",Vector3(side*5.55,1.5,player.position.z-5),{"loud":true,"world":true})
		_echo = Voice.length("inn14")+1.4
		return
	_speaker = side
	_call_speaker()

func _call_speaker() -> void:
	var pos := Vector3(3*_speaker,1.4,Hotel.PADS[stage])
	Radio.say(PAGES[_page%3],pos,{"loud":true,"world":true,"tape":false})
	_page += 1

# Steam runs on pressure, never on speech. Cut before red to keep a boot
# on the safe side. On the way home each vent only covers part of the floor.
func _pressure(i: int) -> int:
	var period := 6.6 if Game.settings.difficulty==0 else 5.4
	var cycle := fposmod(float(run.time)+float(run.steam)+i*2.5,period)
	return 2 if cycle>period-1.35 else (1 if cycle>period-2.65 else 0)

func _guide(dt: float) -> void:
	var h := visitors[0]
	var pos := h.position
	if _speaker!=0 and not Radio.busy():
		_call_speaker()
	_jet -= dt
	for i in 3:
		var z: float = Hotel.PIPES[i]
		var state := _pressure(i)
		set_.vent(i,state)
		if state!=2 or _jet>0:
			continue
		if absf(pos.z-z)<0.68 and _speaker!=0:
			_cut()
			h.position.z = z+1.45
			h.reset_physics_interpolation()
			_jet = 0.7
			chat(["inn15"])
			hud.tell("Steam shoved the suit back. Page again on blue. CUT MIC freezes it.",4)
			return
		if absf(player.position.z-z)<0.6 and _grace==0:
			var side := 1 if player.position.z>=z else -1
			player.position.z = z+side*1.5
			player.shake = 0.45
			player.velocity = Vector3.ZERO
			_jet = 0.75
			Controls.buzz(60,0.5)
			Sfx.ui("choke",-7)
	if pos.distance_to(_pad(stage))<1.06:
		_cut()
		Sfx.ui("hatch",-4,0.71)
		set_.open_gate(stage,false)
		_step(stage+1)
		if stage==LANDING:
			chat(["inn16","inn17"])
			hud.tell("Gate open. Walk under the shutter. Look for the amber staff radio.",5)
		else:
			for i in 3:
				set_.vent(i,0)
			hud.tell("Three doors say 08. Watch the lamps. Gary always takes his time.",6)
	elif _speaker!=0 and pos.distance_to(Vector3(3*_speaker,0,Hotel.PADS[stage]))<0.75:
		_cut()
		hud.tell("Cold pad. Page the opposite speaker.",3)

func _knock() -> void:
	if _call>=0 or _wrong_door>=0:
		return
	_call = 0
	_pulses.clear()
	_last = -1
	for i in 3:
		var delay := float(run.delay) if i==int(run.door) else (0.22 if i==(int(run.door)+1)%3 else 0.64)
		for j in 2:
			_pulses.append([delay+j*0.49,i,j])
		set_.panels[i].text = "…"
		set_.lamps[i].material_override = set_.coat(Hotel.JADE)
	_pulses.sort_custom(func(a,b):return a[0]<b[0])
	Sfx.ui("knock",-3,1.24)
	hud.tell("Two quick replies. One slow one. Open the door that finishes last.",4.3)

func _answer_lamps(dt: float) -> void:
	if _wrong_door>=0:
		_visitor_time -= dt
		if _visitor_time<=0:
			_shut()
		return
	if player.position.z< -36 and once("rooms"):
		chat(["inn20","inn21","inn22"])
		_say_at = float(run.time)+Voice.length("inn20")+Voice.length("inn21")+Voice.length("inn22")+1.5
	if _say_at>0 and float(run.time)>_say_at:
		_say_at = 0
		if _last==-1 and _call<0:
			_knock()
	if _call<0:
		return
	_call += dt
	for i in 3:
		if _call>float(set_.lamps[i].get_meta("until",0.0)):
			set_.lamps[i].material_override = set_.coat(Hotel.JADE)
	while not _pulses.is_empty() and _call>=float(_pulses[0][0]):
		var p: Array = _pulses.pop_front()
		var idx: int = p[1]
		var lamp := set_.lamps[idx]
		lamp.material_override = set_.coat(Hotel.ICE)
		lamp.set_meta("until",_call+0.22)
		Sfx.at("knock",lamp.global_position,-1,0.77+idx*0.16,10)
		set_.panels[idx].text = "•" if p[2]==0 else "•   •"
		if p[2]==1:
			_last = idx
			set_.panels[idx].text = "%.1f s"%float(p[0])
	if _pulses.is_empty() and _call>float(run.delay)+0.9:
		_call = -1

func _shut() -> void:
	if _wrong_door<0:
		return
	_lift.kill()
	set_.hatch[_wrong_door].position.y = 1.47
	set_.panels[_wrong_door].visible = true
	set_.panels[_wrong_door].text = "VACANT"
	set_.lamps[_wrong_door].visible = true
	set_.lamps[_wrong_door].material_override = set_.coat(Hotel.RED)
	var h := visitors[1]
	h.speaking = false
	h.body.freeze()
	_position(h,Vector3(5.1,0,3.85),false)
	_wrong_door = -1
	Sfx.ui("slam",-4,0.87)

func _vacant(i: int) -> void:
	# The guest gets just far enough to put a hand through the shutter.
	_wrong_door = i
	_visitor_time = 2.5
	set_.panels[i].visible = false
	set_.lamps[i].visible = false
	var h := visitors[1]
	h.position = Vector3(Hotel.DOORS[i],0,-47.52)
	h.rotation.y = PI
	h.reset_physics_interpolation()
	h.awake = false
	h.visible = true
	h.speaking = true
	h.body.listen(player.cam.global_position,1.0)
	h.body.reach_out()
	_lift = create_tween()
	_lift.tween_property(set_.hatch[i],"position:y",4.8,0.23)
	_lift.parallel().tween_property(h,"position:z",-46.93,0.68).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await Radio.say("ring18",rooms[i].position,{"copy":true,"tape":false})
	if mode=="walk" and _wrong_door==i:
		chat(["inn23"])

func _try_room(i: int) -> void:
	if mode!="walk" or stage!=ROOMS:
		return
	if _call>=0 or _last<0:
		hud.tell("KNOCK first. Wait for every door to answer.",3.3)
		return
	_shut()
	_cut()
	if i!=int(run.door):
		run.wrong = int(run.wrong)+1
		_save()
		Sfx.ui("slam",-1,0.8)
		player.shake = 0.67
		Controls.buzz(140,0.82)
		_vacant(i)
		hud.tell("A borrowed voice. Gary is behind the slowest door.",4.5)
		return
	run.evidence.append("Room 08. Somebody charged six voices a night to the first crew after their hearts stopped.")
	await _movie("room")
	_step(BELT)
	_place()
	_walk()
	hint()

func _race(dt: float) -> void:
	_lap += dt
	var z := player.position.z
	var gary := set_.pilot
	gary.position.z = minf(0.75,-43.72+_lap*3.36)
	if not _pilot_home and gary.position.z>=0.74:
		_pilot_home = true
		Sfx.ui("lever",-6)
	if z> -1.8 and not _pilot_home and not run.first:
		run.first = true
		_cut()
		hud.tell("Reception is safe. Wait here for Gary.",5)
	if _pilot_home and z> -1.8:
		_cut()
		for h in visitors:
			h.awake = false
		set_.close_valves()
		_step(DESK)
		player.face(PI,-0.06)
		chat(["inn34"])
		hint()
		return
	_echo -= dt
	if z< -1.8 and _echo<=0 and not Radio.busy() and quiet() and hud.choices.is_empty():
		Radio.say(["x10","x12","x9"][_page%3],player,{"copy":true,"tape":false})
		_page += 1
		_echo = 2.8
	if _lap>0.35 and once("alarm"):
		Sfx.ui("alarm",-12)
		chat(["inn32","inn33"])
	for i in 3:
		var d := absf(z-float(Hotel.PIPES[i]))
		if d<0.59 and player.position.x*signf(set_.exits[i].position.x)<1.08:
			caught(set_.jets[i])
			return

func caught(by: Node) -> void:
	if mode!="walk" or stage==DESK or over or _grace>0 or Game.has_meta("safe"):
		return
	mode = "reset"
	_cut()
	for h in visitors:
		h.awake = false
	run.rescues = int(run.rescues)+1
	_save()
	hud.playing = false
	player.free = false
	player.looking = false
	Sfx.ui("caught" if by is Host else "choke",-4)
	Controls.buzz(96,0.72)
	await Game.fade(1,0.24)
	await wait(0.39)
	_place()
	_walk()
	Game.fade(0,0.4)
	hud.tell("CUT MIC stops the suits, even in mid-stride." if by is Host else "Steam fills half the passage. Cross on the blue side.",4)

func _ask() -> void:
	if mode!="walk" or stage!=DESK:
		return
	_cut()
	mode = "bill"
	player.free = false
	player.looking = false
	hud.list = []
	hud.point_t = 0
	hud.note_t = 0
	hud.touch.buttons.ability[3] = false
	hud.touch.buttons.radio[3] = false
	hud.choose(radio_choices().map(func(row):return row[0]))

func _defer() -> void:
	_walk()
	for i in 3:
		set_.vent(i,0)
	hud.tell("Look for the gold radios by the west wall of gate one and the east wall of gate two.",6.0)

func _finish(answer: String) -> void:
	if mode!="bill" or (answer=="bill" and run.tapes.size()<2) or over:
		return
	run.answer = answer
	await _movie("out")
	over = true
	stage = OUT
	book.answer = answer
	book.side = _side
	book.door = int(run.door)
	book.won = run.first
	book.evidence = run.evidence.duplicate()
	book.evidence.append("I beat the belt. Gary claims he let me." if run.first else "Gary beat me to reception. He thought I might leave him behind.")
	book.best = mini(int(book.get("best",99999)),ceili(run.time))
	book.evidence.append(RESULTS[answer])
	var replies: Array = book.get_or_add("replies",[])
	if answer not in replies:
		replies.append(answer)
	book.erase("run")
	Game.save()
	Patches.give("lodger")
	if int(run.wrong)==0 and int(run.rescues)==0:
		Patches.give("bellhop")
	if replies.size()==3:
		Patches.give("vacancy")
	hud.tell(RESULTS[answer],5)
	await wait(5)
	await hud.title("THE LODGER    /    %d OF 3 REPLIES"%replies.size(),"NEXT    /    WAKE-UP CALL",3.2)
	if not Game.testing:
		Game.go("res://scenes/title.tscn")

func goal() -> Variant:
	if stage<ROOMS:
		return _pad(stage)
	if stage==ROOMS:
		return Vector3(0,1.45,-47)
	if stage==DESK and run.tapes.size()<2 and mode=="walk" and player.position.z< -3:
		for phone in phones:
			if phone.on:
				return phone
	return desk

func hint() -> void:
	if stage<ROOMS:
		hud.tell("PAGE the speaker over the gold pad. The suit follows voices. CUT MIC before a pipe turns red, then page again on blue.",7.6)
	elif stage==ROOMS:
		hud.tell("Walk to the three doors. KNOCK and watch which lamp finishes last.",5)
	elif stage==BELT:
		hud.tell("Race Gary back to reception. Cross on blue. CUT MIC freezes the suits.",5.5)
	else:
		hud.tell("Meet Gary at the guest book on the front desk.",5)

func _display() -> void:
	var list := []
	if stage<ROOMS:
		var target := _pad(stage)
		list.append(["BOOT","West" if target.x<0 else "East",false])
		list.append(["SUIT","%d m"%ceili(target.distance_to(visitors[0].position)),false])
		list.append(["PAGE",["Off","East","West"][_speaker],_speaker!=0])
		for i in 3:
			if absf(visitors[0].position.z-float(Hotel.PIPES[i]))<5:
				var hot := _pressure(i)
				list.append(["VENT",["Clear","Cut mic","Steam"][hot],hot==0,hot>0])
				break
	elif stage==ROOMS:
		list.append(["DOOR","Listen" if _call>=0 else "Room 08",false])
	elif stage==BELT:
		list.append(["GARY","Desk" if _pilot_home else "%d m"%ceili(0.75-set_.pilot.position.z),_pilot_home])
		list.append(["MIC","Cut now" if Radio.busy() else "Quiet",false,Radio.busy()])
		for i in [2,1,0]:
			if player.position.z<float(Hotel.PIPES[i])+0.25:
				list.append(["BLUE","Left" if set_.exits[i].position.x>0 else "Right",false])
				break
	if stage!=BELT:
		list.append(["TAPES","%d / 2"%run.tapes.size(),run.tapes.size()==2])
	hud.list = list
	if stage!=BELT or player.position.z> -7:
		hud.point_at = goal()
		hud.point_t = 1.2

func _process(dt: float) -> void:
	super(dt)
	if over:
		return
	if mode=="bill" and hud.choices.is_empty():
		hud.choose(radio_choices().map(func(o):return o[0]))
	if mode!="walk":
		return
	run.time = float(run.time)+dt
	_grace = maxf(_grace-dt,0)
	match stage:
		LOBBY,LANDING: _guide(dt)
		ROOMS: _answer_lamps(dt)
		BELT: _race(dt)
	_refresh -= dt
	if _refresh<=0 and mode=="walk":
		_refresh = 0.085
		_display()
