extends Node
## The end of the game the way a phone runs it: real scene changes, real sound, real waits. args: ending [first scene] [checkpoint]
class Hands extends Node:
	var which := ""
	var t := 0.0
	var was := ""
	var cool := 0.0
	func _process(dt: float) -> void:
		t += dt
		cool -= dt
		var l := get_tree().current_scene
		var now := "%s %s %s" % [l.name if l else "-", l.get("stage") if l else "", l.get("said_") if l and l.get("said_") != null else ""]
		if now != was:
			was = now
			print("  %5.0fs  %s" % [t, now])
			cool = 1.0
		if l == null or t > 900.0:
			if t > 900.0:
				print("FAIL still here"); get_tree().quit(1)
			return
		if l.name == "Title" and t > 5.0:
			var saved: Dictionary = Game.progress
			print("  back at the title: ends %s, place %s %s, line: %s" % [saved.get("ends"), saved.chapter, saved.checkpoint, Game.log_line("ended")])
			if t > 8.0:
				get_tree().quit()
			return
		if cool > 0.0 or l.get("over"):
			return
		match String(l.name):
			"Bones":
				if l.stage == 7:
					l._out(); cool = 99.0
			"Actual":
				if l.stage == 0 and t > 60.0: get_tree().quit()
				if l.stage == 5 and l.things.climb.on: l._up(); cool = 6.0
				elif l.stage == 5 and is_instance_valid(l.things.get("door")) and l.things.door.on: l._listen(); cool = 9.0
				elif l.stage == 5 and not l.radio_choices().is_empty(): l.radio_choices()[0][1].call(); cool = 14.0
				elif l.stage == 6:
					if l.truth < 5: Controls.press("ability")
					else: Controls.release("ability")
					if l.hud.touch.buttons.thumb[3]: Controls.press("thumb"); cool = 1.0
			"Aboard":
				if l.stage == 1 and not l._busy and not l.radio_choices().is_empty(): l.radio_choices()[-1][1].call(); cool = 9.0
				elif l.stage == 2 and l.things.has("tp5") and not l._busy:
					cool = 3.0
					match which:
						"launch":
							if not l.shut: l._line()
							else: Controls.press("thumb")
						"goodwill": l._go_aloud()
						"dead": l._off()
						"neighbors":
							if l.things.has("gary"): l.things.gary.used.call()
			"After":
				if l.things.has("sit") and l.things.sit.on: l.things.sit.used.call(); cool = 3.0
				elif which == "neighbors":
					if l.stage == 0: l.player.global_position = l.tube.ring + Vector3(0.3, 0.6, -5.5)
					if not l.radio_choices().is_empty(): l.radio_choices()[0][1].call(); cool = 4.0
				if l.stage == 2 and l._roll: l._roll._hold = 1.0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = false
	Game.progress = {"chapter": "aboard", "checkpoint": 1, "done": {"words": 6}, "heard": [], "bones": 0, "back": {}, "ends": []}
	if a[0] == "neighbors":
		for t: Array in Game.TAPES.values(): Game.progress.heard.append_array(t)
	var h := Hands.new()
	h.which = a[0]
	get_tree().root.add_child.call_deferred(h)
	Game.go("res://scenes/%s.tscn" % (a[1] if a.size() > 1 else "aboard"), int(a[2]) if a.size() > 2 else 1, 0.1)
