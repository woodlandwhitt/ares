extends Level
## Chapter 5, "Has Anyone Looked Left". You're Kepler, and you're taller than the problem.
## Up the mesa to the first crew's antenna at blue sunset; find the star that isn't on the chart; then home, through a storm,
## with two people in your ear who both sound like Ares. Somewhere on the way you'll notice what the suits do when you talk.

const CAMP := Vector3(0, 1.5, -5)
const CHATS := [[84.0, ["j19", "j20", "j21", "j22"]], [172.0, ["j94", "j95", "j96"]], [214.0, ["j97", "j98"]], [36.0, ["j09", "j10", "j11"]], [52.0, ["j91", "j92", "j93"]]]
const REAL := ["j75", "j76"]
const COPY := ["x5", "x6"]
const SPEED := 11.5

var look: ClimbLook
var chart: StarChart
var stage := 0                            # 0 the fins, 1 past the arch, 2 the ledge, 3 the top, 4 the chart, 5 the edge, 6 sliding, 7 the storm, 8 two of him, 9 the end
var crew := {}
var hosts: Array[Host] = []
var things := {}
var lovely: Array = []                    # {id, at, lines, seen, look, on}
var hand: MeshInstance3D
var snaps: Snapper
var _loaf := Vector3.ZERO
var shadow: CrewBody
var sights := 0                           # how many times you've seen somebody standing there
var fork := 0
var lights: Array[Node3D] = []            # at the end: his, and the other one
var bot := false
var slid := 12.0                          # how far down the dune
var lean := 0.0
var pace := 0.0
var _u := 0.0
var _off := 0.0
var _loops := {}
var _busy := false
var _dusk := 0.62
var _front := 2600.0
var _front_to := 2600.0
var _storm := 0.0
var _storm_to := 0.0
var _sight := 0.0
var _call := 0.0
var _calls := 0
var _answered := false
var _wrong := 0
var _aimed := -1
var _turn := 0
var _hand_y := -0.5
var _above := 0.0
var _oops := 0.0

func _ready() -> void:
	chapter = "climb"
	base("kepler")
	look = ClimbLook.new()
	add_child(look)
	look.setup()
	look.hatch.rotation.y = 1.95
	player.surface = "dust"
	player.long = true
	chart = StarChart.new()
	add_child(chart)
	hud.holding = chart
	hand = _hand("giraffe")
	player.cam.add_child(hand)
	hand.visible = false
	hud.helmet = true
	hud.claims = {}
	hud.touch.neck = true
	hud.touch.buttons.radio[1] = Vector2(0.815, 0.60)          # out of the neck's way
	Voice.started.connect(_mouths)
	Voice.thin_air(true)
	_bake()
	_lovely()
	_camp()
	_markers()
	# you've got a very long shadow, and the sun's behind you
	shadow = CrewBody.make("kepler")
	add_child(shadow)
	for m: GeometryInstance3D in shadow.find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	things.desk = Thing.put(self, look.desk.to_global(Vector3(0, 1.3, 0.1)), "Read the chart", _read, 3.4)
	things.desk.on = false
	things.edge = Thing.put(self, _g(0.0, 13.0, 0.9), "Go down", _slide, 6.4)
	things.edge.on = false
	if not Game.testing:
		_loops.wind = Sfx.loop("air_high", self, -16.0, "Air")
		_loops.breath = Sfx.loop("breath", self, -26.0, "Suit")
		_loops.spoons = Sfx.loop("spoons", look.markers[1], -4.0, "World", 7.0)
	snaps = Snapper.new()
	add_child(snaps)
	snaps.setup(self)
	snaps.took.connect(_photographed)
	places = {}
	for k in ["ares", "nibs", "zebra", "reg", "buttons", "gary"]:
		places[k] = CAMP
	places.spokes = look.tower
	var cp := Game.checkpoint
	if cp == 0:
		_start()
	else:
		_skip_to(cp)

func _exit_tree() -> void:
	Voice.thin_air(false)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if crew.has(l.who):
		crew[l.who].say(id)

func _hand(n: String) -> MeshInstance3D:
	var s := (load("res://models/hand_%s.glb" % n) as PackedScene).instantiate()
	var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	m.owner = null
	m.get_parent().remove_child(m)
	s.free()
	m.material_override = Arms._mat(n)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

## A place on the ground, measured from the top: metres right, and metres toward home.
func _g(a: float, b: float, up := 0.0) -> Vector3:
	var p := ClimbLook.ba(a, b)
	return look.on_ground(p.x, p.y, up)

# ---- the world --------------------------------------------------------------------------------------------------------

func _stand(id: String, at: Vector3, yaw: float, a := "Idle", sp := 0.7) -> CrewBody:
	var b: CrewBody = crew.get(id)
	if b == null:
		b = CrewBody.make(id)
		add_child(b)
		crew[id] = b
	b.visible = true
	b.position = at
	b.rotation.y = yaw
	b.play(a, sp)
	return b

