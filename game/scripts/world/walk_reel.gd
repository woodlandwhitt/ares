extends "res://scripts/world/reel.gd"
## The openings and closings of Chapters 9 to 13: a few of them, somewhere to stand, and a list of shots.
const SUIT := "    /    PRIVATE SUIT LOOP"
# how high up they keep their eyes
const EYE := {"ares": 1.57, "zebra": 1.52, "kepler": 3.25, "buttons": 0.93, "reg": 1.22, "nibs": 0.60, "gary": 1.09}
var level: Level
var section := ""
var cast := {}
var also := {}                            # shot -> what else happens when it starts
var push := {}                            # shot -> [node, metres a second along its own front]
var ground := Callable()                  # what's underfoot at x, z: flat, unless the level says otherwise
var visitor: HostBody

func _ready() -> void:
	channel = "Suit"
	call("_" + section)
	if section != "":
		batch(self)
	roll()

func floor_at(x: float, z: float) -> Vector3:
	return ground.call(x, z) if ground.is_valid() else Vector3(x, 0, z)

func stand(id: String, x: float, z: float, facing: Vector3, a := "Idle") -> CrewBody:
	var b := CrewBody.make(id)
	add_child(b)
	b.position = floor_at(x, z)
	b.rotation.y = atan2(-(facing.x - x), -(facing.z - z))
	b.play(a, randf_range(0.7, 0.9))
	cast[id] = b
	return b

func eye(id: String) -> Vector3:
	return (cast[id] as CrewBody).position + Vector3.UP * float(EYE[id])

## In front of a face, `side` round from it, closing in a little.
func near(id: String, side: float, metres: float, fov: float, secs: float, what := "", insert := "", up := 0.02) -> void:
	var b: CrewBody = cast[id]
	var f := Vector3(-sin(b.rotation.y + side), 0, -cos(b.rotation.y + side))
	var at := eye(id)
	if id == "kepler":
		at += Vector3(-sin(b.rotation.y), 0, -cos(b.rotation.y)) * 0.30
	shots.append([at + f * metres + Vector3.UP * up, at + f * metres * 0.90 + Vector3.UP * up * 0.8, at, fov, secs, what, insert])

func shoot(from: Vector3, to_: Vector3, at: Vector3, fov: float, secs: float, what := "", insert := "") -> void:
	shots.append([from, to_, at, fov, secs, what, insert])

func then(f: Callable) -> void:
	also[shots.size() - 1] = f

func cut() -> void:
	if also.has(shot):
		(also[shot] as Callable).call()
	if line == "":
		return
	var who_ := String(Voice.lines[line].who)
	for id: String in cast:
		var b: CrewBody = cast[id]
		if id == who_:
			b.say(line)
			if b.anim.current_animation in ["Idle", "Idle_FoldArms"]:
				b.play("Idle_Talking", 0.84)
			if b.gaze == null:
				b.gaze = _whom(id)
		else:
			if b.anim.current_animation == "Idle_Talking":
				b.play("Idle", 0.8)
			if cast.has(who_):
				b.gaze = eye(who_)

func _whom(id: String) -> Variant:
	for other: String in cast:
		if other != id:
			return eye(other)
	return null

func _process(dt: float) -> void:
	super(dt)
	if level and not done:                    # the chapter's holding its breath. These two still work
		level._play_on(dt)
		if Controls.tapped("pause"):
			level.pause_now()
	if push.has(shot) and not done:
		var p: Array = push[shot]
		if is_instance_valid(p[0]):
			(p[0] as Node3D).position += (p[1] as Vector3) * dt

# ---- Chapter 9: seven of them, round a camp with eight sets of tracks in it --------------------------------------------

const CAMP := Vector3(5, 0, -20)
const AWAY := Vector3(0.7071, 0, -0.7071)        # the way to the eighth stop
const ACROSS := Vector3(0.7071, 0, 0.7071)
const RING := {"ares": [0.2, 0.0], "zebra": [0.5, -1.25], "buttons": [1.1, 1.15], "nibs": [1.6, -0.45], "reg": [-0.2, 2.2], "kepler": [-1.1, -2.1], "gary": [0.5, 3.5]}

func _camp(d: float, r: float, h := 0.0) -> Vector3:
	var p := CAMP + AWAY * d + ACROSS * r
	return floor_at(p.x, p.z) + Vector3.UP * h

