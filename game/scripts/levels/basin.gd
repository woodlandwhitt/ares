extends Level
## The Basin. A day nobody wrote down: go anywhere, as anyone, with two fire extinguishers on your back.
## Nothing out here can end the story. Somebody comes and gets you.

var time_switch: Thing
var camp_lamp: Node3D
var _waiting := false

const WHOS := ["ares", "zebra", "kepler", "buttons", "reg", "nibs", "gary"]
const SPOTS := {"ares": [1.6, -7.6, 3.0, "Idle_Talking"], "zebra": [-3.6, -4.6, 2.3, "Idle_Lantern"], "kepler": [6.8, -8.6, 2.6, "Idle"], "buttons": [-0.4, -4.2, 2.9, "Idle"], "reg": [4.9, -5.0, 2.0, "Idle_FoldArms"], "nibs": [-6.4, -6.6, 2.4, "Idle_Talking"]}
const JOB := {"ares": "flags", "zebra": "signs", "kepler": "nice", "buttons": "leaves", "reg": "rock", "nibs": "hide", "gary": "lunch"}
const ASK := {"ares": "ba85", "zebra": "ba79", "kepler": "ba70", "buttons": "ba81", "reg": "ba74", "nibs": "ba72", "gary": "ba83"}
const DONE := {"ares": "ba86", "zebra": "ba80", "kepler": "ba71", "buttons": "ba82", "reg": "ba78", "nibs": "ba73", "gary": "ba84"}
const FIND := {"ares": ["BIG VOICE", "ba87"], "zebra": ["PAGE IT", "ba88"], "kepler": ["LOOK", "ba89"], "buttons": ["SNIFF", "ba90"], "reg": ["BONES", "ba91"], "nibs": ["ALARM", "ba92"], "gary": ["NO RUSH", "ba93"]}
const CHAT := [["ba06", "ba07", "ba08", "ba09"], ["ba10", "ba11", "ba12", "ba13"], ["ba14", "ba15", "ba16"], ["ba17", "ba18"], ["ba19", "ba20", "ba21", "ba22"], ["ba23", "ba24", "ba25", "ba26", "ba27", "ba28"], ["ba29", "ba30", "ba31", "ba32", "ba33"], ["ba34", "ba35", "ba36", "ba37"], ["ba38", "ba39", "ba40"], ["ba41", "ba42", "ba43"], ["ba44", "ba45", "ba46", "ba47"], ["ba48"], ["ba49", "ba50", "ba51"], ["ba52", "ba53", "ba54"], ["ba55", "ba56", "ba57"], ["ba58", "ba59", "ba60"], ["ba61", "ba62"], ["ba63", "ba64", "ba65"]]
const PLACES := {"boneyard": 62.0, "lake": 78.0, "diamond": 62.0, "field": 66.0, "mesa": 70.0, "arch": 56.0, "wreck": 90.0, "pit": 44.0, "pool": 46.0, "slot": 60.0}

var look: BasinLook
var crew := {}
var hosts: Array[Host] = []
var snags: Array = []
var stage := 1
var kit: Kit
var sv: Dictionary
var stuff: Dictionary                     # basin_things.json
var radio_on := true
var night := false
var who := "ares"
var _chat_t := 14.0
var _chats: Array = []
var _menu: Array = []
var _things := {}                         # id -> {node, thing}
var _seen_t := 0.0
var _far := 0.0                           # how high the last fall started
var _was_floor := true
var _ping: Dictionary = {}
var _ping_t := 0.0
var _gary_u := 0.0
var _tw: Array[MeshInstance3D] = []
var _bases := 0
var _door_t := 0.0
var _night_t := 0.0
var _lamp: SpotLight3D
var _puffs: GPUParticles3D
var _pads: Array = []
var _loops := {}

func _ready() -> void:
	chapter = "basin"
	sv = Kit.save()
	stuff = Game.read_json("res://data/basin_things.json")
	who = String(sv.get("who", "ares"))
	if not who in WHOS:
		who = "ares"
	base(who)
	look = BasinLook.new()
	add_child(look)
	look.setup()
	player.surface = "dust"
	player.free = true
	player.global_position = look.on_ground(1.0, -9.5, 0.1) if not Game.has_meta("basin_at") else Game.get_meta("basin_at")
	Game.remove_meta("basin_at")
	player.face(PI)
	player.landed.connect(_landed)
	player.ran_dry.connect(_ran_dry)
	Voice.started.connect(_mouths)
	Voice.thin_air(true)
	hud.playing = true
	hud.claims = {}
	hud.display = 1.0
	hud.touch.buttons.radio = ["RADIO ON", Vector2(0.815, 0.68), 46.0, true]
	hud.touch.buttons.ability[0] = FIND[who][0]
	hud.touch.buttons.kit[3] = true
	if who == "kepler":
		player.long = true
		hud.touch.neck = false
	_cast()
	_lay_out()
	_spray()
	refit()
	_reveal(0, 0, 58.0)
	for f: Array in stuff.flags:
		if f[0] in sv.flags:
			_reveal(f[1], f[2], 112.0)
	if not who in sv.whos:
		sv.whos.append(who)
		if (sv.whos as Array).size() >= 7:
			Patches.give("seven_hats")
	_chats = CHAT.duplicate()
	_chats.shuffle()
	air_of("air_mars")
	if not Game.testing:
		_loops.breath = Sfx.loop("breath", self, -24.0, "Suit")
		_loops.music = Sfx.loop("music_basin", self, -17.0, "Music")
	Game.returning = false
	Game.fade(0.0, 1.2)
	_welcome()

