extends Level
## Off the Dial. A crossover, outside the story: on watch in the rover, Buttons falls asleep with the radio on, and WMRD,
## the Voice of the Harbor, comes in from Meridian, June 1923 (Ashfall: Meridian's dream city). He dreams the town onto
## Mars. The suits are its citizens now, in their hats, and the rule hasn't changed: while anything is on the air they
## walk to it. Find the crew, put a call through, get Ares off the stage, and catch the Harbor Line home before midnight.
const City := preload("res://scripts/world/morph_city.gd")
enum { AVENUE, EXCHANGE, PLAZA, STATION, SIGNOFF }
const STEPS := ["Find Nibs", "Bring Kepler down", "Get Ares off the stage", "Catch the train", "Sign off"]
const LETTERS := ["W", "A", "M", "R", "E", "D"]       # the six jacks on the board; WMRD's four are the call
const CARDS := [
	"Request card, in pencil. \"Dear WMRD. Please play something cheerful for a lion who is a long way from home. He gets scared at night, but he'll say he doesn't. A friend in section nine.\"",
	"Request card, typed. \"For the gentleman at the station. Something slow, please. G.\"",
	"Request card, many hands. \"WMRD: could you read us the weather? Nobody here has had any for a while. Everybody.\""]
const ENDS := {
	"request": ["Request a song", "xo47", "xo48", "xo55", "The rover's radio still finds WMRD between stops. Gary drives a little slower when it's on."],
	"goodnight": ["Sign them off", "xo49", "xo50", "xo56", "For the first time anybody can remember, the clocks in Meridian say midnight."],
	"weather": ["Read them the weather", "xo51", "xo52", "xo57", "Somewhere, a town full of sleepers heard tomorrow's weather. It was dust. They loved it."]}
const PROGRAMME := ["xo58", "xo59", "xo60", "xo61", "xo62"]
const AT_HOME := {"nibs": Vector3(-6.0, 0.92, -102.0), "kepler": Vector3(-2.0, 0.92, -101.2), "ares": Vector3(2.5, 0.92, -102.4)}

var look: MorphCity
var book: Dictionary
var run: Dictionary
var stage := AVENUE
var mode := "walk"
var crew := {}
var hosts: Array[Host] = []
var stand: Thing
var board: Thing
var thumbs: Thing
var cab: Thing
var boxes: Array[Thing] = []
var cards: Array[Thing] = []
var snags: Array[Vector3] = []
var entered := 0
var air := 14.0                           # till WMRD's next programme
var tune_wait := 0.0                       # till a horn can be retuned again
var show := 0.0                            # till Ares's next line on the horns
var _show_i := 0
var _prog_i := 0
var _refresh := 0.0
var _records: Array[AudioStreamPlayer3D] = []
var _riding := false
var _seat := Vector3.ZERO
var _crowd: Array[HostBody] = []

func _ready() -> void:
	chapter = "meridian"
	book = Game.progress.get_or_add("meridian", {})
	if not book.has("run"):
		_new_run()
	run = book.run
	stage = int(run.stage)
	base("buttons")
	Game.returning = false
	look = City.new()
	add_child(look)
	look.setup()
	player.surface = "rock"
	hud.claims = {"AIR": "NOMINAL", "SUIT": "NOMINAL", "STATION": "WMRD"}
	hud.display = 1.0
	hud.playing = true
	hud.touch.buttons.ability[3] = true
	hud.touch.buttons.ability[0] = "TUNE"
	air_of("air_mars", -5)
	Voice.started.connect(_mouths)
	_cast()
	_spawn()
	_things()
	_records_on()
	_checkpoint()
	if stage == AVENUE and not run.get("opened", false):
		_cold_open()
	else:
		Game.fade(0, 0.8)
		hud.tell(["WMRD is still on. Nibs is somewhere on Founders Avenue.", "Kepler is up in the Exchange's steel.", "Ares is on every horn round the plaza.", "The Harbor Line is waiting at Union Station.", "The clocks are moving."][stage], 5)

func _new_run() -> void:
	var order := ["W", "M", "R", "D"]
	order.shuffle()
	book.run = {"stage": 0, "order": order, "cards": [], "cut": [], "faults": 0, "rescues": 0, "time": 0.0, "opened": false}
	Game.save()