func _muster(at: Vector3) -> void:
	for id: String in RING:
		var p := CAMP + AWAY * float(RING[id][0]) + ACROSS * float(RING[id][1])
		stand(id, p.x, p.z, at)
	(cast.reg as CrewBody).play("Idle_FoldArms", 0.8)

func _wake() -> void:
	header = "DAY ONE AFTER" + SUIT
	var stop := _camp(4.3, 0)
	_muster(stop)
	shoot(_camp(-9.5, -1.5, 5.4), _camp(-8.6, -1.0, 4.7), _camp(2, 0, 0.9), 46, 3.6, "", "[ An alarm clock, somewhere in the dust ]")
	then(func(): cue("clock_ring", -14, 0.9))
	near("gary", -0.40, 1.5, 32, 2.4, "wk01")
	near("zebra", -0.45, 1.7, 31, 3.4, "wk02")
	near("buttons", 0.3, 1.3, 32, 1.8, "wk03")
	near("nibs", -0.35, 1.25, 33, 1.8, "wk04", "", 0.12)
	shoot(_camp(0.9, 0.7, 0.30), _camp(1.9, 0.6, 0.27), _camp(5.6, 0.0, 0.5), 45, 3.8, "wk05")
	near("ares", 0.28, 1.75, 31, 3.6, "wk06")
	near("gary", -0.25, 1.05, 27, 2.0, "wk07")

func _leave() -> void:
	header = "BREAKFAST" + SUIT
	_muster(_camp(4.3, 0))
	near("zebra", 0.42, 1.7, 31, 3.6, "wk08")
	near("kepler", -0.42, 2.0, 33, 3.0, "wk09", "", -0.25)
	then(func(): (cast.kepler as CrewBody).gaze = _camp(60, -20, 14))
	shoot(_camp(5.2, 0.4, 1.5), _camp(5.0, 0.2, 1.55), _camp(0.2, 0.2, 1.35), 47, 2.8, "wk10")
	near("gary", -0.3, 1.5, 32, 1.8, "wk11")
	near("zebra", 0.2, 1.2, 28, 2.2, "wk12")
	then(func(): (cast.zebra as CrewBody).gaze = eye("gary"))
	near("nibs", 0.35, 1.25, 33, 1.7, "wk13", "", 0.10)
	near("gary", -0.2, 1.15, 28, 1.9, "wk14")
	near("nibs", -0.1, 0.95, 28, 2.4, "wk15", "", 0.05)
	shoot(_camp(-5.0, -3.4, 1.2), _camp(-6.8, -4.4, 2.6), _camp(3, 0, 0.9), 48, 3.0)

# ---- Chapter 10: out of the drive, and down the other end -----------------------------------------------------------------

var truck: Node3D

func _aboard(yaw := 0.0) -> void:
	for who_: String in ["gary", "nibs"]:
		var b := CrewBody.make(who_)
		add_child(b)
		cast[who_] = b
		b.global_transform = truck.global_transform
		var side := -0.29 if who_ == "gary" else 0.52
		b.perch(truck.position + Vector3(side, 0.98 if who_ == "gary" else 1.20, -0.34), yaw, "Driving" if who_ == "gary" else "Sitting_Idle")

## Where a face in the cab is, more or less.
func _cab(id: String) -> Vector3:
	return truck.position + (Vector3(-0.29, 1.86, -0.52) if id == "gary" else Vector3(0.52, 1.72, -0.50))

func _mirrors() -> void:
	header = "THE DRIVE" + SUIT
	_aboard()
	var t := truck.position
	stand("ares", -3.1, t.z - 1.0, t)
	stand("zebra", -3.9, t.z + 0.6, t)
	stand("buttons", -3.0, t.z - 2.3, t)
	(cast.ares as CrewBody).aims["r"] = [Vector3(0.42, 0.1, -0.9), Vector3(0.1, 0.99, -0.12), 1.0]
	shoot(t + Vector3(-7.5, 1.0, -7.8), t + Vector3(-7.0, 1.3, -7.0), t + Vector3(-1.2, 1.2, 0), 43, 3.4, "wk16")
	shoot(_cab("gary") + Vector3(0.12, 0.05, -1.75), _cab("gary") + Vector3(0.10, 0.03, -1.6), _cab("gary"), 34, 2.4, "wk17")
	shoot(_cab("nibs") + Vector3(-0.1, 0.1, -1.55), _cab("nibs") + Vector3(-0.06, 0.06, -1.35), _cab("nibs"), 32, 2.2, "wk18")
	near("zebra", 0.35, 1.7, 31, 2.2, "wk19")
	near("buttons", -0.3, 1.35, 32, 2.0, "wk20")
	shoot(t + Vector3(3.6, 0.5, -6.2), t + Vector3(3.5, 0.45, -6.3), t + Vector3(-0.3, 1.0, -2.0), 52, 2.6, "", "[ An engine starts. Nothing appears to happen ]")
	then(func():
		cue("rumble", -10, 1.2)
		push[shot] = [truck, Vector3(0, 0, -0.42)])

