extends "res://tests/bones_run.gd"
## Plays Chapter 8, up to the ship's door. args: checkpoint quiet|chatty [lost_kepler,lost_nibs,lost_reg]

func way(to: Vector3, near := 0.6, secs := 40.0) -> void:
	for p: Vector3 in L.path(L.player.global_position, to).slice(1):
		await go(p, near, secs)

func throw(k: String) -> void:
	await way(L.board.to_global(Vector3(L.board.spots[k].x * 0.8, 0, 1.35)), 0.35)
	for i in 3:
		aim(L.things[k].global_position)
		await tick(0.15)
	check(L.player.target == L.things[k], "in reach: " + k)
	if L.player.target != L.things[k]:
		for q: String in L.things:
			if is_instance_valid(L.things[q]):
				var d: Vector3 = L.things[q].global_position - L.player.cam.global_position
				print("      %s on %s %.2f m, %.3f" % [q, L.things[q].on, d.length(), (-L.player.cam.global_basis.z).dot(d.normalized())])
	L.things[k].used.call()

func _ready() -> void:
	A = OS.get_cmdline_user_args()
	var cp := int(A[0]) if A.size() > 0 else 0
	var how: String = A[1] if A.size() > 1 else "quiet"
	Game.checkpoint = cp
	Game.progress.done = {"words": 5}
	preload("res://tests/story.gd").begin()
	if A.size() > 2:
		for k in A[2].split(","):
			Game.progress.done[k] = true
	Voice.started.connect(func(_l, id, _a): said.append(id))
	if A.is_empty():
		Game.set_meta("safe", true)
	L = load("res://scenes/actual.tscn").instantiate()
	add_child(L)
	await get_tree().process_frame
	if cp <= 0:
		print("round the hatch")
		check(L.crew.size() == 5 - L.gone.size(), "%d of them" % L.crew.size())
		await until(func(): return L.stage == 1, 160.0, "off they go")
	if cp <= 1:
		print("the board")
		await tick(1.0)
		await throw("lamps")
		await throw("heat")
		check(L.board.left() == 4, "four down the wire")
		await throw("crane")
		check(L.board.left() == 5, "five isn't nine")
		await throw("horns")
		await until(func(): return L.stage == 2, 60.0, "it hums")
	if cp <= 4:
		await _show(how)
	if cp <= 5:
		await _tunnel(how)
	await _door()
	print("   FAILED %d" % bad if bad else "   all good")
	preload("res://tests/story.gd").end("aboard")
	get_tree().quit(1 if bad else 0)

## Round and round the hall, a line at a time.
func _show(_how: String) -> void:
	print("ladies and gentlemen")
	var spots := [Vector3(2.0, 0, 45.0), Vector3(-1.5, 0, 38.0), Vector3(4.5, 0, 33.0), Vector3(5.0, 0, 24.0), Vector3(0.0, 0, 18.0), Vector3(0.0, 0, 8.0), Vector3(4.0, 0, 16.0), Vector3(5.2, 0, 26.0), Vector3(0.0, 0, 33.0), Vector3(-5.0, 0, 46.0), Vector3(-4.0, 0, 53.0), Vector3(2.5, 0, 50.0)]
	var n := 0
	var t := 0.0
	var talked := 0.0
	var close := 99.0
	await tick(randf_range(0.0, 2.0))                 # never quite the same twice
	var began: float = L.idle
	while L.stage == 2 and not L.over and L.idle - began < 420.0:
		var p: Vector3 = L.player.global_position
		var near := 99.0
		for h: Host in L.hosts:
			if h.awake:
				near = minf(near, h.global_position.distance_to(p))
		close = minf(close, near)
		if near < 4.2 and L._going == "":
			Controls.release("ability")
			# the spot that's furthest from any of them, and not through them
			var best: Vector3 = spots[0]
			var bd := -99.0
			for s: Vector3 in spots:
				if s.distance_to(p) < 6.0:
					continue
				var d := 99.0
				for h: Host in L.hosts:
					d = minf(d, h.global_position.distance_to(s))
				var q := d - 0.25 * s.distance_to(p)
				if q > bd:
					bd = q
					best = s
			for w: Vector3 in L.path(p, best).slice(1):
				await go(w, 0.6, 9.0, false)
			n += 1
		else:
			if near < 2.0:
				Controls.release("ability")
			elif not Controls.held("ability"):
				Controls.press("ability")
			talked += get_process_delta_time()
		await get_tree().process_frame
	Controls.release("ability")
	Controls.release("run")
	check(L.stage == 3, "that was the show: %d lines, %d moves, %.0fs talking, closest %.1f" % [L.line, n, talked, close])
	if L.stage != 3:
		get_tree().quit(1)
		return
	check(L.aboard.size() == 5 - L.gone.size(), "%d aboard" % L.aboard.size())
	check(L.hosts.size() >= 5, "%d of them came" % L.hosts.size())
	await until(func(): return is_instance_valid(L.things.get("hatch")), 30.0, "not a word")
	# back past all of them. When one lights up, it's about to talk: get clear, and wait
	var goal := Vector3(0, 0, 57.4)
	t = 0.0
	while L.player.global_position.distance_to(goal) > 0.8 and t < 120.0 and not L.over:
		var p: Vector3 = L.player.global_position
		var d := Vector3.ZERO
		if L._speaker != null:
			for h: Host in L.hosts:
				var a := p - h.global_position
				a.y = 0
				if a.length() < 3.0:
					d += a.normalized() * (3.0 - a.length())
		else:
			var w: PackedVector3Array = L.path(p, goal)
			d = (w[1] if w.size() > 1 else goal) - p
		d.y = 0
		if d.length() > 0.15:
			L.player.yaw = atan2(-d.x, -d.z)
			Controls.bot_move = Vector2(0, 1)
		else:
			Controls.bot_move = Vector2.ZERO
		await get_tree().process_frame
		t += get_process_delta_time()
	Controls.bot_move = Vector2.ZERO
	if not L.over:
		await use("hatch")
	await until(func(): return L.stage == 4, 12.0, "down the ladder")

