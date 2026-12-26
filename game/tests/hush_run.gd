extends Node
## Plays chapter 6 with no screen: dinner, eyes shut, six people asked to stop talking, a list, a long walk home, and four knocks at a door.
## args: checkpoint home|lost(Kepler) save|leave|wrong|idle|blurt difficulty
var bad := 0
var L: Node
var said: Array[String] = []

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var cp := int(a[0]) if a.size() > 0 else 0
	var lost: bool = a.size() > 1 and a[1] == "lost"
	var end: String = a[2] if a.size() > 2 else "save"
	Game.testing = true
	Game.settings.difficulty = int(a[3]) if a.size() > 3 else 1
	Radio.clear()
	Voice.started.connect(func(_l, id, _at): said.append(id))
	Game.checkpoint = cp
	Game.progress.done = {"words": 3, "lost_kepler": lost, "lost_nibs": end == "leave"}
	preload("res://tests/story.gd").begin()
	L = load("res://scenes/hush.tscn").instantiate()
	add_child(L)
	if end in ["idle", "blurt"]:
		await _badly(end)
		print("   FAILED %d" % bad if bad else "   all good")
		preload("res://tests/story.gd").end("bones")
		get_tree().quit(1 if bad else 0)
		return
	if cp == 0: await _dinner(lost)
	if cp <= 1: await _shush(lost)
	if cp <= 2: await _lead()
	if cp <= 3: await _back()
	if cp <= 4: await _knock(end, lost)
	if end != "wrong": await _quiet(end, lost)
	print("   FAILED %d" % bad if bad else "   all good")
	preload("res://tests/story.gd").end("bones")
	get_tree().quit(1 if bad else 0)

func check(ok: bool, s: String) -> void:
	if not ok:
		bad += 1
		var p: Vector3 = L.den.to_local(L.player.global_position) if L._inside else L.player.global_position
		s += "  [%s stage %d, aim %s, over %s]" % [p.snapped(Vector3.ONE * 0.1), L.stage, L.player.target.label if L.player.target else "-", L.over]
	print("  %s %s" % ["ok  " if ok else "FAIL", s])

func until(f: Callable, secs: float, s: String) -> void:
	var t := 0.0
	while not f.call() and t < secs:
		await get_tree().process_frame
		t += 1.0 / 60.0
	check(f.call(), "%s (%.0fs)" % [s, t])

func tick(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		t += 1.0 / 60.0

func aim(at: Vector3) -> void:
	var d: Vector3 = at - L.player.cam.global_position
	L.player.face(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))

func go(at: Vector3, near := 0.35, secs := 25.0, stop := Callable()) -> bool:
	var t := 0.0
	var was: Vector3 = L.player.global_position
	var still := 0.0
	var side := 1.0
	while t < secs and not L.over:
		var d: Vector3 = at - L.player.global_position
		d.y = 0
		if d.length() < near or (stop.is_valid() and stop.call()):
			break
		L.player.face(atan2(-d.x, -d.z), -0.2)
		Controls.bot_move = Vector2(0, 1)
		still = still + 1.0 / 60.0 if L.player.global_position.distance_to(was) < 0.012 else maxf(0.0, still - 1.0 / 30.0)
		was = L.player.global_position
		if still > 0.3:
			Controls.bot_move = Vector2(side, -0.3)
			if still > 1.0:
				still = 0.0
				side = -side
		await get_tree().process_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	return t < secs and not L.over

## Round the table, not over it.
const RING := [Vector2(-0.62, 1.55), Vector2(0.45, 1.72), Vector2(0.52, 0.95), Vector2(0.60, 0.0), Vector2(0.58, -0.72), Vector2(0.0, -0.62), Vector2(-0.55, -0.55), Vector2(-0.62, 0.15), Vector2(-0.62, 0.9)]

func _ring(p: Vector2) -> int:
	var b := 0
	for i in RING.size():
		if RING[i].distance_to(p) < RING[b].distance_to(p):
			b = i
	return b

