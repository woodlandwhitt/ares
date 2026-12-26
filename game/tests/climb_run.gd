extends Node
## Plays chapter 5 with no screen: over the walls, under the arch, past the suits on the ledge, up to the antenna, down the dune, and home.
## args: checkpoint home|lost difficulty
var bad := 0
var L: Node
var said: Array[String] = []

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var cp := int(a[0]) if a.size() > 0 else 0
	var lost: bool = a.size() > 1 and a[1] == "lost"
	Game.testing = true
	Game.settings.difficulty = int(a[2]) if a.size() > 2 else 1
	Radio.clear()
	Voice.started.connect(func(_l, id, _at): said.append(id))
	Game.checkpoint = cp
	Game.progress.done = {"words": 2}
	preload("res://tests/story.gd").begin()
	L = load("res://scenes/climb.tscn").instantiate()
	add_child(L)
	if cp == 0: await _fins()
	if cp <= 1: await _arch()
	if cp <= 2: await _ledge()
	if cp <= 3: await _top()
	if cp <= 4: await _down()
	if cp <= 5: await _home()
	await _last(lost)
	print("   FAILED %d" % bad if bad else "   all good")
	preload("res://tests/story.gd").end("hush")
	get_tree().quit(1 if bad else 0)

func check(ok: bool, s: String) -> void:
	if not ok:
		bad += 1
		s += "  [%s stage %d, neck %.1f, aim %s]" % [ClimbLook.ab(L.player.global_position).round(), L.stage, L.player.neck, L.player.target.label if L.player.target else "-"]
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

func go(at: Vector3, near := 1.0, secs := 40.0, jump := false) -> bool:
	var t := 0.0
	var was: Vector3 = L.player.global_position
	var still := 0.0
	while t < secs and not L.over:
		var d: Vector3 = at - L.player.global_position
		d.y = 0
		if d.length() < near:
			break
		L.player.face(atan2(-d.x, -d.z), -0.3)
		Controls.bot_move = Vector2(0, 1)
		still = still + 1.0 / 60.0 if L.player.global_position.distance_to(was) < 0.02 else 0.0
		was = L.player.global_position
		if jump and still > 0.2 and L.player.is_on_floor():
			Controls.press("jump")
			still = -0.6
		if still > 1.2 and not jump:
			Controls.bot_move = Vector2(1 if fmod(t, 4.0) < 2.0 else -1, 0.4)
		await get_tree().process_frame
		if jump: Controls.release("jump")
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	return t < secs and not L.over

func walk(from: float, to: float) -> bool:
	var ok := true
	var u := from
	while u < to and ok:
		u = minf(u + 4.0, to)
		ok = await go(L.look.way(u), 1.3, 20.0, true)
	return ok

