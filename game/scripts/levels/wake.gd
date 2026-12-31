extends Level
## Wake-Up Call. As Buttons, get Nibs out of the Meridian's cable walk.
const Exchange := preload("res://scripts/world/exchange.gd")
const Film := preload("res://scripts/world/wake_reel.gd")
const Return := preload("res://scripts/world/wake_desk.gd")
enum { ENTRY, BANKS, WINDOW, ESCORT, LAST, HOME, OUT }
const STEPS := ["Reach the quiet booths","Cross the exchange","Answer Nibs backwards","Talk Nibs home","Get to the lift","Deliver the messages"]
const RECEIPTS := {
	"erase":"We erased the greetings. On the way up, the book rang without a number.",
	"keep":"One message for Nibs, on a private line. He played the bit before she spoke.",
	"send":"Both sides of the family line went to Earth. The return address is a house."}
const TAPES := ["bell17","bell18"]
const CALLS := ["bell31","bell32","bell33","hb43","hb44","hb45"]
const THROWS := ["bell35","hb40","hb41","hb42"]
var hall: Exchange
var film: Node3D
var book: Dictionary
var run: Dictionary
var stage := ENTRY
var mode := "film"
var visitors: Array[Host] = []
var phones: Array[Thing] = []
var keys: Thing
var desk: Thing
var _phase := 0.
var _snooze := 0.
var _cool := 0.
var _grace := 0.
var _refresh := 0.
var _speaking := false
var _bait := false
var _phrase := 0
var _thrown := 0
var _pulse := 0.
var _beat := -1
var _reply: Array = []
var _wrong := 0.
var _near := INF
var _stride := false
var _collecting := false
var _wire := 0
var _spark := 0.

func _new_trip() -> Dictionary:
	# Keep the same call on a reload. A replay changes the first knock,
	# the staff booths, and which of the two live rails comes on early.
	var first := (int(book.get("first",randi()%3))+1+randi()%2)%3
	var rest := [0,1,2]
	rest.erase(first)
	rest.shuffle()
	var call := [first,rest[0],rest[1]]
	if int(Game.settings.difficulty)==2:
		call.insert(2,first)
	var shelf := (int(book.get("shelf",randi()%3))+1+randi()%2)%3
	return {"step":ENTRY,"opened":false,"old":Game.progress.get("lodger",{}).get("answer","key"),
		"call":call,"archives":[shelf,3+randi()%3],"time":0.,"offset":randf_range(0.,5.2),
		"rescues":0,"wrong":0,"shorts":0,"snoozes":0,"tapes":[],"evidence":[],"answer":""}

func _ready() -> void:
	chapter = "wake"
	Game.progress.walkabout_current = chapter
	Game.returning = false
	book = Game.progress.get_or_add(chapter,{})
	if not book.has("run"):
		book.run = _new_trip()
	run = book.run
	# JSON returns numbers as floats. Array membership compares their types,
	# so recover the booth, lamp and evidence indices before building the set.
	for field in ["archives","call","tapes"]:
		run[field] = run[field].map(func(i): return int(i))
	stage = int(run.step)
	base("buttons")
	player.surface = "metal"
	player.speed_scale = 1.18
	places.ship = player
	hud.claims = {}
	hall = Exchange.new()
	add_child(hall)
	hall.build(run.archives)
	for i in 2:
		phones.append(Thing.put(self,hall.phones[i],"Hear the staff recording",_listen.bind(i),2.48))
	keys = Thing.put(self,Exchange.KEYS,"Answer through the glass",_contact,2.99)
	desk = Thing.put(self,Exchange.BOOK,"Decide who gets the messages",_ask,3.25)
	for i in 3:
		var h := Host.new()
		h.id = ["marsh","hale","lindqvist"][i]
		h.level = self
		h.zone = Rect2(-2.77,-48.4,5.77,45.2)
		h.hears = 74
		add_child(h)
		h.body = HostBody.new()
		h.add_child(h.body)
		visitors.append(h)
	air_of("air_tube")
	_save()
	_reset()
	Game.fade(0,.45)
	if not run.opened:
		player.looking = false
		player.free = false
		await hud.chapter_title(chapter,3.1)
		await _movie("entry")
		run.opened = true
		_save()
		chat(["bell13"])
	_walk()
	hint()