func _camp() -> void:
	var s := (load("res://models/camp.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		if String(m.name) in ["canopy", "poles"]:
			m.owner = null
			m.get_parent().remove_child(m)
			look.add_child(m)
			m.position.y = look.height(0.0, -5.0)
			if m.name == "canopy":
				var cloth := ShaderMaterial.new()
				cloth.shader = load("res://shaders/canopy.gdshader")
				m.material_override = cloth
				m.extra_cull_margin = 1.0
	s.free()
	# lit from inside, like a lantern
	for q: Array in [[Vector3(0, 2.2, -5.4), 3.2, 11.0], [Vector3(2.8, 1.4, -3.2), 1.6, 6.0]]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.30)
		l.light_energy = q[1]
		l.omni_range = q[2]
		l.position = look.on_ground(q[0].x, q[0].z, q[0].y)
		add_child(l)
	var g := _glow(look.on_ground(0, -5.2, 2.4), Color(1.0, 0.58, 0.26), 9.0, 2.4)
	g.name = "Lantern"
	for q: Array in [["ares", 3.4, 8.8, 2.4, "Idle_Talking"], ["zebra", 1.6, 8.2, 2.75, "Idle"], ["nibs", 4.6, 7.2, 2.2, "Idle_Talking"], ["reg", -0.6, 6.4, 2.9, "Idle"], ["buttons", 2.8, 5.2, 2.7, "Idle"], ["gary", 0.6, 4.4, 2.9, "Idle"]]:
		_stand(q[0], look.on_ground(q[1], q[2]), q[3] + PI - 0.4, q[4])

func _glow(at: Vector3, c: Color, size: float, foot := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/lamp.gdshader")
	s.set_shader_parameter("tint", c)
	s.set_shader_parameter("foot", foot)
	m.material_override = s
	m.scale = Vector3.ONE * size
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = at
	return m

func _markers() -> void:
	var ids := ["j30", "j31", "j32", "j33"]
	things.marks = []
	for i in 4:
		var m := look.markers[i]
		things.marks.append(Thing.put(self, m.to_global(Vector3(0, 1.34, 0.2)), "Press it", _press.bind(i, ids[i]), 4.4))

func _press(i: int, id: String) -> void:
	things.marks[i].on = false
	Sfx.ui("button", -5.0)
	Controls.buzz(24, 0.5)
	await Radio.say(id, look.markers[i].to_global(Vector3(0, 1.5, 0.1)), {"tape": false})
	things.marks[i].on = true

func _lovely() -> void:
	var add := func(id: String, at: Variant, lines: Array, on: Callable) -> void:
		lovely.append({"id": id, "at": at, "lines": lines, "on": on, "seen": false, "look": 0.0})
	add.call("camp", look.on_ground(0, -5, 3.0), ["j07", "j08"], func(): return stage == 0 and _u > 9.0 and _u < 50.0)
	add.call("frost", look.on_ground(11.0, 85.2, 0.2), ["j23"], func(): return stage == 0 and player.global_position.distance_to(look.on_ground(11.0, 85.2)) < 11.0)
	add.call("spoons", look.markers[1].to_global(Vector3(0, 2.05, 0)), ["j34"], func(): return stage <= 1 and player.global_position.distance_to(look.markers[1].position) < 13.0)
	add.call("loaf", _loaf, [], func(): return stage <= 1 and _u > 134.0 and player.global_position.distance_to(_loaf) < 34.0)
	add.call("devil", func(): return look.devil.global_position + Vector3.UP * 16.0, ["j35"], func(): return stage == 2)
	add.call("star", func(): return player.cam.global_position + ClimbLook.aim(0, 26) * 900.0, ["j36"], func(): return stage == 2 and _u > look.ledge.x + 22.0)
	add.call("moon", func(): return player.cam.global_position + _phobos() * 900.0, ["j37"], func(): return stage == 2 and _u > look.ledge.x + 40.0)
	add.call("sunset", func(): return player.cam.global_position + ClimbLook.aim(0, 4) * 900.0, ["j46", "j49"], func(): return stage == 3)
	add.call("home", look.on_ground(0, -4, 2.0), ["j47", "j51", "j52"], func(): return stage == 3)
	add.call("ship", look.providence.global_position + Vector3.UP * 8.0, ["j48", "j50"], func(): return stage == 3)
	add.call("earth", func(): return player.cam.global_position + ClimbLook.aim(0, 26) * 900.0, [], func(): return stage == 7 and _above > 0.55)

## One rock out of all of them, sat there like it's cooling.
func _bake() -> void:
	var base := look.way(163.0, -8.0)
	_loaf = base + Vector3(0, 0.36, 0)
	var turn := Basis.from_euler(Vector3(0.05, 0.7, 0.03))
	var loaf := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.62
	c.height = 2.5
	c.radial_segments = 40
	c.rings = 12
	loaf.mesh = c
	loaf.material_override = Props.rock_material("boulder_a")
	add_child(loaf)
	loaf.transform = Transform3D(turn * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(0.80, 1.0, 1.0)), _loaf)
	var cut := StandardMaterial3D.new()
	cut.albedo_color = Color("d9a06a")
	cut.roughness = 1.0
	for i in 5:                                      # somebody's even scored the top. Wind did that
		var m := MeshInstance3D.new()
		var k := CapsuleMesh.new()
		k.radius = 0.055
		k.height = 0.72
		k.radial_segments = 12
		m.mesh = k
		m.material_override = cut
		add_child(m)
		var x := (i - 2.0) * 0.40
		m.transform = Transform3D(turn * Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, PI * 0.5), _loaf + turn * Vector3(x, 0.475 - 0.035 * absf(i - 2.0), 0.0))

func _photographed(id: String, n: int) -> void:
	hud.touch.buttons.photo[3] = snaps.on
	if id == "":
		return
	if id == "me":
		Patches.give("album")
		await wait(2.6)
		await say("jj08")
		return
	await wait(1.5)
	await settled()
	if id == "loaf":
		await say("jj04")
	elif n == 1:
		await say("jj01")
		if stage <= 1:
			chat(["jj02", "jj03"])
	if n == 3:
		await say("jj05")
		await wait(0.5)
		await say("jj06")
	elif n == 4:
		await say("jj07")

func _phobos() -> Vector3:
	return Vector3(0.42 - fmod(Time.get_ticks_msec() * 0.0000004, 1.0) * 0.5, 0.62, -0.62).normalized()

func _where(l: Dictionary) -> Vector3:
	return l.at.call() if l.at is Callable else l.at

func _pretty(id: String) -> bool:
	return lovely.any(func(l): return l.id == id and l.seen)

# ---- the suits --------------------------------------------------------------------------------------------------------

func _host(id: String, at: Vector3, yaw := 0.0) -> Host:
	for h in hosts:
		if h.id == id:
			h.position = at
			h.rotation.y = yaw
			h._turn = yaw
			return h
	var h := Host.new()
	h.level = self
	h.id = id
	h.hears = 190.0
	h.pace = 0.62
	h.rotation.y = yaw
	add_child(h)
	h.position = at
	var b := HostBody.new()
	h.add_child(b)
	h.body = b
	hosts.append(h)
	return h

func _on_ledge(p: Vector3) -> bool:
	var s := look.along(p)
	return s.x > look.ledge.x - 24.0 and s.x < look.ledge.y + 1.0 and absf(s.y) < 9.0

## How a suit gets from here to there. On the ledge it follows the ledge; anywhere else it just goes.
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var r := PackedVector3Array([from])
	if _on_ledge(from):
		var a := look.along(from).x
		var t := look.along(to)
		var b := clampf(t.x, look.ledge.x - 22.0, look.ledge.y - 1.0)
		var d := signf(b - a)
		while absf(b - a) > 4.0:
			a += d * 4.0
			r.append(look.way(a))
		r.append(look.way(b, clampf(t.y, -look.wide(b - look.ledge.x) + 0.5, look.wide(b - look.ledge.x) - 0.5)))
	else:
		r.append(Vector3(to.x, look.height(to.x, to.z), to.z))
	return r

