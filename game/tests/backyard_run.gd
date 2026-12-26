extends Node
## Plays the prologue: stays up late, bats a ball about, roars, and shows them he's all right. args: [wait] (never presses anything)
var bad := 0
var said := []
var L: Node

func check(ok: bool, s: String) -> void:
	if not ok: bad += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", s])

func until(f: Callable, secs: float, s: String) -> void:
	var t := 0.0
	while not f.call() and t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()
	check(f.call(), "%s (%.0fs)" % [s, t])

func tick(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()

func go(to: Vector3, near := 0.4, secs := 12.0) -> bool:
	var t := 0.0
	var pl: Player = L.player
	while t < secs:
		var d := to - pl.global_position
		if Vector2(d.x, d.z).length() < near:
			break
		pl.yaw = atan2(-d.x, -d.z)
		Controls.bot_move = Vector2(0, 1)
		await get_tree().process_frame
		t += get_process_delta_time()
	Controls.bot_move = Vector2.ZERO
	return t < secs

func _ready() -> void:
	var idle := "wait" in OS.get_cmdline_user_args()
	Voice.started.connect(func(_l, id, _a): said.append(id))
	Game.checkpoint = 0
	Game.progress.done = {}
	Game.progress.chapter = "backyard"
	preload("res://tests/story.gd").begin()
	L = load("res://scenes/backyard.tscn").instantiate()
	add_child(L)
	await until(func(): return L.stage == 1, 60.0, "yours")
	check("kid01" in said and "kid03" in said and "kid06" in said, "they've been talking")
	check(not Game.progress.done.has("backyard"), "and it isn't bedtime")
	var pl: Player = L.player
	if not idle:
		check(await go(L.ball.global_position, 0.12, 9.0) or L.ball.linear_velocity.length() > 0.3, "to the ball")
		await tick(0.4)
		check(L.ball.global_position.distance_to(Vector3(1.25, 0.04, -2.1)) > 0.8, "it went %.1f m" % L.ball.global_position.distance_to(Vector3(1.25, 0.04, -2.1)))
		await tick(2.6)
		var n := said.size()
		Controls.press("ability"); await get_tree().process_frame; Controls.release("ability")
		await tick(3.0)
		check("kid24" in said and "kid22" in said, "and they had something to say about both")
		check(L.roars == 1, "a very big voice")
		# over the fence? No
		for to: Vector3 in [Vector3(0, 0, -9.5), Vector3(-9.8, 0, 0)]:
			await go(to, 0.3, 4.0)
			Controls.press("jump"); await tick(0.2); Controls.release("jump")
		check(absf(pl.global_position.x) < 9.0 and pl.global_position.z > -8.0 and pl.global_position.y < 0.8, "still in the yard, at %s" % pl.global_position.snappedf(0.1))
	await until(func(): return L.stage == 2, 40.0, "it's going up")
	await until(func(): return "kid12" in said, 60.0, "ladies and gentlemen")
	check(L.up.t > 12.0 and L.up.at(L.up.t).y > 120.0, "it's %.0f m up by then" % L.up.at(L.up.t).y)
	await until(func(): return L.stage == 3, 6.0, "and here's the noise")
	await until(func(): return L.stage == 4 and L.hud.touch.buttons.thumb[3], 60.0, "thumbs up?")
	if not idle:
		Controls.press("thumb"); await get_tree().process_frame; Controls.release("thumb")
		await tick(0.2)
		check(L.thumbed, "thumbs up")
	await until(func(): return "kid18" in said, 30.0, "there he is")
	check(("kid17" in said) == idle, "they gave him a minute" if idle else "straight away")
	await until(func(): return L.stage == 5, 20.0, "past his bedtime")
	await until(func(): return L.over, 60.0, "come on in")
	check("kid21" in said, "Commander")
	check(Game.progress.done.get("backyard", false) and Game.progress.chapter == "opening", "on to the press conference")
	check(absf(float(PhysicsServer3D.area_get_param(L.get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY)) - 9.8) < 0.1, "Earth weighs what it should")
	var sp: RID = L.get_world_3d().space
	L.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	check(absf(float(PhysicsServer3D.area_get_param(sp, PhysicsServer3D.AREA_PARAM_GRAVITY)) - 3.71) < 0.1, "and Mars is back to a third of it")
	print("   FAILED %d" % bad if bad else "   all good")
	preload("res://tests/story.gd").end("opening")
	get_tree().quit(1 if bad else 0)