func _welcome() -> void:
	if not sv.get("met", false):
		sv.met = true
		hud.title("A DAY NOBODY WROTE DOWN", "THE BASIN", 3.4)
		_hello()
	else:
		chat(["bb07"] if who != "ares" else ["bb10"])

func _exit_tree() -> void:
	Voice.thin_air(false)

func _hello() -> void:
	await wait(4.2)
	hud.touch.buttons.radio[3] = false
	for id in ["ba01", "ba02", "ba03", "ba04", "ba05"]:
		await say(id)
		await wait(0.3)
	hud.touch.buttons.radio[3] = true
	hud.tell("Jump, then hold JUMP." if Controls.on_phone() else "Jump, then hold SPACE.", 7.0)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if crew.has(String(l.who)):
		crew[String(l.who)].say(id)

# ---- who's about ------------------------------------------------------------------------------------------------------

func _cast() -> void:
	for k: String in WHOS:
		if k == who:
			continue
		var b := CrewBody.make(k)
		add_child(b)
		crew[k] = b
		places[k] = b
		if k == "gary":
			_put_gary()
			b.play("Walk", 0.22)
			b.smooth = true
		else:
			b.position = look.on_ground(SPOTS[k][0], SPOTS[k][1])
			b.rotation.y = SPOTS[k][2]
			b.play(SPOTS[k][3], 0.9)
			b.gaze = player.cam
		_things["crew_" + k] = {"node": b, "thing": Thing.put(b, b.global_position + Vector3.UP * (2.6 if k == "kepler" else 1.0) * float(CrewBody.BODY[k][0]), "Talk to %s" % k.capitalize(), _talk_to.bind(k), 3.2)}

## He's walking to the boneyard. He left on Tuesday.
func _put_gary() -> void:
	var b: CrewBody = crew.get("gary")
	if b == null:
		return
	var p := Vector2(0, 0).lerp(Vector2(60, -14), clampf(_gary_u, 0.0, 1.0)) if _gary_u < 1.0 else Vector2(60, -14).lerp(Vector2(122, -40), clampf(_gary_u - 1.0, 0.0, 1.0))
	b.position = look.on_ground(p.x, p.y + 1.2)
	b.rotation.y = -PI / 2 - 0.24

func _talk_to(k: String) -> void:
	var b: CrewBody = crew[k]
	b.gaze = player.cam
	var job: String = JOB[k]
	_menu = []
	if job in sv.done:
		pass
	elif job == "lunch":
		if "tin" in sv.bag:
			_menu.append(["Give Gary the beans", _lunch])
		else:
			_menu.append(["Anything you need?", func(): await say(ASK[k])])
	elif Kit.far(job) >= int(Kit.JOBS[job][2]):
		_menu.append(["It's done", _finish_job.bind(job, k)])
	else:
		_menu.append(["Anything I can do?", _take_job.bind(job, k)])
	if k == "gary":
		_menu.append(["Is it nearly morning?" if night else "How long till dark?", _pass_time])
	_menu.append(["Swap: go out as %s" % k.capitalize(), _swap.bind(k)])
	_menu.append(["Never mind", func(): pass])
	hud.choose(_menu.map(func(x): return x[0]))

func radio_choices() -> Array:
	return _menu if not hud.choices.is_empty() or hud.picked_text != "" else []

func _take_job(job: String, k: String) -> void:
	sv[job + "_on"] = true
	await say(ASK[k])
	hud.tell("%s: %d of %d" % [Kit.JOBS[job][1], Kit.far(job), Kit.JOBS[job][2]], 5.0)

func _finish_job(job: String, k: String) -> void:
	if job in sv.done:
		return
	sv.done.append(job)
	Game.save()
	await say(DONE[k])
	Patches.give(job)
	_cheer()

func _lunch() -> void:
	await _finish_job("lunch", "gary")

