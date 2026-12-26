extends Node
## Which files a chapter wants, so they can be fetched before it's their turn. args: scene. Prints them, biggest first.
func _ready() -> void:
	Game.progress = {"chapter": "backyard", "checkpoint": 0, "done": {}, "heard": [], "bones": 0, "back": {}}      # nobody missing
	var sc := OS.get_cmdline_user_args()[0]
	Game.testing = false
	Game.set_meta("safe", true)
	if sc.contains("_"):                       # after_dead: that scene, for that ending
		Game.progress.done.ending = sc.get_slice("_", 1)
		sc = sc.get_slice("_", 0)
	var before := _have()
	Game.checkpoint = 0
	var l: Node = load("res://scenes/%s.tscn" % sc).instantiate()
	add_child(l)
	for i in 30:
		await get_tree().process_frame
	for p: String in _have():
		if not p in before and p.get_extension() in ["glb", "png", "jpg", "gdshader", "ogg", "ttf"]:
			print("NEED ", p)
	get_tree().quit()

func _have() -> Array:
	var o := []
	var todo := ["res://"]
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for s in DirAccess.get_directories_at(d):
			if not s.begins_with(".") and s != "tests":
				todo.append(d.path_join(s))
		for f in DirAccess.get_files_at(d):
			var p := d.path_join(f.trim_suffix(".import"))
			if f.ends_with(".import") or f.ends_with(".gdshader"):
				if not p in o and ResourceLoader.has_cached(p):
					o.append(p)
	return o
