extends "res://tests/bones_run.gd"
## Every ending, from the cabin to the names. args: launch|goodwill|dead|neighbors [checkpoint] [lost_kepler,lost_nibs,lost_reg]

func swap(scene: String) -> void:
	L.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	L = load("res://scenes/%s.tscn" % scene).instantiate()
	add_child(L)
	await get_tree().process_frame

func _ready() -> void:
	A = OS.get_cmdline_user_args()
	Voice.started.connect(func(_l, id, _a): said.append(id))
	var all := ["launch", "goodwill", "dead", "neighbors"] if A.is_empty() else [A[0]]
	for e: String in all:
		print("--- %s" % e)
		Game.checkpoint = int(A[1]) if A.size() > 1 else (0 if e == "launch" else 1)
		Game.progress.done = {"words": 6}
		Game.progress.ends = []
		Game.progress.heard = []
		Game.progress.said = []
		if A.size() > 2:
			for k in A[2].split(","):
				Game.progress.done[k] = true
		if e == "neighbors":
			for t: Array in Game.TAPES.values():
				Game.progress.heard.append_array(t)
			Game.progress.heard.erase("tp5")
		preload("res://tests/story.gd").begin()
		L = load("res://scenes/aboard.tscn").instantiate()
		add_child(L)
		await _aboard(e)
		if e in ["goodwill", "dead"]:
			await swap("press")
			await until(func(): return L.over, 60.0, "the evening news")
		await swap("after")
		match e:
			"dead": await _garden()
			"neighbors": await _ring()
		await until(func(): return L.stage == 2, 60.0, "everybody's names")
		check(L._roll != null and L._roll.ending[0] != "", String(L._roll.ending[0]) if L._roll else "nothing")
		var t := 0.0
		while L._roll and not L._roll._done and t < 140.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		check(L._roll != null and L._roll._done, "and the page (%.0fs)" % t)
		check(e in Game.progress.ends, "remembered")
		L.queue_free()
		await get_tree().process_frame
	print("   FAILED %d" % bad if bad else "   all good")
	preload("res://tests/story.gd").end("")
	get_tree().quit(1 if bad else 0)

func _aboard(e: String) -> void:
	await until(func(): return L.stage == 1, 150.0, "so that's everybody")
	await until(func(): return L.hud.touch.buttons.radio[3], 60.0, "Mission Control")
	var n := 0
	while L.stage == 1 and n < 3 and not L.over:
		var c: Array = L.radio_choices()
		if not c.is_empty():
			await c[0][1].call()
			n += 1
		await get_tree().process_frame
	await until(func(): return L.stage == 2 and L.things.has("tp5"), 90.0, "it's up to you")
	check("f07" in said and "f16" in said and "f06" in said, "and none of those was an answer")
	await tick(0.5)
	match e:
		"launch":
			await go(Vector3(-0.15, 0, -0.95), 0.25, 8.0)
			await use("line")
			await until(func(): return L.shut and not L._busy, 6.0, "the line's shut")
			check(not L.things.go.on, "nobody can say it")
			Controls.press("thumb")
			await tick(0.1)
			Controls.release("thumb")
			await until(func(): return L.over, 90.0, "gone")
			check(L.space != null, "%.0f m, and then a long way" % L.alt)
		"goodwill":
			await go(Vector3(0, 0, -0.95), 0.25, 8.0)
			await use("go")
			await until(func(): return L.over, 90.0, "gone")
			check("f53" in said, "he didn't say that")
		"dead":
			await go(Vector3(0.15, 0, -0.95), 0.25, 8.0)
			await use("off")
			await tick(0.6)
			await use("off")
			await until(func(): return L.over, 30.0, "all off")
		"neighbors":
			check(not L.everything(), "one short")
			await go(Vector3(0.45, 0, -0.75), 0.3, 8.0)
			await use("tp5")
			await until(func(): return L.things.has("gary"), 40.0, "where's Gary?")
			await go(Vector3(0, 0, -0.9), 0.3, 8.0)
			await use("gary")
			await until(func(): return L.over, 12.0, "after him")

func _garden() -> void:
	await until(func(): return L.things.sit.on, 20.0, "the good kind of quiet")
	await go(Vector3(0.0, 0, 46.0), 0.6, 30.0)
	await go(Vector3(-0.4, 0, 50.6), 0.5, 20.0)
	await use("sit")

func _ring() -> void:
	await tick(3.0)
	await go(L.tube.ring + Vector3(0.3, 0, -4.8), 0.6, 60.0)
	await until(func(): return L.things.sit.on, 30.0, "come and sit down")
	var s: Vector3 = L._seats[0][0]
	var c: Vector3 = L.tube.ring
	await go(s + (s - c).normalized() * 1.0, 0.5, 30.0)
	await use("sit")
	for i in 4:
		await until(func(): return L.said_ == i + 1 and not L._busy, 60.0, "lesson %d" % (i + 1))
		var o: Array = L.radio_choices()
		check(not o.is_empty(), "something to say")
		if not o.is_empty():
			await o[0][1].call()
	check("c8" in said, "it said goodnight")
