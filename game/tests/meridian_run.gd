extends "res://tests/basin_run.gd"
## Off the Dial: a robot falls asleep on watch and plays the whole of Meridian on foot, on all three stations, then signs
## WMRD off three ways. args: [1|2|3|4] for one part of it on its own.
const THEN := 0
const AFTER := 1
const MARS := 2

func load_level(stage := -1, more := {}) -> void:
	if L:
		L.silence()
		L.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
	Game.remove_meta("no_hosts")
	if stage >= 0:
		var r := {"v": 2, "stage": stage, "order": ["D", "R", "M", "W"], "cards": [], "cut": [], "faults": 0, "rescues": 0, "falls": 0, "time": 1.0, "opened": true, "met": ["cop", "reg"], "minty": true}
		r.merge(more, true)
		Game.progress.get_or_add("meridian", {}).run = r
	L = load("res://scenes/meridian.tscn").instantiate()
	add_child(L)
	await tick(0.4)

func tap(key: String) -> void:
	Controls.press(key)
	await tick(0.08)
	Controls.release(key)
	await tick(0.08)

func finish() -> void:
	print("   FAILED %d" % bad if bad else "   all good")
	get_tree().quit(1 if bad else 0)

## On foot, the way a person would go: turn to the next place and push the stick. False if it gets stuck.
func walk(points: Array, secs := 40.0, run := false, close := 0.7) -> bool:
	if run:
		Controls.press("run")
	for p: Vector3 in points:
		var t := 0.0
		var best := INF
		var still := 0.0
		while true:
			var d: Vector3 = p - L.player.global_position
			d.y = 0.0
			if d.length() < close:
				break
			if d.length() < best - 0.05:
				best = d.length()
				still = 0.0
			else:
				still += 1.0 / 60.0
			if t > secs or still > 3.0:
				Controls.bot_move = Vector2.ZERO
				Controls.release("run")
				print("      stuck at ", L.player.global_position, " going to ", p, " on ", L.dial.at)
				return false
			L.player.face(atan2(-d.x, -d.z), 0.0)
			Controls.bot_move = Vector2(0, 1)
			await get_tree().physics_frame
			t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	Controls.release("run")
	return true

## From one thing you can stand on to the next, jumping when the edge comes. True if it's up there afterwards.
func hop(to_: Vector3, at_once := false) -> bool:
	var from: Vector3 = L.player.global_position
	var flat := Vector3(to_.x - from.x, 0, to_.z - from.z)
	L.player.face(atan2(-flat.x, -flat.z), 0.0)
	var t := 0.0
	var jumped := false
	while t < 5.0:
		var p: Vector3 = L.player.global_position
		var d := Vector3(to_.x - p.x, 0, to_.z - p.z)
		if d.length() < 0.3 and L.player.is_on_floor():
			break
		if d.length() > 0.15:
			L.player.face(atan2(-d.x, -d.z), 0.0)
		Controls.bot_move = Vector2(0, clampf(d.length() * 1.6, 0.25, 1.0))
		# jump when there's nothing just ahead, or there's something to get up on
		if not jumped and L.player.is_on_floor():
			var f := d.normalized() * 0.42
			var q := PhysicsRayQueryParameters3D.create(p + f + Vector3.UP * 0.6, p + f - Vector3.UP * 0.55, 1)
			var under: bool = not L.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
			if not under or (at_once and t > 0.3) or (to_.y > p.y + 0.4 and d.length() < 1.6):
				jumped = true
				Controls.press("jump")
		await get_tree().physics_frame
		if jumped:
			Controls.release("jump")
		if L.player.is_on_floor() and p.distance_to(from) > 0.6:
			jumped = false
		t += 1.0 / 60.0
		if p.y < to_.y - 3.0:
			break
	Controls.bot_move = Vector2.ZERO
	Controls.release("jump")
	return absf(L.player.global_position.y - to_.y) < 0.7