func _lunch() -> void:
	header = "FREIGHT LIFT    /    GOING DOWN"
	_aboard()
	var t := truck.position
	shoot(t + Vector3(0.6, 2.0, -5.4), t + Vector3(0.4, 1.95, -4.7), t + Vector3(0.1, 1.7, -0.5), 37, 3.8, "wk21")
	then(func(): cue("rumble", -9, 0.72))
	shoot(_cab("gary") + Vector3(0.25, 0.04, -1.6), _cab("gary") + Vector3(0.2, 0.02, -1.45), _cab("gary"), 33, 2.0, "wk22")
	shoot(_cab("nibs") + Vector3(-0.2, 0.08, -1.5), _cab("nibs") + Vector3(-0.15, 0.05, -1.35), _cab("nibs"), 32, 1.8, "wk23")
	shoot(_cab("gary") + Vector3(0.22, 0.03, -1.35), _cab("gary") + Vector3(0.16, 0.02, -1.15), _cab("gary"), 30, 2.6, "wk24")
	shoot(t + Vector3(0.3, 1.9, -4.4), t + Vector3(0.3, 2.3, -5.6), t + Vector3(0.1, 1.7, -0.5), 37, 3.2)
	then(func():
		(cast.nibs as CrewBody).gaze = _cab("gary")
		cue("creak", -9, 0.7))

# ---- Chapter 11: a street, and the end of it ------------------------------------------------------------------------------

func _doors() -> void:
	header = "MAIN STREET    /    LEVEL B2"
	stand("nibs", 0.55, 7.3, Vector3(0.3, 0, -20))
	stand("gary", -0.55, 8.0, Vector3(0.2, 0, -20))
	_beam(Vector3(0, 3.4, 9.0), Vector3(0, 0.4, 4.5))
	shoot(Vector3(0.6, 0.7, -9.0), Vector3(0.5, 0.75, -6.5), Vector3(0, 1.3, 8), 24, 4.0, "wk25")
	then(func(): cue("switch", -8, 0.7))
	near("gary", -0.4, 1.5, 32, 2.0, "wk26")
	near("nibs", 0.35, 1.25, 33, 2.8, "wk27", "", 0.12)
	near("gary", 0.25, 1.15, 28, 2.6, "wk28")
	shoot(Vector3(2.4, 1.3, 2.2), Vector3(3.2, 1.35, 1.4), Vector3(11.4, 1.25, 0.2), 38, 3.4, "", "[ Behind the glass, somebody sits up a little straighter ]")
	then(func(): cue("creak", -8, 0.8))

func _beam(at: Vector3, to_: Vector3) -> void:
	var s := SpotLight3D.new()
	add_child(s)
	s.look_at_from_position(at, to_)
	s.light_color = Color("ffe0b4")
	s.light_energy = 7.0
	s.spot_range = 12.0
	s.spot_angle = 42.0
	light(Vector3(at.x * 0.5, 1.8, at.z - 3.2), Color("ffdcb0"), 1.5, 5.0)

var guest: Node3D                         # the one at the counter
var set_piece: Node3D                     # the radio on it

