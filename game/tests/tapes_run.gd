extends Node
## Every one of the first crew's recordings: is there somewhere to stand, and does a tap play it?
var bad := 0
var said := []

func check(ok: bool, s: String) -> void:
	if not ok: bad += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", s])

func tick(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()

## Somewhere within arm's reach with room for a body in it, and the thing in view from there.
func stand(L: Node, t: Thing) -> bool:
	var pl: Player = L.player
	pl.free = true
	pl.set_physics_process(false)
	var sp := pl.get_world_3d().direct_space_state
	for r in [0.7, 1.0, 1.3, 1.6, 2.2, 3.0]:
		for i in 16:
			var p := t.global_position + Vector3(cos(i * TAU / 16.0) * r, 0.9, sin(i * TAU / 16.0) * r)
			var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 5.0, 1)
			q.exclude = [pl.get_rid()]
			var hit := sp.intersect_ray(q)
			if not hit or (hit.normal as Vector3).y < 0.7:
				continue
			pl.global_position = (hit.position as Vector3) + Vector3.UP * 0.04
			pl.reset_physics_interpolation()
			if pl.test_move(pl.global_transform, Vector3(0.001, 0, 0)):
				continue
			await get_tree().physics_frame
			for n in 2:
				var d: Vector3 = t.global_position - pl.cam.global_position
				pl.face(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
				await get_tree().process_frame
			if pl.target == t:
				pl.set_physics_process(true)
				return true
	pl.set_physics_process(true)
	return false

func _ready() -> void:
	Voice.started.connect(func(_l, id, _a): said.append(id))
	Game.set_meta("safe", true)
	Game.progress.said = []
	Game.progress.heard = []
	preload("res://tests/story.gd").begin()
	var was: Dictionary = Game.progress.duplicate(true)
	var a := OS.get_cmdline_user_args()
	for w: Array in [["wreck", 1, {"tape1": "y1"}], ["wreck", 3, {"tape2": "y2"}], ["wreck", 5, {"tape1": "y1", "tape2": "y2"}], ["deck", 0, {"log1": "L1", "log2": "L2", "log3": "L3"}], ["climb", 0, {"0": "j30"}], ["climb", 2, {"1": "j31", "2": "j32"}], ["climb", 3, {"3": "j33"}],
			["bones", 2, {}], ["actual", 0, {"tp1": "tp1", "tp2": "tp2", "tp3": "tp3"}], ["actual", 6, {"tp4": "tp4"}]]:
		if not a.is_empty() and a[0] != w[0]: continue
		print("--- %s %d" % [w[0], w[1]])
		Radio.clear()
		Game.checkpoint = w[1]
		Game.progress.done = {"words": 3}
		var L = load("res://scenes/%s.tscn" % w[0]).instantiate()
		add_child(L)
		await tick(2.5)
		var all: Dictionary = w[2]
		if w[0] == "bones":
			for h: Dictionary in L.tube.heads:
				all["head_" + String(h.who)] = L.TAPES[h.who]
		for k: String in all:
			var t: Thing = L.things.marks[int(k)] if w[0] == "climb" else L.things.get(k)
			if t == null:
				check(false, "%s isn't there" % k)
				continue
			check(await stand(L, t), "%s: somewhere to stand" % all[k])
			said.erase(all[k])
			t.used.call()
			await tick(0.6)
			check(all[k] in said, "%s plays" % all[k])
			await tick(Voice.length(all[k]) + 0.5)
		L.queue_free()
		await get_tree().process_frame
	for k: String in ["done", "chapter", "checkpoint", "back"]:
		if was.has(k): Game.progress[k] = was[k]
	preload("res://tests/story.gd").end()
	print("tapes: ", Game.tapes())
	for k: String in Game.tapes():
		if k != "aboard" and a.is_empty(): check(Game.tapes()[k][0] == Game.tapes()[k][1], "all of them: %s" % k)
	print("   FAILED %d" % bad if bad else "   all good")
	get_tree().quit(1 if bad else 0)
