extends Level
## Off the Dial. A crossover, outside the story: on watch in the rover, Buttons falls asleep with the radio on, and WMRD,
## the Voice of the Harbor, comes in from Meridian. There are three stations on this dial and the whole town's on all of
## them: June 1923, Ashfall seventy years on, and Mars. What's shut on one is open on another. In 1923 the Wardens walk to
## the horns; in Ashfall nobody walks, and the counter clicks; on Mars the suits walk to whatever's in your headset. Find
## the crew, put a call through, get Ares off the air, climb the clock, start it, and catch the Harbor Line before it's done.
const City := preload("res://scripts/world/morph_city.gd")
const Truck := preload("res://scripts/world/rover.gd")
enum { ARRIVE, GATE, NEWSSTAND, EXCHANGE, PLAZA, TOWER, RUN, TRAIN }
const THEN := M23Dial.THEN
const AFTER := M23Dial.AFTER
const MARS := M23Dial.MARS
const LETTERS := ["W", "A", "M", "R", "E", "D"]       # the six jacks on the board, as morph_city letters them; WMRD's four are the call
const CARDS := [
	"Request card, in pencil. \"Dear WMRD. Please play something cheerful for a lion who is a long way from home. He gets scared at night, but he'll say he doesn't. A friend in section nine.\"",
	"Request card, typed, burnt at one corner. \"For the gentleman at the station. Something slow, please. G.\"",
	"Request card, many hands, sand in the fold. \"WMRD: could you read us the weather? Nobody here has had any for a while. Everybody.\""]
const ENDS := {
	"request": ["Request a song", "xo47", "xo48", "xo55", "The rover's radio still finds WMRD between stops. Gary drives a little slower when it's on."],
	"goodnight": ["Sign them off", "xo49", "xo50", "xo56", "For the first time anybody can remember, the clocks in Meridian say midnight."],
	"weather": ["Read them the weather", "xo51", "xo52", "xo57", "Somewhere, a town full of sleepers heard tomorrow's weather. It was dust. They loved it."]}
const PROGRAMME := ["xo58", "xo73", "xo59", "xo76", "xo60", "xo78", "xo61", "xo74", "xo62", "xo77", "xo13", "xo75", "xo72", "xo79"]
const CHATTER := ["xo200", "xo201", "xo202", "xo203"]
const FREE_RADIO := ["xo90", "xo91", "xo93", "xo94", "xo95", "xo96"]
const SHOW := ["xo31", "xo32", "xo33", "xo140"]
const SWITCHES := [4, 5, City.ROOF_HORN]                # Ares's horns: which box, on the plaza
const PLATFORM := {"nibs": Vector3(-10.5, 0.94, -103.4), "kepler": Vector3(-6.6, 0.94, -101.6), "ares": Vector3(-13.2, 0.94, -103.2), "zebra": Vector3(-3.6, 0.94, -103.0), "reg": Vector3(-15.8, 0.94, -101.8)}
const STARTS := [[Vector3(0, 0.15, 44.0), 0.0, THEN], [Vector3(-1.0, 0.15, 25.0), 0.0, THEN], [Vector3(-1.6, 0.05, -19.4), 0.0, AFTER], [Vector3(2.6, 0.15, -41.0), PI, THEN],
	[Vector3(-4.6, 0.15, -17.4), PI, THEN], [Vector3(-0.2, 0.15, 8.4), 0.7, THEN], [Vector3(-3.4, 0.15, -4.6), 0.0, THEN], [Vector3(-2.0, 0.94, -101.0), 0.0, THEN]]
# where whoever's walking is stood, south of the hoarding and north of it, by stage
const POSTS := [
	[[-3.0, 8.0], [2.6, -66.0], [4.0, 22.0]],
	[[-3.4, 11.5], [2.6, -66.0], [16.0, 0.5]],
	[[-3.4, 11.5], [2.2, -52.5], [-2.4, -33.0]],
	[[-14.0, -4.0], [-2.6, -54.0], [2.0, -28.4]],
	[[-9.5, -5.4], [9.4, 1.4], [2.4, -40.0]],
	[[-9.5, -5.4], [12.0, 11.8], [2.4, -40.0]],
	[[3.4, -24.0], [-2.4, -46.0], [2.6, -66.0]],
	[[3.4, -24.0], [-2.4, -46.0], [2.6, -66.0]]]
const LANDINGS := [0.0, 6.0, 12.2, City.TOP]

var look: MorphCity
var dial: M23Dial
var book: Dictionary
var run: Dictionary
var stage := ARRIVE
var mode := "walk"
var crew := {}
var hosts: Array[Host] = []
var addie: M23Addie
var truck: Node3D
var cop: Thing
var camp: Thing
var stand: Thing
var board: Thing
var thumbs: Thing
var seat: Thing
var cab: Thing
var boxes: Array[Thing] = []
var cards: Array[Thing] = []
var snags: Array[Vector3] = []
var tuner := false                         # the dial's yours
var rad := 0.0                             # what the counter's counting, 0 to 1
var landing := 0                           # how far up the clock you've got
var tolls := 0
var entered := 0
var air := 10.0                            # till somebody says something, on whichever station
var show := 0.0                            # till Ares's next line on the horns
var _talks := [0, 0, 0]
var _show_i := 0
var _refresh := 0.0
var _geiger := 0.0
var _toll := 0.0
var _records: Array[AudioStreamPlayer3D] = []
var _music: AudioStreamPlayer
var _waltz: AudioStreamPlayer3D
var _airs2 := {}
var _riding := false
var _speed := 0.0
var _brake := INF
var _from_x := 0.0
var _here := {}                            # who -> which stations they're on
var _bound := false                        # the coach's rails and nothing else

func _ready() -> void:
	chapter = "meridian"
	book = Game.progress.get_or_add("meridian", {})
	if not book.has("run") or int(book.run.get("v", 1)) < 2:
		_new_run()
	run = book.run
	stage = int(run.stage)
	base("buttons")
	Game.returning = false
	tree_exiting.connect(M23People.release_templates)
	look = City.new()
	add_child(look)
	look.setup()
	dial = look.dial
	dial.player = player
	dial.turning.connect(_turning)
	dial.turned.connect(_turned)
	player.surface = "rock"
	hud.display = 1.0
	hud.playing = true
	hud.touch.buttons.ability[3] = true
	Voice.started.connect(_mouths)
	_cast()
	_spawn()
	_things()
	_sounds()
	tuner = stage > ARRIVE
	_checkpoint()
	if stage == ARRIVE:
		_cold_open()
	else:
		Game.fade(0, 0.8)
		hud.tell(["", "The street's shut at the end of the plaza.", "Nibs is up the avenue, selling papers in 1923.", "Somebody's ringing at the Meridian Exchange.", "Ares is on every horn round the plaza.",
			"There's a girl at the top of the clock.", "The clock's striking. The train won't wait for long.", "All aboard."][stage], 5)

func _new_run() -> void:
	var order := ["W", "M", "R", "D"]
	order.shuffle()
	book.run = {"v": 2, "stage": 0, "order": order, "cards": [], "cut": [], "faults": 0, "rescues": 0, "falls": 0, "time": 0.0, "opened": false, "met": [], "minty": false}
	Game.save()

# ---- who's here ---------------------------------------------------------------------------------------------------------

func _cast() -> void:
	for k: String in ["nibs", "kepler", "ares", "gary", "zebra", "reg"]:
		var b := CrewBody.make(k)
		add_child(b)
		crew[k] = b
		places[k] = b
	M23Hats.wear(crew.nibs, "cap", 1, 0.0)             # in somebody's cap
	M23Hats.wear(crew.zebra, "police", 0, 0.0)
	# Gary at the controls of a steam engine. Of course
	var g: CrewBody = crew.gary
	g.reparent(look.train)
	g.position = Vector3(-2.9, 1.42, -0.4)
	g.rotation.y = -PI * 0.5
	g.play("Driving")
	addie = M23Addie.make(dial)
	add_child(addie)
	places["addie"] = addie
	truck = Truck.new()                               # the real one, parked at the end of the line
	add_child(truck)
	truck.position = Vector3(372.0, 0.0, City.LINE_Z - 8.0)
	truck.rotation.y = -1.9
	dial.add_fade(truck, M23Kit.MARS)
	_place()