func _whistle() -> void:
	header = "ALL NIGHT DINER" + SUIT
	piece(Vector3(0.95, 0.27, -45.45), Vector3(0.46, 0.54, 0.46), Color("9a302b"), 1)      # somebody's found something to stand on
	solid(Vector3(0.95, 0.27, -45.45), Vector3(0.5, 0.54, 0.5))
	ground = func(x: float, z: float) -> Vector3: return Vector3(x, 0.54, z)
	stand("nibs", 0.95, -45.45, Vector3(0.75, 0, -47))
	(cast.nibs as CrewBody).gaze = Vector3(1.0, 2.6, -48.0)
	light(Vector3(0.9, 1.7, -46.3), Color("ffcf95"), 1.6, 3.4)
	shoot(Vector3(-0.7, 1.45, -47.7), Vector3(-0.4, 1.40, -47.6), Vector3(0.95, 1.12, -45.45), 35, 3.0, "wk29")
	then(func(): cue("bird_call", -14, 0.9))
	shoot(Vector3(-0.4, 1.28, -45.9), Vector3(-0.62, 1.22, -46.1), Vector3(-1.25, 1.02, -46.9), 34, 2.4, "wk30")
	near("nibs", 0.45, 1.05, 32, 1.8, "wk31", "", 0.05)
	shoot(Vector3(1.75, 1.42, -44.1), Vector3(1.62, 1.40, -44.35), Vector3(0.30, 1.22, -46.5), 40, 3.8, "wk32")
	then(func():
		if is_instance_valid(guest):
			create_tween().tween_property(guest, "rotation:y", 0.85, 2.6).set_trans(Tween.TRANS_SINE)
			cue("creak", -7, 0.62))

# ---- Chapter 12: by the service door ---------------------------------------------------------------------------------------

func _rude() -> void:
	header = "ALL NIGHT DINER    /    SERVICE ACCESS"
	stand("reg", 0.75, 5.4, Vector3(-0.8, 0, 5.8))
	stand("gary", -0.75, 5.9, Vector3(0.9, 0, 5.3))
	_beam(Vector3(0.4, 4.4, 8.4), Vector3(0, 0.6, 5.2))
	shoot(Vector3(1.9, 1.5, 1.6), Vector3(1.6, 1.5, 2.1), Vector3(-0.1, 1.2, 5.7), 40, 2.8, "wk33")
	near("reg", 0.42, 1.55, 31, 1.9, "wk34")
	near("gary", -0.42, 1.45, 31, 1.9, "wk35")
	near("reg", 0.2, 1.15, 27, 1.9, "wk36")
	shoot(Vector3(0.2, 1.7, 4.6), Vector3(0, 1.75, 1.6), Vector3(0, 1.45, -9.6), 41, 3.6, "", "[ Three pipes. In one of them, a whistle that goes up at the end ]")
	then(func(): cue("bird_call", -9))

func _ink() -> void:
	header = "ALL NIGHT DINER    /    SERVICE ACCESS"
	stand("reg", 0.75, 6.4, Vector3(-0.8, 0, 6.8))
	stand("gary", -0.75, 6.8, Vector3(0.9, 0, 6.3))
	(cast.gary as CrewBody).gaze = eye("reg")
	_beam(Vector3(0.4, 4.4, 9.0), Vector3(0, 0.6, 6.4))
	shoot(Vector3(-1.9, 1.45, 3.0), Vector3(-1.6, 1.45, 3.4), Vector3(0.1, 1.2, 6.6), 40, 2.4, "wk37")
	near("reg", 0.32, 1.5, 30, 3.6, "wk38")
	near("gary", -0.38, 1.45, 31, 2.8, "wk39")
	near("reg", 0.42, 1.55, 31, 2.4, "wk40")
	near("gary", -0.12, 1.15, 27, 3.0, "wk41")

# ---- Chapter 13: on television, and on a bunk ------------------------------------------------------------------------------

var stage: Node3D

func _questions() -> void:
	channel = "Room"
	header = "FIRST FRONTIER    /    LIVE"
	stand("buttons", 0.0, 4.75, Vector3(0, 0, -8))
	(cast.buttons as CrewBody).droop = 0.75
	(cast.buttons as CrewBody).gaze = Vector3(0, 1.2, -6)
	visitor = HostBody.new()
	add_child(visitor)
	visitor.position = Vector3(1.05, 0, 7.6)
	visitor.glow = 0.0
	light(Vector3(0.2, 2.3, 2.7), Color("ffdba8"), 2.6, 5.5)
	shoot(Vector3(2.6, 2.3, 8.2), Vector3(2.2, 2.2, 7.9), Vector3(-0.6, 1.0, -2.6), 50, 3.4, "wk42")
	then(func(): cue("static", -20))
	shoot(Vector3(0.30, 1.42, 2.45), Vector3(0.24, 1.36, 2.62), Vector3(0.06, 1.02, 4.75), 34, 3.0, "wk43")
	shoot(Vector3(-2.9, 1.5, 0.4), Vector3(-2.6, 1.5, 0.7), Vector3(0.5, 1.2, 5.6), 38, 3.0, "wk44")
	then(func():
		visitor.glow = 0.8
		cue("suit_move", -8, 0.7))
	shoot(Vector3(0.24, 1.34, 2.85), Vector3(0.18, 1.28, 3.05), Vector3(0.14, 1.05, 4.75), 33, 3.2, "wk45")

