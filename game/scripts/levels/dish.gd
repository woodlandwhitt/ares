extends Level
## Walkabout 14. The voice with no call sign can't be allowed down the open line.
const ArraySet := preload("res://scripts/world/dish_array.gd")
const Scope := preload("res://scripts/ui/dish_scope.gd")
const Intercept := preload("res://scripts/world/intercept.gd")
const Take := preload("res://scripts/world/dish_reel.gd")
enum { BRIDGE, SPAN, FIXED, DRIFT, REPLY, RUN, LAST, OUT }
const STEPS := ["Reach the first span","Cross to the motors","Null the echo","Catch the drift","Who gets to listen?","Get back to Nibs","The airlock"]
const SLIPS := ["PATCH 01   /   Pruitt wired the maintenance phones straight through the bridge.",
	"PATCH 02   /   Okafor cut the phone from the recorder."]
const RESULTS := {
	"dark":"We killed the porch light and kept the stranger off the tape. Nibs found me by counting out loud against the glass.",
	"open":"I told her the names of our stars. Before I finished, all six helmets were looking up.",
	"wire":"I called Nibs on Pruitt’s wire. I told him I was frightened. He stayed on until I opened the door."}
var set_: ArraySet
var scope: Scope
var book: Dictionary
var run: Dictionary
var stage := 0
var mode := "film"
const Reel := preload("res://scripts/world/reel.gd")
var film: Reel
var hosts: Array[Host] = []
var slips: Array[Thing] = []
var panel: Thing
var hatch: Thing
var eye := Camera3D.new()
var echo := 0.0
var cooldown := 0.0
var _refresh := 0.0
var _motor: AudioStreamPlayer
var _side := 1
var _miss := 0.0

func _ready() -> void:
	chapter = "dish"
	Game.progress.walkabout_current = chapter
	book = Game.progress.get_or_add(chapter,{})
	if not book.has("run"):
		var side := -int(book.get("last",1 if randi()%2 else -1))
		book.run = {"step":0,"answer":"","side":side,"amplitude":randf_range(0.45,0.73),
			"phase":randf_range(0,TAU),"time":0.0,"rescues":0,"slips":[],"evidence":[],
			"opened":false,"old":Game.progress.get("dream",{}).get("answer","stay")}
	run = book.run
	_side = int(run.side)
	stage = int(run.step)
	Game.returning = false
	base("kepler")
	player.long = true
	player.surface = "hull"
	hud.claims = {}
	hud.unwritten.append("kid17")
	set_ = ArraySet.new()
	add_child(set_)
	set_.build()
	Voice.started.connect(_bridge_voice)
	Voice.silenced.connect(set_.nibs.stop_speaking)
	add_child(eye)
	eye.position = Vector3(0,22,-45)
	eye.look_at(ArraySet.AXIS)
	eye.fov = 64
	scope = Scope.new()
	hud.add_child(scope)
	scope.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope.visible = false
	panel = Thing.put(self,ArraySet.MOTOR,"Point the dish",_operate,3.6)
	hatch = Thing.put(self,ArraySet.GATE,"Let Nibs see you",_finish,3.6)
	for i in 2:
		slips.append(Thing.put(self,ArraySet.LOGS[i],"Splice private line 0%d"%(i+1),_splice.bind(i),3.4))
	for i in 3:
		var h := Host.new()
		h.level = self
		h.id = ["pruitt","marsh","okafor"][i]
		h.zone = Rect2(-6.34,-69.8,12.68,63)
		h.hears = 82
		h.pace = 1.14
		add_child(h)
		h.body = HostBody.new()
		h.add_child(h.body)
		hosts.append(h)
	if not Game.testing:
		_motor = Sfx.loop("rumble",self,-80,"World") as AudioStreamPlayer
	air_of("air_night")
	_place()
	_restore()
	_save()
	Game.fade(0,0.7)
	if not run.opened:
		player.free = false
		player.looking = false
		await hud.chapter_title(chapter,3.2)
		await _movie("out")
		run.opened = true
		_save()
	_walk()
	hint()

