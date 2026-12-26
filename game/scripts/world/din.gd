class_name Din
extends Node
## Everybody in the cabin's finally stopped talking. So now you can hear everything else. There's a kettle, and four alarm clocks, and a drip,
## and Buttons's stomach, and Ares, who hums. Every one of them can be stopped. None of them stays stopped, to begin with.

const DAY := [["kettle"], ["bell"], ["drip", "clock2"], ["kettle", "clock3", "drip"], ["ares", "tummy"], ["kettle", "drip", "clock4", "ares", "tummy"]]
const LINES := {"0kettle": "nn01", "1bell": "nn02", "2drip": "nn03", "3clock3": "nn06", "4ares": "nn05", "4tummy": "nn04", "5clock4": "nn07"}

var level: Level
var den: Den
var src := {}
var near := 0.0                            # how close it's got
var round_ := -1
var done := false
var loud := 0.0
var _sand: Node
var _bucket: Node3D
var _drips := 0                            # what's been done about it: nothing, a bucket, a bucket with a leaf in it
var _host: Host

func setup(l: Level) -> void:
	level = l
	den = l.den
	_add("kettle", Vector3(-1.46, 0.382, -0.14), "Take the kettle off", 0.0, "kettle", -9.0)
	_add("bell", Vector3(-1.48, 0.80, 1.44), "Stop the clock", 1.02, "clock_ring", -8.0)
	_add("clock2", Vector3(-0.62, 0.012, 2.05), "Stop the clock", 1.02, "clock_ring", -8.0)
	_add("clock3", Vector3(1.16, 0.002, 2.06), "Stop the clock", 1.02, "clock_ring", -8.0)
	_add("clock4", Vector3(-0.35, 0.752, -1.93), "Stop the clock", 1.02, "clock_ring", -8.0)
	_add("drip", Vector3(1.34, 0.06, 0.92), "Put a bucket under it", 1.35, "drip", -6.0)
	_add("tummy", Vector3(-1.02, 0.12, 1.92), "Eat a leaf", 4.2, "tummy", -7.0)
	_add("ares", Vector3(0.95, 0.95, -0.55), "Pat Ares", 7.7, "humming", -8.0)
	_prop("kettle", "kettle", 0.6, 0.9)
	for q: Array in [["clock2", 0.9], ["clock3", -1.9], ["clock4", 0.2]]:
		_prop(q[0], "alarm", q[1], 1.0)
	_host = level._of("b")
	if not Game.testing:
		_sand = Sfx.loop("sandwalk", self, -60.0, "World")

func _add(id: String, at: Vector3, words: String, every: float, sound: String, db: float) -> void:
	var t: Thing = level._thing(at + Vector3(0, 0.1, 0), words, _stop.bind(id), 1.9)
	level.things["din_" + id] = t
	src[id] = {"at": at, "thing": t, "every": every, "sound": sound, "db": db, "on": false, "t": 0.0, "node": null, "loop": null}

func _prop(id: String, n: String, yaw: float, size: float) -> void:
	var p := Props.put(den, n, src[id].at, yaw, size)
	level._layer(p, 2)
	src[id].node = p

func ringing() -> int:
	return src.values().filter(func(s): return s.on).size()

func _start(id: String) -> void:
	var s: Dictionary = src[id]
	if s.on:
		return
	s.on = true
	s.t = 0.0
	(s.thing as Thing).on = true
	if id == "ares":
		level.crew.ares.gaze = null
	if id == "kettle":
		Sfx.at("kettle_start", den.to_global(s.at), float(s.db), 1.0, 6.0)
		await level.wait(2.3)
		if s.on and not Game.testing:
			var h := Node3D.new()
			den.add_child(h)
			h.position = s.at
			s.loop = h
			Sfx.loop("kettle", h, float(s.db), "Room", 6.0)

