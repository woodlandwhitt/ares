extends Node
## The long shots at the front of Chapters 2, 3, 4, 5 and 8: they finish, they can be tapped away, and you're looking out of your own eyes afterwards.
var bad := 0
func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	bad += 0 if ok else 1

func _ready() -> void:
	Game.testing = true
	Game.set_meta("safe", true)
	Game.set_meta("films", true)
	for k in ["mars", "wreck", "arrival", "climb", "actual"]:
		for tap in [false, true]:
			Game.checkpoint = 0
			Game.progress = {"chapter": "aboard", "checkpoint": 1, "done": {}, "ends": [], "said": [], "heard": [], "back": {}, "bones": 0}
			var l: Level = load("res://scenes/%s.tscn" % k).instantiate()
			add_child(l)
			var t := 0.0
			var flying := false
			var low := 99.0
			var done := false
			while t < 14.0 and not done:
				await get_tree().process_frame
				t += get_process_delta_time()
				var cam := get_viewport().get_camera_3d()
				if cam and l.player and cam != l.player.cam:
					flying = true
					var land: Variant = l.get("look") if l.get("look") else l.get("night")
					if land is Object and land.has_method("height"):
						low = minf(low, cam.global_position.y - land.height(cam.global_position.x, cam.global_position.z))
					if tap and t > 1.6:
						var e := InputEventScreenTouch.new()
						e.pressed = true
						e.position = Vector2(300, 200)
						Input.parse_input_event(e)
				elif flying:
					done = true
			check(flying and done and l.player.visible and l.hud.draw_.visible and (t < 2.6 if tap else t > 4.0), "%s: %s after %.1fs" % [k, "tapped away" if tap else "comes down", t])
			if not tap and low < 90.0:
				check(low > 0.4, "%s: never lower than %.1f m" % [k, low])
			l.silence()
			l.queue_free()
			await get_tree().process_frame
			await get_tree().process_frame
	print("  FAILED %d" % bad if bad else "  passed")
	get_tree().quit(1 if bad else 0)
