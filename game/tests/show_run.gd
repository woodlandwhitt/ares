extends Node
## Every film and set piece in Chapters 9 to 13 can be started from the developer menu, and gives the chapter back afterwards.
var bad := 0
func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	bad += 0 if ok else 1

func _ready() -> void:
	Game.testing = true
	Game.set_meta("films", true)
	Game.set_meta("safe", true)
	for k in ["morning", "road", "street", "bird", "dream"]:
		Game.progress = {"chapter": "aboard", "checkpoint": 1, "done": {"ending": "launch"}, "ends": ["launch"], "said": [], "heard": [], "back": {}, "bones": 0}
		var l: Level = load("res://scenes/%s.tscn" % k).instantiate()
		add_child(l)
		var t := 0.0
		while t < 70.0 and not (l.hud.playing and l.player.free and not is_instance_valid(l.reel) and t > 4.5):
			await get_tree().process_frame
			t += get_process_delta_time()
		check(t > 9.0 and t < 60.0, "%s opens with its film, and gives you the controls after %.0fs" % [k, t])
		for q: Array in l.showpieces():
			(q[1] as Callable).call()
			t = 0.0
			var shown := is_instance_valid(l.reel)
			while t < 60.0 and (is_instance_valid(l.reel) if shown else t < 9.0):
				await get_tree().process_frame
				t += get_process_delta_time()
			for i in 4:
				await get_tree().process_frame
			check(t < 59.0 and l.is_processing() and l.player.visible and l.hud.draw_.visible and get_viewport().get_camera_3d() == l.player.cam, "%s: %s, %.0fs" % [k, q[0], t])
		l.silence()
		l.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	print("  FAILED %d" % bad if bad else "  passed")
	get_tree().quit(1 if bad else 0)
