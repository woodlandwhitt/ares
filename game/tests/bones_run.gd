extends Node
## Plays Chapter 7. args: checkpoint tell|rocks|more|patient [lost_kepler,lost_nibs] [quiet: don't say it back]
var L: Node
var said: Array = []
var heard_suit: Array = []
var bad := 0
var A: PackedStringArray

func check(ok: bool, what: String) -> void:
	print("  %s %s%s" % ["ok  " if ok else "FAIL", what, "" if ok else "  [%s stage %d]" % [L.player.global_position.snapped(Vector3.ONE * 0.1) if L and L.player else "-", L.stage if L else -1]])
	if not ok:
		bad += 1

func until(f: Callable, secs: float, what: String) -> bool:
	var t := 0.0
	while not f.call() and t < secs and not L.over:
		await get_tree().process_frame
		t += get_process_delta_time()
	var ok: bool = f.call()
	check(ok, "%s (%.0fs)" % [what, t])
	return ok

func tick(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()

func aim(at: Vector3) -> void:
	var d: Vector3 = at - L.player.cam.global_position
	L.player.yaw = atan2(-d.x, -d.z)
	L.player.pitch = atan2(d.y, Vector2(d.x, d.z).length())

func go(to: Vector3, near := 0.6, secs := 60.0, wary := false) -> bool:
	var t := 0.0
	while Vector2(to.x - L.player.global_position.x, to.z - L.player.global_position.z).length() > near and t < secs and not L.over:
		var p: Vector3 = L.player.global_position
		var d := Vector3(to.x - p.x, 0, to.z - p.z).normalized()
		if wary:
			var stop := false
			for h: Host in L.hosts:
				var a := p - h.global_position
				a.y = 0
				if a.length() < 3.4:
					d += a.normalized() * (3.4 - a.length()) * 1.3
				if a.length() < 1.5:
					stop = true
			d = d.normalized()
			if stop:
				Controls.press("run")
			else:
				Controls.release("run")
		L.player.yaw = atan2(-d.x, -d.z)
		Controls.bot_move = Vector2(0, 1)
		await get_tree().process_frame
		t += get_process_delta_time()
	Controls.bot_move = Vector2.ZERO
	Controls.release("run")
	return Vector2(to.x - L.player.global_position.x, to.z - L.player.global_position.z).length() <= near + 0.1

## Wait, but not like a post.
func lurk(f: Callable, secs: float, what: String) -> void:
	var t := 0.0
	while not f.call() and t < secs and not L.over:
		var p: Vector3 = L.player.global_position
		var d := Vector3.ZERO
		for h: Host in L.hosts:
			var a := p - h.global_position
			a.y = 0
			if a.length() < 4.5:
				d += a.normalized() * (4.5 - a.length())
				d += Vector3(-a.z, 0, a.x).normalized() * 0.8 * signf(L.tube._mid(p.z) - p.x + 0.01) * signf(a.z + 0.01) * -1.0
		# A cluster can push the test player all the way back to the ladder.
		# Reg should resume the walk to his lookout as soon as there's room.
		if p.z < 45.0:
			var lookout: Vector3 = L.tube.at(minf(p.z + 4.0, 49.0), -0.5)
			d += (lookout - p).slide(Vector3.UP).normalized() * 1.3
		if d.length() > 0.2:
			L.player.yaw = atan2(-d.x, -d.z)
			Controls.bot_move = Vector2(0, 1)
		else:
			Controls.bot_move = Vector2.ZERO
		await get_tree().process_frame
		t += get_process_delta_time()
	Controls.bot_move = Vector2.ZERO
	var ok: bool = f.call()
	check(ok, "%s (%.0fs)" % [what, t])

func use(k: String) -> void:
	aim(L.things[k].global_position)
	await tick(0.1)
	check(L.player.target == L.things[k], "in reach: " + k)
	L.things[k].used.call()

func _ready() -> void:
	A = OS.get_cmdline_user_args()
	var cp := int(A[0]) if A.size() > 0 else 0
	var how: String = A[1] if A.size() > 1 else "tell"
	Game.checkpoint = cp
	Game.progress.done = {"words": 4}
	preload("res://tests/story.gd").begin()
	if A.size() > 2:
		for k in A[2].split(","):
			Game.progress.done[k] = true
	Voice.started.connect(func(_l, id, _a): said.append(id); heard_suit.append(id))
	if A.is_empty():
		Game.set_meta("safe", true)                    # nobody's looking over its shoulder on the build machine
	L = load("res://scenes/bones.tscn").instantiate()
	add_child(L)
	await get_tree().process_frame
	if cp <= 0:
		print("helmets together")
		check(L.crew.size() == 6 - L.gone.size(), "%d helmets in a ring" % (L.crew.size() + 1))
		await until(func(): return L.stage == 2, 60.0, "the door")
	if cp <= 1:
		await _fly()
	if cp <= 2:
		await _under()
	if cp <= 3:
		await _call(how)
	if cp <= 4:
		await _hatch()
	await _gary(not "quiet" in A)
	print("   FAILED %d" % bad if bad else "   all good")
	preload("res://tests/story.gd").end("actual")
	get_tree().quit(1 if bad else 0)

func _fly() -> void:
	print("the hall")
	await go(Vector3(0, 0, 3.0))
	await until(func(): return L._said.has("wings"), 40.0, "there's air")
	aim(Vector3(0, 6, 20))
	Controls.press("jump")
	await tick(0.05)
	Controls.release("jump")
	await until(func(): return L.flight.on, 2.0, "and off the ground")
	var top := 0.0
	var fast := 0.0
	var t := 0.0
	var way := [Vector3(0, 9, 14), Vector3(-9.8, 11.2, 13.2), Vector3(0, 8, 22), Vector3(9.9, 11.2, 19.0), Vector3(-6.9, 6.0, 22.6), Vector3(0, 12, 26), Vector3(9.9, 8.6, 27.6), Vector3(0, 13, 32), Vector3(-6.5, 16.0, 36.6), Vector3(1.8, 10.3, 36.5), Vector3(-9.8, 11.2, 43.6), Vector3(9.8, 8.6, 42.0), Vector3(0.4, 12.0, 46.6), Vector3(6.9, 12.0, 46.2), Vector3(0, 11, 56), Vector3(-12.2, 12.0, 57.0), Vector3(-6, 13, 40), Vector3(0, 6, 25), Vector3(0, 7, 12), Vector3(12.2, 12.0, 8.0), Vector3(0, 9, 14)]
	for w: Vector3 in way:
		var s := 0.0
		while L.player.global_position.distance_to(w) > 1.7 and s < 14.0:
			aim(w)
			if L.flight.on:
				var climb: float = w.y - L.player.global_position.y
				if (climb > 0.5 or L.flight.speed < 5.0) and L.flight._rest <= 0.0:
					L.flight.flap()
				Controls.bot_move = Vector2(0, -0.6) if L.player.global_position.distance_to(w) < 5.0 and L.flight.speed > 6.0 else Vector2.ZERO
			else:
				Controls.press("jump")
				Controls.release("jump")
			await get_tree().process_frame
			s += get_process_delta_time()
			t += get_process_delta_time()
			top = maxf(top, L.player.global_position.y)
			fast = maxf(fast, L.flight.speed)
		if s >= 14.0:
			print("       couldn't get to %s, at %s going %.1f" % [w, L.player.global_position.snapped(Vector3.ONE * 0.1), L.flight.speed])
	Controls.bot_move = Vector2.ZERO
	check(top > 14.0 and top < 18.4, "up to %.1f metres, and no higher" % top)
	check(fast > 7.0, "as fast as %.1f metres a second" % fast)
	check(L.got >= 8, "%d interesting bones" % L.got)
	check(L.player.global_position.y > -0.5 and absf(L.player.global_position.x) < 13.0, "still in the hall")
	# round the hoops
	await _wings()
	var shape := SphereShape3D.new()
	shape.radius = 1.5
	for i in Roof.HOOPS.size():
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.transform.origin = Roof.HOOPS[i]
		q.collision_mask = 1
		var hit: Array = L.get_world_3d().direct_space_state.intersect_shape(q, 1)
		check(hit.is_empty(), "hoop %d's got room round it" % (i + 1))
	for i in Roof.HOOPS.size() + 0:
		var r: Node3D = L.roof.rings[i]
		var ahead: Vector3 = -r.global_basis.z
		var into: Vector3 = r.global_position + ahead * 1.2
		await _to(r.global_position - ahead * 3.0, 1.6)
		await _to(into, 1.2)
		if L.roof.at != (i + 1) % Roof.HOOPS.size() :
			await _to(r.global_position - ahead * 3.0, 1.0)
			await _to(into, 1.0)
	check(L.roof.laps == 1, "round all of them (%d, %d laps, %.0fs)" % [L.roof.at, L.roof.laps, L.roof.best])
	# and a lie down
	await _to(Roof.BED + Vector3(0, 0.6, 2.4), 1.2)
	L.roof._lie()
	await tick(9.0)
	check("qq05" in said and L.player.seated, "in the hammock, reading the ceiling")
	check(Patches.have("roof"), "a patch for it")
	Controls.press("use")
	await tick(0.05)
	Controls.release("use")
	await tick(0.5)
	check(L.flight.on and not L.player.seated, "and up")
	await _to(Roof.NEST + Vector3(-2.0, 0.6, 0.0), 1.4)
	await tick(1.5)
	# straight down as hard as it goes: nothing bad happens
	aim(L.player.global_position + Vector3(0.1, -6, 3))
	Controls.bot_move = Vector2(0, 1)
	await tick(3.5)
	Controls.bot_move = Vector2(0, -1)
	await until(func(): return not L.flight.on or L.player.is_on_floor(), 8.0, "down in one piece")
	Controls.bot_move = Vector2.ZERO
	await until(func(): return L.things.has("hatch"), 70.0, "voices under the floor")
	if L.flight.on:
		L.flight.land()
	await go(Vector3(0, 0, 52.9), 0.5, 60.0)
	await use("hatch")
	await until(func(): return L.stage == 3, 20.0, "down the ladder")

func _under() -> void:
	print("under the floor")
	await tick(1.0)
	check(L.player.global_position.y > 2.0, "on the ledge at %.1f" % L.player.global_position.y)
	var a: Vector3 = L.hosts[0].global_position
	await tick(12.0)
	check(L.hosts[0].global_position.distance_to(a) > 0.8, "they're walking")
	var ring: Vector3 = L.tube.ring
	await go(L.tube.at(16.0, 0.0), 0.8, 60.0, true)
	await go(L.tube.at(34.5, 0.0), 0.8, 90.0, true)
	await go(Vector3(ring.x, 0, ring.z), 0.7, 60.0, true)
	check(not L.over, "to the ring, past all of them")
	for k in ["marsh", "crewman", "human", "okafor"]:
		var n: Node3D = L.tube.heads.filter(func(q): return q.who == k)[0].node
		var inside: Vector3 = ring + (n.global_position - ring) * 0.55
		await go(Vector3(ring.x, 0, ring.z), 0.7, 20.0)
		await go(inside, 0.4, 20.0)
		await use("head_" + k)
		await until(func(): return not L._busy, 20.0, "%s's own voice" % k)
	await until(func(): return L._said.has("rounds"), 30.0, "last rounds")
	await go(ring, 0.6, 20.0)
	L.ability()
	await until(func(): return "q37" in said, 60.0, "why it does it")
	await until(func(): return "q40" in said, 40.0, "six more places")
	check(L.tube.stands.size() == 6 and not L.tube.stands.any(func(s): return s.who == "gary"), "and none of them's Gary's")
	await until(func(): return L.stage == 4, 20.0, "Ares calls")

func _call(how: String) -> void:
	print("the call")
	await until(func(): return L._said.has("faced") and "q42" in said, 40.0, "they turn round")
	await until(func(): return not L.radio_choices().is_empty(), 5.0, "you can answer")
	var ring: Vector3 = L.tube.ring
	# somewhere with a way out: the far wall, past the ring
	for i in 6:                                          # swept along with them? Let them go by, and walk back
		if await go(L.tube.at(49.0, -0.5), 0.8, 40.0, true) or L.over:
			break
		await tick(4.0)
	var gap := func() -> float: return L.hosts.map(func(h): return h.global_position.distance_to(L.player.global_position)).min()
	await lurk(func(): return gap.call() > 20.0, 130.0, "they've all gone to the ladder")
	for h: Host in L.hosts:
		if h.global_position.z > 20.0:
			print("       %s stuck at %s, open %s, u %.2f, going %s" % [h.id, h.global_position.snapped(Vector3.ONE * 0.1), L.open_at(h.global_position), (h.global_position.x - L.tube._mid(h.global_position.z)) / L.tube.wide(h.global_position.z), h._path])
	print("       nearest %.0f metres" % gap.call())
	if how == "rocks":
		L._picked(1)
		await until(func(): return "q48" in said and L.stage == 5, 20.0, "only rocks")
		check(L.told == 0, "told him nothing")
	else:
		L._picked(0)
		await until(func(): return L.told == 1, 40.0, "told him where they go")
		check(L.hosts.any(func(h): return h.global_position.distance_to(L.player.global_position) < 24.0), "and here they come")
		print("       nearest %.0f metres" % gap.call())
		await go(L.tube.at(60.0, 0.4) if how != "patient" else L.tube.at(64.0, 0.4), 0.8, 60.0)
		print("       nearest %.0f metres" % gap.call())
		await tick(0.6)
		L._picked(0)
		await until(func(): return L.told == 2, 40.0, "told him what it did")
		await until(func(): return "q46" in said and not Radio.busy(), 25.0, "that's an order")
		if how in ["more"]:
			for h: Host in L.hosts:                       # however it's gone so far, they're close
				h.global_position = L.player.global_position + Vector3(cos(h.get_index()) * 7.0, 0, sin(h.get_index()) * 7.0)
			await tick(0.5)
			L._picked(1)
			await until(func(): return L.lost, 40.0, "he stayed to finish")
			await until(func(): return "q50" in said, 10.0, "it's quite all right")
			return
		if how == "patient":
			await until(func(): return not L.radio_choices().is_empty(), 25.0, "still on the air")
			for h: Host in L.hosts:
				h.global_position = L.tube.at(16.0, 0.0)
			L._picked(1)
			await until(func(): return L.stage == 5, 40.0, "one more thing, from far enough away")
			check(L.told == 3 and not L.lost, "all of it, and he's still here")
		else:
			await until(func(): return not L.radio_choices().is_empty(), 25.0, "his turn")
			L._picked(0)
			await until(func(): return L.stage == 5, 20.0, "coming up")
	Game.set_meta("safe", true)                          # the robot isn't graceful. A player has eyes
	await go(L.tube.at(22.0, 0.35), 0.8, 70.0, true)
	await go(L.tube.at(9.0, 0.0), 0.8, 60.0, true)
	await go(L.tube.at(1.7, 0.0), 0.5, 40.0, true)
	Game.remove_meta("safe")
	await use("ladder")

func _hatch() -> void:
	print("round the hatch")
	await until(func(): return L.stage == 6 and String(L.player.who.id) == "gary", 30.0, "you're Gary")
	check(L.crew.has("reg") != L.lost, "Reg's %s" % ("not there" if L.lost else "there"))
	await until(func(): return "q63" in said, 90.0, "not even good luck")
	check(("q56" in said) == L.lost and ("q55" in said) != L.lost, "whoever knows, says")
	await until(func(): return L.stage == 7, 30.0, "okay")

func _gary(back: bool) -> void:
	print("two hundred and forty feet")
	await until(func(): return L.player.free, 10.0, "off he goes")
	var talk := said.size()
	var t0 := Time.get_ticks_msec()
	var T: Trams = L.trams
	check(L.player.global_position.y > 2.0, "from the ladder")
	var secs := [0.0]
	var clock := func(): secs[0] += get_process_delta_time() / Engine.time_scale
	get_tree().process_frame.connect(clock)
	await _walk(13.0)
	print("       %3.0f s: _walk" % secs[0])
	await _lever(0, 1)
	print("       %3.0f s: _lever" % secs[0])
	await _ride(24.5)
	print("       %3.0f s: _ride" % secs[0])
	check(L.player.global_position.z > 20.0, "carried as far as the bucket (%.0f)" % L.player.global_position.z)
	await _slow_door(0)
	print("       %3.0f s: _door" % secs[0])
	if back:
		await _walk(27.6)
		print("       %3.0f s: _walk" % secs[0])
		await _lever(1, 2)
		print("       %3.0f s: _lever" % secs[0])
		await _ride(37.0)
		print("       %3.0f s: _ride" % secs[0])
		await go(L.tube.at(43.0, 0.28), 0.9, 200.0)
		print("       %3.0f s: go" % secs[0])
		await until(func(): return "ring10" in said.slice(talk), 90.0, "somebody say it back")
		print("       %3.0f s: until" % secs[0])
		await use("head_crewman")
		await until(func(): return "q65" in said, 12.0, "night")
		print("       %3.0f s: until" % secs[0])
		await until(func(): return L._silence > 0.0, 12.0, "and it's quiet")
		print("       %3.0f s: until" % secs[0])
		var q: Vector3 = L.hosts[2].global_position
		await tick(4.0)
		check(L.hosts[2].global_position.distance_to(q) < 0.05, "all of them, standing still")
		await until(func(): return not L._busy, 20.0, "and on")
		print("       %3.0f s: until" % secs[0])
	T.stop = 3
	await _ride(54.0)
	print("       %3.0f s: _ride" % secs[0])
	check(L.player.global_position.z > 48.0, "carried as far as the sand (%.0f)" % L.player.global_position.z)
	await _slow_door(1)
	print("       %3.0f s: _door" % secs[0])
	check(T._pat_n >= 4 and "gg11" in heard_suit and "gg12" in heard_suit, "somebody waited with him")
	await tick(6.0)
	T.stop = 4
	await _ride(76.0)
	print("       %3.0f s: _ride" % secs[0])
	check(L.player.global_position.z > 68.0 or L.stage == 8, "carried to the far end (%.0f)" % L.player.global_position.z)
	await _walk(82.4)
	print("       %3.0f s: _walk" % secs[0])
	get_tree().process_frame.disconnect(clock)
	print("       %.0f seconds, %d suits ridden, %d lengths of wire" % [secs[0], T.rode.size(), L._laid.size()])
	check(secs[0] > 60.0 and secs[0] < 420.0, "not too long, and not too short")
	var words := said.slice(talk).filter(func(q): return Voice.lines[q].who in ["ares", "zebra", "kepler", "nibs", "buttons", "reg"] and String(q).begins_with("q"))
	check(words.is_empty() or L.stage == 8, "and nobody said a word %s" % [words])
	await until(func(): return L.stage == 8, 60.0, "out the other side")
	await until(func(): return "q69" in said, 30.0, "yep")
	await until(func(): return L.over, 60.0, "the end")
	check(int(Game.progress.done.words) == 5, "page 40 has five words")
	check(bool(Game.progress.done.get("said_night", false)) == back, "it's written down whether he said it")
	check(Engine.time_scale == 1.0, "the world's back to its own speed")

## On foot, with the world going by.
func _walk(z: float) -> void:
	var s := 0.0
	Controls.press("ability")
	while L.player.global_position.z < z and s < 400.0 and L.stage == 7:
		var w: Vector3 = L.tube.at(minf(L.player.global_position.z + 2.5, z + 0.5), 0.0)
		if L.trams.gates.any(func(g): return not g.open and absf(g.z - L.player.global_position.z) < 1.2): break
		var d: Vector3 = w - L.player.global_position
		L.player.yaw = atan2(-d.x, -d.z)
		Controls.bot_move = Vector2(0, 1) if L._bump == null else Vector2.ZERO
		await get_tree().process_frame
		s += get_process_delta_time()
	Controls.bot_move = Vector2.ZERO
	Controls.release("ability")

func _lever(i: int, to: int) -> void:
	L.trams._points(i)
	await get_tree().process_frame
	var k: int = L.trams.menu.find_custom(func(m): return String(m[0]).ends_with(String(Trams.STOPS[to][0]).to_lower()))
	check(k >= 0, "a lever for %s" % Trams.STOPS[to][0])
	L.hud._pick(k)
	await tick(0.5)
	check(L.trams.stop == to, "points changed")

## Take hold of whichever one's nearest, and hang on till it gets there.
func _ride(z: float) -> void:
	var T: Trams = L.trams
	var s := 0.0
	var still := 0.0
	var at := 0.0
	Controls.press("ability")
	while s < 900.0 and L.player.global_position.z < z and L.stage == 7:
		if T.riding == null:
			var best: Host = null
			for h: Host in L.hosts:
				if h.awake and h != T.patient and (best == null or h.global_position.distance_to(L.player.global_position) < best.global_position.distance_to(L.player.global_position)): best = h
			if best and best.global_position.distance_to(L.player.global_position) < 2.0 and L._bump == null:
				T._grab(best)
			elif best:
				var d: Vector3 = best.global_position - L.player.global_position
				L.player.yaw = atan2(-d.x, -d.z)
				Controls.bot_move = Vector2(0, 1) if L._bump == null else Vector2.ZERO
		await get_tree().process_frame
		s += get_process_delta_time()
		if T.riding:
			still = still + get_process_delta_time() if absf(T.riding.position.z - at) < 0.002 else 0.0
			at = T.riding.position.z
			if still > 12.0: break
		if T.riding and T.riding.global_position.distance_to(T.horn() * Vector3(1, 0, 1)) < 1.6: break
	Controls.bot_move = Vector2.ZERO
	Controls.release("ability")
	T.let_go()
	await tick(0.6)

func _slow_door(k: int) -> void:
	var g: Dictionary = L.trams.gates[k]
	check(not g.open, "it's shut")
	L.trams._start(k)
	var s := 0.0
	Controls.press("ability")
	while not g.open and s < 200.0:
		await get_tree().process_frame
		s += get_process_delta_time()
	Controls.release("ability")
	check(g.open, "an hour later (%.0fs), it isn't" % s)
	await tick(3.0)

func _wings() -> void:
	if not L.flight.on:
		Controls.press("jump")
		await tick(0.05)
		Controls.release("jump")

func _to(w: Vector3, near: float) -> void:
	var s := 0.0
	while L.player.cam.global_position.distance_to(w) > near and s < 14.0:
		var d: Vector3 = w - L.player.cam.global_position
		L.player.yaw = atan2(-d.x, -d.z)
		L.player.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()) + 0.10, -1.3, 1.3)
		if L.flight.on:
			if (d.y > 0.4 or L.flight.speed < 4.5) and L.flight._rest <= 0.0:
				L.flight.flap()
			Controls.bot_move = Vector2(0, -0.8) if d.length() < 5.0 and L.flight.speed > 5.0 else Vector2.ZERO
		else:
			await _wings()
		await get_tree().process_frame
		s += get_process_delta_time()
	Controls.bot_move = Vector2.ZERO