func open_at(p: Vector3) -> bool:
	if _on_ledge(p):
		var s := look.along(p)
		return absf(s.y) < look.wide(s.x - look.ledge.x) - 0.3
	return look.normal(p.x, p.z).y > 0.62

func caught(by: Node) -> void:
	if not over and not Game.has_meta("safe"):
		Game.set_meta("climb_caught", int(Game.get_meta("climb_caught", 0)) + 1)
	super(by)

func _physics_process(_dt: float) -> void:
	for h in hosts:
		h.position.y = look.height(h.position.x, h.position.z)
	_keep()

## The edges of where you can go.
func _keep() -> void:
	if not player.free:
		return
	var p := player.global_position
	if stage == 2:
		var s := look.along(p)
		if s.x > look.ledge.x + 2.0 and s.x < look.ledge.y - 0.5:
			var w := look.wide(s.x - look.ledge.x) - 0.35
			if absf(s.y) > w:
				var q := look.way(s.x, signf(s.y) * w)
				player.global_position = Vector3(q.x, maxf(p.y, q.y), q.z)
	elif stage in [3, 4, 5]:
		var d := Vector2(p.x, p.z) - ClimbLook.TOP
		if d.length() > 11.0:
			d = d.normalized() * 11.0 + ClimbLook.TOP
			player.global_position = Vector3(d.x, maxf(p.y, look.height(d.x, d.y)), d.y)
	elif stage in [7, 8]:
		var q := _lane(p)
		if q.x > 8.5 and stage == 7:
			var c := look.on_ground(q.y, q.z)
			player.global_position = p.move_toward(Vector3(c.x, p.y, c.z), 0.12)
		if stage == 8:
			var s := ClimbLook.ab(p)
			var t := Vector2(clampf(s.x, -19.0, 19.0), clampf(s.y, 197.0, 226.0))
			if t != s:
				var c := _g(t.x, t.y)
				player.global_position = Vector3(c.x, maxf(p.y, c.y), c.z)
	elif stage == 0 and _u != 0.0 and _u < 46.0 and (absf(_off) > 24.0 or _u <= 0.0):
		var c := look.way(maxf(_u, 2.0))
		player.global_position = p.move_toward(Vector3(c.x, p.y, c.z), 0.1)
		if _oops <= 0.0:
			_oops = 8.0
			hud.tell("That's away from the ridge. It's nice, but it's away.", 3.0)

## x: how far off the ways through the rock you are; y, z: the nearest place on them.
func _lane(p: Vector3) -> Vector3:
	var best := Vector3(1e9, 0, 0)
	var q := Vector2(p.x, p.z)
	var all: Array[PackedVector2Array] = [look.homeward]
	all.append_array(look.wrong)
	for l in all:
		for i in l.size() - 1:
			var c := Geometry2D.get_closest_point_to_segment(q, l[i], l[i + 1])
			if c.distance_to(q) < best.x:
				best = Vector3(c.distance_to(q), c.x, c.y)
	return best

# ---- up ---------------------------------------------------------------------------------------------------------------

func _start() -> void:
	Game.reach("climb", 0)
	Game.progress.done.erase("lost_kepler")
	player.global_position = look.on_ground(5.6, 12.4, 0.05)
	player.face(0.42, 0.0)
	hud.playing = false
	player.free = false
	if not Game.testing:
		Game.fade(0.0, 0.0)
		await hud.chapter_title("climb", 3.8)
	if not await crane_down(24.0, 10.0, 8.0, 6.5):
		Game.fade(1.0, 0.0)
		Game.fade(0.0, 1.8)
	hud.bars = 1.0
	for k in crew:
		crew[k].gaze = player.cam
	player.watch(crew.ares.position + Vector3.UP * 1.6, 0.1)
	await wait(1.4)
	await say("j01")
	await say("j02")
	player.watch(crew.zebra.position + Vector3.UP * 1.5, 1.0)
	await say("j03")
	await say("j04")
	hud.bars = 0.0
	hud.playing = true
	player.let_go()
	player.face(player.yaw, 0.0)
	player.watch(look.on_ground(5.0, 60.0, 9.0), 1.3)
	player.free = true
	chat(["j05", "j06"])
	await wait(1.6)
	player.let_go()
	hud.display = 0.6
	if not Game.testing:
		_loops.music = Sfx.loop("music_climb", self, -14.0, "Music")

func _climbing(dt: float) -> void:
	for c: Array in CHATS:
		if _u > float(c[0]) and _u < float(c[0]) + 40.0 and quiet() and not _busy and once("c%d" % int(c[0])):
			chat(c[1])
	if stage == 0:
		if _u > 64.0 and _u < 86.0 and once("neck"):
			hud.tell("Drag NECK up to look over things. Tap it to come back down." if Controls.on_phone() else "Q raises your head. Z lowers it.", 6.0)
			player.get_tree().create_timer(2.5).timeout.connect(func(): if stage == 0: say("j12"))
		_looking_over(dt)
		if _u > 176.0:
			stage = 1
			Game.reach("climb", 1)
	if stage == 1:
		if _u > 194.0 and _u < 206.0 and once("low"):
			hud.tell("Drag NECK down to duck." if Controls.on_phone() else "Hold Z to duck.", 4.0)
		if _u > 208.0 and once("short"):
			say("j29")
		if _u > look.ledge.x - 5.0:
			_to_ledge()

## Somebody's standing over there.
func _looking_over(dt: float) -> void:
	if sights == 0 and hosts.is_empty() and _u > 50.0:
		_host("a", look.on_ground(-74.0, 50.0), -1.2)
	if sights == 1 and hosts.size() == 1 and _u > 116.0:
		var h := hosts[0].position
		_host("b", look.on_ground(h.x - 9.0, h.z + 5.0), -1.0)
	if hosts.is_empty() or sights >= 2 or player.neck < 1.0 or not quiet() or _busy or Radio.busy():
		_sight = 0.0
		return
	if sights == 1 and hosts.size() < 2:
		return
	var d := (hosts[0].position + Vector3.UP * 1.4 - player.cam.global_position).normalized()
	_sight = _sight + dt if d.dot(-player.cam.global_basis.z) > 0.965 else 0.0
	if _sight < 0.7:
		return
	sights += 1
	_sight = 0.0
	if sights == 1:
		chat(["j13", "j14", "j15", "j16", "j17", "j18"])
	else:
		chat(["j24", "j25", "j26", "j27", "j28"])

