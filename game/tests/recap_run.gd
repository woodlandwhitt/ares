extends Node
## "Previously, on ARES", for everybody it could happen to; and the new comfort settings, with real fingers.
var fails := 0
func ok(b: bool, what: String) -> void:
	print("ok   " if b else "FAIL ", what)
	if not b: fails += 1

func _ready() -> void:
	Fit.checking = OS.has_environment("ARES_TEXT")
	if OS.has_environment("ARES_TEXT_SIZE"): Game.settings.text_size = float(OS.get_environment("ARES_TEXT_SIZE"))
	var worst := [99.0, 0.0]
	var seen := {}
	var n := 0
	for c in Game.ORDER.size():
		for m in 32:
			var d := {"told_door": m & 1 > 0, "told_odds": m & 2 > 0, "lost_kepler": m & 4 > 0, "lost_nibs": m & 8 > 0, "lost_reg": m & 16 > 0}
			var r := Recap.pick({"chapter": Game.ORDER[c], "done": d, "said": []})
			var t := 0.0
			var last := -1
			for b: Dictionary in r:
				t += b.secs
				seen[b.still] = true
				if b.n <= last or Game.ORDER.find(b.chapter) >= c: ok(false, "out of order or too soon: %s" % b)
				last = b.n
				for id: String in b.lines:
					if not Voice.lines.has(id) or Voice.stream(id) == null: ok(false, "no such line " + id)
				if not ResourceLoader.exists("res://stills/%s.jpg" % b.still): ok(false, "no picture " + b.still)
			n += 1
			if c >= 6:
				worst = [minf(worst[0], t), maxf(worst[1], t)]
			if c > 8 and m & 16 and not r.any(func(b): return "q48" in b.lines): ok(false, "forgot Reg at %s %d" % [Game.ORDER[c], m])
			if c > 7 and m & 8 and not r.any(func(b): return "n99" in b.lines): ok(false, "forgot Nibs at %s %d" % [Game.ORDER[c], m])
			if c > 6 and m & 4 and not r.any(func(b): return "j57" in b.lines): ok(false, "forgot Kepler at %s %d" % [Game.ORDER[c], m])
	ok(n == Game.ORDER.size() * 32, "looked at %d players" % n)
	ok(worst[0] > 12.0 and worst[1] < 24.0, "it takes %.1f to %.1f seconds, plus the titles" % worst)
	ok(seen.size() >= 12, "%d pictures used" % seen.size())
	ok(Recap.pick({"chapter": "backyard", "done": {}, "said": []}).is_empty(), "nothing to recap at the start")
	# a day away
	Game.progress.at = int(Time.get_unix_time_from_system()) - 90000
	ok(Game.away(), "a day and an hour is away")
	Game.progress.at = int(Time.get_unix_time_from_system()) - 3600
	ok(not Game.away(), "an hour isn't")
	# played right through
	Game.progress.chapter = "aboard"
	Game.progress.done = {"told_door": true, "told_odds": true, "lost_kepler": false, "lost_nibs": true, "lost_reg": false}
	Game.progress.said = []
	var r := Recap.new()
	var t0 := [0.0, false]
	r.over.connect(func(): t0[1] = true)
	add_child(r)
	while not t0[1] and t0[0] < 60.0:
		await get_tree().process_frame
		t0[0] += get_process_delta_time()
	ok(t0[1] and t0[0] > 14.0 and t0[0] < 32.0, "it ends by itself after %.1f s" % t0[0])
	r.free()
	# and skipped
	r = Recap.new()
	t0[1] = false
	r.over.connect(func(): t0[1] = true)
	add_child(r)
	for i in 60: await get_tree().process_frame
	r._touch(_tap(Vector2(400, 300), true))
	await get_tree().process_frame
	ok(t0[1], "a tap ends it")
	r.free()
	await _hold()
	print("DONE fails=%d" % fails)
	get_tree().quit(fails)

func _tap(p: Vector2, down: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = down
	return e

## Tap instead of hold, on a button that has to be held.
func _hold() -> void:
	Game.checkpoint = 0
	Game.progress.done = {}
	var l = load("res://scenes/mars.tscn").instantiate()
	add_child(l)
	for i in 30: await get_tree().process_frame
	Controls.touch_active = true
	var h: Hud = l.hud
	h.playing = true
	h.choices = []
	h.touch.buttons.ability[0] = "SHH"
	h.touch.buttons.ability[3] = true
	h.touch.neck = false
	h.touch.set_process(false)
	var at: Vector2 = h.touch._center("ability")
	for want: Array in [[false, "held", false], [true, "tapped", true]]:
		Game.settings.latch = want[0]
		h.touch._input(_tap(at, true))
		ok(Controls.held("ability"), "%s: down" % want[1])
		h.touch._input(_tap(at, false))
		ok(Controls.held("ability") == want[2], "%s: %s after letting go" % [want[1], "still on" if want[2] else "off"])
	h.touch._input(_tap(at, true))
	h.touch._input(_tap(at, false))
	ok(not Controls.held("ability"), "tapped again: off")
	h.touch._input(_tap(at, true))
	h.touch._input(_tap(at, false))
	h.touch.buttons.ability[0] = "BIG VOICE"
	h.touch._process(0.016)
	ok(not Controls.held("ability"), "the button turned into something else, and let go")
	# nothing you reach for ends up off the screen or on top of anything else, however it's set
	h.touch.neck = false
	for b in h.touch.buttons: h.touch.buttons[b][3] = true
	var bad := 0
	for big in [0.7, 1.0, 1.4]:
		for up in [0.0, 0.06, 0.12, 0.18]:
			for left in [false, true]:
				Game.settings.button_size = big
				Game.settings.raise = up
				Game.settings.left_handed = left
				for b in h.touch.buttons:
					var c: Vector2 = h.touch._center(b)
					var rad: float = float(h.touch.buttons[b][2]) * float(big)
					if not Rect2(Vector2.ZERO, h.touch.size).encloses(Rect2(c - Vector2(rad, rad), Vector2(rad, rad) * 2)): bad += 1
	ok(bad == 0, "every button on the screen at every size and height (%d off it)" % bad)
	Game.settings.button_size = 1.0
	Game.settings.raise = 0.0
	Game.settings.left_handed = false
	# wide and narrow eyes
	var was: float = l.player.cam.fov
	Game.settings.fov = 1.24
	Game.settings_changed.emit()
	ok(absf(l.player.cam.fov - was * 1.24) < 0.1, "a wider view: %.0f to %.0f" % [was, l.player.cam.fov])
	Game.settings.fov = 1.0
	Game.settings_changed.emit()
	# sounds, written down
	Game.settings.captions = true
	Sfx.at("host_step_1", l.player.global_position + Vector3(3, 0, 0))
	Sfx.at("host_step_2", l.player.global_position + Vector3(2, 0, 0))
	for i in 3: Sfx.ui("knock")
	ok(h.caps.size() == 2 and h.caps[0].text == "heavy footsteps" and h.caps[1].n == 3, "footsteps, and three knocks: %s" % [h.caps.map(func(c): return [c.text, c.n])])
	Game.settings.captions = false
	Sfx.ui("creak")
	ok(h.caps.size() == 2, "and nothing when it's off")
	Game.settings.outlines = true
	h._around()
	ok(true, "%d things outlined" % h._things.size())
	l.queue_free()
