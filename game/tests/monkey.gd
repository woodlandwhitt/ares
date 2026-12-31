extends Node
## monkey: presses anything. args: scene checkpoint seconds seed [difficulty] [lost,ids]
var l: Node
var caughts := 0
var low := -9.0 if not OS.get_cmdline_user_args()[0] in ["coast", "free_orbit", "sender", "homeward"] else -900.0
var smart := false                        # heads for whatever the arrow points at, most of the time
var _aim := 0.0
var _off := Vector3.ZERO
func _wander(dt: float) -> void:
	if not l.has_method("goal") or not l.player:
		return
	var g: Variant = l.goal()
	if g == null or (g is Object and not is_instance_valid(g)):
		return
	var at: Vector3 = g if g is Vector3 else g.global_position
	_aim -= dt
	if _aim <= 0.0:
		_aim = randf_range(1.0, 4.0)
		_off = Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)) if randf() < 0.5 else Vector3.ZERO
	var d: Vector3 = at + _off - l.player.global_position
	var far := Vector2(d.x, d.z).length()
	l.player.face(atan2(-d.x, -d.z), clampf(atan2(at.y - l.player.cam.global_position.y, maxf(far, 0.3)), -1.0, 1.0))
	Controls.bot_move = Vector2(0, 1) if far > 1.4 else Vector2(randf_range(-0.4, 0.4), 0.2)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[3]))
	for k in ["captions", "outlines", "latch", "reduced_flash"]:
		Game.settings[k] = randf() < 0.5
	Game.settings.fov = [0.85, 1.0, 1.24].pick_random()
	Game.settings.raise = [0.0, 0.18].pick_random()
	Game.settings.difficulty = int(a[4]) if a.size() > 4 else 1
	Game.progress.done = {"words": 1}
	if OS.has_environment("PROG"):
		var q: Dictionary = JSON.parse_string(OS.get_environment("PROG"))
		for k in q: Game.progress[k] = q[k]
	if a.size() > 5 and a[5] != "-":
		for k in a[5].split(","): Game.progress.done[k] = true
	Game.checkpoint = int(a[1])
	Controls.touch_active = true
	get_viewport().size = Vector2i(1544, 720)
	l = load("res://scenes/%s.tscn" % a[0]).instantiate()
	add_child(l)
	var t := 0.0
	var mv := Vector2.ZERO
	var look := Vector2.ZERO
	var acts := {}
	smart = OS.has_environment("SMART")
	while t < float(a[2]):
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if not is_instance_valid(l): break
		if l.over:
			caughts += 1
			Game.returning = true
			Radio.clear(); Voice.stop_all(); Controls.release_all()
			l.queue_free()
			await get_tree().process_frame
			l = load("res://scenes/%s.tscn" % a[0]).instantiate()
			add_child(l)
			continue
		if get_tree().paused:
			if randf() < 0.05:
				get_tree().paused = false
				if l._pause and is_instance_valid(l._pause): l._pause.queue_free()
			continue
		if randf() < dt * 0.7: mv = Vector2.from_angle(randf() * TAU) * randf_range(0.0, 1.0) if randf() < 0.6 else Vector2(randf_range(-0.2, 0.2), 1)
		if randf() < dt * 0.9: look = Vector2(randf_range(-4, 4), randf_range(-1.6, 1.6)) if randf() < 0.6 else Vector2.ZERO
		if smart and randf() < 0.985:
			_wander(dt)
		else:
			Controls.bot_move = mv
			Controls.touch_look += look
		if randf() < dt * 1.2:
			var k: String = ["jump", "use", "use", "use", "radio", "radio", "ability", "hint", "thumb", "pick1", "pick2", "pick3"].pick_random()
			acts[k] = acts.get(k, 0) + 1
			Controls.press(k)
			var hold := randf_range(0.02, 1.2)
			get_tree().create_timer(hold).timeout.connect(func(): Controls.release(k))
		if l.hud and not l.hud.choices.is_empty() and randf() < dt * 1.0:
			l.hud.picked.emit(randi() % l.hud.choices.size())
			l.hud.choices = []
		if randf() < dt * 0.02: l.pause_now()
		var p: Player = l.player
		if p and p.global_position.y < low:
			low = p.global_position.y - 5.0
			print("BAD fell to ", p.global_position, " stage ", l.get("stage"))
		if p and not (is_finite(p.global_position.x) and is_finite(p.global_position.y)): print("BAD player is at ", p.global_position); break
	print("done %s cp%s seed %s: %.0fs caught %d end cp %d stage %s at %s" % [a[0], a[1], a[3], t, caughts, Game.checkpoint, l.get("stage") if is_instance_valid(l) else "-", l.player.global_position if is_instance_valid(l) and l.player else "-"])
	get_tree().quit()
