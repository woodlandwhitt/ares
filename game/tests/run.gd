extends Node
## Plays Deck C with no screen: one careful player who should get through, one who just runs, and the rule itself.
##   godot --headless --fixed-fps 60 --path game res://tests/run.tscn -- [careful|reckless|rule] [runs]

var bad := 0
var level: Node
var blind := false                        # pays the Hosts no attention at all

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", what])

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var which: String = a[0] if a.size() > 0 else "all"
	if a.size() > 2:
		Game.settings.difficulty = int(a[2])
	if which in ["rule", "all"]:
		await rule()
	if which in ["careful", "all"]:
		var won := 0
		var n := int(a[1]) if a.size() > 1 else 3
		for i in n:
			seed(i + 1)
			if await careful():
				won += 1
		check(won >= maxi(1, int(n * 0.6)), "a careful player gets through (%d of %d)" % [won, n])
	if which in ["reckless", "all"]:
		var won := 0
		for i in 4:
			seed(i + 1)
			if await reckless():
				won += 1
		check(won == 0, "a player who runs, shouts and ignores them doesn't (%d of 4)" % won)
	print("FAILED %d" % bad if bad else "all good")
	get_tree().quit(1 if bad else 0)

func start(point := 0, side := "") -> void:
	if level:
		level.queue_free()
		await get_tree().process_frame
	Radio.clear()
	Controls.bot_move = Vector2.ZERO
	Game.checkpoint = point
	Game.returning = false
	Game.progress.done = {}
	level = load("res://scenes/deck.tscn").instantiate()
	add_child(level)
	if side != "":
		level.real_side = side
	await get_tree().physics_frame

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func rule() -> void:
	print("the rule")
	await start(2)
	var h: Host = level.hosts.h_b
	level.nibs_here = false
	await frames(120)
	var was := {}
	for k in level.hosts:
		was[k] = level.hosts[k].global_position
	await frames(60 * 20)
	var moved := false
	for k in level.hosts:
		if level.hosts[k].global_position.distance_to(was[k]) > 0.001:
			moved = true
	check(not moved, "nobody moves in twenty seconds of silence")
	Radio.say("k1", Vector3(27, 2, 37))
	await frames(200)
	check(h.walking and h.global_position.distance_to(was.h_b) > 2.0, "they walk while someone talks")
	Radio.clear()
	await frames(3)
	var p := h.global_position
	await frames(200)
	check(h.global_position.distance_to(p) < 0.001 and not h.walking, "they stop when the voice stops")
	Radio.say("k1", Vector3(6, 2, 30))
	Radio.say("k2", Vector3(28, 2, 22))
	await frames(60)
	check(Radio.nearest(Vector3(8, 0, 30)).id == "k1" and Radio.nearest(Vector3(26, 0, 22)).id == "k2", "each goes to the nearest voice")
	Radio.say("v1", Vector3(28, 2, 22), {"loud": true})
	check(Radio.nearest(Vector3(8, 0, 30)).id == "v1", "a shout beats a nearer voice")
	# nothing they do puts one through a wall
	var inside := false
	for i in 40:
		Radio.say("n2", Vector3(randf_range(5, 28), 2, randf_range(22, 38)))
		await frames(90)
		for k in level.hosts:
			if not level.open_at(level.hosts[k].global_position):
				inside = true
				print(k, level.hosts[k].global_position)
	check(not inside, "none of them ends up inside a wall")