func use(k: String, spot: Vector2, hold := 0.0) -> bool:
	var me: Vector3 = L.den.to_local(L.player.global_position)
	var i := _ring(Vector2(me.x, me.z))
	var j := _ring(spot)
	var n := RING.size()
	var d := 1 if posmod(j - i, n) <= posmod(i - j, n) else -1
	while i != j:
		await go(L._d(RING[i].x, 0, RING[i].y), 0.25, 6.0)
		i = posmod(i + d, n)
	await go(L._d(spot.x, 0, spot.y), 0.22, 6.0)
	var t: Thing = L.things[k]
	await tick(0.4)
	aim(t.global_position)
	await tick(0.1)
	var ok: bool = L.player.target == t
	if not ok:
		check(false, "reach %s, %.1f away" % [k, L.player.cam.global_position.distance_to(t.global_position)])
		return false
	Controls.press("use")
	if hold > 0.0:
		L.bot_hold = true
		await tick(hold)
		L.bot_hold = false
	else:
		await tick(0.1)
	Controls.release("use")
	return true

func _far() -> String:
	var s := ""
	for h in L.hosts:
		s += "%s %.0fm  " % [h.id, Vector2(h.position.x - L.SLOTS[h.id][0], h.position.z - L.SLOTS[h.id][1]).length()]
	return s

func _dinner(lost: bool) -> void:
	await until(func(): return "n17" in said, 160.0, "dinner")
	check(("n15" in said) == lost and ("n13" in said) != lost, "Kepler's place is right")
	await until(func(): return L._dozing, 60.0, "something's walking, under the talking")
	var b: float = L._of("b").position.distance_to(Vector3(21.5, 0, 1.4))
	check(b > 0.8, "and it was: %.1f m" % b)
	Controls.press("use")
	await tick(0.2)
	Controls.release("use")
	await until(func(): return L.player.free, 4.0, "awake")
	await tick(1.0)
	await use("port", Vector2(-0.98, 0.0))
	await until(func(): return L.things.loop.on, 90.0, "people outside, and a red light")
	print("     ", _far())
	await use("loop", Vector2(1.25, -0.02))
	await until(func(): return L.stage == 4, 60.0, "no switch")
	check(int(Game.progress.done.words) >= 4, "been")
	print("     ", _far())

func _shush(lost: bool) -> void:
	await until(func(): return L.stage == 4 and L.hud.playing, 10.0, "nobody's quiet")
	print("     ", _far())
	await tick(6.0)
	check(Radio.log_.size() > 1, "they're all still at it")
	await use("ares", Vector2(0.50, -0.45))
	await tick(1.0)
	check("ares" in L.talkers, "just asking Ares doesn't work")
	await use("foam", Vector2(1.05, -1.38) if false else Vector2(0.72, -1.30))
	await use("ares", Vector2(0.50, -0.45))
	await tick(1.0)
	check(not "ares" in L.talkers, "Ares has the hand")
	await use("reg", Vector2(0.50, 0.42), 3.3)
	await tick(0.5)
	check(not "reg" in L.talkers, "Reg's counting")
	await use("clock", Vector2(-0.72, 1.35))
	await tick(4.0)
	check(not "zebra" in L.talkers, "it's ten o'clock")
	await use("nibs", Vector2(-0.45, 1.05))
	await tick(4.0)
	await use("nibs", Vector2(-0.45, 1.05))
	await tick(1.0)
	await use("lamp", Vector2(-0.52, 0.20))
	await tick(4.0)
	check(not "kepler" in L.talkers, "it's beautiful with the lamp down")
	print("     ", _far())
	await until(func(): return L.stage == 5, 20.0, "only Nibs")
	await until(func(): return "n70" in said, 20.0, "Gary's got it")
	await until(func(): return L.stage == 6, 60.0, "Nibs goes")