# ---- who's here ---------------------------------------------------------------------------------------------------------

func _cast() -> void:
	for k: String in ["nibs", "kepler", "ares", "gary"]:
		var b := CrewBody.make(k)
		add_child(b)
		crew[k] = b
		places[k] = b
	# Nibs, in the newsstand, in somebody's cap
	M23Hats.wear(crew.nibs, "cap", 1, 0.0)
	# Gary at the controls of a steam engine. Of course
	var g: CrewBody = crew.gary
	g.position = look.train.position + Vector3(-2.9, 1.42, -0.4)
	g.rotation.y = -PI * 0.5
	g.play("Driving")
	_place_crew()

## Where everybody is, by how far the night's got.
func _place_crew() -> void:
	var n: CrewBody = crew.nibs
	var k: CrewBody = crew.kepler
	var a: CrewBody = crew.ares
	if stage <= AVENUE:
		n.position = City.NEWSSTAND + Vector3(-0.05, 1.18, -0.55)      # stood on the papers, selling them
		n.rotation.y = PI * 0.5
		n.play("Idle")
	else:
		_home(n)
	if stage <= EXCHANGE:
		k.position = City.HOIST + Vector3(0, City.DECK.y + 0.12, 0)      # in the builders' cage, at the top, looking at the sky
		k.rotation.y = -PI * 0.5
		k.play("Idle")
		look.cage.position.y = City.DECK.y
	else:
		_home(k)
		look.cage.position.y = 0.06
	if stage <= PLAZA:
		a.position = City.BANDSTAND + Vector3(-1.2, 0.92, -0.4)
		a.rotation.y = PI * 0.5
		a.play("Idle_Talking")
	else:
		_home(a)

func _home(b: CrewBody) -> void:
	b.position = AT_HOME[b.who]
	b.rotation.y = 0.2 * (b.get_index() % 3 - 1)
	b.play("Idle")

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if crew.has(String(l.who)):
		crew[String(l.who)].say(id)

## The citizens: the first crew's suits, in hats. Some stand about where people would; the rest walk on words.
func _spawn() -> void:
	var count := 2 if Game.settings.difficulty == 0 else (4 if Game.settings.difficulty == 2 else 3)
	for i in count:
		var h := Host.new()
		h.id = ["okafor", "hale", "marsh", "pruitt"][i]
		h.level = self
		h.pace = 0.82
		h.hears = 30.0                       # a town's full of things that aren't voices
		add_child(h)
		h.body = HostBody.new()
		h.add_child(h.body)
		hosts.append(h)
		_hat(h.body, i)
	# the ones standing about, who never get the call
	var stood := [[Vector3(2.9, 0.14, -50.5), 2.9], [Vector3(-5.6, 0.14, -8.6), 0.3], [Vector3(-9.0, 0.92, -103.0), 3.1], [Vector3(16.0, 0.92, -102.5), -2.8],
		[Vector3(-21.5, 0.12, 9.6), 1.4], [Vector3(20.5, 0.14, -2.0), -1.2]]
	for i in stood.size():
		var b := HostBody.new()
		add_child(b)
		b.position = stood[i][0]
		b.rotation.y = stood[i][1]
		_hat(b, i + 5)
		_crowd.append(b)
		_stand_up.call_deferred(b)

## The ones waiting about stand up straight, the way people do while they wait.
func _stand_up(b: HostBody) -> void:
	if not b.is_node_ready():
		await b.ready
	b.suit.play("Idle", 1.0, 0.0)
	b.suit.anim.advance(randf() * 3.0)

func _hat(b: HostBody, i: int) -> void:
	if not b.is_node_ready():
		await b.ready
	M23Hats.wear(b.suit, M23Hats.KINDS[i % 4], i, 0.1)