func _bridge_voice(row: Dictionary, id: String, _at: Variant) -> void:
	if mode!="film" and row.who=="nibs" and row.ch=="suit":
		set_.nibs.say(id)

func _save() -> void:
	run.step = stage
	Game.save()

func _movie(part: String) -> void:
	mode = "film"
	silence()
	Controls.release_all()
	player.free = false
	player.looking = false
	player.visible = false
	hud.playing = false
	hud.draw_.visible = false
	hud.visor.visible = false
	hud.note_t = 0
	hud.list = []
	hud.point_t = 0
	scope.visible = false
	_quiet_motor()
	for h in hosts:
		h.awake = false
	if part=="earth":
		film = Intercept.new()
		set_.visible = false
	else:
		var local := Take.new()
		local.set_ = set_
		local.section = part
		local.trip = run
		film = local
	add_child(film)
	await film.finished
	film.queue_free()
	film = null
	player.cam.current = true
	player.visible = true
	set_.visible = true
	set_.kepler.visible = false
	set_.kepler.stop_speaking()
	set_.nibs.stop_speaking()
	set_.nibs.play("Idle")
	set_.nibs.gaze = player.cam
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

func _place() -> void:
	player.position = Vector3(0,0.06,[-2,-37.8,-71,-71,-71,-71,-37.8][stage])
	player.face(PI if stage>=RUN else 0.0,-0.19 if stage>=FIXED and stage<=REPLY else -0.04)
	player.velocity = Vector3.ZERO
	player.neck_want = 0
	player.neck = 0
	player.reset_physics_interpolation()
	for i in 3:
		var h := hosts[i]
		h.position = Vector3(_side*[-3.7,3.3,-2.6][i],0,[-23,-48,-61][i])
		h.rotation.y = 0 if stage>=RUN else PI
		h.reset_physics_interpolation()
	cooldown = 0
	echo = 5.8

func _restore() -> void:
	set_.kepler.visible = false
	set_.nibs.gaze = player.cam
	panel.on = stage<=REPLY
	panel.label = "Answer the voice" if stage==REPLY else ("Track the drift" if stage==DRIFT else "Point the dish")
	hatch.on = stage>=RUN
	for i in 2:
		slips[i].on = stage<=REPLY and not run.slips.has(str(i))
		set_.seals[i].material_override = set_.coat(ArraySet.AMBER if slips[i].on else ArraySet.JADE)
	for h in hosts:
		h.awake = mode=="walk"
	set_.signal_change(stage>=RUN,run.answer=="dark")
	set_.point(_bearing() if stage>=REPLY else (Vector2(_side*float(run.amplitude),-0.5) if stage==DRIFT else Vector2.ZERO))
	_refresh = 0

func _walk() -> void:
	mode = "walk"
	player.free = true
	player.looking = true
	player.let_go()
	player.cam.current = true
	hud.playing = true
	hud.helmet = true
	hud.choices = []
	hud.choice_rects = []
	hud.note_t = 0
	hud.touch.neck = true
	hud.touch.buttons.radio[1] = Vector2(0.72,0.51)
	hud.touch.buttons.ability[1] = Vector2(0.76,0.74)
	hud.touch.buttons.ability[3] = true
	hud.touch.buttons.radio[3] = true
	hud.touch.buttons.jump[3] = true
	hud.touch.buttons.radio[0] = "RADIO"
	_restore()

func _step(next: int) -> void:
	stage = next
	_restore()
	_save()

func _splice(i: int) -> void:
	if mode!="walk" or not slips[i].on:
		return
	run.slips.append(str(i))
	var id := "far24" if i==0 else "far25"
	run.evidence.append(SLIPS[i]+"  ‘"+String(Voice.lines[id].text)+"’")
	Sfx.ui("latch",-4)
	hud.tell(SLIPS[i],6.6)
	_suit_loop([id])
	if run.slips.size()==2:
		Patches.give("home_line")
	_restore()
	_save()