func _save() -> void:
	run.step = stage
	Game.save()

func _escorting() -> bool:
	return stage==ESCORT or stage==LAST

func _reset() -> void:
	var here: Vector3 = [
		Vector3(0,.08,.4),Vector3(-4.27,.08,-23.),Vector3(1.25,.08,-51.6),
		Vector3(1.53,.08,-51.5),Vector3(1.44,.08,-25.5),Vector3(.14,.08,.1)][stage]
	player.position = here
	player.velocity = Vector3.ZERO
	player.face(-PI/2 if stage==WINDOW else (PI if stage>=ESCORT else 0.),-.04)
	if stage==BANKS:
		player.face(-.59,-.08)
	hall.nibs.position = Vector3(4.47,0 if stage==LAST else Exchange.STOOL,-25.5 if stage==LAST else Exchange.KEYS.z)
	hall.nibs.rotation.y = PI if _escorting() else PI/2
	hall.nibs.gaze = player.cam
	hall.zebra.gaze = player.cam
	if stage==HOME:
		hall.nibs.position = Vector3(1.62,0,2.68)
		hall.nibs.rotation.y = .91
	hall.nibs.play("Idle",1.,0.)
	hall.nibs.reset_physics_interpolation()
	hall.copy.hide()
	hall.buttons.hide()
	hall.lift_door.position.y = 0.
	hall.palm.visible = false
	hall.line_light.material_override = hall.coat(Exchange.AMBER)
	_wrong = 0.
	_grace = 1.55
	_cool = 0.
	_snooze = 0.
	_spark = 0.
	_phase = float(run.offset)
	_near = INF
	_wire = 1 if stage==LAST else 0
	_stride = false
	_suits()
	_sweeps(0.)
	_wires()

func _mark_suits() -> void:
	# Freeze exactly where the open mic left them, including across a reload.
	run.suits = []
	for h in visitors:
		run.suits.append([h.position.x,h.position.z,h.rotation.y])

func _suits() -> void:
	# These bodies are already here on the way out. They can only cross
	# the aisle on a transmission. The white line protects the lift.
	for i in visitors.size():
		var h := visitors[i]
		h.awake = false
		h.walking = false
		h.body.freeze()
		h.visible = true
		h.position = Vector3(-2.08 if i%2==0 else 2.46,0,[-42.,-21.8,-9.7][i])
		h.rotation.y = -.55 if i%2==0 else .68
		if run.has("suits"):
			var spot: Array = run.suits[i]
			h.position = Vector3(spot[0],0,spot[1])
			h.rotation.y = spot[2]
		h.pace = .96 if stage==ESCORT else 1.11
		h.reset_physics_interpolation()

func _sync() -> void:
	keys.on = mode=="walk" and stage==WINDOW
	desk.on = mode=="walk" and stage==HOME
	hall.messages.visible = mode!="delivery"
	for i in 2:
		phones[i].on = mode=="walk" and i not in run.tapes and not _escorting()
		hall.seals[i].material_override = hall.coat(Exchange.JADE if i in run.tapes else Exchange.AMBER)
	for h in visitors:
		h.awake = mode=="walk" and _escorting() and h.visible
	for label in hall.labels:
		label.visible = mode!="code" or _pulse>=0.
	hud.touch.buttons.jump[3] = mode=="walk"
	hud.touch.buttons.ability[3] = (mode=="code" and _pulse>=0. and _wrong<=0.) or (mode=="walk" and (stage<WINDOW or _escorting()))
	hud.touch.buttons.radio[3] = mode=="walk" and _escorting()
	hud.touch.buttons.radio[0] = "CUT MIC" if _speaking else "TALK"
	hud.touch.buttons.ability[0] = "REPEAT" if mode=="code" else ("SNOOZE" if stage<WINDOW else "THROW")
	_refresh = 0.