func _lead() -> void:
	await until(func(): return L.hud.playing and L.stage == 6, 10.0, "outside")
	await tick(5.0)
	await go(Vector3(0.4, 0, -11.0), 1.0, 20.0)
	await until(func(): return L.hud.touch.buttons.ability[3], 4.0, "past them, without a word")
	var t := 0.0
	var trail: Array = L.look.data.prints
	var i := 0
	while L.stage == 6 and t < 300.0 and not L.over:
		# wait for them, but not too long
		var near := 999.0
		var far := 0.0
		for h in L.hosts:
			if h.id != "b":
				var d: float = Vector2(h.position.x - L.player.global_position.x, h.position.z - L.player.global_position.z).length()
				near = minf(near, d)
				far = maxf(far, d)
		if not L.talking and near > 5.0 and Vector2(L.player.global_position.x, L.player.global_position.z).length() < 58.0:
			Controls.press("ability")
			await get_tree().process_frame
			Controls.release("ability")
		while i < trail.size() - 1 and Vector2(trail[i][0], trail[i][1]).distance_to(Vector2(L.player.global_position.x, L.player.global_position.z)) < 2.0:
			i += 1
		if i < trail.size() and (near < 7.0 or (near < 12.0 and far < 26.0)) and not L.hud.action == "Put the recorder down":
			var d: Vector3 = Vector3(trail[i][0], 0, trail[i][1]) - L.player.global_position
			L.player.face(atan2(-d.x, -d.z), -0.1)
			Controls.bot_move = Vector2(0, 1)
		else:
			Controls.bot_move = Vector2.ZERO
		if L.hud.action == "Put the recorder down" and near > 6.0 and not L.talking:
			Controls.bot_move = Vector2.ZERO
			Controls.press("use")
			await tick(0.1)
			Controls.release("use")
		await get_tree().process_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	check(L.stage == 7, "far enough, after %.0f s and %d things on the list, with %d of them" % [t, L.told, L.followers])
	await tick(0.7)

func _back() -> void:
	# step well back while they come to the recorder
	await until(func(): return L.tape != null, 5.0, "ten seconds of tape")
	var at: Vector3 = L.tape.global_position
	await go(at + Vector3(13, 0, 9), 1.5, 12.0)
	await until(func(): return L.tape_on, 20.0, "it's still going")
	var t := 0.0
	var blurts := said.size()
	while L.stage == 7 and t < 200.0 and not L.over:
		if L.mouthful > 0.72:
			L.bot_shh = true
		elif L.mouthful < 0.15:
			L.bot_shh = false
		var d: Vector3 = Vector3(0.35, 0, -2.5) - L.player.global_position
		if L.player.global_position.z < -9.0:
			d = Vector3(-4.0, 0, -8.5) - L.player.global_position
		L.player.face(atan2(-d.x, -d.z), -0.1)
		Controls.bot_move = Vector2.ZERO if L.bot_shh else Vector2(0, 0.85)
		await get_tree().process_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	L.bot_shh = false
	check(L.stage == 8 and not L.over, "home, %.0f s, without saying anything" % t)
	check(not said.any(func(s): return s in ["n102", "n103", "n104", "n105"]), "not one thing")
	check("n106" in said and "n107" in said, "the tape's stopped, and one never came")
	var near: int = L.hosts.filter(func(h): return h.position.distance_to(L.tape.global_position) < 4.0).size()
	check(near >= 3, "%d of them still standing round the recorder" % near)

