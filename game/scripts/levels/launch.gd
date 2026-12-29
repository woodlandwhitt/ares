extends Level
## Chapter 1, "Go for What Now". You're Zebra, who has read the binder, until you're Gary, who is flying.

const START := 532.0                       # what the clock says once the engines have cut: eight minutes and fifty-two seconds

const Cutaway := preload("res://scripts/world/flight_reel.gd")
const Belt := preload("res://scripts/world/flight_harness.gd")
var belts := {}
var seated_self: CrewBody
var cabin: Cabin
var binder: Binder
var crew := {}
var stage := 0                            # 0 the pad, 1 the climb, 2 quiet, 3 adrift, 4 the leaves, 5 fixed, 6 hour seven, 7 Gary
var hand: MeshInstance3D
var arm: MeshInstance3D
var rumble := 0.0
var air := 1.0                            # what's left to breathe
var thrown := 0
var wrong := 0
var things := {}
var breakers: Array[Thing] = []
var reach := 0.0                          # Gary's arm, 0 to 1
var pulled := 0.0
var bot := {}                             # what a test is doing with its hands
var looked := 0.0                         # seconds spent at the window
var _hand_y := -0.5
var _press := 0.0
var _pair := 0.0
var _purged := false
var _was := Vector2.ZERO
var _sweep := 0.0
var _swept := Vector2.ZERO
var _noise := FastNoiseLite.new()
var _t := 0.0
var _seen := {}
var _loops := {}
var _leaf_snd := 0.0
var _said_low := false

func _ready() -> void:
	chapter = "launch"
	_noise.frequency = 0.6
	base("zebra")
	cabin = Cabin.new()
	add_child(cabin)
	binder = Binder.new()
	add_child(binder)
	hud.holding = binder
	_order()
	hand = _hand("zebra")
	player.cam.add_child(hand)
	binder.hand_from(_hand("grip"))
	hud.helmet = false
	hud.display = 0.0
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[0] = "BINDER"
	hud.touch.buttons.ability[3] = false
	hud.touch.buttons.jump[3] = false
	Voice.started.connect(_mouths)
	Voice.doze(0.0)
	_cast(true)
	_strap("zebra")
	Game.returning = false
	var cp := Game.checkpoint
	if not Game.testing:
		_loops.hum = Sfx.loop("hum", self, -27.0, "Ship")
		air_of("air_capsule")
	match cp:
		0: _pad()
		1: _adrift()
		2: _spill(true)
		3: _seven()
		_:
			_deep()
			Game.fade(0.0, 0.6)
			_gary()

func _hand(n: String) -> MeshInstance3D:
	var s := (load("res://models/hand_%s.glb" % n) as PackedScene).instantiate()
	var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	m.owner = null
	m.get_parent().remove_child(m)
	s.free()
	m.material_override = Arms._mat(n)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func _order() -> void:
	var n: int = [3, 4, 5][int(Game.settings.difficulty)]
	var a := range(1, 7)
	a.shuffle()
	binder.order = a.slice(0, n)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if crew.has(l.who):
		crew[l.who].say(id)

func _cast(bare: bool, without := "zebra") -> void:
	for k in crew:
		crew[k].queue_free()
	crew.clear()
	for belt in belts.values():
		belt.queue_free()
	belts.clear()
	if is_instance_valid(seated_self):
		seated_self.queue_free()
	for k: String in cabin.data.seats:
		var b := CrewBody.make(k, bare or k==without)
		cabin.add_child(b)
		var belt := Belt.new()
		cabin.add_child(belt)
		belt.mount(b,cabin.cushion(k),0.0,cabin.data.seats[k][2])
		belts[k] = belt
		if k=="gary":
			# Elbows out. Bring the palms back to the two handles, clear of the column.
			b.aims.l = [Vector3(-.58,-.78,-.24),Vector3(.45,.32,-.84),1.]
			b.aims.r = [Vector3(.58,-.78,-.24),Vector3(-.45,.32,-.84),1.]
		if k==without:
			seated_self = b
			belt.first_person(player.cam)
			continue
		crew[k] = b
		places[k] = b
	crew.kepler.neck = 0.88
	crew.nibs.shiver = 0.006
	if crew.has("gary"):
		crew.gary.speed = 0.15
	crew.buttons.droop = 0.3
	places.control = Vector3(0, 2.0, -2.3)
	places.ship = Vector3(0, 2.2, 0.4)