## Where things stand when you arrive, or arrive again.
func _checkpoint() -> void:
	var at: Vector3 = [Vector3(0, 0.15, 17.0), Vector3(3.0, 0.15, -34.0), Vector3(0, 0.15, -11.0), Vector3(0, 0.15, -64.0), Vector3(0, 0.15, -64.0)][stage]
	var face: float = [0.0, 0.0, PI, 0.0, 0.0][stage]
	player.position = at
	player.velocity = Vector3.ZERO
	player.face(face, 0.04)
	var spots: Array = [[Vector3(-3.5, 0, -30.0), Vector3(3.0, 0, -66.0), Vector3(-2.0, 0, 30.0), Vector3(4.0, 0, -20.0)],
		[Vector3(2.5, 0, -48.0), Vector3(-3.0, 0, -4.0), Vector3(3.5, 0, -70.0), Vector3(0.0, 0, 30.0)],
		[Vector3(-14.0, 0.12, -2.0), Vector3(16.0, 0.12, 0.0), Vector3(-3.0, 0, 24.0), Vector3(3.0, 0, -40.0)],
		[Vector3(-2.0, 0, -76.0), Vector3(3.5, 0, -44.0), Vector3(-10.0, 0.92, -95.0), Vector3(12.0, 0.92, -96.0)],
		[Vector3(-2.0, 0, -76.0), Vector3(3.5, 0, -44.0), Vector3(-10.0, 0.92, -95.0), Vector3(12.0, 0.92, -96.0)]][stage]
	for i in hosts.size():
		hosts[i].position = spots[i % spots.size()]
		hosts[i].reset_physics_interpolation()
	air = 16.0
	show = 2.0

func _things() -> void:
	stand = Thing.put(self, City.NEWSSTAND + Vector3(-1.1, 1.2, 0.0), "Look in the newsstand", _nibs, 2.8)
	board = Thing.put(self, City.BOARD + Vector3(0.2, 1.3, 0.0), "Pick up the headset", _call_up, 2.6)
	thumbs = Thing.put(self, City.BANDSTAND + Vector3(-4.6, 1.2, 0.0), "Give Ares a thumbs up", _thumbs, 3.0)
	cab = Thing.put(self, look.train.position + Vector3(-15.5, 1.55, 2.75), "Climb aboard", _board, 3.0)
	for j in City.PLAZA_HORNS.size():
		var i: int = City.PLAZA_HORNS[j]
		boxes.append(Thing.put(self, look.horn_boxes[i], "Pull the horn's switch", _cut.bind(j), 2.4))
	var where: Array[Vector3] = look.cards.duplicate()
	where.append(Vector3(6.75, 0.35, -15.0))                   # on the Hotel Royale's step
	for i in 3:
		var at: Vector3 = where[i]
		cards.append(Thing.put(self, at, "Read the card", _card.bind(i), 2.4))
		var mark := Label3D.new()
		mark.text = "WMRD"
		mark.font = look.font
		mark.font_size = 48
		mark.pixel_size = 0.0022
		mark.modulate = Color(0.95, 0.88, 0.7)
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		cards[i].add_child(mark)
		mark.position = Vector3(0, 0.16, 0)
	snags = [Vector3(City.TOWER.x, City.TOWER.z, 3.4), Vector3(City.BANDSTAND.x, City.BANDSTAND.z, 4.7), Vector3(City.NEWSSTAND.x + 0.4, City.NEWSSTAND.z, 1.7),
		Vector3(0, -63.0, 1.6), Vector3(0, -58.0, 1.6), Vector3(0, -53.0, 1.6), Vector3(5.0, -30.0, 1.7), Vector3(-11.0, 11.4, 1.5)]
	_sync()

func _sync() -> void:
	stand.on = stage == AVENUE and mode == "walk"
	board.on = stage == EXCHANGE and mode == "walk"
	thumbs.on = stage == PLAZA and run.cut.size() == 3 and mode == "walk"
	cab.on = stage == STATION and mode == "walk"
	for j in boxes.size():
		boxes[j].on = stage == PLAZA and not j in run.cut and mode == "walk"
	for i in cards.size():
		cards[i].on = not i in run.cards
		cards[i].visible = cards[i].on
	_refresh = 0.0

## The records WMRD plays, out of every horn in town at once, a little behind each other.
func _records_on() -> void:
	if Game.testing:
		return
	var s := load("res://audio/m23/maple_leaf_rag.ogg") as AudioStreamOggVorbis
	s = s.duplicate()
	s.loop = true
	for i in look.horn_tops.size():
		var p := AudioStreamPlayer3D.new()
		p.stream = s
		p.bus = "Ship"
		p.unit_size = 6.0
		p.max_distance = 40.0
		p.volume_db = -9.0
		add_child(p)
		p.global_position = look.horn_tops[i]
		p.play(i * 0.035)
		_records.append(p)

