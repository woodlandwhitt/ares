extends Node
## Loads every script, so a mistake in any of them shows up.
func _ready() -> void:
	var n := 0
	for d in ["core", "dev", "levels", "player", "ui", "world"]:
		for f in DirAccess.get_files_at("res://scripts/" + d):
			if f.ends_with(".gd"):
				var s: GDScript = load("res://scripts/%s/%s" % [d, f])
				n += 1
				if s == null or not s.can_instantiate():
					print("BROKEN ", f)
	print("read %d scripts" % n)
	get_tree().quit()
