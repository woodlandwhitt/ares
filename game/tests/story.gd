extends RefCounted
## One save carried from robot to robot, so the whole game can be played in one go. ARES_STORY is the file it lives in.

static func begin() -> void:
	var f := OS.get_environment("ARES_STORY")
	if f == "" or not FileAccess.file_exists(f):
		return
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(f))
	if j is Dictionary:
		for k in j:
			Game.progress[k] = j[k]
	print("carrying on: %s %s %s" % [Game.progress.chapter, Game.progress.checkpoint, JSON.stringify(Game.progress.done)])

static func end(next := "") -> void:
	var f := OS.get_environment("ARES_STORY")
	if f == "":
		return
	if next != "" and String(Game.progress.chapter) != next:
		print("  FAIL the story should be at %s and it's at %s" % [next, Game.progress.chapter])
	var o := FileAccess.open(f, FileAccess.WRITE)
	o.store_string(JSON.stringify(Game.progress))
	o.close()
	var t := Game.tapes()
	print("place: %s %s  done %s\ntapes: %s" % [Game.progress.chapter, Game.progress.checkpoint, JSON.stringify(Game.progress.done), t])