## Walk to a place by the level's own map, keeping clear of the Hosts. Returns false if caught or stuck.
func walk(to: Vector3, close := 0.5, run := false, budget := 40.0) -> bool:
	var pl: Player = level.player
	var t := 0.0
	while t < budget:
		if level.over:
			return false
		var d := Vector2(to.x - pl.global_position.x, to.z - pl.global_position.z)
		if d.length() < close:
			Controls.bot_move = Vector2.ZERO
			return true
		var path := round_them(pl.global_position, to)
		var n: Vector3 = path[1] if path.size() > 1 else to
		if path.size() > 2 and Vector2(n.x - pl.global_position.x, n.z - pl.global_position.z).length() < 0.3:
			n = path[2]
		var dir := Vector3(n.x - pl.global_position.x, 0, n.z - pl.global_position.z).normalized()
		# don't walk into one, and get out of the way of one that's coming
		for h: Host in level.hosts.values():
			if blind: break
			var a := pl.global_position - h.global_position
			a.y = 0
			var r := 2.6 if h.walking else 0.8
			if a.length() < r:
				var side := Vector3(-a.z, 0, a.x).normalized()
				if side.dot(dir) < 0:
					side = -side
				dir = (dir + a.normalized() * (r - a.length()) * (2.4 if h.walking else 0.8) + side * 0.6).normalized()
		pl.face(atan2(-dir.x, -dir.z))
		Controls.bot_move = Vector2(0, 1.0 if run else 0.9)
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	return false

## The level's path, but going round anyone standing still.
func round_them(a: Vector3, b: Vector3) -> PackedVector3Array:
	var g: AStarGrid2D = level.grid
	var put: Array[Vector2i] = []
	for h: Host in level.hosts.values():
		for j in range(-2, 3):
			for i in range(-2, 3):
				var c: Vector2i = level._cell(h.global_position + Vector3(i, 0, j) * 0.5)
				if not g.is_point_solid(c) and Vector2((c.x + 0.5) * 0.5 - h.global_position.x, (c.y + 0.5) * 0.5 - h.global_position.z).length() < 0.72:
					g.set_point_solid(c, true)
					put.append(c)
	var p: PackedVector3Array = level.path(a, b)
	for c in put:
		g.set_point_solid(c, false)
	return p

func use(t: Thing) -> void:
	if t.on:
		t.used.call()

func quiet(limit := 25.0) -> void:
	var t := 0.0
	while Radio.busy() and t < limit and not level.over:
		await get_tree().physics_frame
		t += 1.0 / 60.0

func nearest() -> float:
	var d := 99.0
	for h: Host in level.hosts.values():
		d = minf(d, h.global_position.distance_to(level.player.global_position))
	return d

func lob(to: Vector3) -> void:
	var pl: Player = level.player
	var d := to - pl.global_position
	pl.face(atan2(-d.x, -d.z), 0.1)
	await frames(2)
	level.ability()

func fail(where: String) -> bool:
	print("    lost at: %s  player %s  caught %s  hosts %s  log %s" % [where, level.player.global_position.snappedf(0.1), level.over, level.hosts.values().map(func(h): return [h.id, h.global_position.snappedf(0.1)]), Radio.log_.slice(-5)])
	return false

