extends "res://tests/basin_run.gd"
## Off the Dial: a robot falls asleep on watch, finds the crew in 1923 Meridian, and signs WMRD off three ways.
func load_level() -> void:
	if L:
		L.silence()
		L.queue_free()
		await get_tree().process_frame
		Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
	L = load("res://scenes/meridian.tscn").instantiate()
	add_child(L)
	await tick(0.4)

func tap(key: String) -> void:
	Controls.press(key)
	await tick(0.08)
	Controls.release(key)
	await tick(0.08)

func use_item(obj: Thing, from := Vector3.INF) -> void:
	var p := obj.global_position + (from if from != Vector3.INF else Vector3(1.6, 0, 0))
	p.y = 0.15 if obj.global_position.y < 2.5 else obj.global_position.y
	L.player.global_position = p
	L.player.velocity = Vector3.ZERO
	await tick(0.1)
	var d: Vector3 = obj.global_position - L.player.global_position
	L.player.face(atan2(-d.x, -d.z), 0.0)
	await tick(0.3)
	check(L.player.target == obj, "in reach of " + obj.label)
	await tap("use")

func finish() -> void:
	print("   FAILED %d" % bad if bad else "   all good")
	get_tree().quit(1 if bad else 0)

## On foot, the way a person would go: turn to the next place and push the stick. False if it gets stuck.
func walk(points: Array, secs := 40.0) -> bool:
	for p: Vector3 in points:
		var t := 0.0
		var best := INF
		var still := 0.0
		while true:
			var d: Vector3 = p - L.player.global_position
			d.y = 0.0
			if d.length() < 0.9:
				break
			if d.length() < best - 0.05:
				best = d.length()
				still = 0.0
			else:
				still += 1.0 / 60.0
			if t > secs or still > 4.0:
				Controls.bot_move = Vector2.ZERO
				print("      stuck at ", L.player.global_position, " going to ", p)
				return false
			L.player.face(atan2(-d.x, -d.z), 0.0)
			Controls.bot_move = Vector2(0, 1)
			await get_tree().physics_frame
			t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	return true

func until(f: Callable, secs: float) -> bool:
	var t := 0.0
	while t < secs and not f.call():
		await tick(0.25)
		t += 0.25
	return f.call()