func _strap(who: String) -> void:
	var eye: Vector3 = belts[who].eye_position()
	player.global_position = Vector3(eye.x,0,eye.z)
	player.duck = float(player.who.eye)-eye.y
	player.reset_physics_interpolation()
	hud.touch.stick = false
	player.seated = true
	player.free = false
	player.limit = Vector2(1.9, 1.38)
	player.seat_lean = 0.0 if who=="gary" else .14
	player.limit_at = 0.0
	player.face(0.0, -0.05)

func loop_(k: String, n: String, db: float, bus := "World") -> void:
	if Game.testing:
		return
	if not _loops.has(k) or not is_instance_valid(_loops[k]):
		_loops[k] = Sfx.loop(n, self, db, bus)

func hush_(k: String, secs := 0.8) -> void:
	if _loops.has(k) and is_instance_valid(_loops[k]):
		var p: Node = _loops[k]
		var t := create_tween()
		t.tween_property(p, "volume_db", -60.0, secs)
		t.tween_callback(p.queue_free)
	_loops.erase(k)

# ---- the pad ----------------------------------------------------------------------------------------------------------

func _pad() -> void:
	cabin.clock_runs = false
	cabin.clock_t = 0.0
	cabin.space.height = 0.0
	cabin.sun.light_energy = 0.4
	rumble = 0.05
	hud.playing = false
	Game.reach("launch", 0)
	Game.fade(0.0, 0.0)
	if not Game.testing:
		await hud.chapter_title("launch", 3.4)
	loop_("engine", "rumble", -26.0, "Ship")
	await get_tree().process_frame
	await Cutaway.new().play_in(self,"check",crew,belts)
	hud.playing = true
	binder.open_at(Binder.FORTY)
	binder.held = false                      # the launch has hold of it
	binder.zoom = 1.12
	binder.at = Vector2(150, 0)
	await wait(0.8)
	crew.kepler.gaze = Vector3(0, 2.4, -1.2)
	await say("e01")
	await wait(0.3)
	binder.want = 1.0
	hud.action = "STEADY"
	hud.tell("Hold STEADY, and drag to keep the page in front of you" if Controls.on_phone() else "Hold E, and use the mouse to keep the page in front of you", 8.0)
	await say("e02")
	crew.ares.gaze = player.cam
	await say("e03")
	await wait(0.6)
	crew.nibs.gaze = player.cam
	await say("e04")
	crew.nibs.gaze = null
	await wait(0.8)
	await say("e05")
	await wait(0.8)
	crew.reg.gaze = player.cam
	await say("e06")
	crew.reg.gaze = null
	crew.ares.gaze = null
	rumble = 0.12
	await wait(0.6)
	await say("e07")
	crew.buttons.droop = -0.4
	await say("e08")
	await say("e09")
	crew.buttons.droop = 0.4
	await say("e10")
	say("e11")
	await wait(6.4)
	Sfx.ui("ignition", -3.0, 1.0, "Ship")
	var t := create_tween()
	t.tween_property(self, "rumble", 0.55, 3.6)
	await wait(3.6)
	_climb()

func _climb() -> void:
	stage = 1
	hud.action = ""
	player.looking = true
	Controls.buzz(400, 0.8)
	# whatever you'd read, that's all you're going to
	binder.want = 0.0
	player.looking = true
	Sfx.ui("page_1", -4.0)
	if binder.read >= 0.99:
		Game.progress.done.forty = true
	loop_("engine", "rumble", -8.0, "Ship")
	if _loops.has("engine") and is_instance_valid(_loops.engine):
		create_tween().tween_property(_loops.engine, "volume_db", -7.0, 1.5)
	cabin.clock_runs = true
	player.look_scale = 0.45
	var t := create_tween().set_parallel()
	t.tween_property(self, "rumble", 0.95, 5.0)
	t.tween_property(cabin.space, "height", 1.0, 31.0)
	t.tween_property(cabin.space, "rush", 60.0, 31.0)
	t.tween_property(player.cam, "fov", float(player.who.fov) + 9.0, 6.0)
	await wait(1.6)
	await say("e12")
	await wait(0.4)
	await say("e13")
	await say("e14")
	await wait(0.6)
	crew.gary.gaze = Vector3(0, 1.5, -5)
	await say("e15")
	create_tween().tween_property(self, "rumble", 0.7, 6.0)
	await wait(.8)
	await Cutaway.new().play_in(self,"climb",crew,belts)
	while cabin.space.height < 0.995:
		await get_tree().process_frame
	_cutoff()