# ---- the dream comes in ----------------------------------------------------------------------------------------------

func _cold_open() -> void:
	mode = "film"
	player.free = false
	hud.playing = false
	await Game.fade(1, 0.01)
	Game.set_meta("no_hosts", true)
	var hum := Sfx.loop("air_capsule", self, -14.0, "Air")
	await wait(1.0)
	for id in ["xo01", "xo02", "xo03"]:
		await Voice.speak(id)
		await wait(0.4)
	Sfx.ui("static", -12)
	var song := AudioStreamPlayer.new()
	song.stream = load("res://audio/m23/maple_leaf_rag.ogg")
	song.bus = "Radio"
	song.volume_db = -14.0
	add_child(song)
	if not Game.testing:
		song.play(31.0)
	await wait(2.4)
	for id in ["xo04", "xo05", "xo06", "xo07", "xo08"]:
		await Voice.speak(id, null, "Radio" if Voice.lines[id].who == "wmrd" else "")
		await wait(0.35)
	create_tween().tween_property(song, "volume_db", -60.0, 2.0)
	if hum:
		create_tween().tween_property(hum, "volume_db", -60.0, 2.0)
	await wait(2.0)
	song.queue_free()
	run.opened = true
	Game.save()
	await hud.chapter_title("meridian", 3.6)
	Game.fade(0, 1.6)
	await wait(1.2)
	Game.remove_meta("no_hosts")
	await Voice.speak("xo09")
	await wait(0.3)
	player.watch(City.TOWER + Vector3(0, 15.6, 2.0), 1.6)
	await Voice.speak("xo10")
	player.let_go()
	player.free = true
	hud.playing = true
	mode = "walk"
	_sync()
	_programme("xo11")
	await wait(Voice.length("xo11") + 0.6)
	if not over and mode == "walk":
		Voice.speak("xo12")
		hud.tell("While anything's on the air, the suits walk to it. WMRD comes out of the horn nearest you.", 7)
		await wait(7.5)
	if not over and mode == "walk":
		hud.tell("TUNE sends WMRD to another horn and pulls the suits after it. CUT MIC stops your own voice. Find Nibs.", 7)

# ---- WMRD: a programme now and then, from the horn nearest you that isn't right on top of you ----------------------------

func _nearest_horn(from: Vector3, at_least := 0.0) -> int:
	var best := -1
	var bd := INF
	for i in look.horn_tops.size():
		var d := from.distance_to(look.horn_tops[i])
		if d >= at_least and d < bd:
			bd = d
			best = i
	return best

func _programme(id := "") -> void:
	if id == "":
		id = PROGRAMME[_prog_i % PROGRAMME.size()]
		_prog_i += 1
	var i := _nearest_horn(player.global_position, 9.0)
	if i < 0:
		return
	_on_horn(i, id)

func _on_horn(i: int, id: String) -> void:
	look.horn_on(i, true)
	_duck(true)
	await Radio.say(id, look.horn_tops[i], {"world": true, "bus": "Ship", "tape": false})
	look.horn_on(i, false)
	_duck(false)

func _duck(on: bool) -> void:
	for p in _records:
		create_tween().tween_property(p, "volume_db", -22.0 if on else -9.0, 0.4)

# ---- the newsstand ------------------------------------------------------------------------------------------------------

func _nibs() -> void:
	if mode != "walk" or stage != AVENUE:
		return
	mode = "talk"
	_sync()
	silence()
	Game.set_meta("no_hosts", true)
	player.free = false
	var n: CrewBody = crew.nibs
	n.gaze = player.cam
	player.watch(n.global_position + Vector3.UP * 0.55, 0.6)
	await say("xo14")
	await talk(["xo15", "xo16", "xo17", "xo18", "xo19", "xo20"], 0.3)
	if over:
		return
	await Game.fade(1, 0.5)
	_home(n)
	_next_stage()
	Game.fade(0, 0.7)
	player.let_go()
	player.free = true
	Game.remove_meta("no_hosts")
	hud.tell("Nibs has gone to wait at the station. Somebody's calling from the Meridian Exchange.", 5)

