extends Node
## Every later chapter hands over to the next one without going back to the menu, whether or not you've been there before.
const WAY := ["road", "street", "bird", "dream", "dish", "lodger", "wake", "sender", "coast", "double", "homeward"]
class Walker extends Node:
	var bad := 0
	func check(ok: bool, what: String) -> void:
		print(("  ok   " if ok else "  FAIL ") + what)
		bad += 0 if ok else 1
	func arrive_at(c: String, limit: float) -> float:
		var t := 0.0
		while t < limit:
			await get_tree().process_frame
			t += get_process_delta_time()
			var l := get_tree().current_scene as Level
			if l and l.chapter == c and not Game.passage.visible:
				break
		return t
	func _ready() -> void:
		await get_tree().process_frame
		for again in 2:
			for c in WAY:
				Game.carry_on(c, "ONE    /    2 OF 3", "WORD" if again == 0 else "", "What happened, in a sentence or two, so there is something to read while it loads.")
				var t: float = await arrive_at(c, 60.0)
				var l := get_tree().current_scene as Level
				check(l != null and l.chapter == c and not Game.passage.visible and t < 34.0, "%s to %s in %.1fs" % ["again" if again else "on", c, t])
				check(not Game.passage.waiting and Game._fade.color.a < 0.05, "and it's light")
				var logbook: Dictionary = Game.progress.get(c, {})
				if logbook.has("run"):
					logbook.run.opened = true
		print("  FAILED %d" % bad if bad else "  passed")
		get_tree().quit(1 if bad else 0)

func _ready() -> void:
	Game.testing = false
	Game.measuring = true                     # nothing gets written down
	Game.set_meta("safe", true)
	Game.progress = {"chapter": "aboard", "checkpoint": 1, "done": {"ending": "launch"}, "ends": ["launch"], "said": [], "heard": [], "back": {}, "bones": 0}
	get_tree().root.add_child.call_deferred(Walker.new())