func _cutoff() -> void:
	stage = 2
	rumble = 0.0
	Sfx.ui("cutoff", -2.0, 1.0, "Ship")
	Controls.buzz(90, 1.0)
	hush_("engine", 0.25)
	player.look_scale = 1.0
	Game.fade(1.0, 0.06)
	player.cam.fov = float(player.who.fov)
	cabin.clock_t = START
	cabin.vibration = 0.0
	await wait(1.7)
	_adrift()

# ---- weightless -------------------------------------------------------------------------------------------------------

func _outside() -> void:
	var s := cabin.space
	s.height = 1.0
	s.earth.visible = true
	s.earth.position = Vector3(-225, -26, 24)
	s.earth.rotation = Vector3(0.0, 4.2, 0.0)       # the savannah, near enough
	s.mars.visible = false
	cabin.earth_glow.light_energy = 1.3
	cabin.sun.light_energy = 0.25

func _adrift() -> void:
	stage = 2
	_outside()
	Game.reach("launch", 1)
	cabin.clock_runs = true
	cabin.clock_t = maxf(cabin.clock_t, START)
	Game.fade(0.0, 1.0)
	hud.playing = true
	Sfx.ui("music_orbit", -6.0, 1.0, "Music")
	crew.nibs.droop = 1.0
	crew.nibs.shiver = 0.0
	binder.want = 0.0
	await wait(1.4)
	hud.action = "UNBUCKLE"
	var t := 0.0
	while not (Controls.tapped("use") or bot.get("use", false)) and t < 20.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	hud.action = ""
	belts.zebra.release()
	Sfx.ui("latch",-6)
	await wait(.36)
	_loose()
	stage = 3
	create_tween().tween_property(cabin.space.earth, "position", Vector3(-460, -30, 24), 75.0)
	hud.tell("You go where you look. JUMP to rise." if Controls.on_phone() else "You go where you look. Space to rise.", 6.0)
	await wait(1.2)
	crew.kepler.gaze = Vector3(-6, 1.0, 0.5)
	await say("e16")
	await wait(1.6)
	await say("e17")
	# nobody says anything funny for a while
	t = 0.0
	while t < 26.0 and looked < 13.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	if Game.progress.done.has("awake"):               # what they all saw you do
		var up := int(Game.progress.done.awake) > int(Game.progress.done.get("dozed", 0))
		crew.ares.gaze = crew.buttons if up else null
		await say("v20" if up else "v22")
		await say("v21" if up else "v23")
		crew.ares.gaze = null
		await wait(0.9)
	await say("e18")
	await say("e19")
	crew.nibs.droop = 0.0
	crew.nibs.shiver = 0.006
	await say("e20")
	await wait(1.2)
	_closet()

func _loose() -> void:
	belts.zebra.release(true)
	var y := float(player.who.eye)-player.duck
	Sfx.ui("clunk", -6.0)
	Controls.buzz(20, 0.5)
	player.duck = 0.0
	player.global_position.y = y - float(player.who.eye)
	player.seated = false
	player.free = true
	player.limit = Vector2.ZERO
	player.float_free(true)
	player.velocity = Vector3(0, 0.22, -0.1)
	hud.touch.stick = true
	hud.touch.buttons.jump[3] = true
	hud.touch.buttons.jump[0] = "RISE"

func _closet() -> void:
	Sfx.at("creak", Vector3(0.9, 1.1, 2.5), 0.0)
	create_tween().tween_method(cabin.bulge, 0.0, 0.35, 1.2)
	await wait(0.9)
	crew.nibs.gaze = Vector3(0.9, 1.1, 2.5)
	await say("e21")
	crew.buttons.droop = -0.1
	await say("e22")
	Sfx.at("creak", Vector3(0.9, 1.1, 2.5), 3.0, 1.2)
	create_tween().tween_method(cabin.bulge, 0.35, 0.7, 1.0)
	await say("e23")
	await say("e24")
	player.free = false
	player.watch(Vector3(0.86, 1.1, 2.5), 0.5)
	hud.bars = 0.6
	Sfx.at("creak", Vector3(0.9, 1.1, 2.5), 5.0, 1.5)
	create_tween().tween_method(cabin.bulge, 0.7, 1.0, 1.1)
	await wait(1.15)
	_spill(false)