## Whoever it is, on these stations and no others.
func _belongs(k: String, stations: int) -> void:
	var b: Node3D = crew[k]
	_here[k] = stations
	dial.fades = dial.fades.filter(func(f): return f[0] != b)
	if stations == M23Kit.ALL:
		b.visible = true
	else:
		dial.add_fade(b, stations)

## Where everybody is, by how far the night's got.
func _place() -> void:
	var n: CrewBody = crew.nibs
	var k: CrewBody = crew.kepler
	var a: CrewBody = crew.ares
	var z: CrewBody = crew.zebra
	var r: CrewBody = crew.reg
	if stage < TRAIN:
		z.position = Vector3(0, 0.28, City.GATE_Z + 1.9) if stage < RUN else Vector3(-2.9, 0.02, City.GATE_Z + 1.4)
		z.rotation.y = PI
		z.play("Idle")
		_belongs("zebra", M23Kit.THEN)
		r.perch(City.FIRE + Vector3(0.1, 0.41, -1.6), PI)
		_belongs("reg", M23Kit.AFTER)
	else:
		_home(z)
		_home(r)
	if stage <= NEWSSTAND:
		n.position = City.NEWSSTAND + Vector3(-0.05, 1.18, -0.55)      # stood on the papers, selling them
		n.rotation.y = PI * 0.5
		n.play("Idle")
		_belongs("nibs", M23Kit.THEN)
	else:
		_home(n)
	if stage <= EXCHANGE:
		k.position = City.HOIST + Vector3(0, City.DECK.y + 0.12, 0)      # in the builders' cage, at the top, looking at the sky
		k.rotation.y = -PI * 0.5
		k.play("Idle")
		look.cage.position.y = City.DECK.y
		_belongs("kepler", M23Kit.THEN)
	else:
		_home(k)
		look.cage.position.y = 0.06
	if stage <= PLAZA:
		a.position = City.BANDSTAND + Vector3(-1.2, 0.94, -0.4)
		a.rotation.y = PI * 0.5
		a.play("Idle_Talking")
		_belongs("ares", M23Kit.THEN)
	else:
		_home(a)
	# Addie, on a bench at the avenue side, and the box beside her
	if stage <= TOWER:
		addie.position = City.TOWER + City.SEAT + Vector3(0.05, 0.0, 0.31)
		addie.rotation.y = PI
		addie.play("Sitting_Idle", 0.0)
	else:
		addie.visible = false
	look.open_exchange(stage > EXCHANGE)
	look.open_tower(stage >= TOWER)
	look.open_street(stage >= RUN)

func _home(b: CrewBody) -> void:
	b.position = PLATFORM[b.who]
	b.rotation.y = PI + 0.3 * (b.get_index() % 3 - 1)
	b.play("Idle")
	_belongs(b.who, M23Kit.ALL)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if String(l.who) == "addie":
		addie.say(id)
	elif crew.has(String(l.who)):
		crew[String(l.who)].say(id)

## The ones who walk: Wardens in 1923, the first crew's suits on Mars, a hat on the ground in Ashfall.
func _spawn() -> void:
	var count := 2 if Game.settings.difficulty == 0 else 3
	for i in count:
		var h := Host.new()
		h.id = ["okafor", "hale", "marsh"][i]
		h.level = self
		h.pace = [0.76, 0.84, 0.92][Game.settings.difficulty]
		h.hears = 30.0                       # a town's full of things that aren't voices
		add_child(h)
		h.body = M23Double.make(dial, i)
		h.add_child(h.body)
		hosts.append(h)

func _posts() -> void:
	for i in hosts.size():
		var q: Array = POSTS[stage][i]
		var h := hosts[i]
		h.position = Vector3(q[0], 0.0, q[1])
		h.zone = Rect2(-26.0, City.GATE_Z + 1.2, 52.0, 61.0) if q[1] > City.GATE_Z else Rect2(-6.6, City.STATION_Z - 18.0, 13.2, City.GATE_Z - 1.2 - City.STATION_Z + 18.0)
		h._was = null
		h.walking = false
		h.reset_physics_interpolation()
	_rule()

## What makes them walk, on this station.
func _rule() -> void:
	for h in hosts:
		h.awake = dial.at != AFTER
		h._solid.collision_layer = 4 if h.awake else 0

## Where things stand when you arrive, or arrive again.
func _checkpoint() -> void:
	var s: Array = STARTS[stage]
	dial.jump(s[2])
	player.position = s[0]
	player.velocity = Vector3.ZERO
	player.face(s[1], 0.04)
	player.fall_cap = 99.0
	rad = 0.0
	landing = 0
	tolls = 0
	_toll = 1.0
	air = 9.0
	show = 1.5
	look.set_dusk([0.10, 0.10, 0.12, 0.14, 0.18, 0.24, 0.62, 0.78][stage])
	look.set_time(11.75 if stage < RUN else 11.9)
	_posts()
	_sync()

func _things() -> void:
	cop = Thing.put(self, Vector3(0, 1.3, City.GATE_Z + 1.9), "Talk to the policeman", _halt, 2.8)
	camp = Thing.put(self, City.FIRE + Vector3(0.1, 0.9, -1.3), "Sit with Reg", _reg, 3.0)
	stand = Thing.put(self, City.NEWSSTAND + Vector3(-1.1, 1.2, 0.0), "Buy a paper", _nibs, 2.8)
	board = Thing.put(self, City.BOARD + Vector3(0.5, 1.2, 0.0), "Pick up the headset", _call_up, 2.6)
	thumbs = Thing.put(self, City.BANDSTAND + Vector3(-4.6, 1.2, 0.0), "Give Ares a thumbs up", _thumbs, 3.0)
	seat = Thing.put(self, City.TOWER + City.SEAT + Vector3(0.5, 0.75, 0.2), "Sit down", _sit_down, 3.2)
	cab = Thing.put(self, look.train.position + Vector3(-15.5 - 6.6, 1.7, 1.7), "Climb aboard", _board, 3.4)
	for j in SWITCHES.size():
		boxes.append(Thing.put(self, look.horn_boxes[SWITCHES[j]], "Pull the horn's switch", _switch.bind(j), 2.2))
	for i in 3:
		var c := Thing.put(self, look.cards[i], "Read the card", _card.bind(i), 2.4 if i < 2 else 1.5)
		cards.append(c)
		var mark := Label3D.new()
		mark.text = "WMRD"
		mark.font = look.font
		mark.font_size = 48
		mark.pixel_size = 0.0022
		mark.modulate = Color(0.95, 0.88, 0.7)
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		c.add_child(mark)
		mark.position = Vector3(0, 0.16, 0)
		var leaf := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.24, 0.012, 0.16)
		leaf.mesh = pm
		leaf.material_override = M23Hats._mat(Color(0.93, 0.89, 0.76), 0.8)
		c.add_child(leaf)
		leaf.rotation = Vector3(0.06, 0.5 + i, 0.05)
	snags = [Vector3(City.TOWER.x, City.TOWER.z, 3.6), Vector3(City.BANDSTAND.x, City.BANDSTAND.z, 4.7), Vector3(City.NEWSSTAND.x + 0.4, City.NEWSSTAND.z, 1.7),
		Vector3(0, -63.0, 1.7), Vector3(0, -58.0, 1.7), Vector3(0, -53.0, 1.7), Vector3(-11.0, 11.4, 1.5), Vector3(0, City.GATE_Z + 1.9, 0.9)]

## What can be used, here and now, on this station.
func _sync() -> void:
	var w := mode == "walk"
	cop.on = w and dial.at == THEN and stage == GATE and not "cop" in run.met
	camp.on = w and dial.at == AFTER and not "reg" in run.met and stage in [GATE, NEWSSTAND]
	stand.on = w and dial.at == THEN and stage == NEWSSTAND
	board.on = w and stage == EXCHANGE
	thumbs.on = w and dial.at == THEN and stage == PLAZA and run.cut.size() == 3
	seat.on = w and stage == TOWER
	cab.on = w and stage in [RUN, TRAIN]
	for j in boxes.size():
		boxes[j].on = w and stage == PLAZA and not j in run.cut
	for i in cards.size():
		cards[i].on = w and i == dial.at and not i in run.cards
		cards[i].visible = i == dial.at and not i in run.cards
	_refresh = 0.0

