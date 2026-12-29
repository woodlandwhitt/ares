extends Node
## Plays chapter 3 with no screen: squeezes in, reads the warning that isn't blinking (and once ignores it), opens the pack,
## pulls three latches, is caught by a parachute, and then is Reg.
var bad := 0
var L: Node
var pack := "will"
var wrong_way := true

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var cp := int(a[0]) if a.size() > 0 else 0
	pack = a[1] if a.size() > 1 else "will"
	Game.settings.difficulty = 1
	Game.checkpoint = cp
	Game.progress.done = {}
	preload("res://tests/story.gd").begin()
	L = load("res://scenes/wreck.tscn").instantiate()
	add_child(L)
	if cp == 0:
		await until(func(): return L.player.free, 60.0, "outside, and small")
		L.things.gap.used.call()
		await until(func(): return L.ship != null and L.stage == 1, 10.0, "squeezed in")
	if cp <= 1: await _suits()
	if cp <= 2: await _galley()
	if cp <= 3: await _bunks()
	await _reg()
	print("   FAILED %d" % bad if bad else "   all good")
	preload("res://tests/story.gd").end("arrival")
	get_tree().quit(1 if bad else 0)

func check(ok: bool, s: String) -> void:
	if not ok: bad += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", s])

func until(f: Callable, secs: float, s: String) -> void:
	var t := 0.0
	while not f.call() and t < secs:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	check(f.call(), "%s (%.0fs)" % [s, t])

func go(to: Vector3, close: float, secs: float, s: String, hop := false, loud := true) -> bool:
	var t := 0.0
	var pl: Player = L.player
	var last := pl.global_position
	var still := 0.0
	while t < secs:
		pl = L.player
		var d := Vector2(to.x - pl.global_position.x, to.z - pl.global_position.z)
		if d.length() < close and absf(to.y - pl.global_position.y) < 0.5 and pl.is_on_floor():
			break
		if L._falling: break
		if d.length() > 0.12:
			pl.face(atan2(-d.x, -d.y))
		Controls.bot_move = Vector2(0, minf(1.0, d.length() * 3.0))
		still = still + 1.0 / 60.0 if pl.global_position.distance_to(last) < 0.01 else 0.0
		last = pl.global_position
		if (still > 0.15 or (hop and to.y > pl.global_position.y + 0.3)) and pl.is_on_floor() and int(t * 60) % 24 == 0:
			Controls._tapped["jump"] = 3
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	pl = L.player
	var off := Vector2(to.x - pl.global_position.x, to.z - pl.global_position.z).length()
	var ok := off < close + 0.3 and absf(to.y - pl.global_position.y) < 0.6
	if loud or not ok:
		check(ok, "%s (%.0fs)%s" % [s, t, "" if ok else "  stuck at %s" % pl.global_position.snappedf(0.1)])
	return ok

func use(k: String, s: String) -> void:
	var t: Thing = L.things[k]
	var d := L.player.cam.global_position.distance_to(t.global_position) as float
	check(t.on and d < t.reach + 0.6, "%s: within reach (%.2f of %.2f)" % [s, d, t.reach + 0.6])
	t.used.call()

func _suits() -> void:
	print("Nibs: the suit room")
	await go(Vector3(2.5, 3.0, 1.5), 0.4, 20.0, "along the duct")
	await until(func(): return L._said.has("suit"), 2.0, "there's a suit down there")
	await go(Vector3(2.5, 0.0, -3.5), 0.5, 15.0, "down into the suit room")
	check(L.player.cam.global_position.distance_to(L.things.suits.global_position) > 1.0, "the latch is too high from the floor")
	await go(Vector3(6.4, 0, -2.0), 0.4, 10.0, "to the locker")
	await go(Vector3(7.7, 1.0, -2.5), 0.4, 12.0, "up on it", true)
	await go(Vector3(7.72, 1.0, -2.8), 0.25, 6.0, "to its edge")
	use("suits", "the first latch")
	await until(func(): return L.stage == 2 and L.player.free, 8.0, "one latch")
	await go(Vector3(5.2, 0, -3.95), 0.3, 12.0, "to the boxes")
	await go(Vector3(5.6, 0.5, -4.4), 0.35, 10.0, "up one", true)
	await go(Vector3(6.4, 0.9, -4.4), 0.35, 10.0, "up two", true)
	await go(Vector3(6.95, 1.4, -4.7), 0.35, 10.0, "up three", true)
	use("suits_out", "the vent")
	await until(func(): return L.player.free and L.player.global_position.y > 2.9, 6.0, "back in the ducts")