func _clear_menu() -> void:
	hud.choices = []
	hud.choice_rects = []
	hud.point_t = 0.
	hud.note_t = 0.
	hud.list = []

func _walk() -> void:
	mode = "walk"
	_clear_menu()
	player.free = true
	player.looking = true
	player.let_go()
	hud.playing = true
	hud.touch.stick = true
	_sync()

func _hold(which: String) -> void:
	mode = which
	_cut()
	_clear_menu()
	Controls.release_all()
	player.free = false
	player.looking = false
	player.velocity = Vector3.ZERO
	hud.touch.stick = false
	_sync()

func _movie(which: String) -> void:
	_hold("film")
	player.hide()
	hud.playing = false
	hud.draw_.hide()
	hud.visor.hide()
	if which=="earth":
		film = Return.new()
	else:
		var reel := Film.new()
		reel.hall = hall
		reel.section = which
		reel.run = run
		film = reel
	add_child(film)
	await film.finished
	film.queue_free()
	film = null
	for actor in [hall.buttons,hall.nibs,hall.zebra,hall.copy]:
		actor.stop_speaking()
		actor.aims.clear()
		actor.reflector = null
		actor.play("Idle")
		actor.droop = 0.
		actor.gaze = player.cam
	hall.copy.hide()
	hall.palm.hide()
	hall.buttons.hide()
	hall.lift_door.position.y = 0.
	player.cam.current = true
	player.show()
	hud.subs.clear()
	hud.caps.clear()
	hud.draw_.show()
	hud.visor.show()
	hud.playing = true
	Controls.release_all()

func pause_now() -> void:
	if film and not get_tree().paused and not over:
		var reel = film
		reel.card.hide()
		super()
		_pause.tree_exited.connect(func():
			if is_instance_valid(reel):
				reel.card.show())
	else:
		super()

func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	return PackedVector3Array([a,b])

func open_at(p: Vector3) -> bool:
	return absf(p.x)<3.08 and p.z>=-49. and p.z< -3.

func _listen(i: int) -> void:
	if not phones[i].on or mode!="walk":
		return
	_cut()
	run.tapes.append(i)
	run.evidence.append(transcript(TAPES[i]))
	_save()
	_sync()
	Sfx.ui("button",-6)
	chat([TAPES[i]])
	hud.tell("Both sides of the call. You can send the originals to Earth." if run.tapes.size()==2 else "One more recording. Look for the other amber booth.",5.)

func ability() -> void:
	if mode=="code" and _wrong<=0.:
		_repeat()
	elif mode=="walk" and stage<WINDOW and _cool<=0.:
		_snooze = 3.35
		_cool = 10.5
		run.snoozes += 1
		Sfx.ui("cutoff",-6,.78)
		Controls.buzz(33,.4)
	elif mode=="walk" and _escorting() and _cool<=0.:
		_throw()

# Bars of light run towards the entrance. Jump cleanly over
# one, duck into a booth, or spend the snooze and race the next wave.
func _sweeps(dt: float) -> void:
	hall.snooze(_snooze>0.)
	var live := stage<WINDOW and _snooze<=0
	var speed: float = [2.28,2.84,3.47][int(Game.settings.difficulty)]
	if live:
		_phase += dt*speed
	var before := _near
	_near = INF
	for i in hall.sweepers.size():
		var bar := hall.sweepers[i]
		var z := -49.2+fposmod(_phase+21.*i,63.)
		bar.visible = stage<WINDOW and z< -3.45
		bar.position.z = z
		if not bar.visible or not live:
			continue
		var gap := player.position.z-z
		if gap>=0: _near = minf(_near,gap)
		if absf(gap)<.33 and player.position.x>Exchange.SHELTER and player.position.y<.24 and _grace<=0. and mode=="walk":
			caught(bar)
			return
	if _near<3.6 and before>=3.6 and player.position.x>Exchange.SHELTER:
		Sfx.ui("tick",-6,1.44)
		Controls.buzz(32,.38)