# ---- the leaves -------------------------------------------------------------------------------------------------------

func _spill(again: bool) -> void:
	stage = 4
	_outside()
	var L := cabin.leaves
	L.back = [9999.0, 17.0, 9.0][int(Game.settings.difficulty)]
	if again:
		for k in ["nibs","ares","buttons"]:
			belts[k].release(true)
		_loose()
		player.global_position = Vector3(-0.8, player.global_position.y + 0.1, 0.4)
		player.reset_physics_interpolation()
		cabin.door.rotation.y = -1.78
		cabin.clock_t = START + 400.0
		L.fill()
		L.pull = 0.55
		cabin.lamps_on = 0.0
		cabin.alarm = true
		hud.playing = true
		Game.fade(0.0, 1.0)
	else:
		cabin.blow()
		Sfx.ui("burst", 0.0, 1.0, "Ship")
		Controls.buzz(140, 1.0)
		player.shake = 0.8
		await wait(1.6)
		hud.bars = 0.0
		player.let_go()
		player.free = true
		_float("ares", Vector3(0.75, 1.35, -0.75), 0.6)
		_float("nibs", Vector3(0.1, 1.75, -0.2), 2.0)
		await say("e25")
		_float("buttons", Vector3(1.05, 1.2, 1.35), 1.0)
		await say("e26")
		L.pull = 1.3
		for i in Leaves.N:
			L.rest[i] = minf(L.rest[i], randf() * 1.5)
		Sfx.at("choke", L.vent, 4.0)
		await wait(2.4)
		for i in L.SLOTS:
			if L.stuck < L.SLOTS * 0.9 and L.state[i] == Leaves.FREE:
				L._stick(i)
		cabin.lamps_on = 0.0
		cabin.alarm = true
		Sfx.ui("power_down", -2.0, 1.0, "Ship")
		Controls.buzz(80, 0.7)
		await wait(1.2)
		L.pull = 0.55
		await say("e28")
		await say("e27")
	if again:
		_float("ares", Vector3(0.75, 1.35, -0.75), 0.6)
		_float("nibs", Vector3(0.1, 1.75, -0.2), 2.0)
		_float("buttons", Vector3(1.05, 1.2, 1.35), 1.0)
	loop_("alarm", "alarm", -26.0, "Ship")
	Game.reach("launch", 2)
	_work()
	if again:
		return
	await say("e29")
	await say("e30")
	await wait(0.4)
	await say("e58")
	await wait(2.0)
	if stage == 4:
		await say("e31")

func _float(k: String, at: Vector3, yaw: float) -> void:
	belts[k].release()
	crew[k].float_at(at, yaw)

func _work() -> void:
	binder.open_at(1)
	binder.held = true
	binder.slip = Vector2.ZERO
	binder.home()
	hud.touch.buttons.ability[3] = true
	thrown = 0
	_seen.work = true
	var b: Array = cabin.data.box
	for i in 6:
		var n := i + 1
		breakers.append(Thing.put(self, cabin.levers[i].global_position + Vector3(0.03, 0, 0), "Breaker %d" % n, _throw.bind(i), 1.25))
	_tasks()
	hud.tell("BINDER to look it up. Drag it out of your way, or pinch it smaller." if Controls.on_phone() else "F for the binder. Sweep the mouse to brush the leaves off the vent.", 9.0)

func _tasks() -> void:
	var c := cabin.leaves.clog()
	var left := int(ceil(air * _air_secs()))
	hud.list = [["AIR", "PLENTY, SOMEHOW" if _air_secs() > 9000.0 else "%d:%02d" % [left / 60, left % 60], false, air < 0.3], ["VENT", "%d%% BLOCKED" % int(round(c * 100.0)) if c > 0.2 else "CLEAR ENOUGH", c <= 0.2], ["BREAKERS", ("%d OF %d" % [thrown, binder.order.size()]) if not _seen.has("order") else "   ".join(PackedStringArray(range(binder.order.size()).map(func(i): return "-" if i < thrown else str(binder.order[i])))), thrown >= binder.order.size()]]
	if _pair>0.0 and not _purged:
		hud.list.append(["PURGE","Next breaker  %.1fs"%_pair,false])

func _air_secs() -> float:
	return [99999.0, 235.0, 150.0][int(Game.settings.difficulty)]