func _knock(end: String, lost: bool) -> void:
	await until(func(): return L.stage == 9 and L.hud.playing, 15.0, "Buttons again, at a door")
	await until(func(): return L.din != null, 12.0, "everybody's quiet, and something isn't")
	var spots := {"kettle": Vector2(-0.62, 0.0), "bell": Vector2(-0.62, 1.2), "clock2": Vector2(-0.55, 1.5), "clock3": Vector2(0.52, 1.66), "clock4": Vector2(-0.50, -0.62), "drip": Vector2(0.56, 1.0), "tummy": Vector2(-0.6, 1.55), "ares": Vector2(0.58, -0.4)}
	var t := 0.0
	var top := 0.0
	var n0 := 0
	while not L.din.done and t < 400.0 and not L.over:
		for id: String in L.din.src:
			if L.din.src[id].on and not L.over:
				var was: Array = [L.din.src[id].on, L.din._drips]
				await use("din_" + id, spots[id])
				await tick(0.2)
				check(not L.din.src[id].on or L.din._drips != was[1], "stopped the " + id)
				n0 += 1
		top = maxf(top, L.din.near)
		await get_tree().process_frame
		t += 1.0 / 60.0
	check(L.din.done, "every noise there is: %d of them, and it got %d%% of the way" % [n0, int(top * 100)])
	check("nn08" in said and "nn07" in said, "and then one that wasn't in here")
	for v in 3:
		await until(func(): return L._visit == v and L.things.lever.on, 45.0, ["it says it's Ares", "it says it's Kepler", "it says it's Nibs"][v])
		if v == 0 or v == 2:
			var n := said.count("n110")
			await use("sniff", Vector2(0.80, 1.72), 1.8)
			await tick(1.0)
			check(said.count("n110") == n + 1, "it doesn't smell of anything")
		if end == "wrong" and v == 2:
			await use("lever", Vector2(0.80, 1.72), 1.3)
			await until(func(): return L.over, 5.0, "and it had hold of you")
			return
	check(("n112" in said) == lost, "Buttons knows where Kepler is")
	await until(func(): return L._visit == 3 and L.things.lever.on, 60.0, "three knocks, and nobody")
	check(not Radio.busy() or Radio.live[0].who == "buttons", "nothing on the air")
	await use("sniff", Vector2(0.80, 1.72), 1.8)
	await tick(1.0)
	check("n116" in said, "eucalyptus")
	if end == "save":
		await use("lever", Vector2(0.80, 1.72), 1.3)
		await until(func(): return L.saved, 5.0, "you opened it")
	else:
		await until(func(): return L.things.has("sign"), 60.0, "Zebra writes it down")
		await until(func(): return L.stage == 10, 90.0, "you didn't")

func _quiet(end: String, _lost: bool) -> void:
	await until(func(): return L.stage == 10, 30.0, "two minutes")
	check(String(L.player.who.id) == ("nibs" if end == "save" else "buttons"), "whose eyes these are")
	var n := said.size()
	for k in L.crew:
		if L.stage == 10 and not L.over:
			aim(L.crew[k].global_position + Vector3.UP * 0.7)
			await tick(1.4)
	await until(func(): return L._quiet_for > 97.0 or L.over, 30.0, "nobody says a word")
	check(said.size() == n, "not one")
	await until(func(): return L.over, 20.0, "and that's the night")
	check((said.back() == "x13") == (end != "save"), "somebody says good night, or nobody has to")
	check(bool(Game.progress.done.lost_nibs) == (end != "save") and bool(Game.progress.done.hush), "remembered")

## What happens to somebody who does nothing, or who can't hold it in.
func _badly(how: String) -> void:
	await until(func(): return L.hud.playing, 12.0, "playing")
	var t := 0.0
	if how == "idle":
		while not L.over and t < 500.0:
			await get_tree().process_frame
			t += 1.0 / 60.0
		check(L.over == (int(Game.settings.difficulty) > 0), "nobody asked anybody to stop: %.0f s" % t)
	else:
		var from: Vector3 = L.player.global_position
		await go(Vector3(-4.0, 0, -8.5), 2.0, 60.0)
		await go(Vector3(2.6, 0, -3.4), 1.0, 20.0)
		await tick(30.0)
		check(said.any(func(s): return s in ["n102", "n103", "n104", "n105"]), "it came out")
		check(L.over or L.stage >= 8 or L._of("b").position.distance_to(Vector3(3.0, 0, 1.05)) > 0.5, "and something heard: over %s, stage %d" % [L.over, L.stage])