# ---- the ledge --------------------------------------------------------------------------------------------------------

func _to_ledge() -> void:
	stage = 2
	Game.reach("climb", 2)
	_call = 5.0
	var l := look.ledge.y - look.ledge.x
	_host("c", look.way(look.ledge.x + l * 0.40), 2.2)
	_host("d", look.way(look.ledge.x + l * 0.74), 2.6)
	for h in hosts:
		if h.id in ["a", "b"]:
			h.visible = false
			h.awake = false
	if int(Game.get_meta("climb_caught", 0)) >= 2:
		await wait(1.5)
		hud.tell("They don't move while it's quiet. Not even a little.", 5.0)

func _on_the_ledge(dt: float) -> void:
	# somebody always wants to know how you're doing
	if not _answered and quiet() and not Radio.busy():
		_call -= dt
		if _call <= 0.0 and _calls < 3:
			_call = 15.0
			_calls += 1
			chat([["j38"], ["j39"], ["j40"]][_calls - 1])
			if _calls == 1:
				hud.touch.buttons.radio[3] = true
	if _u > look.ledge.y + 5.0 and player.is_on_floor():
		_summit()

func radio_choices() -> Array:
	if _busy or chart.want > 0.5:
		return []
	if stage == 8:
		return [["\"Has anyone looked left?\"", _ask]]
	if stage in [0, 1, 2, 7]:
		return [["\"I'm okay.\"", _answer.bind("j41")], ["\"It's so pretty up here.\"" if stage < 7 else "\"It's so pretty.\"", _answer.bind("j42")]]
	return []

func _answer(id: String) -> void:
	await say(id)
	_answered = true
	if stage < 7 and once("there we go"):
		await wait(0.4)
		await say("j43")

# ---- the top ----------------------------------------------------------------------------------------------------------

func _valley() -> void:
	for q: Array in [["a", -24.0, 112.0], ["b", 17.0, 117.0], ["e", -7.0, 121.0], ["f", 34.0, 111.0]]:
		var h := _host(q[0], _g(q[1], q[2]), 2.4)
		h.visible = true
		h.awake = true

func _summit() -> void:
	stage = 3
	Game.reach("climb", 3)
	hud.touch.buttons.radio[3] = false
	_busy = true
	_valley()
	_loop_off("music", 5.0)
	await settled()
	if not _said.has("there we go"):
		await say("j43")
	player.neck_want = 0.0
	hud.bars = 0.6
	player.free = false
	Sfx.ui("music_left", -6.0, 1.0, "Music")
	player.watch(player.cam.global_position + ClimbLook.aim(-6, 6) * 100.0, 2.6)
	await wait(2.8)
	await say("j44")
	await wait(0.4)
	await say("j45")
	player.let_go()
	player.free = true
	hud.bars = 0.0
	_busy = false
	await wait(0.8)
	if stage == 3:
		hud.tell("Tell them what you can see.", 4.0)

func _telling() -> void:
	if _busy or not quiet() or Radio.busy():
		return
	var n := 0
	for k in ["sunset", "home", "ship"]:
		n += int(_pretty(k))
	if n < 2 or not once("told"):
		return
	_busy = true
	await wait(1.0)
	await say("j53")
	await say("j54")
	await say("j55")
	_busy = false
	stage = 4
	things.desk.on = true
	hud.tell("The chart's on the desk. It's a bit low.", 4.0)

func _read() -> void:
	if chart.want > 0.5:
		chart.want = 0.0
		return
	Sfx.ui("page_0", -8.0)
	chart.held = true
	if once("chart"):
		chart.home()
		hud.tell("Drag it. Pinch it. Then look up, and find the one that isn't on it.", 6.0)
	else:
		chart.aside()
	chart.want = 1.0
	chart.reprint()
	hud.touch.buttons.radio[0] = "CHART"
	hud.touch.buttons.radio[3] = true

## The nearest star to where you're looking: which one, or -1.
func _nearest_star() -> int:
	var f := -player.cam.global_basis.z
	var all := ClimbLook.charted()
	all.append(ClimbLook.EARTH)
	var best := -1
	var bd := cos(deg_to_rad(2.7))
	for i in all.size():
		var d := f.dot(ClimbLook.aim(all[i][0], all[i][1]))
		if d > bd:
			bd = d
			best = i
	return best

func _pointing(dt: float) -> void:
	if not _said.has("chart"):
		return
	var f := -player.cam.global_basis.z
	look.point(f if f.y > 0.03 else Vector3(f.x, 0.03, f.z), dt)
	if _busy:
		hud.action = ""
		return
	_aimed = _nearest_star() if not (chart.want > 0.5 and chart.covers(get_viewport().get_visible_rect().size * 0.5)) else -1
	hud.action = "POINT" if _aimed >= 0 else ""
	if _aimed >= 0 and player.target == null and Controls.tapped("use"):
		_point(_aimed)

func _point(i: int) -> void:
	_busy = true
	hud.action = ""
	Sfx.ui("switch", -5.0)
	if i < ClimbLook.charted().size():
		await wait(0.6)
		await say("j56")
		_wrong += 1
		if _wrong >= [1, 2, 99][int(Game.settings.difficulty)]:
			hud.tell("Low, over camp. Count the stars there, then count them on the chart." if _wrong < 4 else "It's the blue one: the lowest of them, right over the orange light.", 5.0)
		_busy = false
		return
	_locked()

