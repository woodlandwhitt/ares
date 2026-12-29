extends Node
## Plays the cold open and chapter 1 with no screen: opens its eyes, reads, floats, sweeps the vent, throws the breakers, and is Gary.
var bad := 0
var L: Node

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.settings.difficulty = int(a[1]) if a.size() > 1 else 1
	if a.is_empty() or a[0] in ["opening", "all"]:
		await _opening()
	if a.is_empty() or a[0] in ["launch", "all"]:
		await _launch()
	print("   FAILED %d" % bad if bad else "   all good")
	preload("res://tests/story.gd").end("")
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

func start(n: String, cp := 0) -> void:
	if L:
		preload("res://tests/story.gd").end()
		L.queue_free()
		await get_tree().process_frame
	Radio.clear()
	Game.checkpoint = cp
	Game.progress.done = {}
	preload("res://tests/story.gd").begin()
	L = load("res://scenes/%s.tscn" % n).instantiate()
	add_child(L)

func _opening() -> void:
	print("the cold open")
	await start("opening")
	await until(func(): return L.stage == 1, 40.0, "the broadcast ends on you")
	var t := 0.0
	var opened := 0
	var was := 1.0
	while L.stage == 1 and t < 90.0:
		if L.energy >= 1.0 and L.lids > 0.9: L.bot = true
		if L.spent: L.bot = false
		if was > 0.5 and L.lids <= 0.5: opened += 1
		was = L.lids
		await get_tree().process_frame
		t += 1.0 / 60.0
	check(L.stage == 2, "he gets to his question (%.0fs)" % t)
	check(opened >= 4, "eyes opened %d times, %d things happened" % [opened, L.gag])
	await until(func():
		if L.energy >= 1.0 and L.lids > 0.9: L.bot = true
		if L.spent: L.bot = false
		return not L.hud.choices.is_empty(), 25.0, "you're asked something")
	L.hud._pick(1)
	await until(func(): return L.stage == 3, 65.0, "next question")
	check("o09" in Radio.log_ and "hot14" in Radio.log_ and Game.progress.done.get("press_reply")=="o09", "Gary turns around for the bathroom answer")
	check(Radio.log_[-1] == "o13" and "o12" in Radio.log_, "it ends on 'Next question.'")
	print("     awake on camera %d, asleep on camera %d" % [L.awake_on_air, L.caught_out])

