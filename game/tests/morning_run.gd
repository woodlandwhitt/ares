extends "res://tests/basin_run.gd"
## Old save, every stop, one failed recording, put the phone down, finish and replay.
const Morning := preload("res://scenes/morning.tscn")

func open() -> void:
	if L:
		Radio.clear()
		Voice.stop_all()
		L.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	L = Morning.instantiate()
	add_child(L)
	await tick(0.5)

func use(t: Thing) -> void:
	var at := t.global_position
	var side := Vector3(0, 0, 1.8)
	if t in L.bunks or t == L.radio_box:
		side = (Vector3(5, 0, -20) - at).slide(Vector3.UP).normalized() * 1.8
	await to(L.look.on_ground(at.x + side.x, at.z + side.z, 0.05))
	await tick(0.2)
	var d: Vector3 = at - L.player.cam.global_position
	L.player.face(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await tick(0.25)
	check(L.player.target == t, "in reach: " + t.label)
	if L.player.target == t:
		Controls.press("use")
		await tick(0.08)
		Controls.release("use")
	else:
		t.used.call()

func _ready() -> void:
	Game.testing = true
	Game.settings.difficulty = 1
	Game.progress = {"chapter": "aboard", "checkpoint": 1, "done": {"ending": "dead", "lost_reg": true},
		"ends": ["dead"], "heard": [], "said": [], "bones": 0, "back": {}}
	Kit.save().bag.append("tin")
	await open()
	var first: String = L.run.route[0]
	check(L.time_switch.label=="Read Gary's watch","the patrol clock cannot skip night")
	check(L._bunk_note("reg").contains("back through a vent"),"missing crew returns")
	check(L.radio_box.global_position.distance_to(L.camp.receiver.to_global(L.camp.receiver.get_meta("lens")))<0.01,"lamp on the receiver")
	check(L.run.ending == "dead" and L.crew.size() == 6, "the morning after Dead Air")
	check(not L.radio_box.on and L.bunks.size() == 7, "seven stops before the eighth")
	await tick(3.5)
	for t: Thing in L.bunks:
		await use(t)
	check(L.radio_box.on and L.run.bunks.size() == 7, "found the other stop")
	await use(L.radio_box)
	check(L.run.step == 0 and L.run.route[0] == first, "a route")
	# Exercise each task in a known order. Use the actual map locations.
	L.run.jobs = ["knock", "flight", "listen"]
	L.run.route = ["Lake", "Ball field", "Probes"]
	Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
	await open()
	check(L._job() == "knock" and L.route_mark().size() == 2, "resumed a JSON save")
	await use(L.button)
	await tick(4.6)
	check(L.hud.choices.size() == 4, "three answers and replay")
	L.hud._pick(L.hud.choices.find(L._code(int(L.run.code) ^ 1)))
	check(L.run.errors == 1 and L.run.step == 0, "wrong answer can be retried")
	await use(L.button)
	await tick(4.6)
	L.hud._pick(L.hud.choices.find(L._code(int(L.run.code))))
	check(L._job() == "flight" and L.night, "right answer after a retry")
	await use(L.button)
	Controls.press("jump")
	await tick(2.5)
	Controls.release("jump")
	await tick(7)
	check(L._job() == "listen", "flew through and landed with a stock tank")
	if L._job() != "listen":
		get_tree().quit(1)
		return
	await use(L.button)
	await tick(1)
	check(L.hosts.size() == 2 and Radio.busy(), "copied voices set two suits walking")
	Controls.press("radio")
	await tick(0.1)
	Controls.release("radio")
	var paused: float = L.charge
	var foot: Vector3 = L.hosts[0].position
	await tick(1.0)
	check(is_equal_approx(paused, L.charge) and foot.is_equal_approx(L.hosts[0].position), "silence freezes both")
	L._set_radio(true)
	await tick(9.0)
	check(L.run.errors == 2 and L.button.on and L.player.free and L.hosts.is_empty(), "caught and rescued by this station")
	await use(L.button)
	# Run a circle using the normal stick. Leaving the reception radius
	# (even straight up) pauses the tape, so stay near the ground.
	Controls.press("run")
	for frame in 700:
		if not L.recording:
			break
		var v: Vector3 = L.player.position - L.post.position
		var radius := Vector2(v.x, v.z)
		var radial := radius.normalized()
		var aim := radial.orthogonal() + radial * (5.0 - radius.length())
		Controls.bot_move = Vector2(aim.x, -aim.y).normalized()
		await get_tree().physics_frame
	Controls.bot_move = Vector2.ZERO
	Controls.release("run")
	await tick(0.3)
	print("   step ", L.run.step, " charge ", L.charge, " rescues + wrong answers ", L.run.errors)
	check(L.run.evidence.size()==3,"all three recordings enter the journal")
	check(L.run.step == 3 and L.hosts.is_empty(), "escaped the patrol")
	if L.run.step != 3:
		get_tree().quit(1)
		return
	await use(L.radio_box)
	check(L.hud.choices.size() == 3, "two replies and a way out")
	L.hud._pick(0)
	await tick(16.5)
	check(L.finished and not L.night and not is_instance_valid(L.visitor), "the visitor leaves at dawn")
	check(Patches.have("morning") and not Patches.have("untouched"), "patches reflect the run")
	check(Game.progress.done.lost_reg and Game.progress.ends == ["dead"] and "tin" in Kit.save().bag, "old flags, endings and loot intact")
	await open()
	check(L.run.route[0] != "Lake" and L.book.runs == 1 and L.run.bunks.is_empty(), "fresh route, saved result")
	# The secret choice is hidden until all five signals have been found.
	Patches.give("passenger")
	L.run.step = 3
	L._restore()
	await use(L.radio_box)
	check(L.hud.choices.size() == 4, "five scraps unlock a third reply")
	L.hud._pick(2)
	await tick(16.5)
	check(L.book.answer=="return","the latest reply carries to the rover")
	check("return" in L.book.replies and Patches.have("untouched"), "secret reply and a clean run")
	print("   FAILED %d" % bad if bad else "   all good")
	get_tree().quit(1 if bad else 0)