func _fins() -> void:
	print("the fins")
	await until(func(): return L.hud.playing and L.player.free, 40.0, "off you go")
	await until(func(): return "j06" in said and L.quiet(), 20.0, "you'll tell them everything you see")
	aim(L._where(L.lovely[0]))
	check(await walk(36.0, 71.0), "to the first wall")
	var here: Vector3 = L.look.on_ground(3.0, 65.0)
	await go(here, 1.0)
	# from the ground you can't see over it
	var wall: Vector3 = L.look.on_ground(3.0, 69.5)
	check(L.player.eye().y < wall.y - 0.6, "the wall's over your head: %.1f against %.1f" % [L.player.eye().y, wall.y])
	L.ability()
	await until(func(): return L.player.neck > 2.4, 4.0, "up goes the neck")
	check(L.player.eye().y > wall.y + 0.1, "and now it isn't: %.1f" % L.player.eye().y)
	await until(func(): return L.quiet() and not Radio.busy(), 25.0, "nobody's talking")
	var h: Node3D = L.hosts[0]
	var at := h.position
	var i := 0.0
	var all := 0.0
	while L.sights < 1 and i < 6.0 and all < 60.0:
		aim(h.position + Vector3.UP * 1.4)
		await get_tree().process_frame
		all += 1.0 / 60.0
		if L.quiet() and not Radio.busy():
			i += 1.0 / 60.0
		else:                                     # somebody had one more thing to say, and it's walking to it
			i = 0.0
			at = h.position
	check(L.sights == 1, "somebody's standing over there, %d metres off" % at.distance_to(L.player.global_position))
	check(h.position.distance_to(at) < 0.3, "not moving")
	await until(func(): return "j18" in said and L.quiet(), 40.0, "you've told them")
	var moved: float = h.position.distance_to(at)
	check(moved > 4.0, "it's %.0f metres from where it was" % moved)
	at = h.position
	await tick(3.0)
	check(h.position.distance_to(at) < 0.05, "and it's stopped again, now you have")
	L.ability()
	check(await walk(71.0, 107.0), "through the first gap")
	aim(L._where(L.lovely[1]))
	await until(func(): aim(L._where(L.lovely[1])); return "j23" in said, 30.0, "there's frost")
	aim(L._where(L.lovely[1]))
	await tick(0.2)
	check(L.snaps.on and L.hud.touch.buttons.photo[3], "there's a camera")
	Controls.press("photo")
	await tick(0.05)
	Controls.release("photo")
	await tick(0.5)
	check(L.snaps.nice.has("frost") and L.snaps.shots.size() == 1, "a photograph of it: %s" % [L.snaps.nice.keys()])
	await until(func(): return "jj01" in said and L.quiet(), 20.0, "keeping that one")
	for id in ["camp", "loaf", "spoons", "star"]:           # and four more, on the way past
		L.snaps.nice[id] = true
	check(await walk(107.0, 132.0), "through the second")
	await until(func(): return L.quiet() and not Radio.busy(), 30.0, "quiet")
	check(L.hosts.size() == 2, "there's another one")
	L.player.neck_want = 2.6
	i = 0.0
	while L.sights < 2 and i < 8.0:
		aim(L.hosts[0].position + Vector3.UP * 1.4)
		await get_tree().process_frame
		i += 1.0 / 60.0
	check(L.sights == 2, "and you've seen it")
	L.player.neck_want = 0.0
	check(await walk(132.0, 178.0), "through the third")
	await until(func(): return L.stage == 1, 3.0, "past the walls")

func _arch() -> void:
	print("the arch")
	await until(func(): return L.hud.playing, 5.0, "on your feet")
	await walk(184.0, 200.0)
	await go(L.look.on_ground(18.0, 154.0), 1.0, 5.0)
	check(L.player.global_position.z < 151.5, "you don't fit, at z %.1f" % L.player.global_position.z)
	await go(L.look.on_ground(17.0, 146.0), 0.8, 8.0)
	Controls.bot_neck = -1.0
	await tick(1.2)
	Controls.bot_neck = 0.0
	check(L.player.neck < -1.5, "head down")
	check(await go(L.look.on_ground(18.9, 154.5), 1.0, 14.0), "now you do")
	L.ability()
	await tick(1.5)
	check(await walk(210.0, L.look.ledge.x - 2.0), "up the shoulder")
	await until(func(): return L.stage == 2, 5.0, "the ledge")

func _ledge() -> void:
	print("the ledge")
	await until(func(): return L.hud.playing, 5.0, "on your feet")
	if L.stage < 2: await walk(L.look.ledge.x - 14.0, L.look.ledge.x - 2.0)
	await until(func(): return L.stage == 2, 12.0, "a long way down")
	var a: float = L.look.ledge.x
	var l: float = L.look.ledge.y - a
	var c: Node3D = L.hosts.filter(func(h): return h.id == "c")[0]
	var d: Node3D = L.hosts.filter(func(h): return h.id == "d")[0]
	await until(func(): return L.quiet() and not Radio.busy(), 30.0, "quiet")
	if L.snaps.nice.size() == 5:
		var devil: Dictionary = L.lovely.filter(func(q): return q.id == "devil")[0]
		aim(L._where(devil))
		await tick(0.1)
		aim(L._where(devil))
		L.snaps.snap()
		await tick(0.3)
		check(L.snaps.nice.size() == 6, "six lovely things")
		await until(func(): return "jj08" in said, 30.0, "and one of the back of somebody")
		check(Patches.have("album"), "a patch for them")
		await until(func(): return L.quiet() and not Radio.busy(), 30.0, "quiet")
	check(await walk(a, a + l * 0.20), "to the marker")
	aim(L.things.marks[2].global_position)
	await tick(0.1)
	check(L.player.target == L.things.marks[2], "in reach")
	var was: Vector3 = c.position
	L._press(2, "j32")
	await go(L.look.way(a + l * 0.14, 2.5), 0.7, 6.0)
	await until(func(): return not Radio.busy(), 12.0, "it says its piece")
	check(c.position.distance_to(was) > 1.0, "the one in the gap's come %.1f metres to hear it" % c.position.distance_to(was))
	# and round it, saying nothing
	L._calls = 3
	var side := -1.0 if L.look.along(c.position).y > 0.0 else 1.0
	for k in 14:
		var u: float = a + l * 0.14 + k * 2.6
		var s: float = u - a
		var off: float = side * (L.look.wide(s) - 0.7)
		if absf(L.look.along(c.position).x - u) > 5.0: off *= 0.3
		if not await go(L.look.way(u, off), 0.8, 8.0, true): break
	check(not L.over, "past it")
	was = d.position
	await tick(1.0)
	check(d.position.distance_to(was) < 0.05, "the other one hasn't heard a thing")
	for k in 12:
		var u: float = a + l * 0.14 + 36.0 + k * 1.6
		if u > a + l: break
		var hu: float = L.look.along(d.position).x
		var off: float = -signf(L.look.along(d.position).y + 0.01) * (L.look.wide(u - a) - 0.45) if absf(hu - u) < 4.0 else 0.0
		if not await go(L.look.way(u, off), 0.6, 8.0, true): break
	check(not L.over, "or felt one")
	var low: float = L.player.global_position.y
	await walk(a + l, a + l + 5.4)
	check(not L.over, "still here")
	await until(func(): return L.stage == 3, 8.0, "up the step, which is as high as your chest, and it's the top")
	check(L.player.global_position.y > low + 2.4, "%.1f metres of it" % (L.player.global_position.y - low))