func _outbound(dt: float) -> void:
	_sweeps(dt)
	if mode!="walk":
		return
	if player.position.x<=Exchange.SHELTER and once("booth"):
		chat(["bell14","bell15","bell16"])
	if stage==ENTRY and player.position.z<=-23.:
		stage = BANKS
		_save()
		hud.tell("Halfway. Look for the glass beside the clock.",4.)
	if stage==BANKS and player.position.z<=-49.45:
		stage = WINDOW
		_save()
		_sync()
		_sweeps(0.)
		hint()

func _contact() -> void:
	if mode!="walk" or stage!=WINDOW:
		return
	await _movie("signal")
	_hold("code")
	player.position = Vector3(1.49,0,Exchange.KEYS.z)
	player.face(-PI/2,.044)
	player.cam.fov = 68.
	_repeat()

func _pattern(items: Array) -> String:
	var digits := PackedStringArray()
	for key in items:
		digits.append(str(int(key)+1))
	return "   ".join(digits)

func _repeat() -> void:
	_reply.clear()
	_clear_menu()
	_pulse = 0.
	_beat = -1
	_blink(-1)
	hall.display.text = "WATCH THE LAMPS"
	_sync()

func _blink(key: int, color := Exchange.ICE) -> void:
	for i in 3:
		hall.lamps[i].material_override = hall.coat(color if i==key else Exchange.JADE)
	if key>=0:
		Sfx.at("knock",hall.lamps[key].global_position,-2,.74+.22*key,9.)
		Controls.buzz(24,.4)

func _signal(dt: float) -> void:
	if _wrong>0:
		_wrong -= dt
		if _wrong<=0:
			hall.copy.hide()
			_repeat()
		return
	if _pulse<0.:
		if hud.choices.is_empty():
			_prompt()
		_keypad()
		return
	_pulse += dt
	var i := floori((_pulse-.35)/.71)
	if i>=run.call.size():
		_blink(-1)
		_pulse = -1.
		_sync()
		_prompt()
	elif i>=0 and i!=_beat:
		_beat = i
		var key := int(run.call[i])
		_blink(key)
		hall.nibs.gaze = hall.lamps[key]
		hall.display.text = "NIBS     "+_pattern(run.call.slice(0,i+1))
	elif _beat>=0 and fposmod(_pulse-.35,.71)>.41:
		_blink(-1)

func _prompt() -> void:
	var ask: Array = run.call.duplicate()
	var show_answer := int(Game.settings.difficulty)==0 or int(run.wrong)>=2
	if show_answer: ask.reverse()
	hall.display.text = ("TAP     " if show_answer else "REVERSE    ")+_pattern(ask)
	hud.list = [["NIBS",_pattern(run.call),false],["YOU",_pattern(_reply) if _reply else "Reverse",true]]
	hud.choose(radio_choices().map(func(o):return o[0]))
	_keypad()

func _keypad() -> void:
	# Centre each touch region on its real lamp. Use the same HUD choices
	# as keyboard/controller, without putting a menu over Nibs's face.
	if hud.choice_rects.size()!=4:
		return
	var safe := Fit.safe(hud.draw_)
	var w := clampf(safe.size.y*.205,109.,170.)
	var base_y := safe.end.y-84.
	for i in 3:
		var at := player.cam.unproject_position(hall.lamps[i].global_position)
		var x := clampf(at.x-w*.5,safe.position.x+10,safe.end.x-w-10)
		hud.choice_rects[i] = Rect2(x,minf(base_y-76.,at.y-20.),w,64.)
	hud.choice_rects[3] = Rect2(safe.get_center().x-155,base_y,310,56.)