func _cheer() -> void:
	if who != "ares" and not Radio.busy():
		chat([["bb01"], ["bb02"], ["bb03"]].pick_random() if who != "zebra" else ["bb02"])

func _swap(k: String) -> void:
	sv.who = k
	Game.save()
	hud.playing = false
	player.free = false
	Game.set_meta("basin_at", (crew[k] as Node3D).global_position + Vector3.UP * 0.1)
	await Game.fade(1.0, 0.35)
	if not Game.testing:
		Game.swap(scene_file_path)

## After dark, with the radio on, everything anybody says comes out of your helmet. That's what it walks to.
func say(id: String, opts := {}) -> void:
	if night and radio_on and String(Voice.lines[id].ch) == "crew" and not opts.has("at"):
		opts.at = player
	await super(id, opts)

# ---- dark, and what's in it -------------------------------------------------------------------------------------------

func _pass_time() -> void:
	if _waiting:
		return
	_waiting = true
	time_switch.on = false
	await say("bb08")
	await _dark(not night)
	await say("bb09")

func _dark(on: bool) -> void:
	_waiting = true
	time_switch.on = false
	night = on
	time_switch.label = "Wait for dawn" if on else "Wait until night"
	await Game.fade(1.0, 0.8)
	_gary_u = minf(2.0, _gary_u + 0.18)
	_put_gary()
	if on:
		look.set_night()
		look.night = true
		look.fire.light_energy = 2.2
		air_of("air_night")
	else:
		look.set_day()
		look.fire.light_energy = 0.8
		air_of("air_mars")
	_lamp.visible = on
	for h in hosts:
		h.queue_free()
	hosts = []
	_night_t = 0.0
	if on and _told():
		var a := randf() * TAU
		_host(player.global_position + Vector3(cos(a), 0, sin(a)) * 46.0)
	await wait(0.5)
	Game.fade(0.0, 1.4)
	_waiting = false
	time_switch.on = true
	if on:
		await wait(4.0)
		chat(["ba66", "ba67"] if who != "nibs" else ["ba66", "ba69"])

## Nobody meets a suit out here who hasn't met one in the story.
func _told() -> bool:
	return Game.has_meta("basin_suits") or Game.ORDER.find(String(Game.progress.chapter)) >= Game.ORDER.find("hush") or not (Game.progress.get("ends", []) as Array).is_empty()

func _host(at: Vector3) -> Host:
	var h := Host.new()
	h.level = self
	h.id = "okafor"
	h.hears = 160.0
	h.pace = 0.80
	add_child(h)
	h.position = look.on_ground(clampf(at.x, -200, 200), clampf(at.z, -280, 130))
	var b := HostBody.new()
	h.add_child(b)
	h.body = b
	hosts.append(h)
	return h

func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	return PackedVector3Array([from, to])

func open_at(p: Vector3) -> bool:
	return look.normal(p.x, p.z).y > 0.55

## It takes hold of you, and somebody's got you by the other arm.
func caught(_by: Node) -> void:
	if over or Game.has_meta("safe") or not player.free:
		return
	player.free = false
	hud.playing = false
	silence()
	Sfx.ui("caught", 0.0)
	Controls.buzz(220, 1.0)
	Game.fade(1.0, 0.05)
	await wait(1.4)
	for h in hosts:
		h.position = look.on_ground(120.0, 100.0)
	player.global_position = look.on_ground(1.0, -9.5, 0.1)
	player.velocity = Vector3.ZERO
	player.face(PI)
	_set_radio(false)
	hud.playing = true
	player.free = true
	Game.fade(0.0, 1.2)
	hud.tell("Somebody pulled you home. Try it with the radio off.", 6.0)

func _set_radio(on: bool) -> void:
	radio_on = on
	hud.touch.buttons.radio[0] = "RADIO ON" if on else "RADIO OFF"
	Sfx.ui("click_on" if on else "click", -8.0)
	if not on:
		silence()
	_chat_t = 9.0

# ---- what's lying about -----------------------------------------------------------------------------------------------

func _twinkle(on: Node3D, h: float, c := Color(1.0, 0.92, 0.72)) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.5
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/glint.gdshader")
	s.set_shader_parameter("tint", c)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 70.0
	add_child(m)
	m.global_position = on.global_position + Vector3.UP * h
	return m