# ---- how it sounds ------------------------------------------------------------------------------------------------------

func _loop(path: String, db: float, bus := "Air", at := 0.0) -> AudioStreamPlayer:
	var s := (load(path) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	s.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = bus
	p.volume_db = db
	add_child(p)
	p.play(at)
	return p

## 1923 has a crowd a long way off and a rag out of every horn in town at once, a little behind each other; Ashfall's got
## the wind and Reg's tin radio; and Mars is Mars.
func _sounds() -> void:
	if Game.testing:
		return
	_airs2 = {THEN: _loop("res://audio/murmur.ogg", -60.0), AFTER: _loop("res://audio/air_high.ogg", -60.0), MARS: _loop("res://audio/air_mars.ogg", -60.0)}
	var s := (load("res://audio/m23/%s.ogg" % ("maple_leaf_rag" if stage < EXCHANGE else "alexanders_ragtime_band")) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	s.loop = true
	for i in look.horn_tops.size():
		var p := AudioStreamPlayer3D.new()
		p.stream = s
		p.bus = "Ship"
		p.unit_size = 6.0
		p.max_distance = 40.0
		p.volume_db = -60.0
		add_child(p)
		p.global_position = look.horn_tops[i]
		p.play(i * 0.035)
		_records.append(p)
	_waltz = AudioStreamPlayer3D.new()
	var w := (load("res://audio/m23/halcyon_waltz.ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	w.loop = true
	_waltz.stream = w
	_waltz.bus = "Room"
	_waltz.unit_size = 5.0
	_waltz.max_distance = 26.0
	_waltz.volume_db = -14.0
	add_child(_waltz)
	_waltz.position = City.TOWER + City.SEAT + Vector3(0.8, 0.5, 0.0)

func _mix(secs := 0.9) -> void:
	for k: int in _airs2:
		create_tween().tween_property(_airs2[k], "volume_db", [-27.0, -11.0, -12.0][k] if k == dial.at else -60.0, secs)
	for i in _records.size():
		var off: bool = SWITCHES.has(i) and SWITCHES.find(i) in run.cut
		var up := -60.0 if dial.at != THEN or off or mode == "film" else (-22.0 if Radio.busy() else -9.0)
		create_tween().tween_property(_records[i], "volume_db", up, secs)

func _tune_to(path: String, db: float, secs := 2.0) -> void:
	if Game.testing:
		return
	if _music:
		var old := _music
		_music = null
		var t := create_tween()
		t.tween_property(old, "volume_db", -60.0, secs)
		t.tween_callback(old.queue_free)
	if path != "":
		_music = _loop(path, -50.0, "Music" if AudioServer.get_bus_index("Music") >= 0 else "Suit")
		create_tween().tween_property(_music, "volume_db", db, secs).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

# ---- the dial -------------------------------------------------------------------------------------------------------------

func _turning(to: int, _from: Vector3) -> void:
	Sfx.ui("static", -9.0, randf_range(0.9, 1.1))
	Sfx.ui("switch", -8.0, 0.8)
	Controls.buzz(40, 0.5)
	for i in look.horn_lamps.size():
		look.horn_on(i, false)
	_rule()
	_mix()
	_sync()
	air = minf(air, 6.0) if to != THEN else 5.0
	player.surface = ["rock", "dust", "dust"][to]
	if mode in ["walk", "tune"]:
		hud.tell(M23Dial.NAMES[to], 1.8)
	_geiger = 0.3

func _turned(_to: int) -> void:
	_rule()
	if hud:
		hud.claims = {"AIR": "NOMINAL", "SUIT": "NOMINAL", "AWAKE": "NO"}
	_mix(0.3)

## Your hand on the dial. It won't turn if it'd put you inside something.
func tune(to: int) -> void:
	if not tuner or mode != "walk" or over or dial.sweeping() or to == dial.at:
		return
	if not dial.clear(to, player.global_position):
		Sfx.ui("feedback", -14.0, 1.4)
		hud.tell("Something's standing where you are, on %s. Step aside and try again." % M23Dial.SHORT[to].capitalize(), 3)
		if once("standing") and not Radio.busy():
			Voice.speak("xo204")
		return
	silence()
	if dial.turn(to):
		_on_tuned(to)

func _on_tuned(to: int) -> void:
	match stage:
		TOWER:
			if to == MARS and landing == 1 and once("lift"):
				_aside("xo151")
			elif to == AFTER and landing == 2 and once("wreck"):
				_aside("xo152")

func _aside(id: String, after := 0.7) -> void:
	await wait(after)
	if not over and mode == "walk":
		Voice.speak(id)

# ---- the dream comes in ----------------------------------------------------------------------------------------------

func _cold_open() -> void:
	mode = "film"
	player.free = false
	hud.playing = false
	Game.set_meta("no_hosts", true)
	if not run.opened:
		await Game.fade(1, 0.01)
		var hum := Sfx.loop("air_capsule", self, -14.0, "Air")
		await wait(1.0)
		for id in ["xo01", "xo02", "xo03"]:
			await Voice.speak(id)
			await wait(0.4)
		Sfx.ui("static", -12)
		var song: AudioStreamPlayer
		if not Game.testing:
			song = _loop("res://audio/m23/maple_leaf_rag.ogg", -14.0, "Radio", 31.0)
		await wait(2.4)
		for id in ["xo04", "xo05", "xo06", "xo07", "xo08"]:
			await Voice.speak(id, null, "Radio" if Voice.lines[id].who == "wmrd" else "")
			await wait(0.35)
		if song:
			create_tween().tween_property(song, "volume_db", -60.0, 2.0)
		if hum:
			create_tween().tween_property(hum, "volume_db", -60.0, 2.0)
		await wait(2.0)
		if song:
			song.queue_free()
		run.opened = true
		Game.save()
		await hud.chapter_title("meridian", 3.6)
	Game.fade(0, 1.6)
	mode = "tune"
	_mix(2.0)
	await wait(1.2)
	await Voice.speak("xo09")
	await wait(0.3)
	player.watch(City.TOWER + Vector3(0, 15.6, 2.0), 1.6)
	await Voice.speak("xo10")
	player.let_go()
	player.free = true
	hud.playing = true
	_arrive()

## Founders Day. And then a word from Mars; and then what's left of it; and then the dial's his.
func _arrive() -> void:
	mode = "tune"
	_sync()
	hud.tell("Walk up Founders Avenue.", 5)
	await _on_horn(_nearest_horn(player.global_position, 6.0), "xo11")
	await wait(0.5)
	await Voice.speak("xo12")
	var t := 0.0
	while t < 7.0 and player.position.z > 27.0:
		await wait(0.25)
		t += 0.25
	if over: return
	await _on_horn(_nearest_horn(player.global_position, 4.0), "xo100")
	dial.turn(MARS, null, true)
	await wait(1.7)
	await Voice.speak("xo101")
	if over: return
	# somebody calls, and he isn't the only one who hears it
	hosts[0].position = _ahead(11.0)
	hosts[0].reset_physics_interpolation()
	Game.remove_meta("no_hosts")
	hud.tell("The suits walk to whatever's in your headset. CUT MIC, and they stop.", 9)
	var mine := _talk
	await say("xo40", {"at": player})
	if mine == _talk and not over:
		await say("xo41", {"at": player})
	Game.set_meta("no_hosts", true)
	await wait(0.6)
	await Voice.speak("xo103")
	await wait(0.4)
	if over: return
	dial.turn(AFTER, null, true)
	await wait(1.6)
	await Voice.speak("xo90", null, "Radio")
	if over: return
	await Voice.speak("xo105")
	await wait(0.3)
	hud.tell("Nobody walks in Ashfall. But the counter's clicking, and it doesn't click for long.", 6)
	await Voice.speak("xo92", null, "Radio")
	await wait(0.5)
	if over: return
	dial.turn(THEN, null, true)
	await wait(1.5)
	await Voice.speak("xo107")
	tuner = true
	rad = 0.0
	Game.remove_meta("no_hosts")
	_next_stage()
	hud.tell("TUNE turns the dial: 1923, Ashfall, Mars. What's shut on one is open on another. RADIO picks a station by name.", 9)

func _ahead(d: float) -> Vector3:
	var f := -player.global_basis.z
	var p := player.position + Vector3(f.x, 0, f.z).normalized() * d
	return Vector3(clampf(p.x, -4.0, 4.0), 0, clampf(p.z, -6.0, City.SOUTH - 4.0))

func _next_stage() -> void:
	stage += 1
	run.stage = stage
	Game.save()
	mode = "walk"
	air = 9.0
	_sync()

## Something said between two people, with the town held still for it.
func _scene(at: Vector3, lines: Array, gap := 0.32) -> bool:
	mode = "talk"
	_sync()
	silence()
	_mix()
	Game.set_meta("no_hosts", true)
	player.free = false
	player.watch(at, 0.6)
	await talk(lines, gap)
	return not over

func _resume() -> void:
	player.let_go()
	player.free = true
	Game.remove_meta("no_hosts")
	if mode == "talk":
		mode = "walk"
	_sync()

# ---- the horns, the headset and the tin radio --------------------------------------------------------------------------

func _nearest_horn(from: Vector3, at_least := 0.0) -> int:
	var best := 0
	var bd := INF
	for i in City.HORNS.size():
		if i in SWITCHES and SWITCHES.find(i) in run.cut:
			continue
		var d := from.distance_to(look.horn_tops[i])
		if d >= at_least and d < bd:
			bd = d
			best = i
	return best

func _on_horn(i: int, id: String) -> void:
	look.horn_on(i, true)
	_mix(0.4)
	await Radio.say(id, look.horn_tops[i], {"world": true, "bus": "Ship", "tape": false})
	look.horn_on(i, false)
	_mix(0.6)

func _next_of(k: int, list: Array) -> String:
	_talks[k] += 1
	return list[(int(_talks[k]) - 1) % list.size()]

## Whatever's on, on this station.
func _programme(id := "") -> void:
	match dial.at:
		THEN:
			_on_horn(_nearest_horn(player.global_position, 8.0), id if id != "" else _next_of(THEN, PROGRAMME))
		MARS:
			say(id if id != "" else _next_of(MARS, CHATTER), {"at": player})
		AFTER:
			Voice.speak(id if id != "" else _next_of(AFTER, FREE_RADIO), null, "Radio")

# ---- the hoarding, and Zebra in front of it --------------------------------------------------------------------------------

func _halt() -> void:
	if mode != "walk":
		return
	run.met.append("cop")
	crew.zebra.gaze = player.cam
	if not await _scene(crew.zebra.global_position + Vector3.UP * 1.25, ["xo110", "xo111", "xo112", "xo113", "xo114"]):
		return
	Game.save()
	_resume()
	await Voice.speak("xo115")
	if not over and mode == "walk" and dial.at == THEN:
		hud.tell("The hoarding's been down for years, in Ashfall. TUNE.", 7)

## A vulture, by a fire, in what's left of the street. He's having a nice time.
func _reg() -> void:
	if mode != "walk":
		return
	run.met.append("reg")
	var r: CrewBody = crew.reg
	r.gaze = player.cam
	rad = 0.0
	if not await _scene(r.global_position + Vector3.UP * 1.0, ["xo120", "xo121", "xo122", "xo123", "xo124", "xo125", "xo126"]):
		return
	run.minty = true
	Sfx.ui("coffee", -8.0)
	await talk(["xo127", "xo128"], 0.32)
	if over:
		return
	_resume()
	if stage == GATE:
		_next_stage()
	else:
		Game.save()
	hud.tell("You can stay a minute at a time in Ashfall now. Nibs is up the avenue, in 1923.", 6)

# ---- the newsstand ------------------------------------------------------------------------------------------------------

func _nibs() -> void:
	if mode != "walk" or stage != NEWSSTAND:
		return
	var n: CrewBody = crew.nibs
	n.gaze = player.cam
	if not await _scene(n.global_position + Vector3.UP * 0.55, ["xo14", "xo15", "xo16", "xo17", "xo18", "xo130", "xo19", "xo20"], 0.28):
		return
	await Game.fade(1, 0.5)
	_home(n)
	_next_stage()
	Game.fade(0, 0.7)
	_resume()
	hud.tell("Nibs has gone to wait at the station. The Exchange's door is bolted, in 1923.", 6)

# ---- the Exchange: put the call through -------------------------------------------------------------------------------

func _call_up() -> void:
	if mode != "walk" or stage != EXCHANGE:
		return
	if dial.at != THEN:
		if dial.at == AFTER:
			Voice.speak("xo132")
			hud.tell("It needs the electric on. 1923 had plenty.", 5)
		else:
			Voice.speak("xo133")
			hud.tell("Full of sand. It rang in 1923.", 5)
		return
	mode = "talk"
	_sync()
	silence()
	_mix()
	player.free = false
	player.watch(City.BOARD + Vector3(-0.5, 1.8, 0), 0.6)
	Game.set_meta("no_hosts", true)
	var lines := ["xo21", "xo22", "xo23", "xo24", "xo25", "xo26"] if once("operator") else ["xo21"]
	for id: String in lines:
		if over: return
		if Voice.lines[id].who == "operator":
			await Radio.say(id, City.BOARD + Vector3(0, 1.4, 0), {"world": true, "bus": "Radio", "tape": false})
		else:
			if id == "xo24":
				player.watch(City.HOIST + Vector3(0, 4.6, 0), 0.8)
			await say(id, {"at": City.HOIST + Vector3(0, 5.0, 0)} if Voice.lines[id].who == "kepler" else {})
		await wait(0.3)
	if over:
		return
	player.watch(City.BOARD + Vector3(-0.5, 1.8, 0), 0.5)
	await _play_call()

## WMRD says its letters, a horn at a time, in this trip's order. The jacks light as they're said.
func _play_call() -> void:
	mode = "listen"
	entered = 0
	hud.choices = []
	hud.tell("Listen. The horns spell it out.", 2.4)
	await wait(0.8)
	var shown := ""
	for c: String in run.order:
		var j := LETTERS.find(c)
		var h: int = [2, 3, 1, 0][int(run.order.find(c)) % 4]
		look.horn_on(h, true)
		look.jacks[j].modulate = Game.ORANGE
		shown += c + "   "
		hud.tell("WMRD    /    " + shown, 1.2)
		Sfx.at("m23/tram_bell", look.horn_tops[h], -8, 0.8 + j * 0.08)
		Sfx.ui("ping", -8, 0.7 + j * 0.12)
		Controls.buzz(20, 0.3)
		await wait(0.75)
		look.horn_on(h, false)
		look.jacks[j].modulate = Color(0.95, 0.86, 0.6)
		await wait(0.2)
	mode = "enter"
	_prompt()

func _prompt() -> void:
	if mode == "enter":
		var clue := ("   /   " + "  ".join(PackedStringArray(run.order))) if Game.settings.difficulty == 0 or int(run.faults) >= 2 and bool(Game.settings.help) else ""
		hud.tell("Jack %d of 4%s.   ? hears it again. HANG UP steps back." % [entered + 1, clue], 60)
	elif mode == "choose":
		hud.tell("It's nearly midnight. WMRD wants a request.", 60)
	hud.choose(radio_choices().map(func(c): return c[0]))

func _plug(c: String) -> void:
	if mode != "enter":
		return
	if c != String(run.order[entered]):
		run.faults = int(run.faults) + 1
		Game.save()
		Sfx.ui("breaker", -6, 0.7)
		hud.choices = []
		mode = "talk"
		_resume()
		hud.tell("Wrong jack. Pick the headset up again when she's finished.", 5)
		await Radio.say("xo28", City.BOARD + Vector3(0, 1.4, 0), {"world": true, "bus": "Radio", "tape": false})
		return
	Sfx.ui("switch", -5)
	entered += 1
	if entered < 4:
		_prompt()
		return
	hud.choices = []
	hud.note_t = 0
	_lower()

func _lower() -> void:
	mode = "talk"
	Game.set_meta("no_hosts", true)
	await Radio.say("xo27", City.BOARD + Vector3(0, 1.4, 0), {"world": true, "bus": "Radio", "tape": false})
	var k: CrewBody = crew.kepler
	Sfx.at("creak", City.HOIST + Vector3(0, 4, 0), -4, 0.7)
	player.watch(City.HOIST + Vector3(0, 4.0, 0), 0.8)
	var t := create_tween().set_parallel()
	t.tween_property(look.cage, "position:y", 0.06, 6.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(k, "position:y", 0.06 + 0.12, 6.0).set_trans(Tween.TRANS_SINE)
	say("xo29")
	await t.finished
	if over:
		return
	player.watch(k.global_position + Vector3.UP * 1.8, 0.5)
	k.gaze = player.cam
	await wait(0.2)
	await talk(["xo131", "xo30"], 0.3)
	if over:
		return
	if int(run.faults) == 0:
		Patches.give("number_please")
	await Game.fade(1, 0.5)
	_home(k)
	look.open_exchange(true)
	Sfx.at("door", Vector3(-8.0, 1.4, City.DOOR_Z), -4)
	_next_stage()
	Game.fade(0, 0.7)
	_resume()
	hud.tell("The door's open, in 1923. Ares is on every horn round the plaza.", 6)

func _hang_up() -> void:
	mode = "talk"
	hud.choices = []
	hud.note_t = 0
	_resume()

# ---- the plaza: get the show off the air -------------------------------------------------------------------------------

## Ares, on the bandstand, coming out of the three horns round the plaza, one line at a time.
func _show_line() -> void:
	var live: Array = SWITCHES.filter(func(i): return not SWITCHES.find(i) in run.cut)
	if live.is_empty():
		return
	var id: String = SHOW[_show_i % SHOW.size()]
	_show_i += 1
	var i: int = live[_show_i % live.size()]
	_on_horn(i, id)

## Three switches, and not one of them works where you're standing when you get to it. A padlock that's rusted through in
## Ashfall; a motor that wants 1923's electric; and one on the bandstand's roof, that's a dune and a jump away on Mars.
func _switch(j: int) -> void:
	if mode != "walk" or stage != PLAZA or j in run.cut:
		return
	if j == 0 and dial.at != AFTER:
		Sfx.at("rattle", boxes[j].global_position, -10, 1.6)
		hud.tell("Padlocked, in %s." % ("1923" if dial.at == THEN else "good Martian brass"), 4)
		if once("padlock"):
			Voice.speak("xo141")
		return
	if j == 1 and dial.at != THEN:
		Sfx.at("click", boxes[j].global_position, -6, 0.7)
		hud.tell("Nothing. It's a motor switch, and there's no electric." if dial.at == AFTER else "It's under a sand dune.", 4)
		if once("electric"):
			Voice.speak("xo142")
		return
	run.cut.append(j)
	Game.save()
	var i: int = SWITCHES[j]
	Sfx.at("breaker", look.horn_boxes[i], -3)
	Sfx.at("cutoff", look.horn_tops[i], -6)
	look.horn_on(i, false)
	_mix()
	_sync()
	hud.tell("Horn %d of 3 off the air." % run.cut.size() + ("   He can only hear you now. Go and see him, in 1923." if run.cut.size() == 3 else ""), 5)
	if run.cut.size() == 1 and once("show_aside"):
		_aside("xo34")
	elif not 2 in run.cut and once("roof"):
		_aside("xo143")

func _thumbs() -> void:
	if mode != "walk" or stage != PLAZA or run.cut.size() < 3:
		return
	var a: CrewBody = crew.ares
	a.gaze = player.cam
	Sfx.ui("tick", -6)
	hud.tell("Thumbs up.", 2)
	if not await _scene(a.global_position + Vector3.UP * 1.7, ["xo35", "xo36", "xo37", "xo38", "xo144", "xo145", "xo39"], 0.33):
		return
	await Game.fade(1, 0.5)
	_home(a)
	look.open_tower(true)
	_next_stage()
	Game.fade(0, 0.7)
	_resume()
	hud.tell("The gate's open at the foot of the clock tower.", 5)

func _card(i: int) -> void:
	if mode != "walk" or i in run.cards:
		return
	run.cards.append(i)
	Game.save()
	Sfx.ui("paper", -4)
	hud.tell(CARDS[i] + ("   (%d of 3)" % run.cards.size()), 9)
	if run.cards.size() == 3:
		Patches.give("request_line")
	_sync()

# ---- up the clock: stairs that are only there in 1923, stones that only float on Mars, and what Ashfall hasn't dropped ------

func _climbing(_dt: float) -> void:
	var p := player.position
	var up := p.y
	# the sun goes down as you go up
	if landing < 3:
		look.set_dusk(lerpf(0.24, 0.55, clampf(up / City.TOP, 0.0, 1.0))) if absf(look.dusk - lerpf(0.24, 0.55, clampf(up / City.TOP, 0.0, 1.0))) > 0.012 and not dial.busy() else null
	if player.is_on_floor() and landing < 3 and up > float(LANDINGS[landing + 1]) - 0.25 and up < float(LANDINGS[landing + 1]) + 0.6:
		landing += 1
		Sfx.ui("ping", -10, 0.8 + landing * 0.1)
		hud.tell(["", "Nothing but air above, in 1923. Try another station.", "Three stations, one flight each. Look before you turn the dial.", "The top."][landing], 5)
		if landing == 2 and once("noted"):
			_programme_when_quiet("xo154")
	if landing > 0 and landing < 3 and up < float(LANDINGS[landing]) - 2.6:
		_fell()
	elif landing == 3 and up < City.TOP - 3.0 and stage == TOWER:
		landing = 2
		_fell()
	if landing == 0 and once("stairs") and dial.at == THEN:
		_aside("xo150", 1.2)

func _programme_when_quiet(id: String) -> void:
	while Radio.busy() and not over:
		await wait(0.3)
	if not over and stage == TOWER and mode == "walk":
		_on_horn(4 if not 0 in run.cut else 2, id)

## Nobody lands, in a dream. It goes dark and you're back on the last thing that held.
func _fell() -> void:
	if mode != "walk":
		return
	mode = "rescue"
	run.falls = int(run.falls) + 1
	Game.save()
	silence()
	player.free = false
	await Game.fade(1, 0.28)
	var at := City.corner(0, 2.95 if landing == 1 else 3.3) + Vector3.UP * (float(LANDINGS[landing]) + 0.05)
	player.position = at
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.face(-PI * 0.5, 0.05)
	rad = 0.0
	await wait(0.3)
	mode = "walk"
	player.free = true
	_sync()
	Game.fade(0, 0.6)
	if once("landed"):
		_aside("xo153", 0.4)

# ---- Addie, at the top -----------------------------------------------------------------------------------------------------

func _sit_down() -> void:
	if mode != "walk" or stage != TOWER:
		return
	var face := addie.global_position + Vector3.UP * 0.72
	addie.gaze = player.cam
	addie.play("Sitting_Talking")
	mode = "talk"
	silence()
	player.free = false
	Game.set_meta("no_hosts", true)
	player.duck = 0.25
	if dial.at != THEN:
		dial.turn(THEN, null, true)
	addie.mood = {"sad": 0.6, "inner": 0.4}
	if not await _scene(face, ["xo160", "xo161", "xo162"], 0.4):
		return
	addie.mood = {}
	await talk(["xo163", "xo164", "xo165", "xo166", "xo167"], 0.45)
	if over: return
	addie.mood = {"smile": 0.3}
	await talk(["xo168", "xo169", "xo170"], 0.5)
	if over: return
	addie.play("Sitting_Idle")
	Sfx.at("latch", addie.global_position + Vector3(0, 0.3, 0.3), -8, 1.3)
	if _waltz:
		_waltz.play()
	_mix(3.0)
	for p in _records:
		create_tween().tween_property(p, "volume_db", -60.0, 3.0)
	await wait(1.5)
	await say("xo171")
	player.watch(City.TOWER + Vector3(8.0, City.TOP + 0.4, -40.0), 3.0)
	create_tween().tween_property(addie, "sleepy", 1.0, 5.0)
	addie.gaze = null
	create_tween().tween_method(look.set_dusk, look.dusk, 0.62, 6.0)
	await wait(4.2)
	player.watch(face, 2.0)
	await wait(2.6)
	# a minute. The first one in a long time
	Sfx.at("clunk", City.TOWER + Vector3(0, City.TOP - 2.0, 0), 0, 0.6)
	create_tween().tween_method(look.set_time, 11.75, 11.7667, 0.4)
	await wait(1.0)
	await _on_horn(4, "xo172")
	if over: return
	_strike()
	await wait(1.4)
	await Voice.speak("xo173")
	player.duck = 0.0
	tolls = 1
	run.falls = int(run.falls)
	addie.visible = false if Game.testing else addie.visible
	_next_stage()
	crew.zebra.position = Vector3(-2.9, 0.02, City.GATE_Z + 1.4)
	look.open_street(true)
	_posts()
	_toll = 7.0
	player.fall_cap = 4.0
	_resume()
	_tune_to("res://audio/music_go.ogg", -13.0)
	hud.tell("The clock's running, and the train goes at midnight. Jump. It's quicker.", 7)

# ---- twelve strikes, and a run for it ----------------------------------------------------------------------------------------

func _strike() -> void:
	Sfx.at("m23/noon", City.TOWER + Vector3(0, City.TOP + 1.5, 0), 4.0, 1.0, 40.0)
	if not Game.settings.reduced_flash:
		player.shake = maxf(player.shake, 0.35)
	Controls.buzz(90, 0.7)

func _running(dt: float) -> void:
	if player.position.y > 1.6 and player.position.z > -9.0:
		player.fall_cap = 4.0
		if not player.is_on_floor() and player.position.y > 6.0 and player.position.y < City.TOP - 1.0 and once("falling"):
			Voice.speak("xo175")
	elif player.is_on_floor():
		player.fall_cap = 99.0
	_toll -= dt
	if _toll > 0.0 or player.position.y > 6.0 or dial.busy():
		return
	if tolls < 13:
		tolls += 1
		_toll = [0.0, 7.6, 7.2, 6.8][clampi(1 + int(tolls / 5.0), 1, 3)]
		_strike()
		look.set_time(lerpf(11.78, 11.99, tolls / 13.0))
		look.set_dusk(lerpf(0.62, 0.78, tolls / 13.0))
		var to := _next_station()
		if to != dial.at:
			silence()
			dial.turn(to, _behind())
		if tolls <= 12:
			hud.tell("%s." % ["", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve"][tolls] + "    " + M23Dial.SHORT[dial.at], 2.0)
		_commentary()

## Each stroke throws the dial. It's never to somewhere there's a wall in the way of you.
func _next_station() -> int:
	var z := player.position.z
	var list := [(dial.at + 1) % 3, (dial.at + 2) % 3]
	if z > City.GATE_Z - 1.0 and z < City.GATE_Z + 9.0:
		list = [THEN if dial.at == AFTER else AFTER]          # the street's full of rock, on Mars
	for s: int in list:
		if dial.clear(s, player.global_position):
			return s
	return dial.at

func _behind() -> Vector3:
	var d := City.TOWER + Vector3(0, 2.0, 0) - player.global_position
	return player.global_position + d.limit_length(18.0)

func _commentary() -> void:
	match tolls:
		3: _say_of("xo180", "xo185", "xo200")
		5: _say_of("xo181", "xo185", "xo201")
		7: _say_of("xo182", "xo185", "xo202")
		10: _say_of("xo183", "xo185", "xo203")
		13: _say_of("xo184", "xo185", "xo201")

func _say_of(then: String, later: String, mars: String) -> void:
	var id: String = [then, later, mars][dial.at]
	if dial.at == AFTER and not once("dj_run"):
		return
	_programme(id)

# ---- the Harbor Line ---------------------------------------------------------------------------------------------------

func _board() -> void:
	if mode != "walk" or not stage in [RUN, TRAIN]:
		return
	if stage == RUN:
		_next_stage()
	mode = "talk"
	_sync()
	silence()
	rad = 0.0
	Game.set_meta("no_hosts", true)
	player.free = false
	player.fall_cap = 99.0
	player.watch(crew.nibs.global_position + Vector3.UP * 0.5, 0.6)
	crew.nibs.gaze = player.cam
	await say("xo187")
	player.watch(crew.gary.global_position + Vector3.UP * 1.4, 0.9)
	crew.gary.gaze = player.cam
	await talk(["xo174", "xo43", "xo44"], 0.4)
	if over:
		return
	await Game.fade(1, 0.5)
	_aboard()
	Game.fade(0, 0.9)
	_ride()

## Everybody in the coach. It's seats, brass racks and a door at the back you can stand in.
func _aboard() -> void:
	if dial.at != THEN:
		dial.jump(THEN)
	var cx := -15.5
	var places_ := {"zebra": [Vector3(cx - 4.4, 1.5, 0.82), -PI * 0.5], "reg": [Vector3(cx - 2.6, 1.5, 0.82), PI * 0.5], "nibs": [Vector3(cx - 1.0, 1.5, -0.82), -PI * 0.5], "ares": [Vector3(cx + 2.4, 1.5, -0.82), -PI * 0.5]}
	for k: String in ["nibs", "kepler", "ares", "zebra", "reg"]:
		var b: CrewBody = crew[k]
		b.gaze = null
		if b.get_parent() != look.train:
			b.reparent(look.train)
		_belongs(k, M23Kit.ALL)
		if k == "kepler":                          # she won't fit in a seat
			b.position = Vector3(cx + 5.1, 1.12, 0.75)
			b.rotation.y = PI
			b.play("Idle")
		else:
			b.fit_seat(places_[k][0], places_[k][1], 0.25, 0.42)          # the cushion's front lip, and how far it is to the floor
	addie.reparent(look.train)
	addie.position = Vector3(cx + 3.9, 1.07, -0.82)
	addie.rotation.y = PI * 0.5
	addie.play("Sitting_Idle", 0.0)
	addie.visible = true
	addie.sleepy = 1.0
	addie.gaze = null
	look.train.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	look.open_line()
	_from_x = look.train.position.x
	player.position = look.train.position + Vector3(cx + 0.6, 1.14, 0.0)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.let_go()
	player.face(0.25, 0.0)
	player.surface = "wood"
	_bound = true

func _ride() -> void:
	mode = "ride"
	_tune_to("", 0.0)
	for h in hosts:
		h.awake = false
	if _waltz:
		_waltz.reparent(look.train)
		_waltz.position = addie.position + Vector3(0, 0.6, 0)
		_waltz.volume_db = -11.0
		if not _waltz.playing:
			_waltz.play()
	for p in _records:
		create_tween().tween_property(p, "volume_db", -60.0, 6.0)
	Sfx.at("m23/whistle", look.train.position + Vector3(3.9, 4.0, 0), -2, 1.0, 14.0)
	await wait(1.4)
	_riding = true
	player.free = true
	Sfx.loop("m23/chuff", look.train, -7.0, "World")
	create_tween().tween_method(look.set_dusk, look.dusk, 0.9, 40.0)
	create_tween().tween_property(self, "_speed", 10.0, 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	hud.tell("You can walk about.", 4)
	await wait(4.0)
	await say("xo190")
	await wait(0.6)
	player.crowd = []
	await say("xo198")
	await _past(128.0)
	var sea: AudioStreamPlayer
	if not Game.testing:
		Sfx.ui("m23/gull1", -14, 1.0, "Air")
		sea = _loop("res://audio/m23/lap.ogg", -50.0)
		create_tween().tween_property(sea, "volume_db", -13.0, 2.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await say("xo191")
	await wait(1.6)
	await say("xo193")
	if sea:
		Sfx.ui("m23/gull2", -17, 1.0, "Air")
	await _past(196.0)
	if sea:
		var out := create_tween()
		out.tween_property(sea, "volume_db", -60.0, 0.8)
		out.tween_callback(sea.queue_free)
	dial.turn(AFTER, null, true)
	await wait(2.4)
	await say("xo192")
	await _past(276.0)
	dial.turn(MARS, null, true)
	await wait(1.5)
	_brake = 390.0
	while _speed > 0.02:
		await get_tree().physics_frame
	await wait(0.7)
	await say("xo197")
	await wait(0.5)
	create_tween().tween_method(look.set_time, 11.95, 11.985, 8.0)
	var horn := look.train.position + Vector3(-15.5, 5.0, 3.0)
	await Radio.say("xo45", horn, {"world": true, "bus": "Ship", "tape": false})
	await wait(0.4)
	await Radio.say("xo46", horn, {"world": true, "bus": "Ship", "tape": false})
	mode = "choose"
	_prompt()

func _past(x: float) -> void:
	while look.train.position.x < x and is_inside_tree():
		await get_tree().physics_frame

func _physics_process(dt: float) -> void:
	if not _riding:
		return
	if _brake < INF:
		var left := _brake - look.train.position.x
		_speed = minf(_speed, sqrt(maxf(0.0, left) * 2.0 * 1.6) + 0.01)
		if left < 0.05:
			_speed = 0.0
	var dx := _speed * dt
	look.train.position.x += dx
	player.position.x += dx
	# nobody gets left behind, whatever they've been leaning on
	var c := look.train.position + Vector3(-15.5, 0, 0)
	var p := player.position
	if _bound and (absf(p.x - c.x + 1.2) > 7.4 or absf(p.z - c.z) > 1.35 or p.y < 0.7 or p.y > 2.4):
		player.position = Vector3(clampf(p.x, c.x - 8.0, c.x + 5.5), 1.14, clampf(p.z, c.z - 0.3, c.z + 0.3))
		player.velocity = Vector3.ZERO

func _sign_off(how: String) -> void:
	if mode != "choose":
		return
	mode = "end"
	hud.choices = []
	hud.note_t = 0
	over = true
	var horn := look.train.position + Vector3(-15.5, 5.0, 3.0)
	var e: Array = ENDS[how]
	await say(e[1])
	await wait(0.3)
	create_tween().tween_method(look.set_time, 11.985, 12.0, 2.0)
	if how == "request":
		dial.turn(THEN, null, true)                     # it's still going, back there
	await Radio.say(e[2], horn, {"world": true, "bus": "Ship", "tape": false})
	if how == "goodnight":
		dial.turn(THEN, null, true)
		create_tween().tween_method(look.set_dusk, look.dusk, 1.0, 3.0)
		addie.sleepy = 0.75
		await wait(0.8)
		player.watch(addie.global_position + Vector3.UP * 0.75, 1.2)
		await wait(0.9)
		await say("xo194")
		addie.sleepy = 1.0
	elif how == "weather":
		for s: int in [THEN, AFTER, MARS]:
			dial.turn(s, null, true)
			await wait(1.9)
	await wait(2.5)
	book.erase("run")
	var ends: Array = book.get_or_add("ends", [])
	if not how in ends:
		ends.append(how)
	book.last = how
	book.cards = run.cards.size()
	book.best = minf(float(run.time), float(book.get("best", INF)))
	Game.save()
	Patches.give("dial")
	if ends.size() == 3:
		Patches.give("midnight")
	await Game.fade(1, 1.6)
	_riding = false
	# back in the rover, at four miles an hour
	if _waltz:
		_waltz.stop()
	for k: int in _airs2:
		_airs2[k].stop()
	var hum := Sfx.loop("air_capsule", self, -14.0, "Air")
	await wait(1.0)
	await Voice.speak("xo53")
	await wait(0.4)
	await Voice.speak("xo54")
	await wait(0.6)
	if how == "request" and not Game.testing:
		_loop("res://audio/m23/jeanie.ogg", -16.0, "Radio")
	await Voice.speak(e[3])
	await wait(0.9)
	await Voice.speak("xo195")
	await wait(0.5)
	await Voice.speak("xo196")
	await wait(1.0)
	await hud.title("OFF THE DIAL    /    %d OF 3 CARDS" % int(book.cards), "WMRD SIGNS OFF", 3.4)
	hud.tell(e[4], 6)
	await wait(6.2)
	if hum:
		hum.queue_free()
	if not Game.testing:
		Game.go("res://scenes/title.tscn")

# ---- the radio, and the one button ----------------------------------------------------------------------------------------

func radio_choices() -> Array:
	if mode == "walk" and not over:
		var c := []
		if tuner:
			for s in 3:
				if s != dial.at:
					c.append([["1923", "Ashfall", "Mars"][s], tune.bind(s)])
		c.append(["Call the crew. They'll hear.", _call_crew])
		return c
	if mode == "enter":
		var c := []
		for l: String in LETTERS:
			c.append([l, _plug.bind(l)])
		return c
	if mode == "choose":
		var c := []
		for k: String in ENDS:
			if k != "weather" or run.cards.size() == 3:
				c.append([ENDS[k][0], _sign_off.bind(k)])
		return c
	return []

## Buttons on the air. Whoever's next answers, from wherever they are, and everything that walks comes to him.
func _call_crew() -> void:
	if mode != "walk":
		return
	silence()
	await say(["xo63", "xo64", "xo65"][int(run.time) % 3])
	if over or mode != "walk":
		return
	var reply: String = ["", "xo116", "xo14", "xo24", "xo32", "xo154", "xo42", ""][stage]
	if reply != "" and dial.at == THEN:
		await wait(0.5)
		if Voice.lines[reply].who == "wmrd":
			_on_horn(_nearest_horn(player.global_position, 8.0), reply)
		else:
			await say(reply)

## Is it your own headset that's talking? A horn's somebody else's, and you can't cut it. You can only leave.
func _mine() -> bool:
	return Radio.live.any(func(t): return t.at is Node3D and t.at == player)

func ability() -> void:
	if mode == "enter":
		_hang_up()
		return
	if over or not mode in ["walk", "tune"]:
		return
	if _mine():
		silence()
		Sfx.ui("cutoff", -5)
		air = maxf(air, 9.0)
		return
	if mode == "walk" and tuner:
		tune((dial.at + 1) % 3)

func caught(_by: Node) -> void:
	if mode != "walk" or over or Game.has_meta("safe"):
		return
	mode = "rescue"
	run.rescues = int(run.rescues) + 1
	Game.save()
	silence()
	player.free = false
	Sfx.ui("caught", -4)
	await Game.fade(1, 0.38)
	_checkpoint()
	await wait(0.5)
	mode = "walk"
	player.let_go()
	player.free = true
	_sync()
	Game.fade(0, 0.7)
	hud.tell("Somebody tipped their hat. In 1923 they walk to the horns, so leave the horn that's talking. On Mars they walk to your headset, so CUT MIC.", 7)

# ---- Ashfall's counter ---------------------------------------------------------------------------------------------------

func _counting(dt: float) -> void:
	var was := rad
	if dial.at == AFTER and not dial.busy():
		var at_fire := player.position.distance_to(City.FIRE) < 4.4
		var hot := 1.0
		for p in look.pools:
			hot += 4.0 * smoothstep(p.z + 1.8, p.z * 0.6, Vector2(player.position.x - p.x, player.position.z - p.y).length())
		if at_fire:
			rad = maxf(0.0, rad - dt / 5.0)
		else:
			rad += dt * hot / ((60.0 if run.minty else 40.0) * float([1.5, 1.0, 0.8][Game.settings.difficulty]))
		_geiger -= dt * (1.4 + 13.0 * rad * rad + 5.0 * (hot - 1.0))
		if _geiger <= 0.0:
			_geiger = randf_range(0.2, 1.3)
			if not Game.testing:
				Sfx.ui("m23/geiger", -9.0 + 5.0 * rad, randf_range(0.9, 1.2))
		player.strain = maxf(player.strain, smoothstep(0.55, 1.0, rad))
		if was < 0.7 and rad >= 0.7:
			hud.tell("The counter's going. Tune out, or find Reg's fire.", 4)
		if rad >= 1.0:
			var to := MARS if dial.clear(MARS, player.global_position) else (THEN if dial.clear(THEN, player.global_position) else -1)
			if to >= 0:
				silence()
				dial.turn(to, null, true)
				hud.tell("Too much. The dial's slipped to %s." % ["1923", "", "Mars"][to], 4)
	else:
		rad = maxf(0.0, rad - dt / 7.0)

# ---- the way about town ------------------------------------------------------------------------------------------------

## The way they walk: up the middle of the avenue, round the west side of the clock tower.
func _lane(z: float) -> float:
	return -7.5 if z > -3.5 and z < 9.5 else 0.0

func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array([a])
	var on_ave := func(p: Vector3) -> bool: return absf(p.x) < City.WALK + 0.5 or (p.z > City.PLAZA.position.y and p.z < City.PLAZA.end.y)
	if not on_ave.call(a):
		out.append(Vector3(clampf(a.x, -6.0, 6.0), a.y, a.z))
	var lo := minf(a.z, b.z)
	var hi := maxf(a.z, b.z)
	if lo < 9.5 and hi > -3.5 and hi - lo > 6.0:
		var s := signf(b.z - a.z)
		out.append(Vector3(_lane(-3.4), 0, -4.0 if s > 0 else 10.0))
		out.append(Vector3(_lane(5.0), 0, 10.0 if s > 0 else -4.0))
	if not on_ave.call(b):
		out.append(Vector3(clampf(b.x, -6.0, 6.0), b.y, b.z))
	out.append(b)
	return out

func open_at(p: Vector3) -> bool:
	if absf(p.x) > City.EDGE - 1.0 or p.z > City.SOUTH - 1.0 or p.z < City.NORTH + 1.0 or absf(p.z - City.GATE_Z) < 1.0:
		return false
	var plaza := p.z > City.PLAZA.position.y and p.z < City.PLAZA.end.y and absf(p.x) < City.PLAZA.end.x
	var cross: bool = City.CROSS.any(func(z): return absf(p.z - z) < 4.0)
	if absf(p.x) > City.WALK - 0.3 and not plaza and not cross and p.z > City.STATION_Z:
		return false
	if p.z < City.STATION_Z and p.z > City.STATION_Z - 4.0:
		return [-9.0, 0.0, 9.0].any(func(x): return absf(p.x - x) < 1.6)
	return true

func goal() -> Variant:
	match stage:
		GATE:
			if not "cop" in run.met and dial.at == THEN:
				return cop
			return camp if player.position.z < City.GATE_Z else Vector3(0.2, 1.0, City.GATE_Z)
		NEWSSTAND: return stand
		EXCHANGE: return board
		PLAZA:
			if run.cut.size() == 3:
				return thumbs
			var best: Thing
			for b in boxes:
				if b.on and (best == null or b.position.distance_to(player.position) < best.position.distance_to(player.position)):
					best = b
			return best if best else null
		TOWER:
			if landing == 3:
				return seat
			if landing == 0 and player.position.y < 1.0:
				return City.corner(0, 2.95) + Vector3(0, 1.0, 0)
			for s: Array in look.steps:
				if (s[0] as Vector3).y > player.position.y + 0.25:
					return s[0]
			return seat
		RUN, TRAIN: return cab
	return null

## Point through the way in, not through the wall it's in.
func waypoint() -> Vector3:
	var p := player.position
	var g: Variant = goal()
	if g == null:
		return p
	var dest: Vector3 = g if g is Vector3 else (g as Node3D).position
	if (p.z - City.GATE_Z) * (dest.z - City.GATE_Z) < 0.0 and absf(dest.z - City.GATE_Z) > 0.5 and p.y < 5.0 and stage != TOWER:
		if absf(p.z - City.GATE_Z) > 1.0:
			return Vector3(0.2, 1.0, City.GATE_Z)
	var inside := p.x < -8.0 and p.x > -15.0 and p.z < -9.5 and p.z > -31.5
	if stage == EXCHANGE and not inside:
		return Vector3(-8.0, 1.0, City.HOLE_Z)
	if stage > EXCHANGE and inside:
		return Vector3(-8.0, 1.0, City.DOOR_Z)
	if stage >= RUN and p.z > City.STATION_Z - 4.5:
		var side: float = [-9.0, 0.0, 9.0][0 if p.x < -4.5 else (1 if p.x < 4.5 else 2)] if p.z < City.STATION_Z + 8.0 else 0.0
		return Vector3(side, 1.0, City.STATION_Z - 5.0)
	return dest

func hint() -> void:
	var here := dial.at
	var text := ""
	match mode:
		"enter":
			_play_call()
			return
		"choose":
			text = "Pick how WMRD signs off."
	if text == "":
		match stage:
			ARRIVE: text = "Walk up the avenue and listen."
			GATE: text = "The hoarding's shut in 1923 and buried on Mars. It's down in Ashfall. TUNE, then go through the gap." if player.position.z > City.GATE_Z else "Reg's by the fire, in Ashfall."
			NEWSSTAND: text = "Nibs is only at the newsstand in 1923. TUNE there, and keep away from the horn that's talking."
			EXCHANGE:
				var inside := player.position.x < -8.2
				text = ("The board only works in 1923. TUNE, right here." if here != THEN else "Pick up the headset.") if inside else "The Exchange's door is bolted in 1923. In Ashfall there's a hole in its front, a little way up from the door."
			PLAZA:
				if run.cut.size() == 3:
					text = "Ares is on the bandstand, in 1923."
				elif player.position.z < City.GATE_Z:
					text = "Back through the gap in the hoarding. It's only there in Ashfall."
				elif not 0 in run.cut:
					text = "The west horn's padlock rusted through by Ashfall."
				elif not 1 in run.cut:
					text = "The east horn's switch wants electric. 1923 has it."
				else:
					text = "The last one's on the bandstand's roof. On Mars there's a dune up the back of it, and you jump a lot higher."
			TOWER:
				text = ["Stairs, in 1923. They start at the south-west corner.", "The stairs stop here. On Mars there are stones hanging in the air. Jump between them.", "One flight each: Ashfall's girders, then Mars's stones, then 1923's stairs, then girders again. TUNE at each corner.", "She's by the parapet. Sit down."][landing]
			RUN: text = "Run for Union Station, at the top of the avenue. Every strike throws the dial. The street's open in 1923 and in Ashfall."
			TRAIN: text = "Climb aboard at the back of the coach."
	hud.tell(text, 7)

func advice() -> Array:
	return ["In 1923 they walk to whichever horn's talking, and stop when it stops. In Ashfall nobody walks at all, for as long as the counter lets you stay.",
		"On Mars it's your own headset they walk to. CUT MIC the moment anybody speaks."]

func _process(dt: float) -> void:
	super(dt)
	if over:
		return
	run.time = float(run.time) + dt
	if mode in ["enter", "choose"] and hud.choices.is_empty():
		_prompt()
	var bt: Dictionary = hud.touch.buttons
	bt.radio[3] = mode in ["walk", "enter", "choose"]
	bt.radio[0] = "RADIO" if mode == "walk" else "ANSWER"
	bt.ability[3] = mode in ["walk", "enter"] and (tuner or _mine()) or mode == "tune" and _mine()
	if mode == "enter":
		bt.ability[0] = "HANG UP"
		bt.hint[3] = true
	else:
		bt.ability[0] = "CUT MIC" if _mine() else "TUNE"
	if mode != "walk":
		hud.point_t = 0
		return
	_counting(dt)
	if stage == TOWER:
		_climbing(dt)
	elif stage == RUN:
		_running(dt)
	# whatever's on; and in the plaza in 1923, the show
	if not Radio.busy() and not dial.busy() and stage < RUN:
		air -= dt
		if air <= 0.0:
			air = randf_range(17.0, 24.0) * [1.0, 1.0, 0.8][dial.at] * [1.25, 1.0, 0.75][Game.settings.difficulty]
			_programme()
		if stage in [GATE, PLAZA] and dial.at == THEN and player.position.z > City.GATE_Z and player.position.z < 27.0:
			show -= dt
			if show <= 0.0 and run.cut.size() < 3:
				show = randf_range(5.5, 8.0)
				_show_line()
	if stage == GATE and player.position.z < City.GATE_Z - 1.4 and dial.at != AFTER:
		_next_stage()                                     # through, and he's left Reg to it
	_refresh -= dt
	if _refresh > 0:
		return
	_refresh = 0.15
	hud.point_at = waypoint()
	hud.point_t = 1.0
	var target: String = ["Founders Avenue", "A way through", "Newsstand   1923", "Exchange switchboard", "Horn switches  %d / 3" % run.cut.size() if run.cut.size() < 3 else "Bandstand   1923", "The top of the clock", "The train", "The train"][stage]
	hud.list = [["FIND", target, false], ["ON", M23Dial.SHORT[dial.at], false], ["CARDS", "%d / 3" % run.cards.size(), run.cards.size() == 3]]
	if dial.at == AFTER:
		hud.list.append(["COUNTER", "%d%%" % int(rad * 100.0), false, rad > 0.6])
	elif dial.at == MARS:
		hud.list.append(["HEADSET", "CUT MIC" if _mine() else "Quiet", false, _mine()])
	else:
		hud.list.append(["HORNS", "ON THE AIR" if Radio.busy() else "Music", false, Radio.busy()])
	if stage == RUN:
		hud.list.append(["STRUCK", "%d" % mini(tolls, 13), false, true])