func _top() -> void:
	print("the top")
	if L.stage < 3: await walk(L.look.ledge.y + 4.0, L.look.ledge.y + 9.0)
	await until(func(): return L.stage == 3 and not L._busy, 60.0, "has anyone looked left")
	var where := {}
	for h in L.hosts: where[h.id] = h.position
	for id in ["sunset", "home"]:
		await until(func(): return L.quiet() and not Radio.busy(), 30.0, "listening")
		var q: Dictionary = L.lovely.filter(func(x): return x.id == id)[0]
		await until(func(): aim(L._where(q)); return q.seen, 8.0, "tell them about the %s" % id)
	await until(func(): return L.stage == 4, 60.0, "the chart")
	for h in L.hosts:
		if h.id in ["a", "b", "e", "f"]: print("       %s has come %.0f metres. Now at %s" % [h.id, h.position.distance_to(where[h.id]), ClimbLook.ab(h.position).round()])
	await go(L.look.desk.to_global(Vector3(0, 0, 1.6)), 0.6, 15.0)
	L.player.neck_want = -1.0
	await tick(1.0)
	aim(L.things.desk.global_position)
	await tick(0.1)
	check(L.player.target == L.things.desk, "the desk's in reach")
	L._read()
	await until(func(): return L.chart.up > 0.9, 3.0, "the chart's up")
	var s: Vector2 = get_viewport().get_visible_rect().size
	check(L.chart.W * L.chart.sheet.scale.x < s.x and L.chart.H * L.chart.sheet.scale.y < s.y, "and all of it's on the screen")
	L._read()
	L.player.neck_want = 0.0
	await tick(1.0)
	var e: Vector3 = L.player.cam.global_position
	aim(e + ClimbLook.aim(-8, 20) * 100.0)
	await tick(0.2)
	check(L._aimed == ClimbLook.charted().size() - 3, "a star that's on the chart")
	Controls.press("use")
	await until(func(): return "j56" in said and not L._busy, 10.0, "isn't it")
	Controls.release("use")
	aim(e + ClimbLook.aim(0, 26) * 100.0)
	await tick(0.2)
	check(L._aimed == ClimbLook.charted().size(), "the one that isn't")
	Controls.press("use")
	await until(func(): return L.stage == 5, 5.0, "is")
	Controls.release("use")
	var turned: Vector3 = -L.look.dish.global_basis.z
	await until(func(): turned = -L.look.dish.global_basis.z; return turned.dot(ClimbLook.aim(0, 26)) > 0.995, 8.0, "the dish comes round to it")
	await until(func(): return L.things.edge.on, 120.0, "hang up, and try again from Earth")
	check(int(Game.progress.done.words) == 3, "page 40 has three words")