func _throw(i: int) -> void:
	if stage != 4 or _press > 0.0:
		return
	_press = 0.34
	cabin.throw(i, true)
	Sfx.ui("switch", -3.0, randf_range(0.95, 1.05))
	Controls.buzz(26, 0.7)
	var want: int = binder.order[thrown]
	if i + 1 == want:
		if thrown == binder.order.size() - 1 and cabin.leaves.clog() > 0.2:
			# everything's right except the air
			await wait(0.45)
			cabin.throw(i, false)
			Sfx.ui("switch", -3.0, 0.8)
			hud.tell("It tripped. Nothing's getting through the vent.", 3.5)
			return
		thrown += 1
		if not _purged and thrown<binder.order.size():
			if _pair>0.0:
				_purged = true
				# The temporary reverse flow blows the leaves into the cabin.
				var fan: Leaves = cabin.leaves
				var freed := fan.brush(fan.vent+Vector3.DOWN*1.1,Vector3.UP,Vector3.DOWN,1.0,0.18)
				var extra := mini(12,floori((1.0-air)*_air_secs())) if _air_secs()<9000 else 0
				air = minf(1.0,air+float(extra)/_air_secs())
				Sfx.at("thermal",fan.vent,-4,1.48)
				Controls.buzz(75,0.55)
				var benefit := "   +%ds air"%extra if extra>0 and _air_secs()<9000 else ""
				hud.tell(("Reverse flow. %d leaves blown clear."%freed if freed>0 else "Reverse flow. Vent holding.")+benefit,3.6)
			else:
				_pair = 5.0
		if thrown >= binder.order.size():
			_fixed()
		return
	# not that one
	wrong += 1
	_pair = 0.0
	thrown = 0
	var tease: Array = [["coffee", "e32"], ["coffee", "e33"], ["horn", "e34"]][(wrong - 1) % 3]
	Sfx.ui(tease[0], 0.0, 1.0, "Ship")
	if tease[0] == "horn":
		Controls.buzz(300, 0.8)
		crew.nibs.shiver = 0.03
	await wait(0.7)
	for k in 6:
		cabin.throw(k, false)
	Sfx.ui("switch", -5.0, 0.8)
	if stage == 4:
		await say(tease[1])
	if wrong == 1 and stage == 4:
		await say("e59")

func _fixed() -> void:
	stage = 5
	hud.list = []
	binder.want = 0.0
	player.looking = true
	player.free = true
	for b in breakers:
		b.on = false
	hud.touch.buttons.ability[3] = false
	cabin.alarm = false
	hush_("alarm", 0.1)
	await wait(0.35)
	cabin.lamps_on = 1.0
	Sfx.ui("power_up", -1.0, 1.0, "Ship")
	Controls.buzz(120, 0.6)
	var L := cabin.leaves
	L.swallow = true
	L.pull = 1.1
	for i in Leaves.N:
		L.rest[i] = randf() * 3.0
	Voice.stop_all()
	_talk += 1
	await wait(1.4)
	await say("e35")
	await wait(0.5)
	crew.ares.gaze = player.cam
	await say("e36")
	await wait(0.5)
	await say("e37")
	await wait(0.7)
	await say("e38")
	await wait(0.3)
	await say("e39")
	await wait(1.0)
	crew.reg.gaze = player.cam
	await say("e40")
	await wait(1.4)
	await Game.fade(1.0, 1.2)
	_seven()

# ---- hour seven -------------------------------------------------------------------------------------------------------

## A long way out: Mars ahead, home a dot behind.
func _deep() -> void:
	hud.list = []
	hud.action = ""
	binder.want = 0.0
	binder.up = 0.0
	hud.holding = null
	var s := cabin.space
	_outside()
	s.earth.scale = Vector3.ONE * 0.05
	s.earth.position = Vector3(-190, 6, 60)
	s.mars.visible = true
	s.mars.position = Vector3(30, -26, -330)
	s.mars.rotation = Vector3(0.2, 2.2, 0.35)
	cabin.earth_glow.light_energy = 0.15
	cabin.door.rotation.y = 0.0
	cabin.clock_t = 7.0 * 3600.0 - 24.0
	cabin.leaves.swallow = true
	cabin.leaves.pull = 0.0
	for i in Leaves.N:
		if i > 14:
			cabin.leaves.state[i] = Leaves.GONE
		else:
			cabin.leaves.state[i] = Leaves.FREE
			cabin.leaves.pos[i] = Vector3(randf_range(-1.5, 1.5), randf_range(0.6, 2.1), randf_range(-1.8, 1.4))
			cabin.leaves.vel[i] = Vector3.ZERO
	cabin.leaves.stuck = 0
	_cast(true)
	player.float_free(false)
	player.afloat = false
	_strap("zebra")
	player.velocity = Vector3.ZERO
	player.looking = true
	hud.lids = 0.0
	hud.touch.buttons.jump[3] = false
	hud.touch.buttons.ability[3] = false
	hud.playing = true
	player.scripted = false