func _tap(k: int) -> void:
	if mode!="code" or _pulse>=0. or _wrong>0.:
		return
	_clear_menu()
	if int(run.call[-1-_reply.size()])!=k:
		run.wrong += 1
		_save()
		_wrong = maxf(2.52,Voice.length("bell23")+.13)
		_blink(k,Exchange.RED)
		hall.display.text = "SAME AS THE COPY"
		hall.copy.position = Vector3(3.89,Exchange.STOOL,Exchange.KEYS.z+.11)
		hall.copy.rotation.y = PI/2
		hall.copy.gaze = player.cam
		hall.copy.droop = -.49
		hall.copy.aims.r = [Vector3(.45,-.2,-1),Vector3(.18,.86,-.42),1.]
		hall.copy.show()
		player.shake = .33
		Sfx.ui("caught",-8,.66)
		chat(["bell23"])
		return
	_reply.append(k)
	_blink(k,Exchange.AMBER)
	if _reply.size()<run.call.size():
		_prompt()
		return
	player.cam.fov = float(player.who.fov)
	hall.display.text = "PRIVATE LINE    /    08"
	Sfx.ui("clunk",-5)
	await _movie("mum")
	stage = ESCORT
	_save()
	_reset()
	_walk()
	chat(["bell34"])
	hint()

func radio_choices() -> Array:
	if mode=="code" and _pulse<0. and _wrong<=0:
		return [["Tap 1",_tap.bind(0)],["Tap 2",_tap.bind(1)],["Tap 3",_tap.bind(2)],["Hear the knocks again",_repeat]]
	if mode=="delivery":
		var c := [["Erase the greetings",_finish.bind("erase")],["Keep one private copy for Nibs",_finish.bind("keep")]]
		if run.tapes.size()==2:
			c.append(["Send both sides to Earth",_finish.bind("send")])
		else:
			c.append(["Go back for the staff recordings",_defer])
		return c
	return []

func _cut() -> void:
	_speaking = false
	_bait = false
	hall.lure.hide()
	silence()
	_sync()

func _talk_to_nibs() -> void:
	if not _escorting() or mode!="walk":
		return
	if _speaking:
		_cut()
		Sfx.ui("cutoff",-6)
	else:
		_cut()
		_speaking = true
		_broadcast()
		_sync()

func _broadcast() -> void:
	_bait = false
	hall.lure.hide()
	var id: String = CALLS[_phrase%CALLS.size()]
	_phrase += 1
	Radio.say(id,player,{"mine":true,"bus":"Suit","tape":false})

func _throw() -> void:
	# Use the wall horn behind the player, never a point in open space.
	_cut()
	_bait = true
	_speaking = true
	var bank := clampi(ceili((-player.position.z-12.5)/7.)+1,0,4)
	hall.lure.position = Vector3(-2.79,3.32,-12.5-7*bank)
	hall.lure.show()
	var id: String = THROWS[_thrown%THROWS.size()]
	_thrown += 1
	_cool = Voice.length(id)+3.5
	Radio.say(id,hall.lure.global_position,{"loud":true,"world":true,"tape":false})
	_sync()

func _state(i: int) -> int:
	var period := 7.4 if Game.settings.difficulty==0 else 6.35
	var t := fposmod(float(run.time)+float(run.offset)+i*2.38,period)
	return 2 if t>period-1.58 else (1 if t>period-2.85 else 0)

func _wires() -> void:
	for i in 2:
		hall.wire(i,_state(i) if _escorting() and i>=_wire else 0)

func _run_beside(moving: bool) -> void:
	if moving==_stride:
		return
	_stride = moving
	hall.nibs.gaze = null if moving else player.cam
	hall.nibs.play("Jog_Fwd" if moving else "Idle",1.14 if moving else 1.,.12)