func _stop(id: String) -> void:
	var s: Dictionary = src[id]
	if not s.on:
		return
	level._used = 0.7
	if id == "drip" and _drips == 0:                # a bucket. That's worse
		_drips = 1
		_bucket = Props.put(den, "bucket", s.at + Vector3(0, -0.058, 0), 0.4, 0.62)
		level._layer(_bucket, 2)
		s.sound = "land_metal"
		s.db = -5.0
		s.thing.label = "Put a leaf in the bucket"
		Sfx.at("land_metal", den.to_global(s.at), -4.0, 1.3)
		Controls.buzz(40, 0.6)
		return
	s.on = false
	(s.thing as Thing).on = false
	if is_instance_valid(s.loop):
		s.loop.queue_free()
		s.loop = null
	match id:
		"kettle":
			Sfx.at("suit_move", den.to_global(s.at), -10.0)
			if round_ == 3:
				level.say("nn09")
		"drip":
			if _drips == 1:
				_drips = 2
				Sfx.at("leaves_1", den.to_global(s.at), -10.0)
			s.sound = "drip"
			s.db = -12.0
			s.thing.label = "Another leaf"
		"tummy": Sfx.ui("leaves_1", -8.0, 1.2)
		"ares":
			Sfx.at("cloth_1", den.to_global(s.at), -8.0)
			level.crew.ares.gaze = level.player.cam
			# he had no idea
			level._pose("ares", "l", Vector3(-0.55, -0.2, -0.8), Vector3(0.35, 0.9, -0.2), 1.0, 3.0)
			get_tree().create_timer(2.4, false).timeout.connect(func():
				if is_instance_valid(level) and level.crew.has("ares"):
					level._pose("ares", "l", Vector3(-0.55, -0.2, -0.8), Vector3(0.35, 0.9, -0.2), 0.0, 1.5))
		_: Sfx.at("click", den.to_global(s.at), -4.0)
	Controls.buzz(16, 0.4)

## All of it, in order, and then all of it.
func run() -> void:
	for r in DAY.size():
		round_ = r
		for id: String in DAY[r]:
			_start(id)
			var k := "%d%s" % [r, id]
			if LINES.has(k):
				await level.wait(1.0)
				await level.say(LINES[k])
			else:
				await level.wait(1.6)
			if level.over:
				return
		if r == 0:
			level.hud.tell("Find what's making that noise, and stop it.", 5.0)
		while ringing() > 0:
			await get_tree().process_frame
			if level.over:
				return
		await level.wait([2.6, 2.0, 1.6, 2.4, 2.2, 4.4][r])
	# that ought to be everything
	var out := den.to_global(Vector3(-2.9, 0.9, -0.2))
	level._everyone_looks(den.to_global(Vector3(-2.4, 1.2, -0.2)))
	for i in 3:
		Sfx.at("drip", out, 0.0, 0.82, 9.0)
		Controls.buzz(14, 0.4)
		await level.wait(1.35)
	await level.say("nn08")
	await level.wait(0.8)
	Sfx.at("kettle_start", out, -6.0, 0.62, 9.0)            # it's trying
	await level.wait(3.4)
	if level.over:
		return
	done = true
	Patches.give("kettle")
	level._everyone_looks(null)

func _process(dt: float) -> void:
	if done or level == null or level.over or round_ < 0:
		if _sand:
			_sand.volume_db = move_toward(_sand.volume_db, -60.0, dt * 40.0)
		return
	var n := ringing()
	loud = 0.0
	for id: String in src:
		var s: Dictionary = src[id]
		if not s.on:
			continue
		s.t += dt
		loud = maxf(loud, 0.45 + 0.4 * absf(sin(s.t * 21.0)))
		if float(s.every) > 0.0 and s.t >= float(s.every) or (s.every > 0.0 and s.t == dt):
			if s.t > dt:
				s.t = 0.0
			Sfx.at(s.sound, den.to_global(s.at), float(s.db), randf_range(0.97, 1.03), 5.0) if id != "tummy" else Sfx.ui("tummy", -7.0, randf_range(0.9, 1.1))
		if s.node and String(s.sound) == "clock_ring":
			(s.node as Node3D).rotation.z = 0.07 * sin(s.t * 90.0) if s.t < 0.62 else 0.0
		elif id == "bell":
			den.bell.rotation.z = 0.07 * sin(s.t * 90.0) if s.t < 0.62 else 0.0
	near = clampf(near + (n * dt / [150.0, 62.0, 40.0][int(Game.settings.difficulty)] if n > 0 else -dt / 26.0), 0.0, 0.92 if int(Game.settings.difficulty) == 0 else 1.0)
	if _host and is_instance_valid(_host):
		var from := Vector2(12.5, 3.4)
		var to := Vector2(3.2, 1.05)
		var p := from.lerp(to, smoothstep(0.0, 0.9, near))
		_host.position = level.look.on_ground(p.x, p.y)
		_host.rotation.y = PI * 0.5
		if n > 0:
			(_host.body as HostBody).walk(0.6)
		else:
			(_host.body as HostBody).freeze()
	if _sand:
		_sand.volume_db = move_toward(_sand.volume_db, lerpf(-30.0, -8.0, near) if n > 0 else -60.0, dt * 60.0)
	if near > 0.55 and level.once("din_near"):
		level.hud.tell("Something's coming to see what that is.", 4.0)
		level._everyone_looks(den.to_global(Vector3(2.4, 1.3, 0.6)))
	if near >= 1.0:
		near = 0.7
		level.caught(_host)