func _next_stage() -> void:
	stage += 1
	run.stage = stage
	Game.save()
	mode = "walk"
	_sync()
	air = 12.0

# ---- the Exchange: put the call through -------------------------------------------------------------------------------

func _call_up() -> void:
	if mode != "walk" or stage != EXCHANGE:
		return
	mode = "talk"
	_sync()
	silence()
	player.free = false
	player.watch(City.BOARD + Vector3(-0.5, 1.8, 0), 0.6)
	Game.set_meta("no_hosts", true)
	var lines := ["xo21", "xo22", "xo23", "xo24", "xo25", "xo26"] if once("operator") else ["xo21"]
	for id in lines:
		if Voice.lines[id].who == "operator":
			await Radio.say(id, City.BOARD + Vector3(0, 1.4, 0), {"world": true, "bus": "Radio", "tape": false})
		else:
			if id in ["xo24", "xo26"]:
				player.watch(City.DECK + Vector3(0, 1.8, 0), 0.8)
			await say(id)
		await wait(0.3)
	Game.remove_meta("no_hosts")
	if over:
		return
	player.watch(City.BOARD + Vector3(-0.5, 1.8, 0), 0.5)
	_letter_jacks()
	await _play_call()

func _letter_jacks() -> void:
	for i in look.jacks.size():
		look.jacks[i].text = LETTERS[i]

## WMRD says its letters, a horn at a time, in this trip's order. The jacks light as they're said.
func _play_call() -> void:
	mode = "listen"
	entered = 0
	hud.tell("Listen. The horns spell it out.", 2.4)
	await wait(0.8)
	var shown := ""
	for c: String in run.order:
		var j := LETTERS.find(c)
		var h: int = [0, 2, 3, 1][int(run.order.find(c)) % 4]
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
		mode = "walk"
		hud.choices = []
		player.let_go()
		player.free = true
		_sync()
		board.on = true
		hud.tell("Wrong jack. The line's live at the board. Step back, and CUT MIC if it's you.", 5)
		_wrong_number()
		return
	Sfx.ui("switch", -5)
	entered += 1
	if entered < 4:
		_prompt()
		return
	hud.choices = []
	hud.note_t = 0
	_lower()

func _wrong_number() -> void:
	await Radio.say("xo28", City.BOARD + Vector3(0, 1.4, 0), {"world": true, "bus": "Radio", "tape": false})