func _lay_out() -> void:
	for t: Dictionary in stuff.things:
		if t.id in sv.bag:
			continue
		var n: Node3D
		if String(t.model).ends_with(":bits"):
			n = look.bit(String(t.model).trim_suffix(":bits"), t.x, t.z, randf() * 6.0, t.size, false)
		elif t.id == "uke":
			n = look.rest(Props.put(look, t.model, Vector3(t.x, 0, t.z), 1.2, t.size, 80.0), 0.02)
		else:
			n = look.rest(Props.put(look, t.model, Vector3(t.x, 0, t.z), float(hash(t.id) % 628) * 0.01, t.size, 80.0), 0.02)
		var g := _twinkle(n, 0.0)
		g.global_position = Props.top(n) + Vector3.UP * 0.025
		_things[t.id] = {"node": n, "glint": g, "thing": Thing.put(self, Props.center(n), "Pick up: %s" % t.name, _take.bind(t), 2.8)}
	for i in (stuff.leaves as Array).size():
		if i in (sv.leaves as Array).map(func(q): return int(q)):
			continue
		var p: Array = stuff.leaves[i]
		var n := _leaf(p[0], p[1])
		_things["leaf%d" % i] = {"node": n, "glint": _twinkle(n, 0.16, Color(0.75, 1.0, 0.55)), "thing": Thing.put(self, n.global_position + Vector3.UP * 0.1, "Pick up the leaf", _take_leaf.bind(i), 2.6)}
	for i in (stuff.crates as Array).size():
		var c: Array = stuff.crates[i]
		var opened: bool = i in (sv.crates as Array).map(func(q): return int(q))
		var n := look.bit("crate", c[0], c[1], float(i) * 1.7, 1.0, true, -0.02, true)
		var l := MeshInstance3D.new()
		l.mesh = look.bits.crate_lid
		l.material_override = n.material_override
		n.add_child(l)
		l.position = Vector3(0, 0.325, -0.21)
		if opened:
			l.rotation.x = -1.9
			continue
		_things["crate%d" % i] = {"node": n, "lid": l, "thing": Thing.put(self, n.global_position + Vector3.UP * 0.4, "Open the crate", _open.bind(i), 2.8)}
	for f: Array in stuff.flags:
		var p := look.arch_top if f[0] == "arch" else look.on_ground(f[1], f[2])
		if f[0] == "arch":
			p = _drop(p + Vector3.UP * 5.0)
		look.flag(f[0], p, f[0] in sv.flags)
		if not f[0] in sv.flags:
			_things["flag_" + f[0]] = {"node": look.flags[f[0]].pole, "thing": Thing.put(self, p + Vector3.UP * 1.1, "Put the flag up", _raise.bind(f), 3.0)}
	for i in (stuff.signs as Array).size():
		_sign(i)
	for i in (stuff.rounds as Array).size():
		var p: Array = stuff.rounds[i]
		var n := look.bit("rounder", p[0], p[1], float(i), 0.9 + 0.06 * float(i % 4), false, -0.01)
		_things["round%d" % i] = {"node": n, "thing": Thing.put(self, n.global_position + Vector3.UP * 0.15, "Show Reg this rock", _show_rock.bind(i), 2.6)}
	for i in (stuff.hides as Array).size():
		var p: Array = stuff.hides[i]
		var up: bool = i in (sv.hides as Array).map(func(q): return int(q))
		var n := look.bit("shelter" if up else "shelter_pack", p[1], p[2], 0.6 + i, 1.0, up, -0.02, true)
		if not up:
			_things["hide%d" % i] = {"node": n, "glint": _twinkle(n, 0.5), "thing": Thing.put(self, n.global_position + Vector3.UP * 0.3, "Put up the shelter", _shelter.bind(i), 2.8)}
	# the ones nobody mentioned
	var pt := look.at("pit")
	Thing.put(self, look.on_ground(pt.x + 19.0, pt.y + 6.0, 1.2), "Shout down the hole", _shout, 4.0)
	Thing.put(self, look.door.to_global(Vector3(0.36, 1.0, -0.1)), "Open the door", _door, 2.4)
	var pl := look.at("pool")
	Thing.put(self, look.on_ground(pl.x, pl.y, 0.4), "Sit in the pool", _paddle, 2.6)
	var g := look.rest(Props.put(look, "gnome", Vector3(170.4, 0, 71.6), 2.4, 1.0, 120.0), 0.02)
	Thing.put(self, g.global_position + Vector3.UP * 0.4, "Look at the gnome", _gnome, 2.8)
	var s := (load("res://models/sapling.glb") as PackedScene).instantiate() as Node3D
	look.add_child(s)
	s.position = look.on_ground(-172.0, -209.0, 0.0)
	s.scale = Vector3.ONE * 0.8
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		if m.material_override == null and m.mesh and m.mesh.surface_get_material(0) == null:
			m.material_override = MarsLook.hull_material(1.4, 0.1)
	Thing.put(self, s.position + Vector3.UP * 0.3, "Look closer", _growing, 2.8)
	var surface := Props.lid(look.set_down("crate", -1.2, -5.4, 0.8, 0.55, 0.008))
	camp_lamp = Props.place_base(Props.put(surface, "cage_light", Vector3.ZERO, -0.8), Vector3.ZERO)
	look.fire.global_position = Props.center(camp_lamp)
	time_switch = Thing.put(self, look.fire.global_position, "Wait until night", _sit_up, 2.7)