func _escort(dt: float) -> void:
	if _speaking and not Radio.busy():
		_broadcast()
	_wires()
	_spark = maxf(0,_spark-dt)
	var z := hall.nibs.position.z
	var distance := absf(z-player.position.z)
	var move := z<1.69 and _speaking and Radio.busy() and distance<9. and _spark<=0.
	_run_beside(move)
	if move:
		z = minf(1.69,z+dt*(2.56 if stage==ESCORT else 2.95))
		if _wire<2:
			var live: float = Exchange.WIRES[_wire]
			if z>=live-.46 and z<=live+.46 and _state(_wire)==2:
				run.shorts += 1
				_spark = 1.46
				_cool = 0.
				z = live-2.15
				_cut()
				_run_beside(false)
				Sfx.ui("clunk",-2,.64)
				Controls.buzz(94,.68)
				player.shake = .29
				chat(["bell36"])
				hud.tell("The relay tripped. Wait for CLEAR and tap TALK.",4.)
			elif z>live+.46:
				_wire += 1
				Sfx.ui("button",-4)
		hall.nibs.position.z = z
		hall.nibs.position.y = Exchange.STOOL*(1.-smoothstep(.62,1.05,z-Exchange.KEYS.z))
	if stage==ESCORT and z>=-26.48:
		_run_beside(false)
		await _movie("hand")
		stage = LAST
		_mark_suits()
		_save()
		_reset()
		_walk()
		hint()
	elif stage==LAST and z>=1.68 and player.position.z>=-2.7:
		_run_beside(false)
		await _movie("home")
		stage = HOME
		_mark_suits()
		_save()
		_reset()
		_walk()
		hint()

func caught(by: Node) -> void:
	if over or mode!="walk" or _grace>0. or Game.has_meta("safe") or (stage>=WINDOW and not _escorting()):
		return
	_hold("reset")
	hud.playing = false
	run.rescues += 1
	_save()
	Sfx.ui("caught" if by is Host else "alarm",-5,.83)
	Controls.buzz(95,.73)
	await Game.fade(1,.24)
	await wait(.44)
	_reset()
	_walk()
	Game.fade(0,.45)
	hud.tell("CUT MIC stops the suits. THROW sends them after a speaker." if by is Host else "Jump over the red bar or step behind a booth stripe. SNOOZE buys time.",5.)

func _ask() -> void:
	if stage!=HOME or mode!="walk":
		return
	_hold("delivery")
	hud.choose(radio_choices().map(func(o):return o[0]))

func _defer() -> void:
	_collecting = true
	_walk()
	player.face(0,-.05)
	hud.tell("The sweep is off. Find the amber radios, then come back to the book.",5.)

func _finish(answer: String) -> void:
	if mode!="delivery" or over or not RECEIPTS.has(answer) or (answer=="send" and run.tapes.size()!=2):
		return
	run.answer = answer
	await _movie("out")
	if answer=="send":
		await _movie("earth")
	over = true
	stage = OUT
	book.answer = answer
	book.first = int(run.call[0])
	book.call = run.call.duplicate()
	book.shelf = int(run.archives[0])
	book.best = mini(int(book.get("best",99999)),ceili(run.time))
	book.evidence = run.evidence.duplicate()
	book.evidence.append(RECEIPTS[answer])
	var replies: Array = book.get_or_add("replies",[])
	if answer not in replies:
		replies.append(answer)
	book.erase("run")
	Game.save()
	Patches.give("wake")
	if int(run.rescues)+int(run.wrong)+int(run.shorts)==0:
		Patches.give("softly")
	if answer=="send": Patches.give("collect")
	if replies.size()==3: Patches.give("operator")
	hud.list = [["TIME","%d s"%ceili(run.time),false],["BEST","%d s"%int(book.best),ceili(run.time)==book.best],
		["RESCUES",str(int(run.rescues)),run.rescues==0],["MISSED TAPS",str(int(run.wrong)),run.wrong==0],
		["SHORTS",str(int(run.shorts)),run.shorts==0]]
	await wait(3.6)
	hud.list = []
	Game.carry_on("sender","","",RECEIPTS[answer])