func _galley() -> void:
	print("Nibs: the galley")
	if L.player.global_position.y < 2.0:
		await go(Vector3(5.2, 0, -3.95), 0.3, 12.0, "to the boxes")
		await go(Vector3(5.6, 0.5, -4.4), 0.35, 10.0, "up one", true)
		await go(Vector3(6.4, 0.9, -4.4), 0.35, 10.0, "up two", true)
		await go(Vector3(6.95, 1.4, -4.7), 0.35, 10.0, "up three", true)
		use("suits_out", "the vent")
		await until(func(): return L.player.free and L.player.global_position.y > 2.9, 6.0, "back in the ducts")
	await go(Vector3(6.5, 3, 1.5), 0.3, 12.0, "round the corner")
	await go(Vector3(8.6, 3, 1.5), 0.3, 12.0, "to the fan")
	await go(Vector3(11.0, 3, 1.5), 0.3, 3.0, "it won't let you past", false, false) if false else null
	use("pack", "the pack")
	await until(func(): return not L.hud.choices.is_empty(), 25.0, "what's in it")
	if pack == "umbrella":
		L.hud._pick(0)
		await until(func(): return L.things.pack.on, 12.0, "so much for the umbrella")
		use("pack", "the pack again")
		await until(func(): return not L.hud.choices.is_empty(), 25.0, "what's left in it")
		check(L.hud.choices.size() == 2, "no umbrella now")
		L.hud._pick(1)
	else:
		L.hud._pick(L.hud.choices.find({"will": "The will", "parachute": "A parachute"}[pack]))
	await until(func(): return L.ship.fan_speed < 0.05, 8.0, "the fan stops")
	await go(Vector3(12.5, 3, 1.5), 0.3, 20.0, "past it")
	await until(func(): return L._said.has("looking"), 3.0, "it's looking up")
	await until(func(): return L._said.has("forkA"), 3.0, "three ways on")
	var z := {"a0": -0.5, "a1": 1.5, "a2": 3.5}
	if wrong_way:
		var wrong: Array = z.keys().filter(func(k): return k != L._safe[0])
		var w: String = wrong[0]
		await go(Vector3(12.5,3,z[wrong[1]]),0.25,8.0,"one panel too far")
		L.player.face(-PI*0.5)
		Controls.bot_move = Vector2(0,1)
		await until(func(): return L._dropping,5,"rim within reach")
		Controls.bot_move = Vector2.ZERO
		Controls.press("jump")
		await until(func(): return L.player.free and not L._dropping,2,"caught the rim")
		Controls.release("jump")
		check(L.ship.weak[wrong[1]].gone and L.player.global_position.y>=2.94,"back on the duct above the hole")
		await go(Vector3(12.5,3,z[wrong[1]]),0.25,8,"away from the lip")
		await go(Vector3(12.5, 3, z[w]), 0.25, 8.0, "to the wrong one")
		await go(Vector3(15.5, 3, z[w]), 0.3, 6.0, "", false, false) if false else await _walk_off(z[w])
		await until(func(): return L._said.has("reminded") and L.player.free and not L._falling, 14.0, "that was the real one")
	check(L._real == "ONLY THE %s ONE HOLDS" % L.LANES[L._safe[0]], "it says %s" % L._real)
	await go(Vector3(12.5, 3, 1.5), 0.4, 8.0, "back at the fork")
	await go(Vector3(12.5, 3, z[L._safe[0]]), 0.25, 8.0, "to the right one")
	await go(Vector3(16.5, 3, z[L._safe[0]]), 0.25, 10.0, "and over")
	await go(Vector3(16.5, 3, -1.5), 0.3, 10.0, "north")
	await go(Vector3(16.5, 0, -3.5), 0.6, 12.0, "down into the galley")
	await go(Vector3(10.6, 0, -2.4), 0.4, 14.0, "to the far wall")
	await go(Vector3(9.67, 1.0, -2.45), 0.25, 12.0, "up on the cabinet", true)
	await go(Vector3(9.67, 1.0, -2.75), 0.2, 6.0, "to its edge")
	use("galley", "the second latch")
	await until(func(): return L.stage == 3 and L.player.free, 8.0, "two latches")

func _walk_off(z: float) -> void:
	var t := 0.0
	while not L._falling and t < 6.0:
		L.player.face(-PI * 0.5)
		Controls.bot_move = Vector2(0, 1)
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	check(L._falling, "the floor goes (%.1fs)" % t)