func _locked() -> void:
	stage = 5
	chart.want = 0.0
	things.desk.on = false
	hud.touch.buttons.radio[3] = false
	hud.playing = false
	hud.bars = 1.0
	player.free = false
	player.neck_want = 0.0
	Sfx.ui("latch", -3.0)
	Controls.buzz(60, 0.7)
	var e := ClimbLook.aim(0, 26)
	player.watch(look.dish.global_position, 1.6)
	for i in 150:
		look.point(e, 1.0 / 40.0)
		await wait(1.0 / 60.0)
	player.watch(player.cam.global_position + e * 100.0, 2.0)
	await wait(1.6)
	await say("j57")
	await wait(1.0)
	await say("j58")
	_front_to = 1500.0
	await wait(2.6)
	player.watch(look.desk.global_position + Vector3.UP * 1.2, 1.4)
	Sfx.ui("click_on", -6.0)
	await say("j60")
	await wait(0.5)
	await say("j61")
	Sfx.ui("cutoff", -8.0)
	await wait(1.4)
	await say("j62")
	player.neck_want = -1.2
	Sfx.at("printer", look.desk.global_position + Vector3.UP, 2.0)
	await wait(2.2)
	await say("j63")
	Game.progress.done.words = maxi(3, int(Game.progress.done.get("words", 0)))
	await wait(0.4)
	await say("j64")
	await wait(1.8)
	Game.reach("climb", 4)
	player.neck_want = 0.0
	# she's been talking for a while now
	player.watch(_middle(), 2.2)
	_front_to = 900.0
	await wait(2.4)
	await _notice()

func _middle() -> Vector3:
	var m := Vector3.ZERO
	var n := 0
	for h in hosts:
		if h.id in ["a", "b", "e", "f"]:
			m += h.position
			n += 1
	return m / maxf(1.0, n) + Vector3.UP

func _notice() -> void:
	await say("j65")
	await wait(1.2)
	await say("j66")
	await wait(0.6)
	await say("j67")
	await wait(1.1)
	await say("j68")
	await wait(1.4)
	await say("j69")
	await wait(1.6)
	player.watch(player.cam.global_position + ClimbLook.aim(8, 7) * 100.0, 2.0)
	if not Game.testing:
		_loops.storm = Sfx.loop("storm", self, -24.0, "World")
	Sfx.ui("rumble", -12.0, 0.7)
	await wait(2.2)
	await say("j70")
	_to_edge()
	await wait(0.8)
	await say("j71")

func _to_edge() -> void:
	stage = 5
	_busy = false
	hud.bars = 0.0
	hud.playing = true
	hud.lovely = []
	player.let_go()
	player.free = true
	player.looking = true
	things.edge.on = true
	hud.touch.buttons.radio[3] = false
	hud.tell("There's a way down, on the camp side.", 4.0)

# ---- down -------------------------------------------------------------------------------------------------------------

func _slide() -> void:
	if stage != 5:
		return
	stage = 6
	things.edge.on = false
	player.free = false
	player.slide = true
	player.neck_want = -1.55
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.jump[3] = false
	slid = 12.0
	lean = clampf(ClimbLook.ab(player.global_position).x, -4.0, 4.0)
	pace = 1.2
	Voice.stop_all()
	say("j72")
	if not Game.testing:
		_loops.slide = Sfx.loop("slide", self, -8.0, "Suit")
	hud.tell("Steer." if Controls.on_phone() else "A and D steer.", 2.0)

func _sliding(dt: float) -> void:
	pace = move_toward(pace, SPEED, dt * 4.2)
	var m := Controls.move().x
	lean = clampf(lean + m * dt * 7.5 * clampf(pace / 6.0, 0.3, 1.0), -7.6, 7.6)
	slid += pace * dt
	var at := _g(lean, slid)
	player.global_position = player.global_position.lerp(at, 1.0 - exp(-dt * 18.0)) if player.global_position.distance_to(at) < 3.0 else player.global_position.move_toward(at, dt * 14.0)
	var ahead := _g(lean + m * 2.0, slid + 13.0, 1.7)
	player.watch(ahead, 0.25)
	player.shake = maxf(player.shake, pace / SPEED * 0.28)
	player.roll = lerpf(player.roll, -m * 0.13, 1.0 - exp(-dt * 4.0))
	Controls.buzz(12, 0.08 + pace * 0.02)
	for q: Array in [[-3.6, 40.0], [3.4, 51.0], [-0.6, 64.0], [5.2, 74.0], [-5.4, 82.0]]:
		if absf(slid - q[1]) < 0.9 and absf(lean - q[0]) < 1.55 and once("bump%d" % int(q[1])):
			pace = 2.0
			player.shake = 1.0
			player.strain = 1.0
			lean += signf(lean - q[0] + 0.01) * 1.4
			Sfx.ui("land_metal", -4.0, 0.7)
			Controls.buzz(120, 1.0)
	for h in hosts:
		if h.visible and Vector2(h.position.x - at.x, h.position.z - at.z).length() < 1.15:
			caught(h)
			return
	_front_to = lerpf(700.0, 40.0, clampf((slid - 14.0) / 74.0, 0.0, 1.0))
	_front = minf(_front, _front_to + 60.0)
	_storm_to = smoothstep(44.0, 88.0, slid)
	_storm = maxf(_storm, _storm_to - 0.05)
	if slid > 111.0:
		_landed()

func _landed() -> void:
	stage = 7
	Game.reach("climb", 5)
	_loop_off("slide", 0.6)
	player.slide = false
	player.roll = 0.0
	player.velocity = Vector3.ZERO
	player.neck_want = 0.0
	player.let_go()
	Sfx.ui("land_dust", -2.0)
	_into_storm()
	await wait(1.6)
	await say("j73")
	await wait(0.6)
	hud.tell("The dust's only so deep.", 4.0)

func _into_storm() -> void:
	stage = 7
	_busy = false
	fork = 0
	_storm_to = 1.0
	_front = 0.0
	_front_to = 0.0
	hud.playing = true
	hud.bars = 0.0
	hud.touch.buttons.radio[0] = "RADIO"
	hud.touch.buttons.radio[3] = true
	hud.touch.buttons.jump[3] = true
	player.free = true
	player.looking = true
	_call = 1.0
	# four of them. Two are still on the dune
	var w0 := look.wrong[0][1]
	var w1 := look.wrong[1][1]
	_host("e", look.on_ground(w0.x, w0.y), 0.0).visible = true
	_host("f", look.on_ground(w1.x, w1.y), 0.0).visible = true
	for h in hosts:
		h.awake = not h.id in ["c", "d"]
		h.visible = h.awake

