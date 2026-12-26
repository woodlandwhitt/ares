extends Node
## Finds the gnome in every chapter he's in.
func _ready() -> void:
	var bad := 0
	Game.progress.gnomes = []
	for q: Array in [["backyard", 0], ["mars", 1], ["wreck", 4], ["deck", 1], ["arrival", 1], ["climb", 1], ["hush", 2], ["bones", 1], ["actual", 0]]:
		Game.checkpoint = q[1]
		var L: Node = (load("res://scenes/%s.tscn" % q[0]) as PackedScene).instantiate()
		add_child(L)
		for i in 90: await get_tree().process_frame
		var t: Array = get_tree().get_nodes_in_group("things").filter(func(n): return n.label == "Look at the gnome")
		var ok := t.size() == 1
		if ok:
			var at: Vector3 = t[0].global_position
			t[0].used.call()
			ok = q[0] in Gnome.found()
			print("  %s %s: he's at %s, %.0f metres off" % ["ok  " if ok else "FAIL", q[0], at.snapped(Vector3.ONE * 0.1), at.distance_to(L.player.global_position)])
		else:
			print("  FAIL %s: %d of him" % [q[0], t.size()])
		if not ok: bad += 1
		L.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Gnome.seen("basin")
	if not Patches.have("gnomes"): bad += 1
	print("   all good" if bad == 0 else "   FAILED %d" % bad)
	get_tree().quit(bad)