func _lower() -> void:
	mode = "talk"
	Game.set_meta("no_hosts", true)
	await Radio.say("xo27", City.BOARD + Vector3(0, 1.4, 0), {"world": true, "bus": "Radio", "tape": false})
	var k: CrewBody = crew.kepler
	Sfx.at("creak", City.HOIST + Vector3(0, 6, 0), -4, 0.7)
	player.watch(City.HOIST + Vector3(0, 6.0, 0), 0.8)
	var t := create_tween().set_parallel()
	t.tween_property(look.cage, "position:y", 0.06, 6.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(k, "position:y", 0.06 + 0.12, 6.0).set_trans(Tween.TRANS_SINE)
	say("xo29")
	await t.finished
	player.watch(k.global_position + Vector3.UP * 1.8, 0.5)
	k.gaze = player.cam
	await say("xo30")
	if over:
		return
	if int(run.faults) == 0:
		Patches.give("number_please")
	await Game.fade(1, 0.5)
	_home(k)
	_next_stage()
	Game.fade(0, 0.7)
	player.let_go()
	player.free = true
	Game.remove_meta("no_hosts")
	# Zebra, from the real rover, on Buttons's own headset. Every suit in town hears it
	await wait(4.0)
	if over:
		return
	hud.tell("Ares is on every horn round the plaza.", 4)
	await say("xo40")
	if not over and Radio.busy() == false:
		await say("xo41")

# ---- the plaza: get the show off the air -------------------------------------------------------------------------------

## Ares, on the bandstand, coming out of the three horns round the plaza, one line at a time.
func _show_line() -> void:
	var live: Array = City.PLAZA_HORNS.filter(func(i): return not City.PLAZA_HORNS.find(i) in run.cut)
	if live.is_empty():
		return
	var id: String = ["xo31", "xo32", "xo33"][_show_i % 3]
	_show_i += 1
	var i: int = live[_show_i % live.size()]
	crew.ares.say(id)
	_on_horn(i, id)

func _cut(j: int) -> void:
	if mode != "walk" or stage != PLAZA or j in run.cut:
		return
	run.cut.append(j)
	Game.save()
	var i: int = City.PLAZA_HORNS[j]
	Sfx.at("breaker", look.horn_boxes[i], -3)
	Sfx.at("cutoff", look.horn_tops[i], -6)
	look.horn_on(i, false)
	if _records.size() > i:
		_records[i].stop()
	_sync()
	if run.cut.size() == 1 and once("show_aside"):
		Voice.speak("xo34")
	hud.tell("Horn %d of 3 off the air." % run.cut.size() + ("   He can only hear you now. Go up and see him." if run.cut.size() == 3 else ""), 5)

func _thumbs() -> void:
	if mode != "walk" or stage != PLAZA or run.cut.size() < 3:
		return
	mode = "talk"
	_sync()
	silence()
	Game.set_meta("no_hosts", true)
	player.free = false
	var a: CrewBody = crew.ares
	a.gaze = player.cam
	player.watch(a.global_position + Vector3.UP * 1.7, 0.6)
	Sfx.ui("tick", -6)
	hud.tell("Thumbs up.", 2)
	await talk(["xo35", "xo36", "xo37", "xo38", "xo39"], 0.35)
	if over:
		return
	await Game.fade(1, 0.5)
	_home(a)
	_next_stage()
	Game.fade(0, 0.7)
	player.let_go()
	player.free = true
	Game.remove_meta("no_hosts")
	hud.tell("Everybody's at Union Station. Gary has the train.", 5)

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

# ---- the Harbor Line ---------------------------------------------------------------------------------------------------

func _board() -> void:
	if mode != "walk" or stage != STATION:
		return
	mode = "talk"
	_sync()
	silence()
	Game.set_meta("no_hosts", true)
	player.free = false
	player.watch(crew.gary.global_position + Vector3.UP * 1.4, 0.7)
	crew.gary.gaze = player.cam
	await talk(["xo42", "xo43", "xo44"], 0.4)
	if over:
		return
	await Game.fade(1, 0.5)
	# everybody in the coach, Buttons at a window on the platform side
	var coach := look.train.position + Vector3(-15.5, 1.05, 0)
	for k: String in ["nibs", "kepler", "ares"]:
		var b: CrewBody = crew[k]
		b.reparent(look.train)
		b.position = Vector3(-15.5 + [-3.0, -1.0, 1.0][["nibs", "kepler", "ares"].find(k)], 1.05, -0.5)
		b.rotation.y = PI * 0.5
	_seat = Vector3(-15.5 + 3.0, 1.05, 0.6)
	_riding = true
	player.position = look.train.position + _seat
	player.face(PI * 0.5, 0.0)
	stage = SIGNOFF
	run.stage = stage
	Game.save()
	Game.fade(0, 0.8)
	Sfx.at("m23/whistle", look.train.position + Vector3(3.9, 4.0, 0), -2)
	await wait(1.2)
	Sfx.loop("m23/chuff", look.train, -6.0, "World")
	var go := create_tween()
	go.tween_property(look.train, "position:x", look.train.position.x + 60.0, 34.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_clocks_go()
	await wait(3.0)
	await Radio.say("xo45", look.train.position + Vector3(-8, 5, 4), {"world": true, "bus": "Ship", "tape": false})
	await wait(0.4)
	await Radio.say("xo46", look.train.position + Vector3(-8, 5, 4), {"world": true, "bus": "Ship", "tape": false})
	mode = "choose"
	_prompt()

## The hands go round, for the first time in a long time, toward twelve. The sky goes the blue of a Martian dusk.
func _clocks_go() -> void:
	var t := create_tween().set_parallel()
	t.tween_method(look.set_time, 11.75, 11.985, 26.0)
	t.tween_method(look.set_dusk, look.dusk, 0.95, 30.0)

func _sign_off(how: String) -> void:
	if mode != "choose":
		return
	mode = "end"
	hud.choices = []
	hud.note_t = 0
	over = true
	var e: Array = ENDS[how]
	await say(e[1])
	await wait(0.3)
	var t := create_tween()
	t.tween_method(look.set_time, 11.985, 12.0, 2.0)
	Sfx.at("clock_ring", look.train.position, -10, 0.6)
	await Radio.say(e[2], look.train.position + Vector3(-8, 5, 4), {"world": true, "bus": "Ship", "tape": false})
	if how == "goodnight":
		for p in _records:
			create_tween().tween_property(p, "volume_db", -80.0, 3.0)
		for b in _crowd:
			create_tween().tween_property(b, "rotation:y", atan2(b.position.x - player.position.x, b.position.z - player.position.z), 2.0)
	elif how == "weather":
		M23Kit.dusty(1.6)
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
	for p in _records:
		p.stop()
	var hum := Sfx.loop("air_capsule", self, -14.0, "Air")
	await wait(1.0)
	await Voice.speak("xo53")
	await wait(0.4)
	await Voice.speak("xo54")
	await wait(0.6)
	if how == "request" and not Game.testing:
		var song := AudioStreamPlayer.new()
		song.stream = load("res://audio/m23/jeanie.ogg")
		song.bus = "Radio"
		song.volume_db = -16.0
		add_child(song)
		song.play()
	await Voice.speak(e[3])
	await wait(1.0)
	await hud.title("OFF THE DIAL    /    %d OF 3 CARDS" % int(book.cards), "WMRD SIGNS OFF", 3.4)
	hud.tell(e[4], 6)
	await wait(6.2)
	if hum:
		hum.queue_free()
	if not Game.testing:
		Game.go("res://scenes/title.tscn")

# ---- the radio, the horns, and CUT MIC ----------------------------------------------------------------------------------

func radio_choices() -> Array:
	if mode == "walk" and not over:
		return [["Call the crew. The suits will hear.", _call_crew]]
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

func _hang_up() -> void:
	mode = "walk"
	hud.choices = []
	hud.note_t = 0
	player.let_go()
	player.free = true
	_sync()

## Buttons on the air. Whoever's next answers, from wherever they are, and the suits come to both of you.
func _call_crew() -> void:
	if mode != "walk":
		return
	silence()
	var mine: String = ["xo63", "xo64", "xo65"][int(run.time) % 3]
	await say(mine)
	if over or mode != "walk":
		return
	var reply: String = ["xo14", "xo24", "xo32", "xo42", ""][stage]
	if reply != "":
		await wait(0.5)
		await say(reply)

func ability() -> void:
	if mode == "enter":
		_hang_up()
		return
	if mode != "walk" or over:
		return
	if Radio.busy():
		silence()
		for i in look.horn_lamps.size():
			look.horn_on(i, false)
		_duck(false)
		Sfx.ui("cutoff", -5)
		air = maxf(air, 9.0)
		return
	var i := _nearest_horn(player.global_position)
	if i < 0 or player.global_position.distance_to(look.horn_tops[i] - Vector3(0, 3.9, 0)) > 6.0:
		hud.tell("Stand under a horn to retune it.", 2.5)
		return
	if tune_wait > 0.0:
		hud.tell("The horn's still warm. Give it %d seconds." % ceili(tune_wait), 2.5)
		return
	tune_wait = 14.0
	hud.dial = 0.0
	create_tween().tween_property(hud, "dial", 1.0, 0.6)
	Voice.speak("xo66")
	await wait(0.7)
	hud.dial = -1.0
	# the next programme goes out of this horn, now, and the suits go to it
	_on_horn(i, PROGRAMME[_prog_i % PROGRAMME.size()])
	_prog_i += 1
	air = 22.0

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
	hud.tell("Somebody tipped their hat. Wait for the air to go quiet, and keep away from the horn that's talking.", 5)

# ---- the way about town ------------------------------------------------------------------------------------------------

## The way a suit walks: up the middle of the avenue, round the west side of the clock tower.
func _lane(z: float) -> float:
	return -7.5 if z > -3.5 and z < 9.5 else 0.0

func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array([a])
	var on_ave := func(p: Vector3) -> bool: return absf(p.x) < City.WALK + 0.5 or (p.z > City.PLAZA.position.y and p.z < City.PLAZA.end.y)
	if not on_ave.call(a):
		out.append(Vector3(clampf(a.x, -6.0, 6.0), a.y, a.z))
	var lo := minf(a.z, b.z)
	var hi := maxf(a.z, b.z)
	if lo < 9.5 and hi > -3.5:
		var s := signf(b.z - a.z)
		out.append(Vector3(_lane(-3.4), 0, -4.0 if s > 0 else 10.0))
		out.append(Vector3(_lane(5.0), 0, 10.0 if s > 0 else -4.0))
	if not on_ave.call(b):
		out.append(Vector3(clampf(b.x, -6.0, 6.0), b.y, b.z))
	out.append(b)
	return out

func open_at(p: Vector3) -> bool:
	if absf(p.x) > City.EDGE - 1.0 or p.z > City.SOUTH - 1.0 or p.z < City.NORTH + 1.0:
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
		AVENUE: return stand
		EXCHANGE: return board
		PLAZA:
			if run.cut.size() == 3:
				return thumbs
			var best: Thing
			for b in boxes:
				if b.on and (best == null or b.position.distance_to(player.position) < best.position.distance_to(player.position)):
					best = b
			return best
		STATION: return cab
	return null

## Point through an archway, not through the station's wall.
func waypoint() -> Vector3:
	var p := player.position
	var g: Variant = goal()
	if g == null:
		return p
	var dest: Vector3 = (g as Node3D).position
	if p.z > City.STATION_Z + 0.5 and dest.z < City.STATION_Z - 4.0:
		return Vector3(0, 1.0, City.STATION_Z + 1.5) if absf(p.x) < 3.0 or p.z > City.STATION_Z + 6.0 else Vector3(signf(p.x) * 9.0, 1.0, City.STATION_Z + 1.5)
	return dest

func hint() -> void:
	match mode:
		"enter": _play_call()
		_: hud.tell("Follow the orange arrow. Keep away from the horn that's talking. TUNE sends WMRD somewhere else. CUT MIC stops you.", 6)

func advice() -> Array:
	return ["The suits go to whatever's talking. When WMRD comes on near you, walk the other way until it stops.",
		"Stand under a horn and TUNE it to pull the suits off your route. It takes a while to warm up again."]

func _process(dt: float) -> void:
	super(dt)
	if _riding:
		player.position = look.train.position + _seat
		player.velocity = Vector3.ZERO
	if over:
		return
	run.time = float(run.time) + dt
	tune_wait = maxf(0.0, tune_wait - dt)
	if mode in ["enter", "choose"] and hud.choices.is_empty():
		_prompt()
	hud.touch.buttons.radio[3] = mode in ["walk", "enter", "choose"]
	hud.touch.buttons.radio[0] = "RADIO" if mode == "walk" else "ANSWER"
	if mode == "enter":
		hud.touch.buttons.ability[0] = "HANG UP"
		hud.touch.buttons.hint[3] = true
	if mode != "walk":
		hud.point_t = 0
		return
	hud.touch.buttons.ability[0] = "CUT MIC" if Radio.busy() else "TUNE"
	# the town's own programme, and in the plaza, the show
	if not Radio.busy():
		air -= dt
		if air <= 0.0:
			air = randf_range(22.0, 30.0) if Game.settings.difficulty != 2 else randf_range(15.0, 22.0)
			_programme()
		if stage == PLAZA:
			show -= dt
			if show <= 0.0 and run.cut.size() < 3:
				show = randf_range(5.0, 7.5)
				_show_line()
	_refresh -= dt
	if _refresh > 0:
		return
	_refresh = 0.15
	hud.point_at = waypoint()
	hud.point_t = 1.0
	var target: String = ["Newsstand", "Exchange switchboard", "Horn switches  %d / 3" % run.cut.size() if run.cut.size() < 3 else "Bandstand", "Union Station", ""][stage]
	hud.list = [["FIND", target, false], ["CREW", "%d / 4" % mini(stage, 4), false], ["CARDS", "%d / 3" % run.cards.size(), run.cards.size() == 3],
		["VOICE", "CUT MIC" if Radio.busy() else ("Next programme %ds" % ceili(maxf(air, 0)) if stage < STATION else "Quiet"), false, Radio.busy()]]