func _tunnel(how: String) -> void:
	print("the tunnel")
	for z in range(4, 34, 3):
		await go(L._along(z), 0.8, 14.0)
	await until(func(): return L._fake_on or L._said.has("fake"), 6.0, "somebody's calling")
	if how == "chatty":
		await until(func(): return L.hud.touch.buttons.radio[3] and not Radio.busy(), 12.0, "you could answer")
		var c: Array = L.radio_choices()
		check(c.size() >= 2, "%d things to say" % c.size())
		await c[0][1].call()
	for z in range(34, 84, 3):
		await go(L._along(z), 0.9, 14.0)
	check(not L.over, "through the ring")
	await go(Vector3(L.tube._mid(84.0), 0, 86.3), 0.6, 10.0)
	await until(func(): return L.stage == 5, 5.0, "out in the open")
	check(said.has("a47") or L._said.has("knows"), "and he knows it wasn't them")

func _door() -> void:
	print("the door")
	await tick(2.0)
	var o: Outside = L.outside
	await go(o.foot + o.out * 2.0 + Vector3(-2.0, 0, 0), 0.8, 30.0)
	await go(o.foot + o.out * 0.6, 0.5, 20.0)
	await use("climb")
	await until(func(): return is_instance_valid(L.things.get("door")) and not L._busy, 14.0, "up the ladder")
	check(absf(L.player.global_position.y - o.step.y) < 0.15, "on the step (%.2f)" % (L.player.global_position.y - o.step.y))
	await tick(0.5)
	await use("door")
	await until(func(): return L._asked and not L._busy, 30.0, "two of him")
	for i in 2:
		var c: Array = L.radio_choices()
		check(c.size() == 3 - i, "%d things to try" % c.size())
		await c[0][1].call()
	await until(func(): return L.stage == 6, 20.0, "nothing's worked")
	Controls.press("ability")
	await tick(1.2)
	Controls.release("ability")
	await tick(1.0)
	check(L.truth == 0 and L._going == "", "you can stop")
	var far: float = 99.0
	Controls.press("ability")
	await until(func(): return L.truth >= 5, 90.0, "all of it")
	Controls.release("ability")
	for h: Host in L.hosts:
		far = minf(far, h.global_position.distance_to(L.player.global_position))
	check(far < 3.0, "and it got as far as the ladder (%.1f)" % far)
	await until(func(): return L.hud.touch.buttons.thumb[3], 60.0, "it clicked")
	await tick(0.5)
	Controls.press("thumb")
	await tick(0.1)
	Controls.release("thumb")
	await until(func(): return L.over, 40.0, "that's him")
