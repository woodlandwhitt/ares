extends Node
## Goes out in the Basin and does everything there is to do. args: [who]
var bad := 0
var L: Node

func check(ok: bool, s: String) -> void:
	if not ok: bad += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", s])

func tick(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()

func settle(secs := 20.0) -> void:
	var t := 0.0
	while (not L.quiet() or Radio.busy()) and t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()

func to(p: Vector3) -> void:
	L.player.global_position = p
	L.player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame

func _ready() -> void:
	Game.testing = true
	Game.progress = {"chapter": "hush", "checkpoint": 0, "done": {}, "heard": [], "said": [], "ends": [], "bones": 0, "back": {}}
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		Kit.save().who = a[0]
	L = load("res://scenes/basin.tscn").instantiate()
	add_child(L)
	await tick(1.0)
	check(L.player.is_on_floor(), "standing on it")
	await tick(5.0)
	await settle(30.0)
	# up
	var y: float = L.player.global_position.y
	Controls.press("jump")
	var top := 0.0
	var t := 0.0
	while t < 14.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		top = maxf(top, L.player.global_position.y - y)
	Controls.release("jump")
	check(top > 9.0 and top < 45.0, "it flies (%.0f m)" % top)
	check(Patches.have("flies"), "and there's a patch for it")
	await tick(6.0)
	check(L.player.is_on_floor(), "and it comes down")
	check(L.player.fuel > 0.95, "and it fills up")
	# over the wall?
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		await to(L.look.on_ground(150.0 * d.x, -74 + 150.0 * d.z, 0.3))
		L.player.yaw = atan2(-d.x, -d.z)
		Controls.bot_move = Vector2(0, 1)
		t = 0.0
		while t < 90.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if L.player.is_on_floor() and L.player.fuel > 0.9: Controls.press("jump")
			elif L.player.fuel <= 0.01: Controls.release("jump")
		Controls.release("jump")
		Controls.bot_move = Vector2.ZERO
		var p: Vector3 = L.player.global_position
		check(absf(p.x) < 234.0 and p.z > -308.0 and p.z < 160.0 and p.y > -30.0, "can't leave, going %s: at %s" % [d, p.snappedf(1.0)])
	await tick(8.0)
	# everything that can be picked up
	for q: Dictionary in L.stuff.things:
		if L._things.has(q.id):
			var n: Vector3 = L._things[q.id].node.global_position
			check(absf(n.y - L.look.height(n.x, n.z)) < 0.35, "%s is on the ground" % q.id) if absf(n.y - L.look.height(n.x, n.z)) >= 0.35 else null
			L._take(q)
	check(L.sv.bag.size() == L.stuff.things.size(), "%d things" % L.sv.bag.size())
	for i in L.stuff.crates.size(): L._open(i)
	check(L.sv.crates.size() == 18 and L.sv.parts.values().reduce(func(x, z): return x + z, 0) == 18, "18 crates")
	for i in L.stuff.leaves.size(): L._take_leaf(i)
	for f: Array in L.stuff.flags:
		await to(L._things["flag_" + f[0]].node.global_position + Vector3(0.6, 0.4, 0))
		await tick(0.5)
		check(L.player.global_position.distance_to(L._things["flag_" + f[0]].node.global_position) < 3.0, "you can stand by the %s flag" % f[0])
		L._raise(f)
	for i in L.stuff.signs.size(): L._read(i)
	for i in L.stuff.rounds.size(): L._show_rock(i)
	for i in L.stuff.hides.size(): L._shelter(i)
	L.sv.nice_on = true
	L.hud.playing = true
	for q: Array in L.stuff.nice:
		var g := Vector3(q[1], L.look.height(q[1], q[3]) + float(q[2]) * 0.6 + 2.0, q[3])
		var at := g + Vector3(-0.5, 0, 0.85).normalized() * minf(40.0, float(q[4]) * 0.7)
		await to(L.look.on_ground(at.x, at.z, 0.2))
		var e: Vector3 = g - L.player.eye()
		L.player.yaw = atan2(-e.x, -e.z)
		L.player.pitch = atan2(e.y, Vector2(e.x, e.z).length())
		await tick(3.0)
	await settle(60.0)
	if L.who != "gary":
		await L._lunch()
	for k in ["flags", "nice", "hide", "rock", "signs", "leaves", "lunch"]:
		check(k in L.sv.done or (k == "lunch" and L.who == "gary"), "job: %s" % k)
	# the bench
	var kit := Kit.new()
	add_child(kit)
	for i in 3:
		while kit._can(i): kit._make(i)
	for p in 4:
		kit.page = p
		for i in 3: await get_tree().process_frame
	check(int(L.sv.fits.get("tank", 0)) >= 1, "fitted: %s" % L.sv.fits)
	kit.queue_free()
	L.refit()
	# round the bases
	var d: Vector2 = L.look.at("diamond")
	for b: Vector2 in [Vector2(19.4, -7.4), Vector2(0, -26.8), Vector2(-19.4, -7.4), Vector2(0, 12)]:
		await to(L.look.on_ground(d.x + b.x, d.y + b.y, 0.1))
		await tick(0.3)
	check(Patches.have("homer"), "safe at home")
	await settle(30.0)
	await L._door()
	await L._gnome()
	await L._growing()
	await L._shout()
	await L._paddle()
	for k in ["door", "gnome", "leaf", "pit", "paddle", "rat"]:
		check(Patches.have(k), "patch: %s" % k)
	var lamp: Node3D = L.camp_lamp
	var footprint := lamp.transform * Props.box(lamp)
	check(absf(footprint.position.y)<0.002,"lamp touches the fitted lid")
	check(L.time_switch.global_position.distance_to(Props.center(lamp))<0.002,"time switch and lamp agree")
	check(L.look.fire.global_position.distance_to(Props.center(lamp))<0.002,"light follows the lamp")
	# after dark
	await to(L.look.on_ground(20, 20, 0.1))
	await L._dark(true)
	check(L.time_switch.on and L.time_switch.label=="Wait for dawn","correct night action")
	check(L.hosts.size() == 1, "there's somebody out there")
	Game.remove_meta("safe")
	var h: Host = L.hosts[0]
	h.position = L.look.on_ground(20, 34)
	L._set_radio(true)
	L.chat(["ba29", "ba30", "ba31", "ba32", "ba33"])
	t = 0.0
	var moved: float = h.position.distance_to(L.player.global_position)
	var home := false
	while t < 60.0 and not home:
		await get_tree().process_frame
		t += get_process_delta_time()
		if L.quiet(): L.chat(["ba41", "ba42", "ba43"])
		home = not L.radio_on
	check(home, "it walks on your words, and somebody pulls you home (%.0f m, %.0fs)" % [moved, t])
	await tick(3.0)
	check(L.player.free and L.hud.playing and L.player.global_position.length() < 14.0, "and you're all right")
	await L._dark(false)
	check(L.time_switch.on and L.time_switch.label=="Wait until night","correct daylight action")
	check(L.hosts.is_empty(), "morning")
	print("   patches %d" % Patches.count())
	print("   FAILED %d" % bad if bad else "   all good")
	get_tree().quit(1 if bad else 0)