func _storming(dt: float) -> void:
	if player.neck > 1.5 and _above > 0.7 and once("above"):
		say("j74")
	if fork > 1 or _busy:
		return
	var p := Vector2(player.global_position.x, player.global_position.z)
	var at := look.homeward[fork + 1]
	var next := look.homeward[fork + 2]
	var bad := look.wrong[fork][1]
	if Game.dispatched(1):
		# A clear pocket over each fork, not over the whole climb.
		_storm_to = lerpf(0.27,1.0,smoothstep(8.0,20.0,p.distance_to(at)))
		if p.distance_to(at)<14:
			hud.point_at = look.on_ground(next.x,next.y)+Vector3.UP
			hud.point_t = 1.2
			if once("forecast%d"%fork):
				Sfx.ui("ping",-9)
				hud.tell("Weather relay. A break in the dust marks the right path.",3.2)
	if p.distance_to(next) < 11.0:
		fork += 1
		_call = 0.5
		_turn = 0
		if fork == 2:
			_two_of_him()
		return
	# the wrong way: it's coming from inside the suit
	if p.distance_to(bad) < 10.5 and p.distance_to(at) > 7.0:
		if once("found%d" % fork):
			_found(fork)
		return
	if p.distance_to(at) < 15.0:
		_call -= dt
		if _call <= 0.0 and quiet():
			_call = 9.0
			_directions()

func _directions() -> void:
	_busy = true
	var i := fork
	# the first time, the wrong one gets in first
	for k in ([0, 1] if _turn % 2 == 0 else [1, 0]):
		if over or stage != 7 or fork != i:
			break
		if k == 0:
			await _copy(COPY[i], null)
		else:
			await say(REAL[i])
		await wait(0.9)
	_turn += 1
	_busy = false

## It, being Ares. It isn't on the air the way a voice is, and nothing walks to it.
func _copy(id: String, at: Variant) -> void:
	Sfx.ui("click_on", -14.0)
	await Voice.speak(id, at, "Radio")

func _found(i: int) -> void:
	_busy = true
	var h: Host = hosts.filter(func(x): return x.id == ["e", "f"][i])[0]
	h.speaking = true
	await _copy(COPY[i], h.position + Vector3.UP * 1.7)
	h.speaking = false
	await wait(0.8)
	await say("j80")
	_busy = false

# ---- two of him -------------------------------------------------------------------------------------------------------

func _two_of_him() -> void:
	stage = 8
	Game.reach("climb", 6)
	_busy = true
	hud.touch.buttons.radio[3] = false
	player.neck_want = 0.0
	for h in hosts:
		h.visible = false
		h.awake = false
	for i in 2:
		var at := _g([-13.0, 13.0][i], 221.0, 1.9)
		var n := Node3D.new()
		add_child(n)
		n.position = at
		var g := _glow(Vector3.ZERO, [Color(1.0, 0.60, 0.26), Color(0.74, 0.76, 1.0)][i], 5.5, 1.9)
		g.reparent(n, false)
		g.position = Vector3.ZERO
		var l := OmniLight3D.new()
		l.light_color = [Color(1.0, 0.66, 0.34), Color(0.72, 0.72, 1.0)][i]
		l.light_energy = [4.0, 1.6][i]
		l.omni_range = [11.0, 7.0][i]
		n.add_child(l)
		n.set_meta("home", at)
		lights.append(n)
	_stand("ares", _g(-13.4, 221.8), look_back(), "Idle_Lantern")
	for k in crew:
		if k != "ares":
			crew[k].visible = false
	await wait(0.8)
	hud.tell("There are two lights.", 3.0)
	await wait(1.6)
	await _he_says("j77", 0)
	await wait(1.0)
	await _he_says("x7", 1)
	hud.touch.buttons.radio[3] = true
	await wait(0.8)
	hud.tell("One of them's Ares. You could ask them something.", 5.0)
	_busy = false
	_call = 7.0

## Facing back up the way you came.
func look_back() -> float:
	return atan2(ClimbLook.F.x, ClimbLook.F.y)

func _he_says(id: String, i: int) -> void:
	if over or stage != 8:
		return
	var at := lights[i].position
	if i == 0:
		await Radio.say(id, at, {"world": true, "bus": "Radio", "tape": false})
	else:
		await _copy(id, at)

func _ask() -> void:
	_busy = true
	await say("j78")
	await wait(1.0)
	await _he_says("x8", 1)
	await wait(0.7)
	await _he_says("j79", 0)
	_call = 8.0
	_busy = false

func _choosing_him(dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in lights.size():
		var h: Vector3 = lights[i].get_meta("home")
		# his moves. People's do
		lights[i].position = h + (Vector3(ClimbLook.R.x, 0, ClimbLook.R.y) * sin(t * 2.6) * 0.7 + Vector3.UP * absf(cos(t * 2.6)) * 0.3 if i == 0 else Vector3.ZERO)
	if lights.size() < 2:
		return
	var p := player.global_position
	for i in 2:
		var h: Vector3 = lights[i].get_meta("home")
		if Vector2(p.x - h.x, p.z - h.z).length() < 4.2:
			if i == 0:
				_home()
			else:
				_lost()
			return
	if _busy:
		return
	_call -= dt
	if _call <= 0.0 and not Radio.busy():
		_call = 10.0
		_busy = true
		_turn += 1
		await _he_says(["x5", "x7"][_turn % 2], 1)
		await wait(0.8)
		await _he_says(["j87", "j77"][_turn % 2], 0)
		_busy = false

func _finish() -> void:
	over = true
	Game.fade(1.0, 0.0)
	Game.progress.done.climb = true
	Game.progress.done.pretty = lovely.filter(func(l): return l.seen and l.id != "earth").size()
	Game.place("hush", 0)
	Game.remove_meta("climb_caught")
	Game.save()

func _card() -> void:
	if Game.testing:
		return
	await wait(2.2)
	Game.on_to("hush", "...ALL PERSONNEL ARE CONSIDERED TO HAVE", "NEVER")

func _home() -> void:
	stage = 9
	_busy = true
	Radio.cut()
	Voice.stop_all()
	hud.note_t = 0.0
	player.free = false
	hud.playing = false
	hud.bars = 1.0
	hud.touch.buttons.radio[3] = false
	Game.progress.done.lost_kepler = false
	lights[1].visible = false
	lights[0].visible = false                      # near enough now to see whose hand it's in
	Lantern.carry(crew.ares, 3.0, 3.6)
	_storm_to = 0.82
	player.neck_want = 0.0
	player.watch(crew.ares.position + Vector3.UP * 1.7, 0.8)
	crew.ares.gaze = player.cam
	var i := 0
	for k in ["zebra", "nibs", "reg", "gary", "buttons"]:
		var at := _g([-10.4, -9.0, -16.6, -18.2, -7.4][i], [224.4, 222.6, 224.0, 222.8, 225.6][i])
		var b := _stand(k, at, look_back(), "Idle_Lantern")
		b.gaze = player.cam
		Lantern.carry(b, 2.0, 0.0, 1.25 if k != "nibs" else 0.9)
		i += 1
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.64, 0.34)
	warm.light_energy = 2.6
	warm.omni_range = 13.0
	add_child(warm)
	warm.position = _g(-12.0, 221.5, 2.8)
	_loops.home = Sfx.ui("music_home", -6.0, 1.0, "Music")
	await wait(1.0)
	await say("j81", {"at": crew.ares})
	await wait(0.5)
	player.watch(_face("zebra"), 0.9)
	await say("j82", {"at": crew.zebra})
	await wait(0.4)
	player.watch(_face("nibs"), 0.9)
	await say("j83", {"at": crew.nibs})
	await wait(1.8)
	# and then the thing Kepler's been waiting to say
	for q: Array in [["a", -15.5, 201.0], ["b", -10.0, 198.5], ["e", -5.0, 202.0], ["f", -19.0, 204.0]]:
		var h := _host(q[0], _g(q[1], q[2]), look_back() + PI)
		h.visible = true
		h.awake = true
	player.watch(_face("ares"), 0.8)
	_loop_off("home", 1.4)
	await wait(1.6)
	await say("j84")
	for k in crew:
		crew[k].gaze = _g(-11.0, 201.0, 1.6)
	player.watch(_g(-11.0, 201.0, 1.5), 1.5)
	await wait(2.4)
	await say("j85", {"at": crew.ares})
	await wait(1.6)
	await say("j86", {"at": crew.zebra})
	await wait(4.2)
	_finish()
	_card()

