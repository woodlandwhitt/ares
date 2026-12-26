extends Node
## Back after two days, the way a phone does it: the title, Continue, the recap, and then the chapter. Real scene changes.
class Eyes extends Node:
	var t := 0.0
	var got := []
	func _process(dt: float) -> void:
		t += dt
		var l := get_tree().current_scene
		if l == null: return
		if l.name == "Title":
			if not "title" in got and t > 2.0:
				got.append("title")
				print("menu: ", l.menu.items.map(func(i): return i[0]))
				l._chosen(0)
			if l.recap and is_instance_valid(l.recap) and not "recap" in got:
				got.append("recap")
				print("recap at %.1f: %s" % [t, Recap.pick(Game.progress).map(func(b): return b.still)])
		elif "title" in got:
			var ok: bool = "recap" in got and l.name == "Bones" and Game.checkpoint == 0
			print("%s at %.1f: %s %d" % ["ok" if ok else "FAIL", t, l.name, Game.checkpoint])
			set_process(false)
			await get_tree().create_timer(3.0).timeout
			Game.save()
			print("ok" if not Game.away() else "FAIL still away")
			get_tree().quit(0 if ok else 1)
		if t > 90.0:
			print("FAIL nothing happened"); get_tree().quit(1)
func _ready() -> void:
	Game.testing = false
	Game.progress = {"chapter": "bones", "checkpoint": 0, "done": {"told_door": true, "told_odds": false, "lost_kepler": true, "lost_nibs": false}, "heard": [], "bones": 0, "back": {}, "ends": [], "at": Time.get_unix_time_from_system() - 172800}
	get_tree().root.add_child.call_deferred(Eyes.new())
	Game.go("res://scenes/title.tscn", 0, 0.1)