func _operate() -> void:
	if mode!="walk" or stage>REPLY:
		return
	silence()
	if stage==REPLY:
		_ask()
		return
	if stage<FIXED:
		_step(FIXED)
	_aim()

func _aim() -> void:
	mode = "aim"
	player.free = false
	player.looking = false
	player.velocity = Vector3.ZERO
	player.target = null
	eye.current = true
	Controls.release_all()
	hud.playing = true
	hud.helmet = false
	hud.note_t = 0
	hud.point_t = 0
	hud.list = []
	hud.touch.neck = false
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.jump[3] = false
	hud.touch.buttons.ability[0] = "BACK"
	hud.touch.buttons.ability[1] = Vector2(0.82,0.86)
	hud.touch.buttons.ability[3] = true
	scope.visible = true
	scope.moving = stage==DRIFT
	scope.hold = 0
	scope.radius = [0.235,0.163,0.12][int(Game.settings.difficulty)]
	scope.aim = Vector2(_side*float(run.amplitude),-0.5) if scope.moving else Vector2.ZERO
	scope.target = _bearing()
	Sfx.ui("lever",-5)
	_miss = 0

func _bearing() -> Vector2:
	if run.has("locked"):
		return Vector2(run.locked[0],run.locked[1])
	var span := float(run.amplitude)
	if stage==FIXED:
		return Vector2(_side*span,-0.5)
	var drift := float(run.time)*0.72+float(run.phase)
	return Vector2(-_side*span+sin(drift)*0.17,0.53+cos(drift)*0.166)

func _quiet_motor() -> void:
	if is_instance_valid(_motor):
		_motor.volume_db = -80

func _track(dt: float) -> void:
	var stick := Controls.move()
	scope.target = _bearing()
	var soft := scope.aim.distance_to(scope.target)<scope.radius*2.1
	scope.aim = (scope.aim + stick*dt*(0.52 if soft else 1.02)).clamp(-Vector2.ONE,Vector2.ONE)
	set_.point(scope.aim)
	if is_instance_valid(_motor):
		_motor.volume_db = -13 if stick.length()>0.04 else -38
		_motor.pitch_scale = 0.52+stick.length()*0.65
	var close := scope.aim.distance_to(scope.target)<scope.radius
	if close and scope.hold==0:
		Sfx.ui("ping",-10)
		Controls.buzz(18,0.43)
	scope.hold = clampf(scope.hold+dt*(0.85 if close else -0.65),0,1)
	_miss += dt
	if _miss>22 and Game.settings.help:
		scope.radius = minf(scope.radius+dt*0.005,0.32)
	scope.queue_redraw()
	if scope.hold<1:
		return
	_quiet_motor()
	Sfx.ui("power_up",-6)
	if stage==FIXED:
		_step(DRIFT)
		await _movie("earth")
		_aim()
	else:
		run.locked = [scope.aim.x,scope.aim.y]
		_step(REPLY)
		await _movie("listen")
		_ask()

func _ask() -> void:
	mode = "reply"
	player.cam.current = true
	player.free = false
	player.looking = false
	hud.playing = true
	hud.helmet = true
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.jump[3] = false
	hud.touch.buttons.ability[3] = false
	hud.list = []
	Voice.speak("far12")
	hud.tell("Choose a way back to Nibs.",90)
	hud.choose(radio_choices().map(func(q): return q[0]))

func radio_choices() -> Array:
	if mode=="reply":
		var opts := [["Kill the lights and run",_answer.bind("dark")],["Keep talking to draw them",_answer.bind("open")]]
		if run.slips.size()==2:
			opts.append(["Call Nibs on the private wire",_answer.bind("wire")])
		else:
			opts.append(["Find both patches first",_defer])
		return opts
	if mode!="walk":
		return []
	if Radio.busy():
		return [["Cut the signal",_mute]]
	return [["Play voice on west rail",_decoy.bind(-1)],["Play voice on east rail",_decoy.bind(1)]]

func _defer() -> void:
	Voice.shush("far12")
	_walk()
	hud.tell("Look for the gold panels on the west and east rails. Return here to answer.",5.5)