func _leaf(x: float, z: float) -> Node3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.30, 0.30)
	q.orientation = PlaneMesh.FACE_Y
	m.mesh = q
	var s := StandardMaterial3D.new()
	s.albedo_texture = load("res://textures/leaf_oak.png") if not ResourceLoader.exists("res://textures/leaf_gum.png") else load("res://textures/leaf_gum.png")
	s.albedo_color = Color(0.85, 1.0, 0.75)
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	s.alpha_scissor_threshold = 0.4
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.roughness = 0.7
	m.material_override = s
	look.add_child(m)
	m.position = look.on_ground(x, z, 0.03)
	m.basis = Basis(Quaternion(Vector3.UP, look.normal(x, z))) * Basis(Vector3.UP, x * 3.1)
	m.visibility_range_end = 60.0
	return m

func _sign(i: int) -> void:
	var s: Array = stuff.signs[i]
	var n := look.bit("sign", s[0], s[1], s[2], 1.0)
	for q: Array in [[s[3], 0.10, 58, 0.80], [s[4], -0.12, 30, 0.82]]:
		var l := Label3D.new()
		l.text = q[0]
		l.font = Game.font("bold")
		l.font_size = 64
		l.outline_size = 0
		l.pixel_size = float(q[2]) / 64.0 * 0.0022
		l.modulate = Color("1c1a18")
		l.double_sided = false
		l.width = 1400.0 * (30.0 / float(q[2]))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD if q[2] == 30 else TextServer.AUTOWRAP_OFF
		if q[2] != 30:
			Fit.label(l, q[3])
		n.add_child(l)
		l.position = Vector3(0, 1.20 + q[1], 0.047)
	_things["sign%d" % i] = {"node": n, "thing": Thing.put(self, n.global_position + Vector3.UP * 1.2, "Read the sign", _read.bind(i), 3.2)}

func _gone(k: String) -> void:
	if not _things.has(k):
		return
	var q: Dictionary = _things[k]
	(q.thing as Thing).on = false
	(q.thing as Thing).queue_free()
	if q.has("glint"):
		(q.glint as Node3D).queue_free()
	_things.erase(k)