func _seven() -> void:
	stage = 6
	Game.reach("launch", 3)
	_deep()
	Sfx.ui("music_seven", -7.0, 1.0, "Music")
	Game.fade(0.0, 1.6)
	await wait(2.6)
	await say("e41")
	# nobody answers. Watch the clock.
	hud.bars = 0.7
	player.watch(cabin.clock.global_position + Vector3(0, -0.1, 0), 1.4)
	while cabin.clock_t < 7.0 * 3600.0 - 0.2:
		await get_tree().process_frame
	while cabin.clock_t < 7.0 * 3600.0:
		await get_tree().process_frame
	Sfx.ui("flip", 0.0, 0.85, "Ship")
	Controls.buzz(30, 0.5)
	var t := create_tween()
	cabin.clock.scale.y = 0.05
	t.tween_property(cabin.clock, "scale:y", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await wait(2.2)
	await say("e42")
	await wait(2.6)
	hud.bars = 0.0
	player.let_go()
	await say("e43")
	await wait(0.5)
	await say("e44")
	await say("e45")
	await wait(1.4)
	await say("e46")
	await say("e47")
	_gary()

# ---- Gary -------------------------------------------------------------------------------------------------------------

func _gary() -> void:
	stage = 7
	Game.reach("launch", 4)
	cabin.clock_t = maxf(cabin.clock_t, 7.0 * 3600.0 + 24.0)
	var old := player
	Sfx.ui("strain", -10.0)
	player = Player.new()
	add_child(player)
	player.setup("gary")
	hud.player = player
	old.remove_from_group("player")
	old.queue_free()
	_cast(false, "gary")
	_strap("gary")
	player.limit = Vector2(1.0, 0.6)
	player.look_scale = 0.30
	player.face(0.5, -0.12)
	places.zebra = crew.zebra
	hud.helmet = false
	hud.note = "GARY"
	hud.note_t = 2.4
	arm = _hand("sloth")
	add_child(arm)
	_pilot_arm()
	var s := cabin.space
	s.mars.position = Vector3(6, -52, -150)
	cabin.clock_runs = true
	await wait(0.4)
	say("e48")
	player.watch(Vector3(0.0, 1.5, -4.0), 3.2)
	var t := create_tween()
	t.tween_property(s.mars, "position", Vector3(2, -62, -118), 26.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await wait(3.6)
	await say("e49")
	player.let_go()
	loop_("entry", "rumble", -16.0, "Ship")
	loop_("alarm", "alarm", -20.0, "Ship")
	cabin.alarm = true
	var u := create_tween().set_parallel()
	u.tween_property(self, "rumble", 0.42, 5.0)
	u.tween_method(func(v: float): s.sky.set_shader_parameter("fire", v), 0.0, 0.55, 20.0).set_delay(3.0)
	say("e50")
	await wait(0.35)
	await say("e51")
	hud.action = "REACH"
	_seen.reach = true
	hud.tell("Look at the red lever and hold REACH" if Controls.on_phone() else "Look at the red lever and hold E", 6.0)
	await say("e54")
	await say("e55")
	await wait(0.3)
	await say("e56")
	await say("e57")

func _crash() -> void:
	if over:
		return
	over = true
	hud.playing = false
	hud.action = ""
	hud.ring = -1.0
	Voice.stop_all()
	Game.fade(1.0, 0.0)
	for k in _loops.keys():
		hush_(k, 0.05)
	Sfx.ui("crash", 2.0, 1.0, "Ship")
	Controls.buzz(700, 1.0)
	Game.progress.done.launch = true
	Game.place("mars", 0)
	Game.save()
	if Game.testing:
		return
	await wait(5.2)
	await Voice.speak("e53", null, "Suit")
	await wait(1.6)
	Game.on_to("mars")

# ---- every frame ------------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	super(dt)
	if over:
		return
	_t += dt
	cabin.vibration = rumble
	player.shake = maxf(player.shake, rumble * 0.62)
	if rumble > 0.3 and int(_t * 9.0) != int((_t - dt) * 9.0):
		Controls.buzz(60, rumble * 0.5)
	match stage:
		0: _reading(dt)
		3: _watching(dt)
		4: _mending(dt)
		7: _reaching(dt)
	_hands(dt)

## Page 40. Shake pushes it away, your thumb brings it back, and the words come while it's in front of you.
func _reading(dt: float) -> void:
	if binder.want < 0.5:
		return
	var hold: bool = Controls.held("use") or bot.has("steady")
	var wob := 0.05 + rumble * 0.30
	var push := Vector2(_noise.get_noise_2d(_t * 1.9, 0.0), _noise.get_noise_2d(0.0, _t * 1.7)) * wob * 2.6
	player.looking = not hold
	var d := Controls.look(dt) * 0.42 if hold else Vector2.ZERO
	if bot.has("steady"):
		d = Vector2(-binder.slip.x, binder.slip.y) * minf(1.0, dt * float(bot.steady))
	binder.slip += push * dt + Vector2(d.x, -d.y)
	binder.slip = binder.slip.limit_length(0.12)
	var off := binder.slip.length()
	if hold and off < 0.046:
		binder.read = minf(1.0, binder.read + dt / 29.0)
	hud.ring = -1.0

func _watching(dt: float) -> void:
	var f := -player.cam.global_basis.z
	if f.dot(Vector3(-1, -0.1, 0.05).normalized()) > 0.72:
		looked += dt

func _mending(dt: float) -> void:
	_pair = maxf(0.0,_pair-dt)
	air = maxf(0.0, air - dt / _air_secs() * (1.0 if _seen.get("work", false) else 0.0))
	player.strain = maxf(player.strain, smoothstep(0.4, 0.0, air) * 0.8)
	if _seen.get("work", false):
		_tasks()
	hud.lids = smoothstep(0.10, 0.0, air) * 0.9
	if air < 0.3 and not _said_low:
		_said_low = true
		hud.tell("It's getting hard to think.", 3.0)
	if air <= 0.0 and not over:
		over = true
		hud.playing = false
		await Game.fade(1.0, 1.2)
		if not Game.testing:
			Game.again()

func ability() -> void:
	if stage == 4 and _seen.get("work", false):
		binder.want = 0.0 if binder.want > 0.5 else 1.0
		hud.touch.buttons.ability[0] = "PUT AWAY" if binder.want > 0.5 else "BINDER"
		if binder.want > 0.5 and not _seen.has("order") and binder.at.length() > 200.0:
			binder.home()
		Sfx.ui("page_0", -12.0, 0.8)

func goal() -> Variant:
	if stage == 4 and not breakers.is_empty():
		if cabin.leaves.clog() > 0.2:
			return cabin.leaves.global_position
		return breakers[int(binder.order[mini(thrown, binder.order.size() - 1)]) - 1]
	return null

func unhurried() -> bool:
	return stage in [0, 1, 2, 3, 5, 6]

func hint() -> void:
	match stage:
		0: hud.tell("Hold it steady. The words come when it's still.", 4.0)
		3: hud.tell("There's a window on the left. There's no hurry.", 4.0)
		4: hud.tell(["The binder has the order. Page 22.", "The vent's in the ceiling, in the middle. Sweep the leaves off.", "The breakers are on the left wall, at the back."][0 if thrown == 0 and binder.spread != Binder.VENT else (1 if cabin.leaves.clog() > 0.2 else 2)], 4.0)
		7: hud.tell("The red one. Take your time. You will anyway.", 4.0)

func _hands(dt: float) -> void:
	var look := Vector2(player.yaw + player._loose.x, player.pitch + player._loose.y)
	var d := Vector2(wrapf(look.x - _was.x, -PI, PI), look.y - _was.y)
	_was = look
	if stage != 4:
		if is_instance_valid(hand):
			hand.visible = false
		return
	# you can float about with it open; fingers on the paper move the paper
	binder.light = Color(0.95, 0.80, 0.74).lerp(Color.WHITE, cabin._power) * lerpf(0.94, 1.0, cabin._power)
	binder.light.a = 1.0
	if binder.want > 0.5 and binder.spread == Binder.VENT and binder.opened > 1.6 and not _seen.has("order") and int(Game.settings.difficulty) < 2:
		_seen.order = true
		hud.tell("Got it. The order's on your checklist now.", 3.5)
	_press = maxf(0.0, _press - dt)
	var rate := d / maxf(dt, 0.001)
	_swept = _swept.lerp(rate, 1.0 - exp(-dt * 14.0))
	var e := player.cam.global_position
	var f := -player.cam.global_basis.z
	var near: bool = _seen.get("work", false) and e.distance_to(cabin.leaves.vent) < 1.5 and f.dot((cabin.leaves.vent - e).normalized()) > 0.84
	var at_box := player.target != null
	_leaf_snd = maxf(0.0, _leaf_snd - dt)
	if _swept.length() > 1.15:
		var side := (-player.cam.global_basis.x * _swept.x + player.cam.global_basis.y * _swept.y).normalized()
		var n := cabin.leaves.brush(e, f, side, clampf(_swept.length() * 0.38, 0.5, 1.6), dt)
		_sweep = 0.35
		if n > 0:
			Controls.buzz(8, 0.3)
			if _leaf_snd <= 0.0:
				_leaf_snd = 0.22
				Sfx.ui("leaves_%d" % (randi() % 3), -8.0, randf_range(0.9, 1.1))
	_sweep = maxf(0.0, _sweep - dt)
	var want := 0.0 if (near or at_box or _sweep > 0.0 or _press > 0.0) and (binder.want < 0.5 or binder.zoom < 0.8 or binder.at.length() > 260.0) else -0.46
	_hand_y = lerpf(_hand_y, want, 1.0 - exp(-dt * 9.0))
	hand.visible = _hand_y > -0.44
	var poke := sin(clampf(_press / 0.34, 0.0, 1.0) * PI) * 0.09
	hand.position = Vector3(-_swept.x * 0.045, _hand_y + _swept.y * 0.03, -poke)
	hand.rotation = Vector3(_swept.y * 0.05, _swept.x * 0.05, -_swept.x * 0.10)

## His arm goes where he's looking. It gets there when it gets there.
func _reaching(dt: float) -> void:
	if not _seen.get("reach", false):
		return
	var hold: bool = Controls.held("use") or bot.has("reach")
	var e := player.cam.global_position
	var g := cabin.grip()
	var f := -player.cam.global_basis.z
	var aim := f.dot((g - e).normalized())
	if bot.has("reach"):
		var d := g - e
		player.yaw = lerp_angle(player.yaw, atan2(-d.x, -d.z), minf(1.0, dt * 2.0))
		player.pitch = lerpf(player.pitch, atan2(d.y, Vector2(d.x, d.z).length()), minf(1.0, dt * 2.0))
	if reach < 1.0:
		if hold and aim > 0.955:
			reach = minf(1.0, reach + dt / [6.0, 8.5, 9.5][int(Game.settings.difficulty)])
		elif not hold:
			reach = maxf(0.0, reach - dt * 0.05)
		if reach >= 1.0:
			Sfx.ui("clunk", -2.0)
			Controls.buzz(30, 0.8)
	elif hold:
		if pulled == 0.0:
			Sfx.ui("strain", -4.0)
		pulled = minf(1.0, pulled + dt / 3.4)
		rumble = lerpf(0.42, 0.95, pulled)
		cabin.pull_lever(pulled)
		if pulled >= 1.0:
			_crash()
	hud.ring = reach if reach > 0.0 and reach < 1.0 else (pulled if reach >= 1.0 else -1.0)
	hud.action = "REACH" if reach < 1.0 else "PULL"
	# the ship pulls the view about; so does the shouting
	player.yaw += _noise.get_noise_2d(_t * 2.2, 40.0) * rumble * dt * 0.55
	player.pitch += _noise.get_noise_2d(40.0, _t * 2.0) * rumble * dt * 0.40
	_pilot_arm()

func _pilot_arm() -> void:
	# The glove starts on the right handle and curls over the red bar.
	# Stay anchored to the yoke when the pilot turns his head.
	var shoulder := Vector3(-.306,.853,-1.255)
	var yoke := Vector3(-.40,.97,-1.66)
	var t := smoothstep(0.,1.,reach)
	var grip := yoke.lerp(cabin.grip(),t)+Vector3.UP*(.094*sin(t*PI))
	var pose := Basis.looking_at(grip-shoulder,Vector3.UP)
	# The sloth mesh pivots at the wrist. Keep the inside of the three
	# claws on the moving bar through the entire pull.
	arm.global_transform = Transform3D(pose,grip-pose*Vector3(0,-.039,-.177))
