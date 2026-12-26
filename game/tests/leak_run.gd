extends Node
## Tries every step a player could take, everywhere they could get to, and says if any of them goes off the edge of the world.
## args: [scene checkpoint cell-size reach]. With none, it does every indoor chapter.
const ALL := [["backyard", 0, 0.16, 40.0], ["wreck", 0, 0.24, 30.0], ["wreck", 2, 0.24, 60.0], ["wreck", 3, 0.24, 60.0], ["wreck", 4, 0.24, 60.0], ["wreck", 5, 0.24, 60.0], ["hush", 1, 0.24, 20.0], ["deck", 0, 0.3, 80.0], ["mars", 0, 0.4, 40.0], ["arrival", 0, 0.4, 30.0], ["climb", 0, 0.4, 30.0], ["climb", 2, 0.4, 30.0], ["hush", 2, 0.3, 30.0], ["bones", 1, 0.35, 70.0], ["bones", 2, 0.3, 90.0], ["bones", 3, 0.3, 90.0], ["bones", 5, 0.3, 90.0], ["actual", 1, 0.35, 70.0], ["actual", 5, 0.3, 90.0], ["actual", 6, 0.35, 60.0]]
var bad := 0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = true
	Game.set_meta("safe", true)
	Game.set_meta("no_hosts", true)
	var jobs: Array = ALL if a.is_empty() else [[a[0], int(a[1]) if a.size() > 1 else 0, float(a[2]) if a.size() > 2 else 0.24, float(a[3]) if a.size() > 3 else 60.0]]
	for j: Array in jobs:
		await _try(j[0], j[1], j[2], j[3])
	print("   FAILED %d" % bad if bad else "   all good")
	get_tree().quit(1 if bad else 0)

func _try(scene: String, cp: int, cell: float, reach: float) -> void:
	Radio.clear()
	Game.checkpoint = cp
	Game.progress.done = {"words": 1}
	var l: Node = load("res://scenes/%s.tscn" % scene).instantiate()
	add_child(l)
	for i in 40:
		await get_tree().physics_frame
	var t := 0.0
	while not l.player.free and t < 32.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	for i in 60:
		await get_tree().physics_frame
	var p: Player = l.player
	var sp := (p.get_world_3d() as World3D).direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = float(p.who.radius) * 0.94
	cap.height = float(p.who.eye) + 0.10
	var up := cap.height * 0.5 + 0.03
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	var start := p.global_position + Vector3.UP * 0.02
	var todo: Array[Vector3] = [start]
	var seen := {}
	var holes := {}
	var chest := float(p.who.eye) * 0.92 + 0.2
	var n := 0
	while not todo.is_empty() and n < 120000:
		var at: Vector3 = todo.pop_back()
		n += 1
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var side := Vector3(d.x, 0, d.y) * cell
			var to := at + side
			if Vector2(to.x - start.x, to.z - start.z).length() > reach:
				continue
			for lift: float in [0.0, 0.22, 0.44, 0.75, 1.1, 1.45]:
				if lift > chest:
					break
				# straight up, then across: nothing in the way of either
				q.transform = Transform3D(Basis(), at + Vector3.UP * up)
				if lift > 0.0:
					q.motion = Vector3.UP * lift
					if sp.cast_motion(q)[0] < 0.999:
						break
				q.transform = Transform3D(Basis(), at + Vector3.UP * (up + lift))
				q.motion = side
				if sp.cast_motion(q)[0] < 0.999:
					continue
				q.transform = Transform3D(Basis(), to + Vector3.UP * (up + lift))
				q.motion = Vector3.DOWN * 60.0
				var f: float = sp.cast_motion(q)[0]
				if f > 0.999:
					# sweeps that start by touching something can lie, so ask again with five thin lines
					var solid := false
					for o: Vector2 in [Vector2.ZERO, Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6)]:
						var r := PhysicsRayQueryParameters3D.create(to + Vector3(o.x * cap.radius, lift + 0.3, o.y * cap.radius), to + Vector3(o.x * cap.radius, -60.0, o.y * cap.radius), 1)
						r.hit_from_inside = true
						if not sp.intersect_ray(r).is_empty():
							solid = true
					if solid:
						break
					var k := Vector2i(roundi(to.x), roundi(to.z))
					if not holes.has(k):
						holes[k] = [at, to]
					break
				var land := to + Vector3.UP * (lift - f * 60.0 + 0.012)       # a long sweep's only so exact, and a boot that's a hair under the floor can't go anywhere
				var key := Vector3i(roundi((land.x - start.x) / cell), roundi(land.y / 0.3), roundi((land.z - start.z) / cell))
				if not seen.has(key):
					seen[key] = true
					todo.append(land)
				break
	var far := Rect2(start.x, start.z, 0, 0)
	for k: Vector3i in seen:
		far = far.expand(Vector2(start.x, start.z) + Vector2(k.x, k.z) * cell)
	print("       reaches x %.1f to %.1f, z %.1f to %.1f" % [far.position.x, far.end.x, far.position.y, far.end.y])
	print("  %s %s from checkpoint %d as %s: %d places, %d holes" % ["ok  " if holes.is_empty() else "FAIL", scene, cp, p.who.id, seen.size(), holes.size()])
	for k in holes.keys().slice(0, 14):
		print("       over the edge at %s going to %s" % [holes[k][0].snapped(Vector3.ONE * 0.01), holes[k][1].snapped(Vector3.ONE * 0.01)])
	if not holes.is_empty():
		bad += 1
	# and then somebody who won't sit still
	var fell := [0]
	p.rescued.connect(func(at: Vector3): fell[0] += 1; print("       fell out at ", at.snapped(Vector3.ONE * 0.01)))
	var low := 0.0
	var far2 := Vector3.ZERO
	seed(int(Time.get_ticks_usec()) if "any" in OS.get_cmdline_user_args() else 7)
	for s in 90:
		if not is_instance_valid(p) or l.over:
			break
		p.yaw = randf() * TAU
		Controls.bot_move = Vector2(randf_range(-0.6, 0.6), 1.0).limit_length()
		if randf() < 0.7:
			Controls.press("run")
		else:
			Controls.release("run")
		if randf() < 0.6:
			Controls.press("jump")
			Controls.release("jump")
		for i in 40:
			await get_tree().physics_frame
			if is_instance_valid(p):
				low = minf(low, p.velocity.y)
				if "trace" in OS.get_cmdline_user_args() and p.global_position.y > 1.2:
					var w := p.global_position.snapped(Vector3.ONE * 0.05)
					if w != get_meta("w", Vector3.ZERO):
						set_meta("w", w)
						print("t ", w, " climb" if p._climbing else "", " floor" if p.is_on_floor() else "")
				far2 = far2.max((p.global_position - start).abs())
	Controls.bot_move = Vector2.ZERO
	Controls.release_all()
	print("  %s a restless minute: fell out %d times, fastest drop %.1f m/s, wandered %s" % ["ok  " if fell[0] == 0 else "FAIL", fell[0], -low, far2.snapped(Vector3.ONE * 0.1)])
	if fell[0] > 0:
		bad += 1
	l.queue_free()
	for i in 5:
		await get_tree().process_frame