func _face(k: String) -> Vector3:
	var b: CrewBody = crew[k]
	return b.skel.global_transform * b.skel.get_bone_global_pose(b._head).origin

func _lost() -> void:
	stage = 9
	_busy = true
	Radio.cut()
	Voice.stop_all()
	hud.note_t = 0.0
	player.free = false
	hud.playing = false
	hud.bars = 1.0
	Game.progress.done.lost_kepler = true
	var c := ClimbLook.ab(lights[1].position)
	player.watch(lights[1].position, 0.8)
	lights[0].visible = false
	crew.ares.visible = false
	await wait(1.0)
	# it isn't a lamp
	create_tween().tween_property(lights[1], "scale", Vector3.ONE * 0.05, 1.6)
	var i := 0
	for id in ["e", "f", "a", "b"]:
		var h := _host(id, _g(c.x + [0.0, -2.4, 2.6, -0.9][i], c.y + [0.6, -0.4, 0.0, 2.4][i]), look_back())
		h.visible = true
		h.awake = false
		i += 1
	await wait(1.9)
	lights[1].visible = false
	for h in hosts:
		h.speaking = h.visible
	Sfx.ui("listen", -4.0)
	await wait(1.5)
	Controls.buzz(220, 1.0)
	Game.fade(1.0, 0.0)
	for k in _loops.keys():
		_loop_off(k, 0.1)
	await wait(2.2)
	await Voice.speak("j87", null, "Radio")
	Sfx.ui("click", -7.0)
	await wait(2.4)
	await _copy("x9", null)
	await wait(0.3)
	await Voice.speak("j88", null, "Radio")
	Sfx.ui("click", -7.0)
	await wait(1.3)
	await Voice.speak("j89", null, "Radio")
	await wait(0.8)
	await Voice.speak("j90", null, "Radio")
	await wait(1.0)
	_finish()
	_card()

# ---- starting part way ------------------------------------------------------------------------------------------------

func _skip_to(cp: int) -> void:
	Game.fade(1.0, 0.0)
	hud.playing = true
	hud.display = 0.6
	for k in crew:
		crew[k].visible = false
	_said["there we go"] = true
	match cp:
		1:
			stage = 1
			sights = 2
			_place(look.way(188.0), 6.0)
		2:
			_place(look.way(look.ledge.x - 6.0), 5.0)
			_dusk = 0.84
			stage = 1
			sights = 2
		3:
			_dusk = 0.97
			_place(look.way(look.ledge.y + 5.0), 5.0)
			stage = 2
		4, 5:
			_dusk = 1.0
			_place(_g(2.0, 6.0), 0.0)
			player.face(-ClimbLook.BEARING + PI * 0.0, -0.1)
			for q: Array in [["a", -5.0, 84.0], ["b", 4.0, 91.0], ["e", -1.5, 99.0], ["f", 7.0, 78.0]]:
				_host(q[0], _g(q[1], q[2]), 2.4)
			_front = 900.0
			_front_to = 900.0
			if cp == 4:
				_to_edge()
			else:
				slid = 111.0
				_storm = 1.0
				_place(_g(0.0, 112.0), 0.0)
				player.face(-ClimbLook.BEARING, 0.0)
				_into_storm()
				_retell()
		_:
			_dusk = 1.0
			_storm = 1.0
			_storm_to = 1.0
			_front = 0.0
			_front_to = 0.0
			_place(_g(0.0, 201.0), 0.0)
			player.face(-ClimbLook.BEARING, 0.0)
			hud.touch.buttons.radio[0] = "RADIO"
			fork = 2
			_two_of_him()
	if cp >= 4 and not Game.testing:
		_loops.storm = Sfx.loop("storm", self, -14.0, "World")
	Game.fade(0.0, 1.2)

func _retell() -> void:
	await wait(1.4)
	await say("j73")
	hud.tell("The dust's only so deep.", 4.0)

func _place(at: Vector3, ahead: float) -> void:
	player.global_position = at + Vector3.UP * 0.05
	if ahead > 0.0:
		var d := look.way(look.along(at).x + ahead) - at
		player.face(atan2(-d.x, -d.z), 0.0)

# ---- every frame ------------------------------------------------------------------------------------------------------

func ability() -> void:
	player.neck_want = 0.0 if absf(player.neck_want) > 0.15 else player.NECK.y