func careful() -> bool:
	await start(0)
	var L := level
	var h: Dictionary = L.hosts
	await frames(60 * 8)
	if not await walk(Vector3(5.2, 0, 8.9)): return fail("hall")
	await quiet()
	use(L.things.panel)
	await frames(60)
	await quiet()
	if h.h_neck.global_position.z < 10.6:
		use(L.things.panel)
		await frames(30)
		await quiet()
	if not await walk(Vector3(16, 0, 8.6)): return fail("neck")
	await frames(60 * 9)
	await quiet()
	if not await walk(L.at("tape")): return fail("tape")
	use(L.things.tape)
	# the narrow aisle: lead it out, go in, get out while Nibs has its attention
	if not await walk(Vector3(18.5, 0, 14)): return fail("aisle")
	await lob(Vector3(15, 0, 17.5))
	await frames(60 * 4)
	await quiet()
	if h.h_stores.global_position.z < 16.6 and h.h_stores.global_position.x > 20.5: return fail("it wouldn't come out")
	if not await walk(L.at("fuse"), 1.2): return fail("fuse")
	use(L.things.fuse)
	for i in 14:
		await frames(30)
		if OS.has_environment("TRACE"): print("      ", i * 0.5, " ", h.h_stores.global_position.snappedf(0.1), " ", Radio.live.map(func(t): return t.id), " me ", L.player.global_position.snappedf(0.1), " tape at ", L.decoy.global_position.snappedf(0.1), " over ", L.over)
	await frames(6)
	await quiet()
	await frames(60 * 4)
	await quiet(8.0)
	var t := 0
	while h.h_stores.global_position.x > 20.4 and t < 4:
		L._ask_talk()
		await frames(150)
		await quiet()
		t += 1
	if L.decoy.out:
		if not await walk(L.decoy.global_position, 1.0): return fail("the tape player")
		L._take_back()
	if h.h_stores.global_position.distance_to(Vector3(18, 0, 18.4)) < 1.6:
		await lob(Vector3(15, 0, 12))
		await frames(60 * 4)
		await quiet()
	if not await walk(L.at("fusebox"), 1.0): return fail("fuse box")
	use(L.things.box)
	await frames(60 * 4)
	await quiet()
	if not await walk(Vector3(17.5, 0, 21.6)): return fail("hold")
	# keep Nibs quiet from a safe distance, throw a breaker, and be gone before the ship finishes its sentence
	var routes := {"east": [Vector3(24, 0, 22.5)], "west": [Vector3(20, 0, 37.5), Vector3(12, 0, 37.5)]}
	var leave := {"east": [Vector3(28, 0, 32.5), Vector3(24, 0, 37.5)], "west": [Vector3(6.5, 0, 37), Vector3(15.5, 0, 37.5), Vector3(24, 0, 33), Vector3(28, 0, 27)]}
	for k in ["east", "west"]:
		if nearest() > 6.5:
			await L._ask_hush()
		for p in routes[k] + [L.at(k)]:
			if not await walk(p, 1.1, true): return fail("to " + k)
		use(L.things[k])
		for p in leave[k]:
			if not await walk(p, 1.0, true): return fail("leaving " + k)
		await quiet()
	# the shutter shouts for itself. Wait at the far side, then let Nibs and the tape player lead them off.
	L._ask_open()
	await frames(60 * 6)
	if not await walk(Vector3(28.5, 0, 24), 1.0, true): return fail("waiting")
	await quiet(40.0)
	await frames(70)
	await quiet(20.0)
	if L.has_decoy and nearest() > 3.0:
		await lob(L.player.global_position + Vector3(-3, 0, -2))
		await frames(20)
		if not await walk(Vector3(28.5, 0, 32.5), 1.0, true): return fail("round")
		await frames(60 * 3)
		await quiet()
	if not await walk(Vector3(21.5, 0, 41), 0.8, true): return fail("shutter")
	if not await walk(Vector3(22.9, 0, 41.2), 0.6, true): return fail("the lever")
	use(L.things.lever)
	await frames(60)
	for s in ["l", "r"]:
		L._listen(s)
		await frames(40)
		await quiet()
	L._hatch(L.real_side)
	await frames(60 * 14)
	print("    through: ", L.finished, "  over ", L.over, "  lobby ", L.lobby, "  at ", L.player.global_position.snappedf(0.1), "  hosts ", L.hosts.values().map(func(h): return h.global_position.snappedf(0.1)), Radio.log_.slice(-8))
	return L.finished

func reckless() -> bool:
	blind = true
	var r: bool = await _reckless()
	blind = false
	return r

func _reckless() -> bool:
	await start(2)
	var L := level
	for step_ in ["east", "west"]:
		var t := 0.0
		walk(L.at(step_), 1.1, true, 14.0)
		while t < 14.0 and not L.over and L.player.global_position.distance_to(L.at(step_, 0)) > 1.3:
			if int(t * 60) % 240 == 0:
				L.say("v1", {"loud": true})
			await get_tree().physics_frame
			t += 1.0 / 60.0
		use(L.things[step_])
		await frames(200)
		if L.over: return false
	L._ask_open()
	if not await walk(Vector3(21.5, 0, 41), 0.8, true, 25.0): return false
	for s in ["l", "r"]:                  # (never mind the lever)
		L._listen(s)
		await frames(40)
		await quiet()
	return not L.over