func until(f: Callable, secs: float) -> bool:
	var t := 0.0
	while t < secs and not f.call():
		await tick(0.25)
		t += 0.25
	return f.call()

func use(obj: Thing) -> void:
	var d: Vector3 = obj.global_position - L.player.cam.global_position
	L.player.face(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await tick(0.3)
	check(L.player.target == obj, "in reach: " + obj.label)
	await tap("use")

func tune(s: int) -> void:
	if L.dial.at == s:
		return
	L.tune(s)
	await tick(0.1)
	check(L.dial.at == s, "tuned to " + M23Dial.SHORT[s])
	await until(func(): return not L.dial.busy(), 8.0)

func choose(what: String) -> void:
	var i: int = L.hud.choices.find(what)
	check(i >= 0, "a choice: " + what)
	L.hud._pick(i)
	await tick(0.15)

func _ready() -> void:
	Game.testing = true
	Game.settings.reduced_flash = true
	Game.settings.difficulty = 1
	Game.progress = {"chapter": "", "checkpoint": 0, "done": {}, "said": [], "heard": [], "back": {}, "bones": 0}
	var a := OS.get_cmdline_user_args()
	var only := int(a[0]) if a.size() > 0 else 0
	if only in [0, 1]: await _arrive_and_gate()
	if only in [0, 2]: await _exchange_and_plaza()
	if only in [0, 3]: await _climb()
	if only in [0, 4]: await _home()
	finish()

# ---- 1: arrive, the rule on each station, the policeman, Reg, Nibs ---------------------------------------------------------
func _arrive_and_gate() -> void:
	print(" arriving")
	await load_level()
	check(L.look.horn_tops.size() == 8 and L.look.jacks.size() == 6, "eight horns and six jacks")
	check(L.look.hands.size() >= 10, "clocks with hands")
	check(L.hosts.size() == 3, "three who walk")
	var seen := {}
	var note := func(to: int) -> void: seen[to] = true
	L.dial.turned.connect(note)
	check(await until(func(): return L.mode == "tune", 90.0), "the cold open hands over")
	check(L.run.opened, "the cold open only plays once")
	check(await until(func(): return L.dial.at == MARS, 60.0), "a word from Mars")
	check(await until(func(): return Radio.busy(), 20.0), "somebody's in his headset")
	check(await until(func(): return L.hosts[0].walking, 4.0), "and a suit walks to him")
	await tap("ability")
	check(not Radio.busy(), "CUT MIC")
	await tick(0.6)
	check(not L.hosts.any(func(h): return h.walking), "and it stops")
	check(await until(func(): return L.stage == 1, 90.0), "the dial's his")
	check(seen.size() == 3 and L.tuner, "he's seen all three")
	check(L.player.is_on_floor(), "standing on Founders Avenue")
	# the rule on each of them
	print(" the rule")
	L._checkpoint()
	L.silence()
	await tick(0.3)
	L._programme("xo58")
	await tick(1.4)
	check(L.hosts.any(func(h): return h.walking), "1923: a horn moves a Warden")
	check(not L._mine() and L.hud.touch.buttons.ability[0] == "TUNE", "and it isn't his to cut")
	await tap("ability")
	check(L.dial.at == AFTER, "TUNE goes to Ashfall")
	await tick(1.0)
	check(not L.hosts.any(func(h): return h.walking) and L.hosts.all(func(h): return not h.awake), "where nobody walks")
	await until(func(): return not L.dial.busy(), 8.0)
	var r0: float = L.rad
	await tick(2.0)
	check(L.rad > r0, "but the counter goes up")
	L.rad = 0.985
	check(await until(func(): return L.dial.at == MARS, 4.0), "and the dial slips to Mars")
	await until(func(): return not L.dial.busy(), 8.0)
	check(absf(L.player.weight - 3.71) < 0.01, "where he's a lot lighter")
	L._programme("xo201")
	await tick(1.6)
	check(L._mine() and L.hosts.any(func(h): return h.walking), "Mars: his headset moves the suits")
	await tap("ability")
	check(not Radio.busy() and L.dial.at == MARS, "CUT MIC, and the dial stays put")
	# round the dial as fast as a thumb goes
	for s: int in [THEN, AFTER, MARS, THEN]:
		await tick(1.0)
		await tap("ability")
		check(L.dial.at == s, "a second later, " + M23Dial.SHORT[s])
	await until(func(): return not L.dial.busy(), 8.0)
	check(L.dial.fades.all(func(f): return f[0].visible == M23Dial.has(f[1], THEN)), "and everything's where it should be")
	# being caught puts you back
	Game.set_meta("no_hosts", true)
	L.caught(L.hosts[0])
	await tick(2.0)
	check(L.mode == "walk" and L.run.rescues == 1 and L.player.position.distance_to(L.STARTS[1][0]) < 1.0, "being caught only costs him the walk")
	print(" the gate")
	check(await walk([Vector3(-2, 0, 15), Vector3(-7.4, 0, 9), Vector3(-7.4, 0, -3), Vector3(-1.9, 0, -6.6)]), "walk up into the plaza, round the tower")
	check(L.goal() == L.cop, "the arrow points at the policeman")
	await use(L.cop)
	check(await until(func(): return "cop" in L.run.met and L.mode == "walk", 60.0), "Zebra won't let him by")
	Game.set_meta("no_hosts", true)
	L.silence()
	await walk([Vector3(1.9, 0, -8.6), Vector3(1.9, 0, -14.0)], 4.0)
	check(L.player.position.z > -10.6, "the hoarding's in the way, in 1923")
	await walk([Vector3(-1.4, 0, -6.4)])
	await tune(MARS)
	await walk([Vector3(-1.4, 0, -14.0)], 4.0)
	check(L.player.position.z > -10.6, "and there's a landslip on Mars")
	await walk([Vector3(0.3, 0, -6.4)])
	await tune(AFTER)
	check(await walk([Vector3(0.3, 0, -8.4), Vector3(0.3, 0, -12.6), Vector3(-1.6, 0, -15.6)]), "through the gap in Ashfall")
	check(L.camp.on and L.goal() == L.camp, "there's a fire")
	await use(L.camp)
	check(await until(func(): return L.stage == 2 and L.mode == "walk", 90.0), "Reg's had a word")
	check(L.run.minty, "and it tasted of pennies")
	Game.set_meta("no_hosts", true)
	L.silence()
	print(" the newsstand")
	check(await walk([Vector3(0.6, 0, -20), Vector3(0.2, 0, -30), Vector3(-0.8, 0, -38), Vector3(1.4, 0, -44.0)]), "up the avenue, in what's left of it")
	check(not L.stand.on, "there's no newsstand to speak of")
	await tune(THEN)
	check(await walk([Vector3(3.5, 0, -44.0)]), "there is in 1923")
	await use(L.stand)
	check(await until(func(): return L.stage == 3 and L.mode == "walk", 90.0), "Nibs goes to the station")
	check(L.crew.nibs.position.z < -100.0, "Nibs waits on the platform")

# ---- 2: the Exchange, and the three horns on the plaza ----------------------------------------------------------------------
func _exchange_and_plaza() -> void:
	print(" the Exchange")
	await load_level(3)
	Game.set_meta("no_hosts", true)
	check(await walk([Vector3(1.0, 0, -33), Vector3(-4.4, 0, -24.7)]), "down to the Exchange")
	await walk([Vector3(-11.0, 0, -24.7)], 3.0)
	check(L.player.position.x > -8.0, "it's a wall, in 1923")
	await walk([Vector3(-5.0, 0, -17.4), Vector3(-11.0, 0, -17.4)], 4.0)
	check(L.player.position.x > -8.2, "and the door's bolted")
	check(await walk([Vector3(-4.4, 0, -24.7)]), "back to the hole that isn't there yet")
	await tune(AFTER)
	check(await walk([Vector3(-9.6, 0, -24.7), Vector3(-11.6, 0, -20.6)]), "in through it, in Ashfall")
	await use(L.board)
	check(L.mode == "walk", "the board's dead")
	await tune(MARS)
	await use(L.board)
	check(L.mode == "walk", "and full of sand")
	await tune(THEN)
	await use(L.board)
	check(await until(func(): return L.mode == "enter", 90.0), "Number, please. The horns spell it out")
	check(L.look.jacks[0].text == "W" and L.hud.choices.size() == 6, "six jacks")
	var wrong: String = ["W", "M", "R"].filter(func(c): return c != L.run.order[0])[0]
	await choose(wrong)
	check(L.run.faults == 1 and L.mode == "walk", "a wrong jack drops the call")
	await until(func(): return not Radio.busy(), 12.0)
	await use(L.board)
	check(await until(func(): return L.mode == "enter", 30.0), "a second try skips the small talk")
	for c: String in L.run.order:
		await choose(c)
	check(await until(func(): return L.stage == 4 and L.mode == "walk", 90.0), "the hoist brings Kepler down")
	check(L.look.cage.position.y < 0.5, "all the way")
	check(not Patches.have("number_please"), "no first-try patch after a wrong jack")
	Game.set_meta("no_hosts", true)
	L.silence()
	check(await walk([Vector3(-10.4, 0, -17.4), Vector3(-5.0, 0, -17.4)]), "out by the front door")
	print(" the plaza")
	check(await walk([Vector3(0.3, 0, -13.4)]), "back to the hoarding")
	await tune(AFTER)
	check(await walk([Vector3(0.3, 0, -8.0), Vector3(-6.0, 0, -5.0)]), "and through it")
	check(not L.thumbs.on, "Ares can't hear him over his own show")
	var west: Vector3 = L.boxes[0].global_position
	var east: Vector3 = L.boxes[1].global_position
	await tune(THEN)
	check(await _near(west), "to the west horn")
	await use(L.boxes[0])
	check(L.run.cut.is_empty(), "padlocked")
	await tune(AFTER)
	await use(L.boxes[0])
	check(0 in L.run.cut, "the padlock's rusted through in Ashfall")
	await tune(THEN)
	check(await walk([Vector3(-7.6, 0, 8.6), Vector3(-2.0, 0, 9.6), Vector3(7.2, 0, 12.8), Vector3(14.6, 0, 13.0)]), "round to the east horn")
	check(await _near(east), "beside it")
	await tune(AFTER)
	await use(L.boxes[1])
	check(not 1 in L.run.cut, "there's no electric in Ashfall")
	await tune(THEN)
	await use(L.boxes[1])
	check(1 in L.run.cut, "there is in 1923")
	check(await walk([Vector3(22.0, 0, 12.6), Vector3(25.0, 0, 6.6)]), "round the back of the bandstand")
	check(L.dial.rise(MARS, L.player.position) > 0.3, "where the sand will be over his boots")
	await tune(MARS)
	check(L.player.position.y > 0.3, "and it comes up under him")
	check(await walk([Vector3(20.8, 0, 6.8)], 12.0, false, 0.5), "up the dune")
	check(L.player.position.y > 3.0, "it's a good way up")
	check(await hop(Vector3(16.2, 5.1, 7.0), true), "and over onto the roof")
	check(await walk([L.boxes[2].global_position + Vector3(0.9, 0, -0.5)], 8.0, false, 0.6), "to the switch")
	await use(L.boxes[2])
	check(L.run.cut.size() == 3, "three horns off the air")
	await walk([Vector3(9.4, 0, 1.0), Vector3(7.4, 0, 3.0)], 10.0)
	check(L.player.position.y < 1.2, "down again")
	await tune(THEN)
	check(await walk([Vector3(7.6, 0, 7.0)]), "to the bandstand steps")
	check(L.thumbs.on, "he can hear now")
	await use(L.thumbs)
	check(await until(func(): return L.stage == 5 and L.mode == "walk", 90.0), "Ares heads for the station")
	check(L.look.tower_gate[0].position.y < -10.0, "and the gate's open")

func _near(p: Vector3) -> bool:
	var c := Vector3(0, 0, 3.0)
	var q := p + (Vector3(c.x, 0, c.z) - Vector3(p.x, 0, p.z)).normalized() * 1.3
	return await walk([q], 20.0, false, 0.5)

# ---- 3: up the clock ----------------------------------------------------------------------------------------------------------
func _climb() -> void:
	print(" the climb")
	await load_level(5, {"cut": [0, 1, 2]})
	Game.set_meta("no_hosts", true)
	var up: Array = L.look.steps
	var r1 := 2.95
	check(await walk([MorphCity.corner(0, r1), MorphCity.corner(1, r1), MorphCity.corner(2, r1), MorphCity.corner(3, r1), MorphCity.corner(4, r1)], 14.0, false, 0.45), "once round on the stairs, in 1923")
	await tick(0.4)
	check(L.landing == 1 and L.player.position.y > 5.8, "the first landing")
	# off the edge, on purpose
	var c: Vector3 = L.player.position
	await walk([c + Vector3(-1.6, 0, 1.6)], 3.0, false, 0.3)
	check(await until(func(): return L.run.falls == 1 and L.mode == "walk", 6.0) and L.player.position.y > 5.8, "you don't land, in dreams")
	await tick(0.8)
	await tune(MARS)
	var slabs := up.filter(func(s): return s[1] == 2 and s[0].y < 12.3)
	check(slabs.size() == 10, "ten stones hanging in the air")
	var ok := true
	for s: Array in slabs:
		ok = await hop(s[0]) and ok
	var l2: Vector3 = MorphCity.corner(0, 3.3) + Vector3.UP * 12.2
	ok = await hop(l2) and ok
	await tick(0.4)
	check(ok and L.landing == 2, "across them, on Mars")
	await tune(AFTER)
	var rest := up.filter(func(s): return s[0].y > 12.4)
	for s: Array in rest:
		if int(s[1]) >= 0 and L.dial.at != int(s[1]):
			await tune(int(s[1]))
		ok = await hop(s[0]) and ok
		if not ok:
			print("      missed ", s, " at ", L.player.position)
			break
	await tick(0.4)
	check(ok and L.landing == 3, "one flight on each, and the top")
	check(await walk([Vector3(-1.9, 0, 4.9), Vector3(-1.0, 0, 4.4), Vector3(0.4, 0, 2.4)], 6.0, false, 0.4), "onto the gallery")
	check(L.player.position.y > 18.2, "still up there")
	await use(L.seat)
	check(await until(func(): return L.stage == 6 and L.mode == "walk", 160.0), "she's asleep, and the clock's started")
	check(L.addie.sleepy > 0.95, "sound asleep")
	print(" and down")
	Game.set_meta("no_hosts", true)
	var fastest := 0.0
	var t := 0.0
	L.player.face(-PI * 0.75 + PI * 1.5, 0.0)
	await hop(L.player.position + Vector3(-0.8, 0, 0.0))
	L.player.face(PI * 0.75, 0.0)
	while not (L.player.is_on_floor() and L.player.position.y < 1.3) and t < 30.0:
		Controls.bot_move = Vector2(0, 1 if L.player.is_on_floor() else 0)
		await get_tree().physics_frame
		fastest = minf(fastest, L.player.velocity.y)
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	check(L.player.position.y < 1.3 and fastest < -2.0 and fastest > -4.6, "he never lands very hard (%.1f, at %s)" % [fastest, L.player.position])

# ---- 4: twelve strikes, the train, and three ways to say goodnight --------------------------------------------------------------
func _home() -> void:
	print(" the run")
	await load_level(6, {"cut": [0, 1, 2], "cards": [0, 1, 2]})
	Game.set_meta("no_hosts", true)
	check(L.look.hoarding[0].position.y < -10.0, "Zebra's opened the street")
	var turned := [0]
	L.dial.turning.connect(func(_to, _from): turned[0] += 1)
	var way := [Vector3(0.4, 0, -7.6), Vector3(0.4, 0, -12.6), Vector3(0.2, 0, -20), Vector3(0.0, 0, -31), Vector3(-0.9, 0, -39.5), Vector3(-3.2, 0, -47), Vector3(-3.4, 0, -53), Vector3(-3.2, 0, -66), Vector3(-0.6, 0, -72), Vector3(0, 0, -81), Vector3(0, 0, -88), Vector3(-6, 0, -95), Vector3(-15.6, 0, -104.9)]
	for p: Vector3 in way:
		# a person who meets a wall changes the station
		if not await walk([p], 30.0, true, 1.1):
			for s: int in [AFTER, THEN, MARS]:
				if s != L.dial.at and L.dial.clear(s, L.player.global_position):
					await tune(s)
					if await walk([p], 14.0, true, 1.1):
						break
	check(L.player.position.distance_to(Vector3(-15.6, 0.9, -104.9)) < 2.0, "all the way to the platform")
	check(turned[0] >= 4, "the clock threw the dial %d times on the way" % turned[0])
	check(L.tolls >= 5 and L.tolls <= 13, "%d strikes" % L.tolls)
	check(L.goal() == L.cab, "the arrow points to the train")
	await use(L.cab)
	check(await until(func(): return L.mode == "ride", 60.0), "all aboard")
	print(" the ride")
	check(L.crew.values().all(func(b): return b.get_parent() == L.look.train), "all seven of them on it")
	await tick(16.0)
	var x0: float = L.look.train.position.x
	check(x0 > 30.0, "the train's moving")
	# he can walk about in it while it goes
	var rel: float = L.player.position.x - x0
	L.player.face(PI * 0.5, 0.0)
	Controls.bot_move = Vector2(0, 1)
	await tick(1.6)
	Controls.bot_move = Vector2.ZERO
	var rel2: float = L.player.position.x - L.look.train.position.x
	check(rel2 < rel - 1.0 and L.player.is_on_floor() and L.player.position.y > 0.9, "and he can walk down the coach (%.1f m)" % (rel - rel2))
	var saw := {L.dial.at: true}
	L.dial.turning.connect(func(to, _from): saw[to] = true)
	check(await until(func(): return L.mode == "choose", 160.0), "WMRD asks for a request")
	check(saw.size() == 3, "past all three worlds")
	check(absf(L.look.train.position.x - 390.0) < 1.0 and L.dial.at == MARS, "and it stops by the rover")
	check(L.hud.choices.size() == 3, "three cards give a third answer")
	await choose("Read them the weather")
	check(await until(func(): return L.book.get("ends", []).has("weather"), 90.0), "read them the weather")
	check(Patches.have("dial"), "Off the Dial patch")
	check(not L.book.has("run"), "the trip is put away")
	# again, the other two ways
	for how: String in ["request", "goodnight"]:
		await tick(3.0)
		await load_level(7, {"cut": [0, 1, 2]})
		check(L.stage == 7 and L.crew.ares.position.z < -100.0, "resumed at the station")
		L._board()
		check(await until(func(): return L.mode == "ride", 60.0), "aboard")
		check(await until(func(): return L._riding, 10.0), "under way")
		L.look.train.position.x += 300.0
		L.player.position.x += 300.0
		check(await until(func(): return L.mode == "choose", 160.0), "WMRD asks again")
		check(L.hud.choices.size() == 2, "no weather without the cards")
		await choose(L.ENDS[how][0])
		check(await until(func(): return L.book.get("ends", []).has(how), 90.0), "signed off: " + how)
	check(Patches.have("midnight"), "all three sign-offs")
