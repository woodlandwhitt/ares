extends Node
## Plays chapter 4 with no screen: sets the valves, counts, sweeps, reads, visits everyone, and works out who's talking.
## args: checkpoint honest|kind told|untold
var bad := 0
var L: Node
var said: Array[String] = []

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var cp := int(a[0]) if a.size() > 0 else 0
	var honest: bool = a.size() < 2 or a[1] != "kind"
	Game.testing = true
	Game.settings.difficulty = int(a[3]) if a.size() > 3 else 1
	Radio.clear()
	Voice.started.connect(func(_l, id, _at): said.append(id))
	Game.checkpoint = cp
	Game.progress.done = {"told_door": a.size() > 2 and a[2] == "told", "words": 1}
	preload("res://tests/story.gd").begin()
	L = load("res://scenes/arrival.tscn").instantiate()
	add_child(L)
	if cp == 0: await _morning()
	if cp <= 1: await _box()
	if cp <= 2: await _apart(honest)
	if cp <= 3: await _pages()
	await _ask()
	print("   FAILED %d" % bad if bad else "   all good")
	preload("res://tests/story.gd").end("climb")
	get_tree().quit(1 if bad else 0)

func check(ok: bool, s: String) -> void:
	if not ok: bad += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", s])

func until(f: Callable, secs: float, s: String) -> void:
	var t := 0.0
	while not f.call() and t < secs:
		await get_tree().process_frame
		t += 1.0 / 60.0
	check(f.call(), "%s (%.0fs)" % [s, t])

func aim(at: Vector3) -> void:
	var d: Vector3 = at - L.player.cam.global_position
	L.player.face(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))

func go(at: Vector3, near := 1.2, secs := 30.0) -> bool:
	var t := 0.0
	while t < secs:
		var d: Vector3 = at - L.player.global_position
		d.y = 0
		if d.length() < near:
			break
		L.player.face(atan2(-d.x, -d.z))
		Controls.bot_move = Vector2(0, 1)
		if t > 6.0 and fmod(t, 2.0) < 0.5:
			Controls.bot_move = Vector2(1, 0.6)         # round whatever's in the way
		await get_tree().process_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	aim(at)
	await get_tree().process_frame
	await get_tree().process_frame
	return t < secs

func _morning() -> void:
	print("the morning")
	await until(func(): return L.hud.playing, 30.0, "you're up")
	check(L.book.want > 0.5, "the binder's in your hands")
	# move it: a finger drags it, two make it bigger
	var s: Vector2 = get_viewport().get_visible_rect().size
	await until(func(): return L.book.up > 0.9, 3.0, "it comes up")
	var fits: bool = L.book.H * L.book.sheet.scale.y < s.y and L.book.W * L.book.sheet.scale.x < s.x
	check(fits, "all of it's on the screen: %d by %d of %d by %d" % [L.book.W * L.book.sheet.scale.x, L.book.H * L.book.sheet.scale.y, s.x, s.y])
	_finger(0, s * 0.5, true)
	_drag(0, s * 0.5 + Vector2(-200, 40), Vector2(-200, 40))
	check(L.book.at.distance_to(Vector2(-200, 40)) < 1.0, "it goes where it's dragged")
	_finger(1, s * 0.5 + Vector2(100, 40), true)
	_drag(1, s * 0.5 + Vector2(220, 40), Vector2(120, 0))
	check(L.book.zoom > 1.3, "two fingers make it %.2f times the size" % L.book.zoom)
	_finger(1, s * 0.5 + Vector2(220, 40), false)
	_finger(0, s * 0.5 + Vector2(-200, 40), false)
	L.ability()
	await until(func(): return L.book.up < 0.1, 3.0, "and it goes away")
	await go(L.camp.rig.to_global(Vector3(0, 0, 1.4)), 0.5)
	aim(L.camp.rig.to_global(Vector3(0, 1.2, 0)))
	await get_tree().process_frame
	L.ability()
	check(L.book.spread == Casebook.AIR, "Page It opens the recycler's page")
	L.bot = true
	for i in 3:
		aim(L.things.valves[i].global_position)
		await until(func(): return L.valve > i, 25.0, "valve %d at %d" % [i + 1, L.book.valves[i]])
		aim(L.things.valves[mini(i + 1, 2)].global_position)
	L.bot = false
	if L.book.want > 0.5: L.ability()
	await go(L.look.mast.global_position, 1.9)
	aim(L.things.mast.global_position)
	await get_tree().process_frame
	await get_tree().process_frame
	check(L.player.target == L.things.mast, "the mast's in reach")
	L._count_calls()
	await until(func(): return L.seen_calls, 20.0, "the calls are written down")
	await go(L.look.on_ground(0.0, -6.8), 0.6)
	for i in L.crates.size():
		if L.crates[i].global_position.distance_to(L.player.global_position) > 4.6:
			await go(L.crates[i].global_position, 2.6)
		var t := 0.0
		while not i in L.counted and t < 4.0:
			aim(L.crates[i].global_position + Vector3.UP * 0.3)
			await get_tree().process_frame
			t += 1.0 / 60.0
	check(L.counted.size() == 5, "five crates: %s" % str(L.counted))
	await until(func(): return L.stage == 1, 30.0, "one's missing")