func goal() -> Variant:
	if stage<=WINDOW:
		return keys if stage==WINDOW else Vector3(0,1.18,-54.55)
	if _escorting():
		return hall.nibs if absf(hall.nibs.position.z-player.position.z)>7. else Vector3(0,2.5,4.7)
	if stage==HOME and (_collecting or player.position.z< -3):
		for phone in phones:
			if phone.on: return phone
	return desk

func hint() -> void:
	match stage:
		ENTRY,BANKS: hud.tell("Reach the clock. Jump the red bar, step into a booth or tap SNOOZE. Amber booths have recordings.",7.4)
		WINDOW: hud.tell("At the clock, turn right. Use the brass keys under the glass.",5.)
		ESCORT: hud.tell("TALK to keep Nibs running. Stay within 9 m. CUT MIC to wait at live wires. THROW fools the suits.",8.)
		LAST: hud.tell("One wire left. Get both of you back to the lift.",5.)
		HOME:
			if _collecting and run.tapes.size()<2:
				hud.tell("Follow the marker to the next amber radio. The sweep is off.",5.)
			else:
				hud.tell("Open the guest book at the lift. Two staff recordings unlock the return line.",5.)

func _display() -> void:
	var rows := []
	if stage<WINDOW:
		var safe := player.position.x<=Exchange.SHELTER
		var warning := "Booth" if safe else ("%d m"%ceili(_near) if _near<30 else "Clear")
		if _snooze>0.:
			warning = "Off  %.1f"%_snooze
		rows.append(["SWEEP",warning,safe or _snooze>0,not safe and _near<4.])
		rows.append(["SNOOZE","Ready" if _cool<=0. else "%.1f s"%_cool,_cool<=0])
		rows.append(["CLOCK","%d m"%ceili(player.position.z+51),false])
	elif _escorting():
		var z := hall.nibs.position.z
		var far := absf(z-player.position.z)>=8.99
		var status := "Go back" if player.position.z>z else "Catch up"
		rows.append(["NIBS",status if far else ("Running" if _stride else "Waiting"),_stride,far])
		rows.append(["LIFT","%d m"%ceili(1.69-z),false])
		if _wire<2:
			var gap := maxi(0,ceili(Exchange.WIRES[_wire]-z))
			var state := _state(_wire)
			rows.append(["WIRE",["Clear","Wait","Live"][state]+"  %d m"%gap,state==0,state>0 and gap<8])
		rows.append(["VOICE","Horn" if _bait else ("Here" if _speaking else "Quiet"),_bait,_speaking and not _bait])
		rows.append(["THROW","Ready" if _cool<=0. else "%.1f s"%_cool,_cool<=0])
	if not _escorting(): rows.append(["TAPES","%d / 2"%run.tapes.size(),run.tapes.size()==2])
	hud.list = rows
	hud.point_at = goal()
	hud.point_t = .55

func _process(dt: float) -> void:
	# The open mic is a one-tap toggle on both touch and keyboard.
	if mode=="walk" and _escorting() and hud.playing and Controls.tapped("radio"):
		_talk_to_nibs()
	super(dt)
	if over:
		return
	if mode=="delivery" and hud.choices.is_empty():
		hud.choose(radio_choices().map(func(o):return o[0]))
	if mode=="code":
		run.time += dt
		_signal(dt)
	if mode!="walk":
		return
	run.time += dt
	_grace = maxf(0.,_grace-dt)
	_cool = maxf(0.,_cool-dt)
	if _snooze>0.:
		_snooze = maxf(0.,_snooze-dt)
		if _snooze<=0.:
			_grace = maxf(_grace,.48)
			Sfx.ui("tick",-7,.82)
	if stage<WINDOW:
		_outbound(dt)
	elif _escorting():
		_escort(dt)
	_refresh -= dt
	if _refresh<=0. and mode=="walk":
		_refresh = .082
		_display()

func music_now() -> Array:
	return ["music_chase", -15.0] if stage in [ESCORT, LAST] and mode == "walk" else ["music_exchange", -16.0]