func _ready() -> void:
	Game.testing = true
	Game.settings.reduced_flash = true
	Game.settings.difficulty = 1
	Game.progress = {"chapter": "", "checkpoint": 0, "done": {}, "said": [], "heard": [], "back": {}, "bones": 0}
	await load_level()
	check(L.look.horn_tops.size() == 7 and L.look.jacks.size() == 6, "seven horns and six jacks")
	check(L.look.hands.size() >= 10, "clocks with hands")
	check(L.hosts.size() == 3 and L._crowd.size() == 6, "suits in town")
	check(await until(func(): return L.mode == "walk", 120.0), "the cold open hands over")
	check(L.player.is_on_floor(), "standing on Harbor Street")
	check(L.run.opened, "the cold open only plays once")
	# every place the story sends you, on foot
	Game.set_meta("no_hosts", true)
	check(await walk([Vector3(-2, 0, 14), Vector3(-7, 0, 8), Vector3(-7, 0, -3), Vector3(-1, 0, -7)]), "walk up into the plaza, round the tower")
	check(await walk([Vector3(2.5, 0, -30), Vector3(3.6, 0, -44.2)]), "walk up the avenue to the newsstand")
	check(L.player.target == L.stand or L.player.global_position.distance_to(L.stand.global_position) < 2.8, "the newsstand is in reach from the pavement")
	check(await walk([Vector3(-2, 0, -22), Vector3(-6.6, 0, -20.0)]), "walk to the Exchange's switchboard")
	check(await walk([Vector3(-3, 0, -6), Vector3(5, 0, -2), Vector3(7.6, 0, 7.0)]), "walk to the bandstand steps")
	check(await walk([Vector3(9.2, 0, 7.0)]), "climb the bandstand steps")
	check(L.player.global_position.y > 0.6, "up on the bandstand")
	check(await walk([Vector3(7.0, 0, 7.0), Vector3(3, 0, -6), Vector3(2.4, 0, -50), Vector3(2.4, 0, -66), Vector3(0, 0, -70), Vector3(0, 0, -80), Vector3(0, 0, -87), Vector3(0, 0, -92), Vector3(-9.5, 0, -105.0)], 70.0), "walk through Union Station to the train")
	check(L.player.global_position.y > 0.8, "up on the platform")
	check(L.player.global_position.distance_to(L.cab.global_position) < 3.0, "the coach door is in reach")
	Game.remove_meta("no_hosts")
	L._checkpoint()
	await tick(0.3)
	# the rule: a programme on the horns moves the suits, and stops them when it's done
	L._programme("xo58")
	await tick(1.2)
	check(Radio.busy() and L.hosts.any(func(h): return h.walking), "WMRD on the horns moves a suit")
	await tap("ability")
	check(not Radio.busy(), "CUT MIC stops the horn")
	await tick(1.0)
	check(not L.hosts.any(func(h): return h.walking), "and the suits stand still")
	# tuning a horn draws them off
	L.player.global_position = Vector3(6.6, 0.15, -11.0)
	await tick(0.3)
	await tap("ability")
	await tick(1.2)
	check(L.tune_wait > 0.0 and Radio.busy(), "TUNE puts WMRD on the horn overhead")
	await tap("ability")
	await tick(0.5)
	# a request card
	await use_item(L.cards[0], Vector3(1.4, 0, 0))
	check(L.run.cards.size() == 1, "picked up a request card")
	# 1: Nibs
	check(L.goal() == L.stand, "the arrow points to the newsstand")
	await use_item(L.stand, Vector3(-1.6, 0, 0))
	check(await until(func(): return L.stage == 1, 90.0), "Nibs goes to the station")
	check(L.crew.nibs.position.z < -100.0, "Nibs waits on the platform")
	# 2: the switchboard, one wrong jack first
	await use_item(L.board, Vector3(2.0, 0, 0))
	check(await until(func(): return L.mode == "enter", 90.0), "the horns spell out the call")
	check(L.look.jacks[0].text == "W" and L.hud.choices.size() == 6, "six jacks")
	var wrong: String = ["W", "M", "R", "D"].filter(func(c): return c != L.run.order[0])[0]
	L.hud._pick(L.LETTERS.find(wrong))
	await tick(0.4)
	check(L.run.faults == 1 and L.mode == "walk", "a wrong jack drops the call")
	check(Radio.busy(), "and the operator's on the air")
	await tap("ability")
	await use_item(L.board, Vector3(2.0, 0, 0))
	check(await until(func(): return L.mode == "enter", 30.0), "a second try skips the small talk")
	for c in L.run.order:
		L.hud._pick(L.LETTERS.find(c))
		await tick(0.15)
	check(await until(func(): return L.stage == 2, 60.0), "the hoist brings Kepler down")
	check(L.look.cage.position.y < 0.5, "the cage is on the pavement")
	check(not Patches.have("number_please"), "no first-try patch after a wrong jack")
	# 3: the plaza
	check(await until(func(): return L.mode == "walk" and not Radio.busy(), 40.0), "Zebra calls from the rover")
	check(not L.thumbs.on, "Ares can't hear you over his own show")
	for j in 3:
		await use_item(L.boxes[j], Vector3(0, 0, 1.4))
		await tick(0.2)
	check(L.run.cut.size() == 3 and L.thumbs.on, "three horns off the air")
	await use_item(L.thumbs, Vector3(-1.4, 0, 0))
	check(await until(func(): return L.stage == 3, 90.0), "Ares heads for the station")
	await use_item(L.cards[1], Vector3(0, 0, 1.2))
	await use_item(L.cards[2], Vector3(-1.2, 0, 0))
	check(L.run.cards.size() == 3 and Patches.have("request_line"), "all three request cards")
	# 4: the train, and 5: the sign-off
	check(L.goal() == L.cab, "the arrow points to the train")
	await use_item(L.cab, Vector3(0, -0.6, 1.4))
	check(await until(func(): return L.mode == "choose", 120.0), "WMRD asks for a request")
	check(L.hud.choices.size() == 3, "three cards give a third answer")
	check(L.look.train.position.x > 7.0, "the train's moving")
	var x0: float = L.look.train.position.x
	L.hud._pick(2)
	check(await until(func(): return L.book.get("ends", []).has("weather"), 90.0), "read them the weather")
	check(L.look.train.position.x > x0, "still moving")
	check(Patches.have("dial"), "Off the Dial patch")
	check(not L.book.has("run"), "the trip is put away")
	# again, the other two ways
	for how in ["request", "goodnight"]:
		await tick(8.0)
		L.book.run = {"stage": 3, "order": ["D", "R", "M", "W"], "cards": [], "cut": [0, 1, 2], "faults": 0, "rescues": 0, "time": 1.0, "opened": true}
		await load_level()
		check(L.stage == 3 and L.crew.ares.position.z < -100.0, "resumed at the station")
		await use_item(L.cab, Vector3(0, -0.6, 1.4))
		check(await until(func(): return L.mode == "choose", 120.0), "WMRD asks again")
		check(L.hud.choices.size() == 2, "no weather without the cards")
		L.hud._pick(0 if how == "request" else 1)
		check(await until(func(): return L.book.get("ends", []).has(how), 90.0), "signed off: " + how)
	check(Patches.have("midnight"), "all three sign-offs")
	finish()