func _finger(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	L.book.touch(e)

func _drag(i: int, p: Vector2, r: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	e.relative = r
	L.book.touch(e)

func _box() -> void:
	print("the box")
	await until(func(): return L.hud.playing and L.stage == 1, 30.0, "looking for it")
	await go(L.heap.center, 1.9)
	aim(L.heap.center + Vector3.UP * 0.2)
	var was: float = L.heap.cover()
	L.bot = true
	await until(func():
		aim(L.heap.center + Vector3(randf_range(-0.6, 0.6), randf_range(0.0, 0.4), randf_range(-0.4, 0.4)))
		return L.stage == 2, 30.0, "the leaves come off, %d%% covered to begin with" % int(was * 100))
	L.bot = false
	await until(func(): return L.things.box.on, 5.0, "the seal")
	await until(func(): return "g24" in Radio.log_, 40.0, "the last of the jokes")
	L._open_box()
	await until(func(): return L.stage == 3 and L.book.up > 0.9, 30.0, "the letter's open")
	check(L.player.looking and L.book.held, "you can look round, and move it")
	await until(func(): return L.stage == 4, 150.0, "everybody's gone off on their own")
	check(int(Game.progress.done.words) == 2, "page 40 has two words")

func _apart(honest: bool) -> void:
	print("apart")
	await until(func(): return L.stage == 4 and L.player.free, 20.0, "on your feet")
	for k in ["nibs", "reg", "buttons", "kepler", "ares"]:
		var ok := await go(L.crew[k].global_position, 1.9, 40.0)
		aim(L.things["to_" + k].global_position)
		await get_tree().process_frame
		await get_tree().process_frame
		if not (ok and L.player.target == L.things["to_" + k]):
			print("       at %s, wants %s, on %s, target %s" % [L.player.global_position, L.things["to_" + k].global_position, L.things["to_" + k].on, L.player.target.global_position if L.player.target else null], " ", L.player.target.label if L.player.target and "label" in L.player.target else "", " ok ", ok, " climbing ", L.player._climbing, " ground ", L.look.height(L.player.global_position.x, L.player.global_position.z))
			for i in L.player.get_slide_collision_count():
				var c: KinematicCollision3D = L.player.get_slide_collision(i)
				print("       touching ", c.get_collider().get_parent().name, "/", c.get_collider().name, " ", c.get_collider().global_position, " normal ", c.get_normal(), " at ", c.get_position())
		check(ok and L.player.target == L.things["to_" + k], "reached %s" % k)
		L._visit(k)
		if k == "ares":
			await until(func(): return not L.hud.choices.is_empty(), 20.0, "he asks")
			L.hud._pick(0 if honest else 1)
		await until(func(): return k in L.visited and not L._busy, 45.0, "talked to %s" % k)
	check(said.has("g54") != said.has("g55"), "one of the two, not both")
	check(("g54" if Game.progress.done.told_door else "g55") in Radio.log_, "Reg remembers what he told them last night")
	check(("g61" if honest else "g63") in Radio.log_, "and Ares heard what you chose")
	await until(func(): return L.things.sit.on, 5.0, "there's room next to Gary")
	await go(L.things.sit.global_position, 1.5)
	L._write()
	await until(func(): return L.stage == 5 and L.book.up > 0.9, 60.0, "sat with him, and started a page")

func _pages() -> void:
	print("the pages")
	await until(func(): return L.stage == 5 and L.book.up > 0.9, 10.0, "the board")
	L.book.pick("tape")
	L.book.pick("log")
	await until(func(): return not L._busy, 10.0, "those can both be true")
	check(L._round == 0 and L.book.solved.is_empty(), "wrong ones don't count")
	# touch the cards where they're drawn
	for p in [["first", "photo"], ["weld", "call"], ["hearts", "call"]]:
		for k in p:
			var i: int = L.book.cards.find(k)
			var q: Vector2 = L.book._cell(i).get_center() - Vector2(L.book.W, L.book.H) * 0.5
			var at: Vector2 = L.book.sheet.get_transform() * q
			_finger(0, at, true)
			_finger(0, at, false)
			await get_tree().process_frame
		var n: int = L.book.solved.size()
		await until(func(): return (not L._busy and L.stage == 5) or L.stage == 6, 30.0, "%s can't be true with %s (%d)" % [p[0], p[1], n])
	check(L.book.solved.size() == 3, "three contradictions")

func _ask() -> void:
	print("asking it")
	await until(func(): return L.stage == 6 and L.hud.action != "", 60.0, "at the mast")
	for i in 3:
		L.bot = true
		await until(func(): return L.book.want > 0.5 and not L._busy, 40.0, "it answers")
		L.bot = false
		if i == 0:
			L._sourced(0)
			await until(func(): return not L._busy, 15.0, "wrong place: it says it again")
			check("g92" in said and said.count("x2") == 2, "'Listen to the voice', and it says it again")
		var truth: Array = [L.PLACES[0], L.PLACES[2], L.PLACES[3]][i]
		L._sourced(L.book.sources.find(truth))
		await until(func(): return L.question == i + 1, 20.0, "that's where it heard it")
	await until(func(): return L.stage == 7, 20.0, "off")
	L.bot = true
	await until(func(): return L.over, 40.0, "and it's still talking")