func _answer(answer: String) -> void:
	if mode!="reply":
		return
	Voice.shush("far12")
	run.answer = answer
	run.evidence.append("RAW FEED   /   A woman said ‘Give him a minute.’ No call sign. No trace of her in the Repeater’s answer.")
	_step(RUN)
	_walk()
	player.face(PI,-0.076)
	echo = 3.4
	Sfx.ui("power_down" if answer=="dark" else "switch",-4)
	_suit_loop([{"dark":"far13","open":"far14","wire":"far15"}[answer]])
	if answer=="open":
		hud.tell("Use RADIO to cut the echo.",5)

# Helmet conversations and patch playback never go out over the rail speakers.
# Leave room before the next automatic transmission. Manual decoys still interrupt.
func _suit_loop(ids: Array) -> void:
	var seconds := 0.4
	for id: String in ids:
		seconds += Voice.length(id)+0.3
	echo = maxf(echo,seconds)
	chat(ids)

func _mute() -> void:
	silence()
	Sfx.ui("cutoff",-4)
	echo = 5.1
	_refresh = 0

func _decoy(side: int) -> void:
	if cooldown>0:
		hud.tell("Rail speakers are recharging.",1.5)
		return
	silence()
	cooldown = 5.8
	var post := -25.0 if player.position.z> -39 else -56.0
	Radio.say("j06",Vector3(side*6.7,3.7,post),{"loud":true,"world":true,"tape":false})
	echo = 8.4
	_refresh = 0

func ability() -> void:
	if mode=="walk":
		player.neck_want = 0.0 if player.neck_want< -0.3 else player.NECK.x
	elif mode=="aim":
		_quiet_motor()
		scope.visible = false
		_walk()
		hint()

func path(a: Vector3,b: Vector3) -> PackedVector3Array:
	return PackedVector3Array([a,b])

func open_at(p: Vector3) -> bool:
	return absf(p.x)<6.5 and p.z> -70 and p.z< -6.5

func _bridge(dt: float) -> void:
	var p := player.position
	var home := stage>=RUN
	if not home and stage==BRIDGE and p.z< -37:
		_step(SPAN)
		Sfx.at("knock",Vector3(0,3,-41),-4,0.6)
		_suit_loop(["far06","far07"])
	elif stage==SPAN and p.z< -69.8:
		_step(FIXED)
	elif stage==RUN and p.z> -38.0:
		_step(LAST)
		Sfx.ui("hatch",-5,0.64)
		_suit_loop(["far16"])
	for i in set_.cranes.size():
		var crane := set_.cranes[i]
		var rate := 0.83+0.13*(i%3)
		crane.position.x = 4.86 if run.answer=="dark" else 4.86*sin(float(run.time)*rate+i*2.34+float(run.phase))
		var gap := absf(crane.position.z-p.z)
		if gap<7.5 and once("hoist%d%s"%[i,home]):
			Sfx.at("rattle",crane.position+Vector3.UP*3,-4,0.72)
		if gap<0.91 and absf(crane.position.x-p.x)<2.0 and p.y+player.neck+3.54>2.24:
			caught(crane)
			return
	if p.z> -6.4 or p.z< -69.9:
		return
	echo -= dt
	if echo<=0 and not Radio.busy():
		if run.answer=="wire":
			if cooldown<=0:
				_decoy(-1 if p.x>0 else 1)
		else:
			var id := "j47" if run.answer=="open" else ("x11" if home or stage>=SPAN else "x9")
			Radio.say(id,player,{"copy":id.begins_with("x"),"tape":false})
			echo = (9.0 if run.answer=="open" else (6.2 if home else 8.0)) + (2.4 if Game.settings.difficulty==0 else 0.0)
		_refresh = 0