func _launch() -> void:
	print("chapter 1")
	await start("launch")
	await until(func(): return L.binder.want > 0.5, 20.0, "the binder comes up")
	L.bot.steady = 3.2
	await until(func(): return L.stage == 1, 90.0, "lift-off")
	check(L.binder.read > 0.5, "page 40 read as far as %d%%" % int(L.binder.read * 100))
	L.bot.erase("steady")
	await until(func(): return L.stage == 2, 60.0, "engines cut")
	L.bot.use = true
	await until(func(): return L.stage == 3 and L.player.afloat, 20.0, "unbuckled")
	await fly(Vector3(-1.5, 1.35, -0.2), 0.45, 14.0, "to the window")
	L.player.face(PI * 0.5, 0.0)
	await until(func(): return L.looked > 6.0, 25.0, "looking at the Earth")
	await until(func(): return L.stage == 4 and L.hud.playing and L.player.free and L._seen.get("work", false), 120.0, "the closet goes")
	check(L.cabin.leaves.clog() > 0.7, "the vent's blocked: %d%%" % int(L.cabin.leaves.clog() * 100))
	# find the page
	L.ability()
	for i in 3:
		L.binder.turn(1)
		await until(func(): return L.binder._turn <= 0.0, 3.0, "a page turns")
	check(L.binder.spread == Binder.VENT, "page 22")
	# all of it's readable, and it moves out of the way
	await until(func(): return L.binder.up > 0.95 and L.binder.opened > 1.8, 6.0, "read")
	check(L._seen.has("order") == (int(Game.settings.difficulty) < 2), "the order's on the checklist, unless this is Page 40")
	var size_: Vector2 = get_viewport().get_visible_rect().size
	check(L.binder.sheet.scale.x * L.binder.W < size_.x and L.binder.sheet.scale.y * L.binder.H < size_.y, "both pages fit the screen")
	check(L.player.free, "and you can float about while it's open")
	var q := InputEventScreenTouch.new()
	q.position = size_ * 0.5
	q.pressed = true
	check(L.binder.touch(q), "a finger takes hold of it")
	var g := InputEventScreenDrag.new()
	g.position = size_ * 0.5 + Vector2(-320, 60)
	g.relative = Vector2(-320, 60)
	L.binder.touch(g)
	q = q.duplicate()
	q.pressed = false
	q.position = g.position
	L.binder.touch(q)
	check(L.binder.at.x < -250.0 and L.binder.spread == Binder.VENT, "dragged aside, still on page 22")
	L.ability()
	await get_tree().create_timer(0.3).timeout
	# a wrong one first
	var wrong: int = range(1, 7).filter(func(k): return not k in L.binder.order)[0] if L.binder.order.size() < 6 else 1
	await fly(Vector3(-1.35, 1.3, 1.5), 0.35, 16.0, "to the breakers")
	await throw(wrong)
	check(L.thrown == 0 and L.wrong == 1, "breaker %d is the coffee maker" % wrong)
	await get_tree().create_timer(1.6).timeout
	for n: int in L.binder.order:
		await throw(n)
	check(L._purged,"quick breaker pair reverses the vent")
	check(L.stage == 4 and L.thrown == L.binder.order.size() - 1, "the last one won't hold while the vent's blocked")
	await sweep()
	await fly(Vector3(-1.35, 1.3, 1.5), 0.35, 12.0, "back to the breakers")
	var tries := 0
	while L.stage == 4 and tries < 4:
		if L.cabin.leaves.clog() > 0.2:
			await sweep()
			await fly(Vector3(-1.35, 1.3, 1.5), 0.35, 12.0, "and back again")
		await throw(L.binder.order[L.thrown])
		await get_tree().create_timer(0.6).timeout
		tries += 1
	check(L.stage >= 5, "air restored, with %.0f%% left" % (L.air * 100))
	await until(func(): return L.stage == 6, 60.0, "later")
	await until(func(): return L.stage == 7, 90.0, "hour seven, and nobody answers")
	check("e42" in Radio.log_ and "e45" in Radio.log_, "the good kind of quiet, discussed")
	await until(func(): return L.hud.action == "REACH", 40.0, "Gary's turn")
	L.bot.reach = true
	Controls._held["use"] = true
	await until(func(): return L.over, 60.0, "the lever, eventually")
	Controls.release_all()
	check(Game.progress.done.get("launch", false), "chapter 1 done")

func throw(n: int) -> void:
	await until(func(): return L._press <= 0.0, 2.0, "breaker %d" % n)
	var d: Vector3 = L.breakers[n - 1].global_position - L.player.cam.global_position
	check(d.length() < 1.85, "   within reach (%.1f)" % d.length())
	L.breakers[n - 1].used.call()
	await get_tree().create_timer(0.7).timeout

func fly(to: Vector3, close: float, secs: float, s: String) -> void:
	var t := 0.0
	while t < secs:
		var d: Vector3 = to - L.player.cam.global_position
		if d.length() < close: break
		L.player.face(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		Controls.bot_move = Vector2(0, minf(1.0, d.length()))
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	var d: float = to.distance_to(L.player.cam.global_position)
	check(d < close + 0.1, "%s (%.0fs)%s" % [s, t, "" if d < close + 0.1 else "  %.1f away at %s" % [d, L.player.cam.global_position.snappedf(0.1)]])

## Look up at the vent and wave.
func sweep() -> void:
	await fly(Vector3(0.0, 1.45, 0.75), 0.4, 14.0, "under the vent")
	var t := 0.0
	while L.cabin.leaves.clog() > 0.12 and t < 25.0:
		var d: Vector3 = L.cabin.leaves.vent - L.player.cam.global_position
		L.player.yaw = sin(t * 9.0) * 0.30 + atan2(-d.x, -d.z)
		L.player.pitch = atan2(d.y, Vector2(d.x, d.z).length()) + cos(t * 7.0) * 0.12
		await get_tree().process_frame
		t += 1.0 / 60.0
	check(L.cabin.leaves.clog() <= 0.2, "swept to %d%% (%.0fs)" % [int(L.cabin.leaves.clog() * 100), t])