func _pocket(n: Node3D) -> void:
	Sfx.ui("pocket", -6.0, randf_range(0.95, 1.1))
	Controls.buzz(18, 0.4)
	var tw := create_tween()
	tw.tween_property(n, "global_position", player.eye() - Vector3.UP * 0.5, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(n, "scale", n.scale * 0.2, 0.22)
	tw.tween_callback(n.queue_free)

func _take(t: Dictionary) -> void:
	if t.id in sv.bag or not _things.has(t.id):
		return
	_pocket(_things[t.id].node)
	_gone(t.id)
	sv.bag.append(t.id)
	Game.save()
	hud.tell("%s: %s" % [String(t.by).capitalize(), t.note], clampf(2.5 + String(t.note).length() * 0.05, 4.0, 8.0))
	if (sv.bag as Array).size() >= 30:
		Patches.give("rat")

func _take_leaf(i: int) -> void:
	var k := "leaf%d" % i
	if not _things.has(k):
		return
	_pocket(_things[k].node)
	_gone(k)
	sv.leaves.append(i)
	Game.save()
	var n := (sv.leaves as Array).size()
	hud.tell("Leaves: %d of 20" % mini(n, 20), 2.5)
	if n == 20:
		chat([DONE.buttons])
		sv.done.append("leaves")
		Patches.give("leaves")

func _open(i: int) -> void:
	var k := "crate%d" % i
	if not _things.has(k):
		return
	var l: Node3D = _things[k].lid
	create_tween().tween_property(l, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.at("crate", l.global_position, -2.0)
	(_things[k].thing as Thing).queue_free()
	_things.erase(k)
	sv.crates.append(i)
	var p: String = stuff.crates[i][2]
	sv.parts[p] = int(sv.parts.get(p, 0)) + 1
	Game.save()
	hud.tell("%s. There's a use for that, in the kit." % {"cell": "A cell", "valve": "A valve", "coil": "Some wire", "tape_part": "Tape"}[p], 4.0)

func _raise(f: Array) -> void:
	if f[0] in sv.flags:
		return
	look.raise(f[0])
	(_things["flag_" + f[0]].thing as Thing).queue_free()
	_things.erase("flag_" + f[0])
	Sfx.at("flag", look.flags[f[0]].pole.global_position + Vector3.UP * 1.8, 0.0)
	sv.flags.append(f[0])
	_reveal(f[1], f[2], 112.0)
	Game.save()
	hud.tell("%s. That's %d of 6. Kepler's drawn it in." % [f[3], (sv.flags as Array).size()], 4.5)
	if (sv.flags as Array).size() >= 6 and not "flags" in sv.done:
		sv.done.append("flags")
		chat([DONE.ares])
		Patches.give("flags")
	elif once("up there") and who != "kepler":
		chat(["bb10"])

func _read(i: int) -> void:
	if not i in (sv.signs as Array).map(func(q): return int(q)):
		sv.signs.append(i)
		Game.save()
		Sfx.ui("tick", -4.0)
	hud.tell("%s. %s" % [stuff.signs[i][3].capitalize(), stuff.signs[i][4].capitalize()], 5.0)
	if (sv.signs as Array).size() >= 6 and not "signs" in sv.done:
		sv.done.append("signs")
		chat([DONE.zebra])
		Patches.give("signs")

func _show_rock(i: int) -> void:
	if "rock" in sv.done:
		hud.tell("It's a rock.", 2.0)
		return
	if i == (stuff.rounds as Array).size() - 1:
		sv.done.append("rock")
		Game.save()
		chat([DONE.reg])
		Patches.give("rock")
	else:
		chat([["ba75", "ba76", "ba77"][i % 3]])
		if _things.has("round%d" % i):
			(_things["round%d" % i].thing as Thing).label = "Not that one"

func _shelter(i: int) -> void:
	var k := "hide%d" % i
	if not _things.has(k):
		return
	var n: Node3D = _things[k].node
	var at := n.global_position
	_gone(k)
	n.queue_free()
	var p: Array = stuff.hides[i]
	var s := look.bit("shelter", p[1], p[2], 0.6 + i, 1.0, true, -0.02, true)
	s.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(s, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Sfx.at("chute_pop", at, 0.0)
	Controls.buzz(60, 0.7)
	look.puff(at, 1.0)
	sv.hides.append(i)
	Game.save()
	if (sv.hides as Array).size() >= 3 and not "hide" in sv.done:
		sv.done.append("hide")
		chat([DONE.nibs])
		Patches.give("hide")

func _shout() -> void:
	Sfx.ui("big_voice" if ResourceLoader.exists("res://audio/big_voice.ogg") else "breath_big", -3.0)
	await wait(2.6)
	var pt := look.at("pit")
	Sfx.at("hello_back", look.on_ground(pt.x, pt.y, -2.0), 4.0, 0.92, 14.0)
	await wait(1.6)
	Patches.give("pit")

func _door() -> void:
	if _door_t > 0.0:
		return
	_door_t = 6.0
	var l: Node3D = look.door.get_node("Leaf")
	Sfx.at("knock", l.global_position, 0.0, 0.9)
	await wait(1.1)
	Sfx.at("creak" if ResourceLoader.exists("res://audio/creak.ogg") else "door", l.global_position, -2.0)
	create_tween().tween_property(l, "rotation:y", 1.7, 1.4).set_trans(Tween.TRANS_SINE)
	await wait(1.6)
	if who != "kepler":
		await say("ba94")
	Patches.give("door")
	if _told():                                    # and once it's shut again
		await wait(3.0)
		create_tween().tween_property(l, "rotation:y", 0.0, 0.18)
		await wait(0.2)
		Sfx.at("slam" if ResourceLoader.exists("res://audio/slam.ogg") else "land_metal", l.global_position, 2.0)
		player.shake = 0.7
		await wait(2.2)
		for i in 3:
			Sfx.at("knock", l.global_position, 2.0, 0.8)
			await wait(0.55)
		if who != "reg":
			await say("ba95")

func _paddle() -> void:
	player.free = false
	create_tween().tween_property(player, "duck", 0.55 * float(player.who.eye) / 1.7, 0.8)
	hud.tell("No lifeguard on duty.", 4.0)
	await wait(4.5)
	Patches.give("paddle")
	create_tween().tween_property(player, "duck", 0.0, 0.8)
	player.free = true

func _gnome() -> void:
	if who == "ares":
		hud.tell("You know that gnome.", 4.0)
	else:
		await say("ba96")
	Patches.give("gnome")
	Gnome.seen("basin")

func _growing() -> void:
	if who != "buttons":
		await say("ba99")
	else:
		hud.tell("There's one growing.", 4.0)
	Patches.give("leaf")

func _sit_up() -> void:
	if _waiting:
		return
	player.free = false
	await _dark(not night)
	player.free = true

## You can hear things you haven't found yet, if you're the right sort of person.
func ability() -> void:
	if _ping_t > 0.0 or not hud.playing:
		return
	_ping_t = 6.0
	var reach := 70.0 + 45.0 * float(sv.fits.get("ears", 0))
	var best := ""
	var bd := reach
	for k: String in _things:
		if k.begins_with("crew_") or k.begins_with("sign") or k.begins_with("round") or (k.begins_with("leaf") and who != "buttons") or (who == "buttons" and not k.begins_with("leaf")):
			continue
		var d: float = (_things[k].node as Node3D).global_position.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = k
	Sfx.ui("ping", -8.0)
	if best == "":
		hud.tell("Nothing near here you haven't found.", 3.5)
		return
	if once("ping_" + who) or randf() < 0.25:
		chat([FIND[who][1]])
	hud.point_at = _things[best].node
	hud.point_t = 9.0

func refit() -> void:
	player.pack = true
	player.tank = 1.0 + 0.45 * float(sv.fits.get("tank", 0))
	if _lamp == null:
		_lamp = SpotLight3D.new()
		_lamp.light_color = Color(1.0, 0.93, 0.80)
		_lamp.spot_angle = 34.0
		_lamp.shadow_enabled = false
		player.cam.add_child(_lamp)
		_lamp.position = Vector3(0.12, 0.10, 0.0)
		_lamp.visible = night
	var k := float(sv.fits.get("lamp", 0))
	_lamp.light_energy = 3.0 + 1.6 * k
	_lamp.spot_range = 24.0 + 13.0 * k

# ---- up, and down -----------------------------------------------------------------------------------------------------

## What comes out of a fire extinguisher.
func _spray() -> void:
	_puffs = GPUParticles3D.new()
	_puffs.amount = 40
	_puffs.lifetime = 0.9
	_puffs.local_coords = false
	_puffs.visibility_aabb = AABB(Vector3(-6, -10, -6), Vector3(12, 14, 12))
	var p := ParticleProcessMaterial.new()
	p.direction = Vector3(0, -1, 0)
	p.spread = 13.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0, -0.6, 0)
	p.damping_min = 3.0
	p.damping_max = 5.0
	p.scale_min = 0.5
	p.scale_max = 1.2
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.16, 0.02, 0.04)
	var c := CurveTexture.new()
	var cu := Curve.new()
	cu.add_point(Vector2(0, 0.25))
	cu.add_point(Vector2(1, 1.0))
	c.curve = cu
	p.scale_curve = c
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 0.96, 0.9, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	p.color_ramp = gt
	_puffs.process_material = p
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.7
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://textures/soft.png")
	q.material = m
	_puffs.draw_pass_1 = q
	_puffs.emitting = false
	player.add_child(_puffs)
	_puffs.position = Vector3(0, 0.35 * float(player.who.eye) / 1.7, 0.30)

func _landed(v: float) -> void:
	if _far > 24.0:
		Patches.give("fall")
		if once("fell") and who != "reg":
			chat(["bb06"])
	_far = 0.0
	if v > 7.0:
		look.puff(player.global_position, 1.4)
		if v > 9.5 and once("hard") and who != "nibs":
			chat(["bb04"])

func _ran_dry(high: float) -> void:
	if high > 14.0:
		Patches.give("falls")
		if once("dry") and who != "zebra":
			chat(["bb05"])

func _drop(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p, p - Vector3.UP * 40.0, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.position if h else p

func _reveal(x: float, z: float, r: float) -> void:
	for q: Array in sv.seen:
		if absf(float(q[0]) - x) < 1.0 and absf(float(q[1]) - z) < 1.0:
			q[2] = maxf(q[2], r)
			return
	if (sv.seen as Array).size() < 24:
		sv.seen.append([x, z, r])

# ---- every frame ------------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if hud.playing and Controls.tapped("radio"):
		if hud.choices.is_empty():
			_set_radio(not radio_on)
		else:
			hud.choices = []
			hud.choice_rects = []
	if hud.playing and Controls.tapped("kit") and kit == null and not get_tree().paused:
		open_kit()
	super(dt)
	if over or player == null:
		return
	for h in hosts:
		h.position.y = look.height(h.position.x, h.position.z)
	_puffs.emitting = player.thrust > 0.15
	hud.ring = -1.0
	hud.fuel = player.fuel if (player.fuel < 0.999 or not player.is_on_floor()) else -1.0
	hud.touch.buttons.jump[0] = "PUSH" if not player.is_on_floor() and player.fuel > 0.0 and not player._dry else "JUMP"
	if player.is_on_floor():
		if once("flew") if player.thrust > 0.0 else false:
			pass
	elif player.thrust > 0.5 and player.above > 3.0:
		Patches.give("flies")
	if not player.is_on_floor():
		_far = maxf(_far, player.above)
	_door_t -= dt
	_ping_t -= dt
	_seen_t -= dt
	if _seen_t < 0.0:
		_seen_t = 0.7
		_look_about()
	_views(dt)
	_bags(dt)
	_nights(dt)
	_talkers_(dt)

## Where you've been gets drawn in.
func _look_about() -> void:
	var p := player.global_position
	for k: String in PLACES:
		var c := look.at(k)
		if Vector2(p.x, p.z).distance_to(c) < float(PLACES[k]) * 0.55:
			_reveal(c.x, c.y, PLACES[k])
	if _gary_u < 2.0:
		_gary_u += 0.0016
		_put_gary()
	# somewhere particular
	var d := look.at("diamond")
	if Vector2(p.x, p.z).distance_to(d) < 16.0 and once("diamond"):
		chat(["ba97", "ba98"] if who != "ares" else ["ba98"])

func _views(dt: float) -> void:
	hud.lovely = []
	if not sv.get("nice_on", false) or "nice" in sv.done:
		return
	var f := -player.cam.global_basis.z
	for q: Array in stuff.nice:
		var got: bool = q[0] in sv.nice
		var to := Vector3(q[1], look.height(q[1], q[3]) + float(q[2]) * 0.6 + 2.0, q[3])
		var d := to - player.cam.global_position
		if d.length() > float(q[4]):
			continue
		var k := float(_said.get("v_" + String(q[0]), 0.0))
		if not got:
			k = clampf(k + (dt / 1.6 if f.dot(d.normalized()) > 0.975 else -dt), 0.0, 1.0)
			_said["v_" + String(q[0])] = k
			if k >= 1.0:
				sv.nice.append(q[0])
				Game.save()
				Sfx.ui("ping", -10.0, 1.3)
				hud.tell("That's %d of five lovely things." % (sv.nice as Array).size(), 3.0)
				if (sv.nice as Array).size() >= 5:
					sv.done.append("nice")
					chat([DONE.kepler])
					Patches.give("nice")
		hud.lovely.append([to, got, k])

## First, second, third, home.
func _bags(_dt: float) -> void:
	var d := look.at("diamond")
	var p := Vector2(player.global_position.x, player.global_position.z)
	var b := [d + Vector2(19.4, -7.4), d + Vector2(0, -26.8), d + Vector2(-19.4, -7.4), d + Vector2(0, 12)]
	for i in 4:
		if p.distance_to(b[i]) < 0.9:
			if i == _bases:
				_bases += 1
				if i < 3:
					Sfx.ui("tick", -4.0, 1.0 + 0.15 * i)
				elif _bases == 4:
					_bases = 0
					Sfx.ui("crowd" if ResourceLoader.exists("res://audio/crowd.ogg") else "ping", -6.0)
					Patches.give("homer")
			elif i == 3 and _bases < 3:
				_bases = 0

func _nights(dt: float) -> void:
	if not night or hosts.is_empty():
		return
	var h: Host = hosts[0]
	var d := h.global_position.distance_to(player.global_position)
	if radio_on and d < 26.0:
		_night_t += dt
		if _night_t > 45.0:
			Patches.give("night")
	if d > 95.0 and not h.walking:                     # it's never very far away, and you never see it get there
		var f := player.cam.global_basis.z
		var a := atan2(f.z, f.x) + randf_range(-0.9, 0.9)
		h.position = look.on_ground(clampf(player.global_position.x + cos(a) * 48.0, -200, 200), clampf(player.global_position.z + sin(a) * 48.0, -280, 130))

func _talkers_(dt: float) -> void:
	if not radio_on or not quiet() or Radio.busy() or not hud.choices.is_empty() or not hud.playing:
		return
	_chat_t -= dt
	if _chat_t > 0.0:
		return
	_chat_t = randf_range(22.0, 40.0)
	if _chats.is_empty():
		_chats = CHAT.duplicate()
		_chats.shuffle()
	if night and randf() < 0.4 and once("dark" + str(randi() % 2)):
		chat([["ba68"], ["ba69"]].pick_random())
		return
	chat(_chats.pop_front())

func goal() -> Variant:
	return super()

func unhurried() -> bool:
	return true

func open_kit() -> void:
	kit = Kit.new()
	kit.level = self
	hud.add_child(kit)
	get_tree().paused = true
	Controls.release_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.ui("paper", -8.0)
	kit.closed.connect(func():
		get_tree().paused = false
		kit.queue_free()
		kit = null
		if not Controls.on_phone():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)

func hint() -> void:
	hud.tell("Open the KIT for the map and the jobs. %s finds things." % FIND[who][0].capitalize(), 6.0)
