extends Node
## Plays chapter 2 with no screen: the hatch, three cylinders, the mast, the trail and the ridge.
var L: Node
var pl: Player
var bad := 0

func _ready() -> void:
	Game.checkpoint = 0
	Game.progress.done = {}
	preload("res://tests/story.gd").begin()
	L = load("res://scenes/mars.tscn").instantiate()
	add_child(L)
	pl = L.player
	var from := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() else 0
	await until(func(): return L.hud.playing and pl.free, 90.0, "wakes up")
	L.things.hatch.used.call()
	await until(func(): return pl.free, 20.0, "the hatch opens")
	await go(Vector3(0, 0, -5.5), 1.2, 25.0, "out of the hatch")
	await until(func(): return L.cylinders[0].thing.on, 60.0, "the cylinders are marked")
	await go(Vector3(5.2, 0, -4), 1.5, 20.0, "round the ship")
	await go(Vector3(9.8, 0, 8), 1.5, 20.0, "along the trench")
	await go(L.cylinders[0].node.position, 1.6, 30.0, "cylinder one")
	L.cylinders[0].thing.used.call()
	await go(Vector3(9.8, 0, 6), 1.5, 30.0, "back")
	await go(Vector3(4, 0, -9), 2.0, 30.0, "back again")
	await go(Vector3(-13.0, 0, -11.0), 1.5, 30.0, "to the rocks")
	for p in [Vector3(-16.4, 0, -13.6), Vector3(-19.6, 0, -16.6), Vector3(-24, 0, -19)]:
		await go(p, 0.9, 20.0, "climb %s" % p, true)
		print("      standing at ", pl.global_position.snappedf(0.01))
	check(pl.global_position.distance_to(L.cylinders[1].node.position) < 2.6, "cylinder two is in reach, at %s" % L.cylinders[1].node.position.snappedf(0.01))
	L.cylinders[1].thing.used.call()
	await go(Vector3(8, 0, -27), 1.5, 40.0, "toward the crack")
	await go(Vector3(20, 0, -27), 1.2, 30.0, "to the lip")
	await jump_to(Vector3(34, 0, -27), "a running jump over the crack")
	L.cylinders[2].thing.used.call()
	await until(func(): return L.stage == 2, 90.0, "all three")
	await go(Vector3(32.4, 0, -27), 0.8, 10.0, "turn round")
	await jump_to(Vector3(20, 0, -27), "and back")
	await go(Vector3(-6, 0, -7.4), 1.2, 60.0, "to the mast")
	L.things.mast.used.call()
	await until(func(): return L.stage == 3 and pl.free, 60.0, "the radio's raised")
	for p: Array in [[-9, -24], [-15, -44], [-15, -66], [-7, -92], [-7, -118], [-11, -139], [-12, -143]]:
		await go(Vector3(p[0], 0, p[1]), 1.6, 40.0, "the trail to %s" % p[1])
	await until(func(): return Game.progress.done.get("mars", false), 90.0, "the ridge plays out")
	print("air left ", snappedf(pl.air, 0.01), "   FAILED %d" % bad if bad else "   all good")
	preload("res://tests/story.gd").end("wreck")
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

func go(to: Vector3, close: float, secs: float, s: String, hop := false) -> void:
	var t := 0.0
	var last := pl.global_position
	var still := 0.0
	while t < secs:
		var d := Vector2(to.x - pl.global_position.x, to.z - pl.global_position.z)
		if d.length() < close and (pl.is_on_floor() or not hop):
			break
		pl.face(atan2(-d.x, -d.y))
		Controls.bot_move = Vector2(0, 1.0)
		Controls._held["run"] = d.length() > 4.0
		still = still + 1.0 / 60.0 if pl.global_position.distance_to(last) < 0.01 else 0.0
		last = pl.global_position
		if (still > 0.12 or hop) and pl.is_on_floor() and int(t * 60) % 20 == 0:
			Controls._tapped["jump"] = 3
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	var d := Vector2(to.x - pl.global_position.x, to.z - pl.global_position.z).length()
	check(d < close + 0.3, "%s (%.0fs)%s" % [s, t, "" if d < close + 0.3 else "  stuck at %s, %.1f away" % [pl.global_position.snappedf(0.1), d]])

func jump_to(to: Vector3, s: String) -> void:
	var t := 0.0
	var jumped := false
	var dir := signf(to.x - pl.global_position.x)
	while t < 12.0:
		var d := Vector2(to.x - pl.global_position.x, to.z - pl.global_position.z)
		pl.face(atan2(-d.x, -d.y))
		Controls.bot_move = Vector2(0, 1)
		Controls._held["run"] = true
		var edge: float = L.look.height(pl.global_position.x + dir * 1.0, pl.global_position.z)
		if not jumped and edge < pl.global_position.y - 0.5:
			Controls._tapped["jump"] = 3
			jumped = true
		if d.length() < 1.2: break
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Controls.bot_move = Vector2.ZERO
	check(Vector2(to.x - pl.global_position.x, to.z - pl.global_position.z).length() < 1.6, "%s  %s" % [s, pl.global_position.snappedf(0.1)])