func _down() -> void:
	print("down")
	await until(func(): return L.things.edge.on, 8.0, "a way down")
	for h in L.hosts:
		if h.visible: print("       %s is at %s" % [h.id, ClimbLook.ab(h.position).round()])
	await until(func(): return L.quiet() and not Radio.busy(), 15.0, "quiet")
	await go(L._g(0.0, 9.5), 1.0, 12.0)
	aim(L.things.edge.global_position)
	await tick(0.1)
	check(L.player.target == L.things.edge, "the edge is in reach")
	L._slide()
	var t := 0.0
	while L.stage == 6 and t < 30.0 and not L.over:
		# steer for the middle of the widest gap ahead
		var best := 0.0
		var bs := -1e9
		for k in 31:
			var x := -7.5 + k * 0.5
			var room := 9.0
			for q: Array in [[Vector2(-3.6, 40), 1.9], [Vector2(3.4, 51), 1.9], [Vector2(-0.6, 64), 1.9], [Vector2(5.2, 74), 1.9], [Vector2(-5.4, 82), 1.9]] + L.hosts.filter(func(h): return h.visible).map(func(h): return [ClimbLook.ab(h.position), 1.6]):
				var gap: float = q[0].y - L.slid
				if gap > -1.2 and gap < 24.0:
					var there: float = L.lean + clampf(x - L.lean, -gap * 0.45 - 0.4, gap * 0.45 + 0.4)       # where you could be by then
					room = minf(room, (absf(q[0].x - there) - q[1]) * (1.0 + gap * 0.05))
			var s := minf(room, 2.5) - absf(x - L.lean) * 0.03 - absf(x) * 0.01
			if s > bs:
				bs = s
				best = x
		Controls.bot_move = Vector2(clampf((best - L.lean) * 1.4, -1, 1), 0)
		await get_tree().process_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	if L.over:
		print("       at %.1f, %.1f with %s" % [L.lean, L.slid, L.hosts.filter(func(h): return h.visible).map(func(h): return ClimbLook.ab(h.position).round())])
	check(L.stage == 7 and not L.over, "down in one piece (%.0fs)" % t)

func _home() -> void:
	print("the storm")
	await until(func(): return L.stage == 7 and L._storm > 0.95, 12.0, "it's here")
	await until(func(): return "j73" in said and L.quiet(), 12.0, "every light they own")
	L.player.neck_want = 2.6
	await until(func(): return "j74" in said, 8.0, "above it, it's quiet")
	await tick(1.5)
	check(L._above > 0.8 and L.look.env.fog_density < 0.02, "and clear: %.2f, %.3f" % [L._above, L.look.env.fog_density])
	L.player.neck_want = 0.0
	# the first one: go and see what's down the wrong side
	await go(L.look.on_ground(L.look.homeward[1].x, L.look.homeward[1].y), 2.0, 40.0)
	await until(func(): return "x5" in said and "j75" in said, 25.0, "two of him")
	var w: Vector2 = L.look.wrong[0][1]
	await go(L.look.on_ground(w.x, w.y), 7.0, 14.0)
	await until(func(): return "j80" in said and not L._busy, 20.0, "that's not Ares")
	check(not L.over, "and you can back away from it")
	await go(L.look.on_ground(L.look.homeward[1].x, L.look.homeward[1].y), 2.0, 20.0)
	await go(L.look.on_ground(L.look.homeward[2].x, L.look.homeward[2].y), 2.0, 40.0)
	check(L.fork == 1, "the second")
	await until(func(): return "x6" in said and "j76" in said, 25.0, "two of him again")
	await go(L.look.on_ground(L.look.homeward[3].x, L.look.homeward[3].y), 2.0, 40.0)
	await until(func(): return L.stage == 8, 5.0, "out of the rock")

func _last(lost: bool) -> void:
	print("two lights")
	await until(func(): return L.stage == 8 and L.lights.size() == 2 and not L._busy, 40.0, "one of them's Ares")
	check(L.radio_choices().size() == 1, "you can ask")
	await L._ask()
	check("x8" in said and "j79" in said, "and they both answer")
	await go(L.lights[1 if lost else 0].get_meta("home"), 3.5, 25.0)
	await until(func(): return L.over, 90.0, "it's over")
	check(bool(Game.progress.done.get("lost_kepler", false)) == lost, "Kepler's %s" % ("lost" if lost else "home"))
	check(("j90" if lost else "j86") in said, "and somebody's worked something out")