## A corner of the camp that isn't in the dream: a bunk, a lamp, and two who've been waiting.
func _beds() -> void:
	header = "CAMP    /    07 : 00"
	if stage:
		stage.visible = false
	var o := Vector3(0, -40, 0)
	ground = func(x: float, z: float) -> Vector3: return Vector3(x, -40, z)
	piece(o + Vector3(0, -0.06, 0), Vector3(16, 0.12, 16), Color("6b3a22"))
	var canvas := Color("8d7a58")
	skins[canvas] = ["cloth", 1.2, 0.0, 0.0, 0.8]
	for i in 11:
		for side: Array in [[Vector3(-5 + i, 2.0, 2.6), 0.0], [Vector3(-5 + i, 2.0, -5.4), 0.0], [Vector3(-5.3, 2.0, -6 + i), PI / 2], [Vector3(5.3, 2.0, -6 + i), PI / 2]]:
			piece(o + (side[0] as Vector3), Vector3(1.02, 6.0, 0.10), canvas, 0, Vector3(0, float(side[1]) + (0.10 if i % 2 else -0.10), 0))
	for side in [-1, 1]:
		piece(o + Vector3(0, 4.75, -1.4 + side * 2.2), Vector3(12.0, 0.08, 5.2), canvas, 0, Vector3(side * 0.24, 0, 0))
		piece(o + Vector3(side * 3.0, 2.3, -1.4), Vector3(0.10, 4.7, 0.10), STEEL, 1)
	for x in [-1.0, 1.0]:
		piece(o + Vector3(x, 0.40, 0.95), Vector3(0.06, 0.07, 1.0), STEEL)
		for z in [0.55, 1.35]:
			piece(o + Vector3(x * 0.96, 0.19, z), Vector3(0.05, 0.40, 0.05), STEEL)
	piece(o + Vector3(0, 0.44, 0.95), Vector3(2.1, 0.10, 0.92), Color("cfb089"))
	piece(o + Vector3(-0.30, 0.51, 0.95), Vector3(1.40, 0.08, 0.95), Color("416465"))
	piece(o + Vector3(0.80, 0.55, 1.0), Vector3(0.40, 0.14, 0.62), Color("efe3c8"))
	piece(o + Vector3(1.75, 0.25, 0.9), Vector3(0.6, 0.5, 0.5), RUST)
	batch(self)
	for s: Array in [["kettle", Vector3(1.62, 0.5, 0.9), 0.5], ["cage_light", Vector3(1.92, 0.5, 1.0), 0.8]]:
		Props.place_base(Props.put(self, s[0], o + s[1], 0.4, s[2]), o + s[1])
	light(o + Vector3(1.5, 1.35, 0.3), Color("ffc98a"), 3.4, 6.0)
	light(o + Vector3(-2.2, 1.9, -1.4), Color("8fb4e0"), 1.2, 6.5)
	var b := CrewBody.make("buttons")
	add_child(b)
	cast.buttons = b
	b.perch(o + Vector3(-0.15, 0.55, 0.62), 0.0, "Sitting_Idle")
	b.droop = 0.55
	stand("nibs", 1.05, -0.35, o + Vector3(-0.15, 0, 0.7))
	stand("kepler", -1.75, -0.95, o + Vector3(0.1, 0, 0.7))
	var bh := b.position + Vector3.UP * 0.66
	shoot(o + Vector3(2.6, 1.5, -2.7), o + Vector3(2.3, 1.4, -2.4), o + Vector3(0, 0.85, 0.4), 43, 3.0, "wk46")
	then(func(): cue("kettle", -13))
	shoot(o + Vector3(0.7, 1.28, -0.75), o + Vector3(0.6, 1.25, -0.62), bh, 33, 2.4, "wk47")
	near("kepler", -0.3, 1.9, 33, 4.0, "wk48", "", -0.3)
	shoot(o + Vector3(0.45, 1.24, -0.7), o + Vector3(0.38, 1.2, -0.55), bh, 30, 2.0, "wk49")
	near("kepler", 0.1, 1.35, 29, 3.2, "wk50", "", -0.16)