func _bunks() -> void:
	print("Nibs: the bunks")
	await go(Vector3(14.6, 0, -5.4), 0.4, 14.0, "to the counter")
	await go(Vector3(14.6, 0.92, -6.6), 0.35, 10.0, "up on it", true)
	await go(Vector3(15.6, 1.24, -6.55), 0.3, 10.0, "along", true)
	await go(Vector3(16.45, 2.0, -6.6), 0.3, 10.0, "up on the fridge", true)
	use("galley_out", "the vent")
	await until(func(): return L.player.free and L.player.global_position.y > 2.9, 6.0, "back in the ducts")
	await go(Vector3(20.5, 3, -6.5), 0.3, 12.0, "east")
	await go(Vector3(20.5, 3, -4.6), 0.3, 12.0, "three more ways on")
	await until(func(): return L._said.has("forkB"), 3.0, "another fork")
	var x: float = {"b0": 18.5, "b1": 20.5, "b2": 22.5}[L._safe[1]]
	await go(Vector3(x, 3, -4.5), 0.25, 8.0, "the %s one" % L.LANES[L._safe[1]])
	await go(Vector3(x, 3, -0.5), 0.25, 10.0, "over")
	await go(Vector3(20.5, 3, -0.5), 0.25, 8.0, "back to the middle")
	await go(Vector3(20.5, 3, 6.5), 0.3, 12.0, "south")
	await go(Vector3(17.5, 3, 6.5), 0.3, 12.0, "to the edge")
	L.bot = true
	Controls.bot_move = Vector2(0, 1)
	L.player.face(PI * 0.5)
	await until(func(): return L._said.has("jumped"), 5.0, "deploying")
	Controls.bot_move = Vector2.ZERO
	await until(func(): return L.player.free and L.player.is_on_floor() and L.hud.chute < 0.1 and not L._caught_in, 20.0, "out from under it")
	await go(Vector3(9.6, 0, 6.2), 0.4, 14.0, "across the bunks")
	await go(Vector3(8.45, 0.5, 6.6), 0.3, 10.0, "up one", true)
	await go(Vector3(8.35, 1.0, 5.9), 0.3, 10.0, "up two", true)
	use("bunks", "the third latch")
	await until(func(): return L.stage == 5, 40.0, "the door opens, and you're Reg")

func _reg() -> void:
	print("Reg")
	await until(func(): return L.stage >= 5 and L.player.free, 20.0, "eyes at 1.3 m")
	var way := {"suits": [Vector3(4.5, 0, 1.2), Vector3(4.5, 0, -1.6)], "galley": [Vector3(13, 0, 1.2), Vector3(13, 0, -1.9)], "bunks": [Vector3(12, 0, 1.2), Vector3(12, 0, 5.9)]}
	for r: String in ["galley", "suits", "bunks"] if L.stage == 5 else []:
		await go(way[r][0], 0.4, 20.0, "to the %s" % r)
		await go(way[r][1], 0.4, 12.0, "in")
		for i in 3:
			L.things["%s%d" % [r, i]].used.call()
			await until(func(): return not L.things["%s%d" % [r, i]].on and L.quiet() and not Radio.busy(), 30.0, "%s, thing %d" % [r, i + 1])
		await get_tree().create_timer(0.5).timeout
		check(L.hud.touch.buttons.ability[3], "Last Rounds is ready")
		L.ability()
		await until(func(): return L.echoes.has(r) and L.echoes[r].form > 0.95, 8.0, "the dust stands up")
		await _count(r)
		await until(func(): return not L.hud.choices.is_empty(), 8.0, "a question")
		var n: int = L.hud.choices.size()
		L.hud._pick(0)
		await until(func(): return L.hud.choices.size() == n - 1, 20.0, "not that")
		L.hud._pick(n - 2)
		await until(func(): return L.rooms[r] == 9 and not L._busy, 40.0, "the %s, read" % r)
		await go(way[r][1], 0.5, 14.0, "back to the door")
		await go(way[r][0], 0.5, 10.0, "to the hall")
	await until(func(): return L.stage == 6 and L._said.has("door"), 20.0, "one more door")
	await go(Vector3(17.8, 0, 1.2), 0.5, 20.0, "down the hall")
	await get_tree().create_timer(0.3).timeout
	L.ability()
	await until(func(): return L.echoes.has("hall") and L.echoes.hall.form > 0.95, 8.0, "the dust stands up")
	await _count("hall")
	await until(func(): return L.stage == 7, 20.0, "welded from this side")
	await until(func(): return "p01" in Radio.log_, 40.0, "is anyone there")
	await until(func(): return not L.hud.choices.is_empty(), 50.0, "survivors, everyone thinks")
	L.hud._pick(randi() % 2)
	await until(func(): return L.over, 30.0, "you %s" % "decide")
	check(Game.progress.done.get("wreck", false) and (int(Game.progress.done.get("words", 0)) == 1 or Game.checkpoint == 5), "chapter 3 done, and one more word")

func _count(r: String) -> void:
	var e: Node = L.echoes[r]
	for f in e.figures:
		var t := 0.0
		while not f.seen and t < 6.0:
			var d: Vector3 = f.head - Vector3(0, 0.25, 0) - L.player.cam.global_position
			if d.length() > 6.6:
				Controls.bot_move = Vector2(0, 1)
			else:
				Controls.bot_move = Vector2.ZERO
			L.player.face(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
			await get_tree().process_frame
			t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	check(e.counted == e.figures.size(), "%d people" % e.counted)