func caught(by: Node) -> void:
	if mode!="walk" or over or Game.has_meta("safe"):
		return
	mode = "rescue"
	run.rescues = int(run.rescues)+1
	_save()
	silence()
	hud.choices = []
	hud.choice_rects = []
	player.free = false
	player.looking = false
	hud.playing = false
	Controls.buzz(124,0.74)
	Sfx.ui("caught" if by is Host else "clunk",-3,0.67)
	await Game.fade(1.0,0.25)
	await wait(0.48)
	_place()
	_walk()
	Game.fade(0,0.57)
	if by is Host:
		_suit_loop(["far17"])
	hud.tell("Open RADIO during a voice to freeze the suits." if by is Host else "Dodge the red loads, or lower your neck all the way before passing underneath.",5)

func _finish() -> void:
	if mode!="walk" or stage<LAST or over:
		return
	over = true
	stage = OUT
	book.answer = run.answer
	book.last = _side
	book.best = mini(int(book.get("best",999999)),ceili(run.time))
	book.evidence = run.evidence.duplicate()
	book.evidence.append(RESULTS[run.answer])
	var replies: Array = book.get_or_add("replies",[])
	if run.answer not in replies:
		replies.append(run.answer)
	book.erase("run")
	Game.save()
	Patches.give("far_side")
	if int(run.rescues)==0:
		Patches.give("clearance")
	if replies.size()==3:
		Patches.give("switchboard")
	await _movie("in")
	hud.tell(RESULTS[run.answer],5.8)
	await wait(5.8)
	await hud.title("IT'S ONLY US    /    %d OF 3 REPLIES"%replies.size(),"NEXT    /    THE LODGER",3.3)
	if not Game.testing:
		Game.go("res://scenes/title.tscn")

func goal() -> Variant:
	if stage>=RUN:
		return hatch
	if stage==REPLY:
		for t in slips:
			if t.on:
				return t
	return panel

func hint() -> void:
	if mode!="walk" or over:
		return
	if stage==REPLY and run.slips.size()<2:
		hud.tell("Gold patch panels sit 21 and 51 metres down the bridge. Splice both for a private call, or return to the console.",6.3)
	elif stage>=RUN:
		hud.tell("Follow the stripes to Nibs at the airlock. Use RADIO to cut voices or send them to a rail.",6)
	elif stage>=FIXED:
		hud.tell("Use the console under the dish. Move the orange cross inside the ring until it fills.",6)
	else:
		var key := "Tap NECK" if Controls.on_phone() else "Tap F or hold Z"
		hud.tell("Dodge the red hoists. "+key+" to duck under them. RADIO sends your voice to a side rail.",7)
	hud.point_at = goal()
	hud.point_t = 6

func _display() -> void:
	var home := stage>=RUN
	var z := player.position.z
	var radio := Radio.busy()
	if not hud.choices.is_empty() and hud.choices[0]!=radio_choices()[0][0]:
		hud.choices = []
		hud.choice_rects = []
	var rows := [["AIRLOCK" if home else "DISH","%d m"%ceili(absf(z-(4.35 if home else -74.4))),false]]
	if not home:
		rows.append(["PRIVATE","%d / 2"%run.slips.size(),run.slips.size()==2])
	var voice := "Cut signal" if radio else ("Rail %ds"%ceili(cooldown) if cooldown>0 else "Divert")
	rows.append(["RADIO",voice,false,radio])
	for crane in set_.cranes:
		if absf(z-crane.position.z)<8:
			rows.append(["HOIST","Low enough" if player.neck< -1.35 else "Duck / dodge",player.neck< -1.35,player.neck>= -1.35])
			break
	hud.list = rows
	if home or hud.point_t>0:
		hud.point_at = goal()
		hud.point_t = 0.5 if home else hud.point_t

func _process(dt: float) -> void:
	super(dt)
	if over or mode=="film" or mode=="rescue":
		return
	if mode=="reply":
		if hud.choices.is_empty():
			hud.choose(radio_choices().map(func(q):return q[0]))
		return
	run.time = float(run.time)+dt
	cooldown = maxf(0,cooldown-dt)
	if mode=="aim":
		_track(dt)
		return
	_bridge(dt)
	_refresh -= dt
	if mode=="walk" and _refresh<=0:
		_display()
		_refresh = 0.10