func stepped(p: Vector3, face_: float, foot: int) -> void:
	look.track(p, face_, foot, clampf(Vector2(player.velocity.x, player.velocity.z).length() * 0.13, 0.12, 0.6))

func goal() -> Variant:
	match stage:
		0, 1: return look.way(minf(_u + 11.0, look.ledge.x)) + Vector3.UP * 1.0
		2: return look.way(minf(look.along(player.global_position).x + 9.0, look.ledge.y + 5.0)) + Vector3.UP * 1.0
		3:
			for l: Dictionary in lovely:
				if l.on.call() and not l.seen:
					return _where(l)
		4: return things.desk if things.desk.on else null
		5: return things.edge
	return null

func advice() -> Array:
	return ["They don't move while it's quiet. Not even a little.", "Press a marker, step back, and let them go and listen to it. Then walk round."]

func hint() -> void:
	match stage:
		0: hud.tell("Somewhere in each wall there's a gap. You can see over them. Nobody else could.", 5.0)
		1: hud.tell("Keep going up. Mind your head.", 4.0)
		2: hud.tell("The markers talk if you press them.", 5.0)
		3: hud.tell("Tell them what you can see.", 4.0)
		4: hud.tell("Look up over camp. One of those stars isn't on the chart.", 5.0)
		5: hud.tell("There's a way down, on the camp side.", 4.0)
		7: hud.tell("Put your head above the dust. Earth's over camp." , 5.0)
		8: hud.tell("Ask them something only Ares would get wrong.", 5.0)

func _process(dt: float) -> void:
	if stage == 4 and hud and hud.playing and Controls.tapped("radio"):
		_read()
	super(dt)
	if over or look == null:
		return
	var p := player.global_position
	if stage <= 3:
		var s := look.along(p)
		_u = s.x
		_off = s.y
	_oops = maxf(0.0, _oops - dt)
	_dusk = move_toward(_dusk, [lerpf(0.62, 0.80, clampf(_u / 190.0, 0.0, 1.0)), lerpf(0.80, 0.86, clampf((_u - 190.0) / 120.0, 0.0, 1.0)), lerpf(0.86, 0.97, clampf((_u - look.ledge.x) / 70.0, 0.0, 1.0)), 1.0][mini(stage, 3)], dt * 0.02)
	_front = move_toward(_front, _front_to, dt * (260.0 if stage == 6 else 95.0))
	_storm = move_toward(_storm, _storm_to, dt * 0.45)
	_above = lerpf(_above, smoothstep(0.95, 1.55, player.neck) * (1.0 if stage == 7 else 0.0), 1.0 - exp(-dt * 7.0))
	if Engine.get_process_frames() % 3 == 0:
		# on the ledge your shadow has to have a neck. On the dune the sun's nearly flat to the sand, and fine shadows turn into rings
		look.sun.shadow_bias = 0.04 if stage <= 2 else 0.10
		look.sun.shadow_normal_bias = 1.6 if stage <= 2 else 4.0
		if _storm > 0.001:
			look.set_storm(_storm, _above, player.cam.global_position)
		else:
			look.set_dusk(_dusk)
			look.star_mat.set_shader_parameter("amount", smoothstep(0.80, 0.97, _dusk))
		look.front(_front)
	look.follow(player.cam.global_position)
	look.devil.visible = stage <= 3
	_body(dt)
	_see(dt)
	_hands(dt)
	if crew.has("ares") and stage < 3:
		for k in crew:
			crew[k].visible = p.length() < 75.0
	if _loops.get("storm"):
		_loops.storm.volume_db = lerpf(-26.0, -7.0, _storm) - 13.0 * _above
	if hud.playing and not get_tree().paused:
		match stage:
			0, 1: _climbing(dt)
			2: _on_the_ledge(dt)
			3: _telling()
			4: _pointing(dt)
			6: _sliding(dt)
			7: _storming(dt)
			8: _choosing_him(dt)

## The shadow goes on ahead of you.
func _body(dt: float) -> void:
	shadow.visible = _storm < 0.6 and stage < 6
	if not shadow.visible:
		return
	shadow.global_position = player.get_global_transform_interpolated().origin
	shadow.rotation.y = player.yaw + player._loose.x
	shadow.scale.y = lerpf(shadow.scale.y, 1.0 + maxf(0.0, player.neck) * 0.30 + minf(0.0, player.neck) * 0.25, 1.0 - exp(-dt * 8.0))
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	shadow.play("Walk" if v > 0.4 else "Idle", clampf(v / 2.4, 0.6, 1.6) if v > 0.4 else 0.7)

## Look at a lovely thing for long enough and you'll say so. You can't help it. Everyone can hear you.
func _see(dt: float) -> void:
	hud.lovely = []
	snaps.on = stage <= 3 and not _busy and hud.bars < 0.3
	hud.touch.buttons.photo[3] = snaps.on and hud.playing
	if not hud.playing or stage in [4, 5, 6, 8, 9]:
		return
	var e := player.cam.global_position
	var f := -player.cam.global_basis.z
	var can := quiet() and not _busy and not Radio.busy() and hud.choices.is_empty()
	for l: Dictionary in lovely:
		if not l.on.call():
			l.look = 0.0
			continue
		var at := _where(l)
		var on: bool = f.dot((at - e).normalized()) > 0.9945 and not l.seen and can and not l.lines.is_empty()
		l.look = clampf(float(l.look) + (dt / [1.7, 1.25, 0.9][int(Game.settings.difficulty)] if on else -dt * 1.5), 0.0, 1.0)
		hud.lovely.append([at, l.seen, l.look])
		if l.look >= 1.0:
			l.seen = true
			l.look = 0.0
			Sfx.ui("tick", -16.0, 1.5)
			chat(l.lines)

func _hands(dt: float) -> void:
	var up := hud.playing and player.target != null and player.free
	_hand_y = lerpf(_hand_y, 0.0 if up or stage == 6 else -0.46, 1.0 - exp(-dt * 8.0))
	hand.visible = _hand_y > -0.44
	hand.position = Vector3(0.0, _hand_y - 0.02, 0.0)

func _loop_off(k: String, secs := 0.5) -> void:
	if _loops.get(k) != null and is_instance_valid(_loops[k]):
		var p: Node = _loops[k]
		var t := create_tween()
		t.tween_property(p, "volume_db", -60.0, secs)
		t.tween_callback(p.queue_free)
	_loops.erase(k)
