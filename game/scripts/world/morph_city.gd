class_name MorphCity
extends MarsLook
## Off the Dial: one street on three stations. Founders Avenue runs from Union Station (north, -Z) past the Meridian
## Exchange and the Hotel Royale to the plaza and its clock tower, and on south. On WMRD it's Meridian in June 1923; on
## Meridian Free Radio it's what Ashfall left of it; and on Channel 8 it's the same town with Mars blown in. The dial
## (M23Dial) says which. What's only there on one of them is made with the kit set to it: THEN, AFTER or MARS.

const THEN := M23Kit.THEN
const AFTER := M23Kit.AFTER
const MARS := M23Kit.MARS
const AVE := 4.0                          # half the avenue's roadway
const WALK := 7.0                         # the building line, either side
const NORTH := -118.0
const SOUTH := 50.0
const EDGE := 36.0                        # east and west, the street ends
const CROSS := [-36.0, 18.0]              # Exchange Street and Harbor Street
const PLAZA := Rect2(-26.0, -8.0, 52.0, 22.0)
const TOWER := Vector3(0, 0, 3.0)
const TOP := 18.4                         # the clock tower's gallery
const SEAT := Vector3(-0.1, TOP, -2.12)     # and where there's room for two on it
const BANDSTAND := Vector3(13.5, 0, 7.0)
const NEWSSTAND := Vector3(5.7, 0, -44.2)
const GATE_Z := -10.6                     # the hoarding across the avenue
const FIRE := Vector3(-3.6, 0, -16.2)    # Reg's
const BOARD := Vector3(-13.9, 0, -20.0)  # the Exchange's switchboard, against its back wall
const HOLE_Z := -24.7                     # where the Exchange's front is down, in Ashfall
const DOOR_Z := -17.4                     # and where its door is, in 1923
const DECK := Vector3(-13.0, 12.15, -13.5)
const HOIST := Vector3(-10.6, 0, -12.4)
const PLATFORM_Z := -106.0
const STATION_Z := -84.0
## Where the horns are: lampposts up the avenue and round the plaza, each with WMRD on it.
const HORNS := [Vector3(-6.2, 0, -72.0), Vector3(6.2, 0, -56.0), Vector3(-6.2, 0, -33.4), Vector3(6.2, 0, -20.0),
	Vector3(-17.0, 0, -4.5), Vector3(17.0, 0, 12.6), Vector3(-6.2, 0, 30.0)]
const ROOF_HORN := 7                      # and the one on the bandstand's roof
## Shop signs: [name, west or east, z from, z to]
const SHOPS := [["LUNCH ROOM", -1, -64.0, -55.0], ["TELEGRAPH", -1, -54.0, -42.0], ["BAKERY", 1, -64.0, -57.0], ["FLORIST", 1, -56.5, -49.0],
	["NEWS & CIGARS", 1, -48.5, -40.0], ["DRUGS & SODA", 1, -21.0, -10.0], ["BANK", -1, -6.0, 6.0], ["WATCHES & CLOCKS", 1, 0.0, 8.0],
	["GROCER", -1, 23.0, 32.0], ["BOOKS", -1, 32.5, 42.0], ["HABERDASHER", 1, 23.0, 33.0], ["MILLINERY", 1, 33.5, 42.0]]
## Where the town's people are: [where, which way, how they're standing]. In 1923 it's them, in Ashfall it's their hats,
## and on Mars it's somebody else's suits.
const PEOPLE := [[Vector3(-5.4, 0.14, 36.5), 1.4, 0], [Vector3(-5.2, 0.14, 35.4), -1.9, 1], [Vector3(5.6, 0.14, 27.2), -1.5, 2], [Vector3(5.3, 0.14, 11.4), 2.4, 3],
	[Vector3(8.6, 0.12, 5.2), 1.9, 4], [Vector3(8.3, 0.12, 6.9), 1.6, 5], [Vector3(8.8, 0.12, 9.1), 1.2, 0], [Vector3(10.4, 0.12, 1.9), 2.5, 2],
	[Vector3(-7.6, 0.12, -5.6), 0.4, 6], [Vector3(-12.2, 0.12, 2.6), 1.7, 1], [Vector3(2.9, 0.14, -50.5), 2.9, 7], [Vector3(-5.6, 0.14, -46.0), 1.5, 3],
	[Vector3(-5.1, 0.14, -60.8), -0.7, 4], [Vector3(5.2, 0.14, -66.4), 3.0, 6], [Vector3(-9.0, 0.94, -103.0), 0.1, 7], [Vector3(14.6, 0.94, -102.5), 0.3, 5], [Vector3(20.4, 0.94, -101.8), -0.4, 2]]

var dial := M23Dial.new()
var kit := M23Kit.new()
var front := M23Facade.new()
var hands: Array[Node3D] = []             # the clock's hands, all four faces: [minute, hour] pairs
var horn_tops: Array[Vector3] = []       # where each horn's sound comes from
var horn_lamps: Array[OmniLight3D] = []
var horn_boxes: Array[Vector3] = []      # the junction box at the foot of each
var cage: Node3D                          # the Exchange's builders' hoist
var exchange_door: Array = []             # what's shut in the Exchange's doorway: [Node3D, StaticBody3D]
var tower_gate: Array = []                # and at the foot of the clock tower's stairs
var jacks: Array[Label3D] = []           # the switchboard's six
var lamp_lights: Array[OmniLight3D] = []
var train: Node3D
var engine_steam: CPUParticles3D
var streetcar: Node3D
var cards: Array[Vector3] = []           # where the three request cards are left
var steps: Array = []                     # the climb: [where, station] of each thing to stand on, bottom to top
var font: Font
var _t := 0.0
var _cloud := 0.0
var _heaps := RandomNumberGenerator.new()

func setup() -> void:
	add_to_group("dust")
	_heaps.seed = 1977
	data = {"n": 2, "x0": -2000.0, "z0": -2000.0, "cell": 4000.0}
	heights = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	font = load("res://fonts/m23_playfair.woff2")
	dial.look = self
	add_child(dial)
	_light()
	sky.shader = load("res://shaders/m23_sky.gdshader")
	kit.dial = dial
	set_dusk(0.12)
	_ground()
	_streets()
	_blocks()
	_station()
	_exchange()
	_hotel()
	_plaza()
	_tower()
	_climb()
	_bandstand()
	_newsstand()
	_gate()
	_camp()
	_lamps()
	_traffic()
	_train()
	_skyline()
	_ashes()
	_sand()
	_holiday()
	_trees()
	_people()
	_line()
	front.commit(self, "Fronts")
	kit.commit(self, "City")
	dial.jump(M23Dial.THEN)

func set_dusk(v: float) -> void:
	super(v)
	if dial and dial.look:
		dial.light(1.0 if not dial.busy() else smoothstep(0.0, 1.0, clampf(dial.ring / 95.0, 0.0, 1.0)))

## Nor does anybody leave a track in it: it's paved, two stations out of three.
func track_of(_at: Vector3, _yaw: float, _foot: int, _k: float, _v: float) -> void:
	pass

## Nothing here's on a slope: the town's been laid down flat.
func height(_x: float, _z: float) -> float:
	return 0.0

func _new_kit() -> M23Kit:
	var k := M23Kit.new()
	k.dial = dial
	return k

# ---- the ground: Martian sand past the kerbs, a meadow in 1923, cinders in Ashfall --------------------------------------
func _hills(x: float, z: float) -> float:
	# flat where the town is, dunes beyond it, rising into hills a long way off, and flat again where the railway goes
	var away := maxf(absf(x) - EDGE - 6.0, maxf(z - SOUTH - 4.0, NORTH - 8.0 - z))
	var k := smoothstep(0.0, 120.0, away)
	if x > 0.0:
		k *= smoothstep(7.0, 60.0, absf(z - PLATFORM_Z + 3.0))
	var y := k * (2.5 * sin(x * 0.031 + z * 0.017) + 1.6 * sin(z * 0.052 - x * 0.012) + 22.0 * smoothstep(120.0, 420.0, away))
	# the harbour, east of town: full in 1923, dry in Ashfall, and on Mars it's been dry a good deal longer than that
	var bay := smoothstep(118.0, 172.0, x + 9.0 * sin(z * 0.05)) * smoothstep(34.0, 66.0, LINE_Z - z + 7.0 * sin(x * 0.045) + 4.0 * sin(x * 0.13))
	y *= 1.0 - 0.85 * smoothstep(118.0, 172.0, x) * smoothstep(6.0, 16.0, LINE_Z - z)            # and nothing's in the way of it, from the train
	return lerpf(y, -7.0 + 0.6 * sin(x * 0.07) * sin(z * 0.06), bay)

func _ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 56
	var size := 980.0
	for j in n:
		for i in n:
			var q := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			for c: Vector2 in q:
				var x := (c.x / n - 0.5) * size
				var z := (c.y / n - 0.5) * size - 30.0
				var y := _hills(x, z) - 0.02
				st.set_normal(Vector3(_hills(x - 1.0, z) - _hills(x + 1.0, z), 2.0, _hills(x, z - 1.0) - _hills(x, z + 1.0)).normalized())
				# grit near the town (green), bare rock further out (red), open sky everywhere (blue)
				st.set_color(Color(clampf(absf(y) * 0.05, 0.0, 0.7), 0.55, 1.0, 0.0))
				st.add_vertex(Vector3(x, y, z))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = sand_material("m23_ground")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	ground = mi
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(900, 1, 400)
	c.shape = s
	c.position = Vector3(0, -0.5, -30)
	b.add_child(c)
	add_child(b)
	# the edge of the dream: you can't walk out of a song
	for q: Array in [[Vector3(EDGE + 1.0, 10, -34), Vector3(2, 40, 180)], [Vector3(-EDGE - 1.0, 10, -34), Vector3(2, 40, 180)],
			[Vector3(0, 10, SOUTH + 1.0), Vector3(80, 40, 2)], [Vector3(0, 10, NORTH - 1.0), Vector3(80, 40, 2)]]:
		var w := StaticBody3D.new()
		edges.append(w)
		var wc := CollisionShape3D.new()
		var ws := BoxShape3D.new()
		ws.size = q[1]
		wc.shape = ws
		w.add_child(wc)
		add_child(w)
		w.position = q[0]

var edges: Array[StaticBody3D] = []

## Except by train.
func open_line() -> void:
	for w in edges:
		w.collision_layer = 0

static var _sands := {}
static func sand_material(which: String) -> ShaderMaterial:
	if not _sands.has(which):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % which)
		for k in ["dust", "ripple", "gravel", "strata"]:
			m.set_shader_parameter(k, load("res://textures/g_%s.png" % k))
		m.set_shader_parameter("macro", load("res://textures/macro.png"))
		_sands[which] = m
	return _sands[which]

## A heap of something you can walk up: sand that's blown in on Mars, or what came down in Ashfall. The middle of its foot,
## how far it goes either way, how high, and how lumpy. Its slope's `steep` at the edge (1: a cone; 2: a dune).
func mound(at: Vector3, sx: float, sz: float, h: float, station: int, yaw := 0.0, lumps := 0.0, steep := 1.6, hard := true, nm := "Mound") -> MeshInstance3D:
	var n := clampi(int(maxf(sx, sz) * 2.6), 8, 22)
	var b := Basis(Vector3.UP, yaw)
	var up := func(u: float, v: float) -> float:
		var r := sqrt(u * u + v * v)
		var y := pow(maxf(0.0, 0.5 + 0.5 * cos(minf(1.0, r) * PI)), 1.0 / steep) * h
		if lumps > 0.0:
			y *= 1.0 + lumps * (sin(u * 7.3 + at.x) * 0.5 + sin(v * 8.9 + u * 3.1 + at.z) * 0.5)
		return y - 0.05
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n:
		for i in n:
			for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var u := float(c.x) / n * 2.0 - 1.0
				var v := float(c.y) / n * 2.0 - 1.0
				var e := 0.02
				var nn := Vector3((up.call(u - e, v) - up.call(u + e, v)) / sx, 2.0 * e, (up.call(u, v - e) - up.call(u, v + e)) / sz).normalized()
				st.set_normal(b * nn)
				st.set_color(Color(0.0, 0.35, 1.0, 0.0))
				st.add_vertex(at + b * Vector3(u * sx, up.call(u, v), v * sz))
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = st.commit()
	mi.material_override = sand_material("m23_drift") if station == MARS else M23Kit.mat("rubble", station)
	add_child(mi)
	dial.add_only(mi, station)
	if hard:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		body.add_child(cs)
		add_child(body)
		dial.add_solid(body, station, true)
	return mi

## What came down: a heap of it, with whole pieces sticking out.
func heap(at: Vector3, r: float, h: float, brick := false, hard := true) -> void:
	mound(at, r, r * _heaps.randf_range(0.75, 1.0), h, AFTER, _heaps.randf() * TAU, 0.22, 1.1, hard, "Heap")
	kit.on = AFTER
	for i in int(6 + r * 5):
		var a := _heaps.randf() * TAU
		var d := sqrt(_heaps.randf()) * r * 1.15
		var y := h * maxf(0.0, 1.0 - d / r) * 0.85
		var s := Vector3(_heaps.randf_range(0.18, 0.75), _heaps.randf_range(0.1, 0.32), _heaps.randf_range(0.18, 0.5))
		kit.box_b(["rubble_brick", "concrete", "rubble"][i % 3] if brick else ["concrete", "rubble", "ashlar"][i % 3], at + Vector3(cos(a) * d, y + 0.04, sin(a) * d), s, Basis.from_euler(Vector3(_heaps.randf_range(-0.7, 0.7), _heaps.randf() * TAU, _heaps.randf_range(-0.7, 0.7))))
	for i in int(1 + r):
		var a := _heaps.randf() * TAU
		var p0 := at + Vector3(cos(a) * r * 0.5, h * 0.3, sin(a) * r * 0.5)
		kit.rod("char" if i % 2 else "steel", p0, p0 + Vector3(_heaps.randf_range(-1.2, 1.2), _heaps.randf_range(0.5, 1.7), _heaps.randf_range(-1.2, 1.2)), 0.045, 5)
	kit.on = M23Kit.ALL

# ---- streets: setts in the road, flagstones on the pavements, kerbs between ---------------------------------------------
func _streets() -> void:
	var len_ := SOUTH - (STATION_Z + 2.0)
	var mid := (SOUTH + STATION_Z + 2.0) * 0.5
	kit.box("setts", Vector3(0, -0.01, mid), Vector3(AVE * 2.0, 0.02, len_))
	for side: float in [-1.0, 1.0]:
		kit.box("flags", Vector3(side * (AVE + WALK) * 0.5, 0.07, mid), Vector3(WALK - AVE, 0.14, len_))
		kit.box("limestone", Vector3(side * (AVE + 0.1), 0.075, mid), Vector3(0.2, 0.15, len_))
		# the streetcar's rails, up the middle of the road
		kit.box("iron", Vector3(side * 0.72, 0.012, mid - 10.0), Vector3(0.07, 0.03, len_ - 20.0))
	for z: float in CROSS:
		kit.box("setts", Vector3(0, 0.0, z), Vector3(EDGE * 2.0, 0.02, 8.0))
		for side: float in [-1.0, 1.0]:
			for e: float in [-1.0, 1.0]:
				kit.box("flags", Vector3(side * (EDGE + WALK) * 0.5, 0.07, z + e * 5.5), Vector3(EDGE - WALK, 0.14, 3.0))
	# past the edge of the dream the cross streets go on, for as long as there's a town
	kit.on = THEN | AFTER
	for z: float in CROSS:
		for side: float in [-1.0, 1.0]:
			kit.box("setts", Vector3(side * (EDGE + 22.0), -0.004, z), Vector3(44.0, 0.02, 8.0))
	kit.box("setts", Vector3(0, -0.012, SOUTH + 45.0), Vector3(8.0, 0.02, 90.0))
	for side: float in [-1.0, 1.0]:
		kit.box("flags", Vector3(side * 5.5, 0.06, SOUTH + 45.0), Vector3(3.0, 0.14, 90.0))
	kit.on = M23Kit.ALL
	# the station's forecourt
	kit.box("flags", Vector3(0, 0.07, STATION_Z + 9.0), Vector3(46.0, 0.14, 14.0))

# ---- the blocks either side of the avenue ------------------------------------------------------------------------------
func _blocks() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1923
	# [west/east, z from, z to, floors, walling]
	var rows := [[-1, -66.0, -40.0, 3, "stucco"], [1, -66.0, -40.0, 4, "brick"], [-1, -8.0, 14.0, 4, "ashlar"], [1, -8.0, 14.0, 3, "brick_dark"],
		[-1, 22.0, 44.0, 3, "brick_tan"], [1, 22.0, 44.0, 3, "stucco_rose"]]
	kit.ruin = true
	for row: Array in rows:
		var side := int(row[0])
		var z0: float = row[1]
		var z1: float = row[2]
		# the plaza's blocks stand back behind it
		var x_in := WALK if absf(z0 + 8.0) > 0.5 else 26.0
		var x_out := EDGE - 2.0
		var floors: int = row[3]
		var h := floors * 4.0
		var cx := side * (x_in + x_out) * 0.5
		kit.wall(String(row[4]), Vector3(cx, h * 0.5, (z0 + z1) * 0.5), Vector3(x_out - x_in, h, z1 - z0))
		# a building to every twelve metres or so of front, each dressed its own way
		var n := maxi(1, int((z1 - z0) / 11.0))
		for i in n:
			var a := z0 + (z1 - z0) * i / n
			var b := z0 + (z1 - z0) * (i + 1) / n
			var wmat: String = row[4] if i % 2 == 0 else ["ashlar", "brick", "stucco_grey", "brownstone", "brick_tan"][r.randi() % 5]
			var fl := floors + (r.randi() % 2 if i % 2 else 0)
			if i % 2:
				kit.wall(wmat, Vector3(side * (x_in + 0.25), fl * 2.0, (a + b) * 0.5), Vector3(0.5, fl * 4.0, b - a - 0.1))
			_dress(side, x_in, a, b, fl, wmat, r.randf())
		# their ends, on the cross streets
		for e: float in [-1.0, 1.0]:
			var z: float = z0 if e < 0.0 else z1
			var n_ := Vector3(0, 0, e)
			var st := M23Facade.style_for(String(row[4]), r.randf())
			front.face(kit, _left_corner(n_, side * x_in, side * x_out, z), n_, x_out - x_in, floors, h, st, {"side": true})
		_inside(cx, (z0 + z1) * 0.5, x_out - x_in, z1 - z0, floors)
	kit.ruin = false

## What you see up through the holes, once there are holes: floors, and the walls between the rooms.
func _inside(cx: float, cz: float, w: float, d: float, floors: int) -> void:
	kit.on = AFTER
	for f in range(1, floors):
		kit.box("concrete", Vector3(cx, f * 4.0 - 0.1, cz), Vector3(w - 0.5, 0.26, d - 0.5))
	for i in range(1, int(d / 6.5)):
		kit.box("stucco_grey" if i % 2 else "stucco_rose", Vector3(cx, floors * 2.0, cz - d * 0.5 + i * 6.5), Vector3(w - 0.5, floors * 4.0 - 0.4, 0.2))
	kit.box("stucco", Vector3(cx, floors * 2.0, cz), Vector3(0.2, floors * 4.0 - 0.4, d - 0.5))
	kit.on = M23Kit.ALL

## The left foot of a face as you look at it, for a face toward n across x from xa to xb at z.
func _left_corner(n: Vector3, xa: float, xb: float, z: float) -> Vector3:
	var t := Vector3.UP.cross(n).normalized()
	return Vector3(minf(xa, xb) if t.x > 0.0 else maxf(xa, xb), 0, z)

## One building's street face: its windows, its shop, its sign.
func _dress(side: int, x: float, a: float, b: float, floors: int, wmat: String, r: float) -> void:
	var n := Vector3(-side, 0, 0)
	var w := b - a
	# looking at it from the avenue, its left corner
	var O := Vector3(side * x, 0, a if side > 0 else b)
	var st := M23Facade.style_for(wmat, r)
	front.face(kit, O, n, w, floors, floors * 4.0, st)
	var name_ := ""
	for s: Array in SHOPS:
		if int(s[1]) == side and absf((float(s[2]) + float(s[3])) * 0.5 - (a + b) * 0.5) < w * 0.5:
			name_ = s[0]
	var paint: int = [M23Facade.GREEN, M23Facade.OXBLOOD, M23Facade.NAVY, M23Facade.BLACK, M23Facade.VARNISH][int(r * 50.0) % 5]
	var wood: String = ["enam_green", "enam_red", "enam_navy", "black", "mahogany"][int(r * 50.0) % 5]
	front.shopfront(kit, O, n, w, w * (0.3 if int(r * 10.0) % 2 else 0.7), st, paint, wood)
	var t := Vector3.UP.cross(n).normalized()
	if name_ != "":
		_sign(name_, O + t * w * 0.5 + Vector3.UP * 3.62 + n * 0.26, n, 0.42)
		if int(r * 7.0) % 2 == 0 or name_ in ["FLORIST", "BAKERY", "GROCER", "DRUGS & SODA"]:
			var col: Color = [Color(0.42, 0.1, 0.08), Color(0.1, 0.24, 0.16), Color(0.14, 0.18, 0.32), Color(0.5, 0.36, 0.12)][int(r * 31.0) % 4]
			front.awning(kit, O + t * w * 0.5 + Vector3.UP * 4.25 + n * 0.12, n, w - 1.0, 0.9, 1.9, col)
	else:
		_sign(["OFFICES TO LET", "ROOMS", "DENTIST  UPSTAIRS", "W. HALE & SONS", "PIANO LESSONS"][int(r * 97.0) % 5], O + t * w * 0.5 + Vector3.UP * 3.62 + n * 0.26, n, 0.3)

## What's painted over a shop. In 1923 it's gold leaf. After that some of the letters have gone, and on Mars the sun's had it.
func _sign(text: String, at: Vector3, n: Vector3, size: float, col := Color(0.93, 0.8, 0.5), stations := M23Kit.ALL) -> Label3D:
	var out: Label3D
	for k in 3:
		if (stations >> k) & 1 == 0:
			continue
		var l := Label3D.new()
		var t := text
		if k == 1:
			for i in t.length():
				if t[i] != " " and hash(text + str(i)) % 7 < 2:
					t[i] = " "
		l.text = t
		l.font = font
		l.font_size = 96
		l.pixel_size = size * 0.0062
		l.modulate = [col, col.darkened(0.45).lerp(Color(0.32, 0.31, 0.26), 0.55), col.lerp(Color(0.74, 0.52, 0.38), 0.6)][k]
		l.outline_size = 0
		l.double_sided = false
		l.shaded = true
		l.visibility_range_end = 70.0
		add_child(l)
		l.position = at
		l.rotation.y = atan2(n.x, n.z)
		if stations != 1 << k or stations != M23Kit.ALL:
			dial.add_fade(l, 1 << k)
		if out == null:
			out = l
	return out

# ---- Union Station, across the top of the avenue -----------------------------------------------------------------------
func _station() -> void:
	var z := STATION_Z
	var depth := 4.0
	kit.ruin = true
	# the front, with three arched ways through it to the trains
	var ways := [-9.0, 0.0, 9.0]
	var x := -26.0
	for wx: float in ways + [26.0 + 2.0]:
		var e := wx - 2.0 if wx < 26.0 else 26.0
		kit.wall("ashlar", Vector3((x + e) * 0.5, 7.0, z - depth * 0.5), Vector3(e - x, 14.0, depth))
		x = wx + 2.0
	for wx: float in ways:
		kit.wall("ashlar", Vector3(wx, 9.2, z - depth * 0.5), Vector3(4.0, 9.6, depth))
		front.add(M23Facade.ARCH, Vector3(wx, 4.6, z + 0.04), Vector3(0, 0, 1), 4.6, 1.2, 0.3, M23Facade.STONE)
		kit.box("limestone", Vector3(wx, 4.45, z + 0.1), Vector3(4.4, 0.3, 0.3))
		for s: float in [-1.0, 1.0]:
			kit.box("limestone", Vector3(wx + s * 2.15, 2.2, z + 0.15), Vector3(0.6, 4.4, 0.5))
	# columns between, a cornice, the name and the clock
	for cx: float in [-22.0, -18.0, -13.5, -4.5, 4.5, 13.5, 18.0, 22.0]:
		kit.cyl("limestone", Vector3(cx, 0.4, z + 0.7), 0.42, 9.6, 12)
		kit.box("limestone", Vector3(cx, 0.2, z + 0.7), Vector3(1.1, 0.4, 1.1))
		kit.box("limestone", Vector3(cx, 10.1, z + 0.7), Vector3(1.1, 0.35, 1.1))
	kit.box("limestone", Vector3(0, 10.6, z + 0.4), Vector3(53.0, 0.7, 1.6))
	kit.box("creamstone", Vector3(0, 11.2, z + 0.6), Vector3(54.0, 0.25, 2.0))
	front.add(M23Facade.FRIEZE, Vector3(0, 12.3, z + 0.04), Vector3(0, 0, 1), 50.0, 1.6, 0.6, M23Facade.STONE)
	kit.box("ashlar", Vector3(0, 15.5, z - 1.5), Vector3(20.0, 3.4, 1.5))
	kit.gable("limestone", Vector3(0, 17.2, z - 1.4), 22.0, 3.0, 1.6)
	_sign("UNION  STATION", Vector3(0, 13.9, z - 0.7), Vector3(0, 0, 1), 1.25, Color(0.2, 0.15, 0.1))
	_clock(Vector3(0, 18.6, z - 0.5), Vector3(0, 0, 1), 1.0)
	kit.ruin = false
	# inside: a hall roof on iron, and the platform beyond
	var pz := PLATFORM_Z
	kit.wall("limestone", Vector3(0, 0.45, pz + 3.0), Vector3(52.0, 0.9, 7.0))          # the platform: 0.9 up, the rails below it
	kit.box("flags", Vector3(0, 0.92, pz + 3.0), Vector3(52.0, 0.04, 7.0))
	for side: float in [-1.0, 1.0]:
		for s in 2:
			kit.box("limestone", Vector3(side * (5.0 + s * 3.0), 0.45, z - depth - 4.0), Vector3(2.6, 0.9 - s * 0.3, 2.0))
	# steps up from the concourse
	for s in 4:
		kit.wall("limestone", Vector3(0, 0.11 + s * 0.22, z - depth - 1.0 - s * 0.42 - 0.6), Vector3(30.0, 0.22 + s * 0.44, 0.42))
	kit.wall("flags", Vector3(0, 0.45, (z - depth - 2.8 + pz + 6.5) * 0.5), Vector3(52.0, 0.9, absf(z - depth - 2.8 - pz - 6.5)))
	for px in range(-24, 25, 6):
		kit.cyl("iron", Vector3(px, 0.9, pz + 5.8), 0.12, 6.0, 8)
		kit.cyl("iron", Vector3(px, 0.9, z - depth - 1.0), 0.12, 7.0, 8)
	kit.ruin = true
	kit.box("copper", Vector3(0, 7.2, pz + 1.0), Vector3(54.0, 0.2, 14.0))
	kit.ruin = false
	kit.box("iron", Vector3(0, 6.95, pz + 5.8), Vector3(54.0, 0.3, 0.2))
	kit.box("timber", Vector3(0, -0.05, pz - 3.0), Vector3(60.0, 0.1, 6.0))
	for side: float in [-1.0, 1.0]:
		kit.box("iron", Vector3(0, 0.08, pz - 3.0 + side * 0.72), Vector3(60.0, 0.12, 0.08))
	kit.wall("brick_dark", Vector3(0, 4.0, pz - 7.0), Vector3(56.0, 8.0, 1.0))
	kit.wall("brick_dark", Vector3(-27.5, 4.0, (pz + z) * 0.5 - 3.0), Vector3(1.0, 8.0, 30.0))
	kit.wall("brick_dark", Vector3(27.5, 4.0, -94.7), Vector3(1.0, 8.0, 23.4))
	kit.box("brick_dark", Vector3(27.5, 6.6, -109.7), Vector3(1.0, 2.8, 6.6))             # where the line goes out
	kit.box("limestone", Vector3(27.5, 5.15, -109.7), Vector3(1.2, 0.3, 6.6))
	_sign("HARBOR LINE   ·   ALL STATIONS TO THE WHARF", Vector3(0, 5.6, pz + 5.9), Vector3(0, 0, 1), 0.5, Color(0.92, 0.86, 0.7))
	_sign("MERIDIAN", Vector3(0, 4.2, pz - 6.45), Vector3(0, 0, 1), 1.0, Color(0.9, 0.85, 0.7))
	for wx: float in [-16.0, 0.0, 16.0]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.82, 0.55)
		lamp.light_energy = 1.4
		lamp.omni_range = 11.0
		add_child(lamp)
		lamp.position = Vector3(wx, 6.4, pz + 2.5)
		lamp_lights.append(lamp)
		dial.add_fade(lamp, THEN)
		kit.ball("enam_cream", Vector3(wx, 6.6, pz + 2.5), 0.28)

## A clock, its face toward n, stopped at a quarter to twelve. Its hands go into `hands`.
func _clock(at: Vector3, n: Vector3, r: float) -> void:
	var bs := Basis(Vector3.UP, atan2(n.x, n.z))
	kit.cyl("brass", at - n * 0.08, r + 0.12, 0.12, 24, bs * Basis(Vector3.RIGHT, PI * 0.5))
	var face := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = 0.02
	disc.radial_segments = 32
	face.mesh = disc
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.93, 0.89, 0.78)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.86, 0.6)
	m.emission_energy_multiplier = 0.25
	face.material_override = m
	add_child(face)
	dial.turned.connect(func(to: int):
		m.emission_energy_multiplier = 0.3 if to == M23Dial.THEN else 0.0
		m.albedo_color = [Color(0.93, 0.89, 0.78), Color(0.33, 0.32, 0.26), Color(0.72, 0.5, 0.36)][to])
	face.basis = bs * Basis(Vector3.RIGHT, PI * 0.5)
	face.position = at + n * 0.06
	for i in 12:
		var a := i * TAU / 12.0
		var tick := Vector3(sin(a), cos(a), 0) * r * 0.86
		kit.box("black", at + bs * tick + n * 0.08, Vector3.ONE * (0.07 if i % 3 else 0.12))
	var pair: Array[Node3D] = []
	for k in 2:
		var p := Node3D.new()
		add_child(p)
		p.position = at + n * (0.1 + k * 0.02)
		p.basis = bs
		var hand := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var long := r * (0.82 if k == 0 else 0.55)
		bm.size = Vector3(0.07 if k == 0 else 0.1, long, 0.02)
		hand.mesh = bm
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color(0.05, 0.05, 0.05)
		hand.material_override = hm
		p.add_child(hand)
		hand.position.y = long * 0.45
		pair.append(p)
	hands.append_array(pair)
	set_time_on(pair, 11.75)

static func set_time_on(pair: Array, hours: float) -> void:
	(pair[0] as Node3D).rotation.z = -fposmod(hours, 1.0) * TAU
	(pair[1] as Node3D).rotation.z = -fposmod(hours, 12.0) / 12.0 * TAU

## Every clock in town at once. 11.75 is where they've been for some time.
func set_time(hours: float) -> void:
	for i in range(0, hands.size(), 2):
		var bs := hands[i].basis.orthonormalized()
		for k in 2:
			var p := hands[i + k]
			var a := -fposmod(hours, 1.0) * TAU if k == 0 else -fposmod(hours, 12.0) / 12.0 * TAU
			p.basis = Basis(Vector3.UP, atan2(bs.z.x, bs.z.z)) * Basis(Vector3.BACK, a)

# ---- the Meridian Exchange: steel going up, and the switchboard in the builders' office at its foot ---------------------
func _exchange() -> void:
	var x0 := -30.0
	var x1 := -8.0
	var z0 := -32.0
	var z1 := -9.0
	var H := 4.9                          # Kepler has to get in
	# the office along the avenue: brick, its back wall and ends, and a front with one window, one door and, afterwards, a hole
	kit.wall("brick", Vector3(-11.5, H * 0.5, -31.2), Vector3(7.4, H, 0.6))
	kit.wall("brick", Vector3(-11.5, H * 0.5, -9.8), Vector3(7.4, H, 0.6))
	kit.wall("brick", Vector3(-15.1, H * 0.5, -20.5), Vector3(0.6, H, 22.0))
	for q: Vector2 in [Vector2(-31.5, -26.2), Vector2(-23.2, DOOR_Z - 0.75), Vector2(DOOR_Z + 0.75, -9.5)]:
		kit.wall("brick", Vector3(-8.0, H * 0.5, (q.x + q.y) * 0.5), Vector3(0.6, H, q.y - q.x))
	kit.wall("brick", Vector3(-8.0, 3.9, DOOR_Z), Vector3(0.6, 2.0, 1.5))
	kit.box("limestone", Vector3(-7.62, 2.98, DOOR_Z), Vector3(0.24, 0.24, 2.1))
	# the bit that comes down
	kit.on = THEN | MARS
	kit.wall("brick", Vector3(-8.0, H * 0.5, HOLE_Z), Vector3(0.6, H, 3.0))
	kit.on = AFTER
	for q: Array in [[-26.0, 3.1, 0.6], [-25.5, 3.9, 0.5], [-25.0, 4.3, 0.5], [-24.4, 4.5, 0.7], [-23.8, 4.2, 0.5], [-23.4, 3.4, 0.4]]:
		kit.box("brick", Vector3(-8.0, (float(q[1]) + H) * 0.5, q[0]), Vector3(0.6, H - float(q[1]), q[2]))
	for i in 9:
		kit.box_b("rubble_brick", Vector3(-7.5 + _heaps.randf_range(-1.0, 1.0), 0.1, HOLE_Z + _heaps.randf_range(-1.5, 1.5)), Vector3(0.42, 0.2, 0.26) * _heaps.randf_range(0.6, 1.2), Basis.from_euler(Vector3(_heaps.randf(), _heaps.randf() * 6.0, _heaps.randf())))
	kit.on = M23Kit.ALL
	for z: float in [-29.0, -21.8, -12.0]:
		front.add(M23Facade.OFFICE, Vector3(-7.66, 2.5, z), Vector3(1, 0, 0), 2.2, 2.2, 0.31 - z * 0.01, M23Facade.GREEN, 1)
		kit.box("limestone", Vector3(-7.6, 1.32, z), Vector3(0.3, 0.14, 2.5))
	# its roof, with a way through for the hoist
	kit.wall("concrete", Vector3(-11.55, H + 0.15, -22.7), Vector3(7.7, 0.3, 18.2))
	kit.wall("concrete", Vector3(-13.9, H + 0.15, -11.8), Vector3(3.0, 0.3, 4.4))
	kit.wall("concrete", Vector3(-8.55, H + 0.15, -11.8), Vector3(1.7, 0.3, 4.4))
	kit.wall("concrete", Vector3(-10.9, H + 0.15, -10.35), Vector3(3.2, 0.3, 1.5))
	kit.box("oak", Vector3(-11.5, 0.06, -20.5), Vector3(6.6, 0.06, 21.0))
	kit.box("limestone", Vector3(-7.62, H + 0.1, -20.5), Vector3(0.5, 0.4, 22.6))
	_sign("THE MERIDIAN EXCHANGE", Vector3(-7.62, 4.35, -20.5), Vector3(1, 0, 0), 0.62)
	_sign("TELEPHONES  ·  OPENING 1924", Vector3(-7.62, 3.85, -21.4), Vector3(1, 0, 0), 0.3)
	# in the doorway: a bolted door in 1923, half the ceiling afterwards, and a room full of sand
	var dk := _new_kit()
	dk.on = THEN
	dk.wall("mahogany", Vector3(-8.05, 1.45, DOOR_Z), Vector3(0.12, 2.9, 1.5))
	var df := M23Facade.new()
	df.add(M23Facade.DOOR, Vector3(-7.97, 1.45, DOOR_Z), Vector3(1, 0, 0), 1.46, 2.86, 0.4, M23Facade.OXBLOOD, 1)
	var leaf := Node3D.new()
	add_child(leaf)
	dk.commit(leaf, "Door")
	df.commit(leaf, "DoorFront")
	dial.add_fade(leaf, THEN)
	exchange_door = [leaf]
	kit.on = AFTER
	for i in 5:
		kit.box_b("char" if i % 2 else "concrete", Vector3(-8.0 + 0.1 * (i % 2), 0.4 + i * 0.5, DOOR_Z), Vector3(0.3, 0.42, 1.7), Basis(Vector3.RIGHT, 0.5 - 0.27 * i))
	kit.solid(Vector3(-8.0, 1.4, DOOR_Z), Vector3(0.6, 2.8, 1.5))
	kit.on = MARS
	kit.solid(Vector3(-8.0, 1.4, DOOR_Z), Vector3(0.6, 2.8, 1.5))
	kit.on = M23Kit.ALL
	mound(Vector3(-7.9, 0, DOOR_Z), 2.2, 2.6, 2.95, MARS, 0.0, 0.0, 1.8, false, "DoorDrift")
	# the frame: columns every 5.5 m, beams at every floor, four floors of it, and planks on the third
	var levels := 4
	for i in 5:
		for j in 5:
			var x := lerpf(x0, x1, i / 4.0)
			var z := lerpf(z0, z1, j / 4.0)
			if x > -15.0:
				_ibeam(Vector3(x, H + 0.3, z), Vector3(x, levels * 4.0 + 0.4, z), 0.28)
			else:
				_ibeam(Vector3(x, 0, z), Vector3(x, levels * 4.0 + 0.4, z), 0.28)
	for f in range(1, levels + 1):
		var y := f * 4.0
		if f == 1:
			y = H + 0.4
		for j in 5:
			var z := lerpf(z0, z1, j / 4.0)
			_ibeam(Vector3(x0, y, z), Vector3(x1, y, z), 0.24)
		for i in 5:
			var x := lerpf(x0, x1, i / 4.0)
			_ibeam(Vector3(x, y, z0), Vector3(x, y, z1), 0.24)
	# the deck Kepler's on, and the crane on top
	kit.wall("timber", Vector3(-17.0, 12.08, -14.5), Vector3(10.4, 0.16, 9.0))
	kit.box("timber", Vector3(-22.0, 8.08, -20.0), Vector3(10.0, 0.16, 12.0))
	_ibeam(Vector3(-25.0, 16.4, -26.0), Vector3(-25.0, 22.0, -26.0), 0.22)
	_ibeam(Vector3(-25.0, 21.6, -26.0), Vector3(-11.0, 21.6, -26.0), 0.18)
	kit.rod("iron", Vector3(-11.5, 21.5, -26.0), Vector3(-11.5, 17.0, -26.0), 0.015)
	kit.box("steel", Vector3(-11.5, 16.8, -26.0), Vector3(0.9, 0.3, 0.3))
	for s: float in [-1.0, 1.0]:
		kit.rod("iron", Vector3(-25.0, 22.0, -26.0), Vector3(-25.0 + s * 6.0, 16.4, -26.0 + s * 3.0), 0.02)
	# the hoist: a cage on a rope between two guides, from the office floor to the deck
	for s: float in [-1.0, 1.0]:
		_ibeam(Vector3(HOIST.x + s * 0.95, 0, HOIST.z - 0.95), Vector3(HOIST.x + s * 0.95, 14.5, HOIST.z - 0.95), 0.12)
	kit.box("steel", Vector3(HOIST.x, 14.6, HOIST.z - 0.95), Vector3(2.4, 0.3, 0.3))
	cage = Node3D.new()
	add_child(cage)
	cage.position = Vector3(HOIST.x, DECK.y, HOIST.z)
	var ck := _new_kit()
	ck.wall("timber", Vector3(0, -0.06, 0), Vector3(1.8, 0.12, 1.8))
	for cx: float in [-0.85, 0.85]:
		for cz: float in [-0.85, 0.85]:
			ck.box("steel", Vector3(cx, 0.6, cz), Vector3(0.06, 1.2, 0.06))
	for y: float in [0.6, 1.2]:
		ck.box("steel", Vector3(0, y, 0.85), Vector3(1.76, 0.06, 0.06))
		ck.box("steel", Vector3(-0.85, y, 0), Vector3(0.06, 0.06, 1.76))
		ck.box("steel", Vector3(0.85, y, 0), Vector3(0.06, 0.06, 1.76))
	ck.box("steel", Vector3(0, 1.0, -0.88), Vector3(1.8, 2.0, 0.06))
	ck.commit(cage, "Cage")
	var rope := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.015
	rm.bottom_radius = 0.015
	rm.height = 1.0
	rope.mesh = rm
	rope.material_override = M23Kit.mat("iron")
	rope.name = "Rope"
	add_child(rope)
	_switchboard()

## The Exchange's front door, open or shut.
func open_exchange(on: bool) -> void:
	_shut(exchange_door, not on)

func open_tower(on: bool) -> void:
	_shut(tower_gate, not on)

func _shut(what: Array, on: bool) -> void:
	for n: Node in what:
		if n is Node3D:
			(n as Node3D).position.y = 0.0 if on else -60.0

func _ibeam(a: Vector3, b: Vector3, d: float) -> void:
	var up := absf((b - a).normalized().y) > 0.9
	var mid := (a + b) * 0.5
	var L := a.distance_to(b) + (0.0 if up else d)
	if up:
		kit.wall("steel", mid, Vector3(d, L, d * 0.15))
		kit.box("steel", mid + Vector3(0, 0, d * 0.45), Vector3(d, L, d * 0.1))
		kit.box("steel", mid - Vector3(0, 0, d * 0.45), Vector3(d, L, d * 0.1))
	elif absf(b.x - a.x) > absf(b.z - a.z):
		kit.box("steel", mid, Vector3(L, d, d * 0.15))
		kit.box("steel", mid + Vector3(0, d * 0.45, 0), Vector3(L, d * 0.1, d * 0.8))
		kit.box("steel", mid - Vector3(0, d * 0.45, 0), Vector3(L, d * 0.1, d * 0.8))
	else:
		kit.box("steel", mid, Vector3(d * 0.15, d, L))
		kit.box("steel", mid + Vector3(0, d * 0.45, 0), Vector3(d * 0.8, d * 0.1, L))
		kit.box("steel", mid - Vector3(0, d * 0.45, 0), Vector3(d * 0.8, d * 0.1, L))

## A switchboard: an oak cabinet, its panel of jacks with a letter on each, the cords on their weights, and a headset.
func _switchboard() -> void:
	var p := BOARD
	kit.wall("oak", p + Vector3(-0.1, 0.5, 0), Vector3(0.9, 1.0, 2.4))
	kit.box("mahogany", p + Vector3(0.2, 1.02, 0), Vector3(1.4, 0.06, 2.5))
	kit.box("oak", p + Vector3(-0.4, 1.75, 0), Vector3(0.3, 1.5, 2.4))
	kit.box("black", p + Vector3(-0.24, 1.75, 0), Vector3(0.02, 1.3, 2.2))
	kit.box("oak", p + Vector3(-0.4, 2.55, 0), Vector3(0.42, 0.12, 2.5))
	for i in 6:
		var z := p.z + 0.9 - i * 0.36            # facing the room, so the first's on the left
		kit.cyl("brass", Vector3(p.x - 0.25, 1.55, z), 0.05, 0.03, 8, Basis(Vector3.BACK, -PI * 0.5))
		var l := Label3D.new()
		l.font = font
		l.text = "WAMRED"[i]
		l.font_size = 64
		l.pixel_size = 0.0028
		l.modulate = Color(0.95, 0.86, 0.6)
		l.shaded = false
		add_child(l)
		l.position = Vector3(p.x - 0.22, 1.85, z)
		l.rotation.y = PI * 0.5
		dial.add_fade(l, THEN)
		jacks.append(l)
		kit.rod("black", Vector3(p.x + 0.25, 1.06, z), Vector3(p.x - 0.05, 1.3, z + 0.1), 0.012)
		kit.cyl("brass", Vector3(p.x + 0.25, 1.05, z), 0.03, 0.06, 6)
	# the operator's stool, her headset on the hook, and the lamp
	kit.cyl("oak", p + Vector3(1.1, 0, 0.75), 0.2, 0.62, 10)
	kit.box("black", p + Vector3(-0.25, 2.25, 0.95), Vector3(0.1, 0.18, 0.04))
	# two more boards down the room, their lamps going, and a counter for the public
	for z: float in [-25.6, -28.6]:
		kit.wall("oak", Vector3(p.x - 0.1, 0.5, z), Vector3(0.9, 1.0, 2.4))
		kit.box("mahogany", Vector3(p.x + 0.2, 1.02, z), Vector3(1.4, 0.06, 2.5))
		kit.box("oak", Vector3(p.x - 0.4, 1.75, z), Vector3(0.3, 1.5, 2.4))
		for i in 22:
			kit.box("gold" if hash(i * 7 + int(z)) % 3 else "black", Vector3(p.x - 0.235, 1.3 + 0.18 * (i % 5), z - 0.95 + 0.42 * int(i / 5.0)), Vector3(0.02, 0.05, 0.05))
	kit.box("oak", Vector3(-9.2, 0.55, -29.2), Vector3(0.7, 1.1, 3.0))
	for q: Array in [[p + Vector3(1.6, 3.4, 0), 2.2], [Vector3(-11.4, 3.6, -27.0), 1.7], [Vector3(-10.6, 3.6, -14.0), 1.6]]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.78, 0.48)
		lamp.light_energy = q[1]
		lamp.omni_range = 7.5
		add_child(lamp)
		lamp.position = q[0]
		dial.add_fade(lamp, THEN)
		kit.rod("iron", Vector3(q[0]) + Vector3(0, 0.25, 0), Vector3(q[0].x, 4.9, q[0].z), 0.012)
		kit.ball("enam_cream", Vector3(q[0]) + Vector3(0, 0.12, 0), 0.16)

# ---- the Hotel Royale, with WMRD on its roof -----------------------------------------------------------------------------
func _hotel() -> void:
	var x0 := WALK
	var x1 := EDGE - 2.0
	var z0 := -32.0
	var z1 := -9.0
	var h := 6 * 4.0
	kit.ruin = true
	kit.wall("brick_tan", Vector3((x0 + x1) * 0.5, h * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, h, z1 - z0))
	_inside((x0 + x1) * 0.5, (z0 + z1) * 0.5, x1 - x0, z1 - z0, 6)
	var st := M23Facade.style_for("brick_tan", 0.37)
	front.face(kit, Vector3(x0, 0, z0), Vector3(-1, 0, 0), z1 - z0, 6, h, st)
	front.face(kit, Vector3(x1, 0, z0), Vector3(0, 0, -1), x1 - x0, 6, h, M23Facade.style_for("brick_tan", 0.38), {"side": true})
	front.face(kit, Vector3(x0, 0, z1), Vector3(0, 0, 1), x1 - x0, 6, h, M23Facade.style_for("brick_tan", 0.39), {"side": true})
	# the ground floor: the hotel's doors in the middle, the drugstore beside them
	front.shopfront(kit, Vector3(x0, 0, -21.0), Vector3(-1, 0, 0), 12.0, 6.0, st, M23Facade.BLACK, "black")
	front.shopfront(kit, Vector3(x0, 0, -32.0), Vector3(-1, 0, 0), 11.0, 3.0, st, M23Facade.GREEN, "enam_green")
	_sign("HOTEL  ROYALE", Vector3(x0 - 0.3, 3.62, -15.0), Vector3(-1, 0, 0), 0.5)
	_sign("DRUGS & SODA", Vector3(x0 - 0.3, 3.62, -26.5), Vector3(-1, 0, 0), 0.42)
	front.awning(kit, Vector3(x0 - 0.12, 4.25, -15.0), Vector3(-1, 0, 0), 5.0, 0.6, 2.6, Color(0.3, 0.06, 0.05), false)
	kit.ruin = false
	_sign("HOTEL ROYALE", Vector3(x0 - 0.2, h + 2.3, (z0 + z1) * 0.5), Vector3(-1, 0, 0), 1.4, Color(0.98, 0.84, 0.5))
	# the station's mast, its aerial strung to the next roof, and the studio's little hut
	kit.on = THEN | MARS
	var m := Vector3((x0 + x1) * 0.5 + 3.0, h, (z0 + z1) * 0.5)
	kit.box("brick", m + Vector3(-5.0, 1.4, 4.0), Vector3(4.0, 2.8, 3.2))
	for k in 6:
		var y := h + k * 3.0
		var w := 0.9 - k * 0.12
		for s in 4:
			var a := Vector3(cos(s * PI * 0.5) * w, 0, sin(s * PI * 0.5) * w)
			var b := Vector3(cos(s * PI * 0.5) * (w - 0.12), 3.0, sin(s * PI * 0.5) * (w - 0.12))
			kit.rod("iron", m + Vector3(0, y - h, 0) + a, m + Vector3(0, y - h, 0) + b, 0.04)
		kit.rod("iron", m + Vector3(-w, y - h + 3.0, 0), m + Vector3(w, y - h + 3.0, 0), 0.025)
	kit.rod("iron", m + Vector3(0, 18.0, 0), m + Vector3(-31.0, -h + 22.0, 3.0), 0.012)
	kit.on = M23Kit.ALL
	_sign("W M R D", m + Vector3(0, 19.4, 0.0), Vector3(-1, 0, 0), 1.2, Color(1.0, 0.55, 0.3), THEN)
	var beacon := OmniLight3D.new()
	beacon.light_color = Color(1.0, 0.4, 0.25)
	beacon.light_energy = 2.0
	beacon.omni_range = 9.0
	add_child(beacon)
	beacon.position = m + Vector3(0, 18.4, 0)
	dial.add_fade(beacon, THEN)

# ---- the plaza: brick laid herringbone, lawns, hedges, benches, and a horse with nothing to eat ---------------------------
func _plaza() -> void:
	var c := PLAZA.get_center()
	kit.box("herring", Vector3(c.x, 0.06, c.y), Vector3(PLAZA.size.x, 0.12, PLAZA.size.y))
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var lc := Vector3(c.x + q.x * 13.0, 0.0, c.y + q.y * 6.0)
		if q.x > 0 and q.y > 0:
			continue                           # the bandstand's corner
		kit.box("lawn", lc + Vector3(0, 0.16, 0), Vector3(16.0, 0.08, 7.0))
		kit.box("limestone", lc + Vector3(0, 0.1, -3.55 * q.y), Vector3(16.2, 0.2, 0.18))
		for s: float in [-1.0, 1.0]:
			kit.box("leafage", lc + Vector3(s * 7.9, 0.45, 0), Vector3(0.7, 0.9, 7.0))
		kit.box("leafage", lc + Vector3(0, 0.45, 3.2 * q.y), Vector3(16.0, 0.9, 0.7))
		# a bench at each lawn
		_bench(lc + Vector3(0, 0, -3.2 * q.y), 0.0 if q.y > 0 else PI)
	# a flower cart at the north-west lawn, nothing on it but a dried posy
	var fc := Vector3(-11.0, 0, 11.4)
	kit.box("enam_green", fc + Vector3(0, 0.9, 0), Vector3(2.2, 0.5, 1.0))
	kit.box("oak", fc + Vector3(0, 1.17, 0), Vector3(2.3, 0.05, 1.1))
	for s: float in [-1.0, 1.0]:
		kit.cyl("black", fc + Vector3(s * 0.8, 0.45, 0.55), 0.45, 0.06, 12, Basis(Vector3.RIGHT, PI * 0.5))
		kit.rod("oak", fc + Vector3(s * 1.0, 1.2, -0.45), fc + Vector3(s * 1.0, 2.4, -0.45), 0.03)
	kit.box("enam_red", fc + Vector3(0, 2.45, -0.1), Vector3(2.4, 0.06, 1.4))
	for i in 9:
		kit.ball("enam_buff" if i % 3 else "enam_red", fc + Vector3(-0.8 + i * 0.2, 1.28, sin(i * 1.7) * 0.25), 0.09)
	# a request card on each station: on the flower cart in 1923, by a barrel fire in Ashfall, on the newsstand's roof on Mars
	cards = [fc + Vector3(0.6, 1.24, 0.3), Vector3(2.5, 0.16, -59.6), NEWSSTAND + Vector3(0.0, 2.46, 0.2)]

func _bench(at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	kit.box("oak", at + b * Vector3(0, 0.45, 0), Vector3(2.0, 0.06, 0.45), yaw)
	kit.box("oak", at + b * Vector3(0, 0.82, -0.22), Vector3(2.0, 0.4, 0.05), yaw)
	for s: float in [-0.85, 0.85]:
		kit.box("iron", at + b * Vector3(s, 0.22, 0), Vector3(0.06, 0.45, 0.48), yaw)

# ---- the clock tower, in the middle of it all, at a quarter to twelve ----------------------------------------------------
func _tower() -> void:
	var p := TOWER
	kit.wall("ashlar_grey", p + Vector3(0, 0.5, 0), Vector3(4.4, 1.0, 4.4))
	kit.wall("ashlar", p + Vector3(0, 9.0, 0), Vector3(3.8, 18.0, 3.8))
	for s in 4:
		var n := Vector3(sin(s * PI * 0.5), 0, cos(s * PI * 0.5))
		var t := Vector3.UP.cross(n)
		for q in 2:
			front.add(M23Facade.QUOIN, p + n * 1.93 + t * (1.6 if q == 0 else -1.6) + Vector3.UP * 2.8, n, 0.6, 3.5, 0.2, M23Facade.STONE, 1 - q)
		kit.box("limestone", p + n * 1.98 + Vector3.UP * 13.6, Vector3(3.9, 0.2, 0.3) if absf(n.z) > 0.5 else Vector3(0.3, 0.2, 3.9))
		_clock(p + n * 1.95 + Vector3.UP * 15.6, n, 1.25)
	front.add(M23Facade.DOOR, p + Vector3(0.7, 1.5, 1.93), Vector3(0, 0, 1), 1.2, 2.2, 0.5, M23Facade.OXBLOOD, 0)
	# the gallery: a floor, a parapet with a way in at the south-west corner, the bell, and a copper cap
	kit.wall("limestone", p + Vector3(0, TOP - 0.2, 0), Vector3(5.3, 0.4, 5.3))
	for q: Array in [[Vector3(0, 0, -2.55), Vector3(5.3, 0.55, 0.2)], [Vector3(2.55, 0, 0), Vector3(0.2, 0.55, 5.3)],
			[Vector3(0.65, 0, 2.55), Vector3(4.0, 0.55, 0.2)], [Vector3(-2.55, 0, -0.65), Vector3(0.2, 0.55, 4.0)]]:
		kit.wall("limestone", p + Vector3(q[0]) + Vector3.UP * (TOP + 0.27), q[1])
		kit.box("creamstone", p + Vector3(q[0]) + Vector3.UP * (TOP + 0.58), Vector3(q[1]) + Vector3(0.1, -0.47, 0.1))
	for s in 4:
		var a := s * PI * 0.5
		var c := p + Vector3(sin(a) * 1.7 + cos(a) * 1.7, TOP, cos(a) * 1.7 - sin(a) * 1.7)
		kit.cyl("limestone", c, 0.17, 3.0, 10)
		kit.box("limestone", c + Vector3(0, 0.1, 0), Vector3(0.46, 0.2, 0.46))
		kit.solid(c + Vector3(0, 1.5, 0), Vector3(0.34, 3.0, 0.34))
	kit.box("limestone", p + Vector3(0, TOP + 3.15, 0), Vector3(4.5, 0.35, 4.5))
	kit.on = THEN | MARS
	kit.cone("copper", p + Vector3(0, TOP + 3.3, 0), 2.3, 4.4, 8)
	kit.rod("iron", p + Vector3(0, TOP + 7.6, 0), p + Vector3(0, TOP + 9.6, 0), 0.03)
	kit.ball("gold", p + Vector3(0, TOP + 7.8, 0), 0.22)
	kit.on = AFTER
	for i in 4:                                 # its ribs
		kit.rod("char", p + Vector3(cos(i * 1.57 + 0.78) * 2.2, TOP + 3.3, sin(i * 1.57 + 0.78) * 2.2), p + Vector3(0.2, TOP + 7.0, 0.1), 0.06)
	kit.on = M23Kit.ALL
	# somewhere to sit, at the avenue side, and a music box: walnut, with a yellow bird
	kit.wall("oak", p + SEAT + Vector3(0.3, 0.215, 0), Vector3(1.5, 0.43, 0.5))
	kit.box("mahogany", p + SEAT + Vector3(0.82, 0.5, 0.02), Vector3(0.3, 0.14, 0.2), 0.2)
	kit.box("gold", p + SEAT + Vector3(0.82, 0.575, 0.02), Vector3(0.31, 0.015, 0.21), 0.2)
	kit.ball("enam_buff", p + SEAT + Vector3(0.8, 0.63, 0.02), 0.045)
	kit.cone("enam_buff", p + SEAT + Vector3(0.8, 0.66, 0.05), 0.026, 0.05, 6)
	kit.rod("brass", p + SEAT + Vector3(0.98, 0.5, 0.0), p + SEAT + Vector3(1.05, 0.5, 0.0), 0.01, 5)
	kit.rod("brass", p + SEAT + Vector3(1.05, 0.5, 0.0), p + SEAT + Vector3(1.05, 0.56, 0.0), 0.01, 5)
	kit.cyl("gold", p + Vector3(0, TOP + 1.75, 0), 0.62, 0.12, 16)
	kit.cone("gold", p + Vector3(0, TOP + 1.8, 0), 0.6, 0.95, 16)
	kit.cyl("gold", p + Vector3(0, TOP + 2.2, 0), 0.3, 0.35, 12)
	kit.box("oak", p + Vector3(0, TOP + 2.85, 0), Vector3(3.4, 0.2, 0.2))
	kit.rod("iron", p + Vector3(0, TOP + 2.2, 0), p + Vector3(0, TOP + 1.6, 0), 0.05)

## A corner of the tower, r out from its middle: 0 is south-west, then round by the east, the way the climb goes.
static func corner(i: int, r: float) -> Vector3:
	return TOWER + Vector3([-r, r, r, -r][posmod(i, 4)], 0, [r, r, -r, -r][posmod(i, 4)])

# ---- the way up it: iron stairs in 1923, bits of the town hanging in the air on Mars, and wreckage in Ashfall ------------
func _climb() -> void:
	steps.clear()
	# once round on the fire stairs
	var r1 := 2.95
	for k in 4:
		var a := corner(k, r1) + Vector3.UP * (1.5 * k)
		var b := corner(k + 1, r1) + Vector3.UP * (1.5 * (k + 1))
		_flight(a, b, 1.2, THEN)
		steps.append([a, 0])
		if k > 0:
			_pad(a, 1.3, THEN)
	# the gate at its foot
	var gk := _new_kit()
	gk.on = THEN
	var g := corner(0, r1) + Vector3(0.75, 0, 0)
	for i in 8:
		gk.rod("iron", g + Vector3(0, 0, -0.7 + i * 0.2), g + Vector3(0, 2.1, -0.7 + i * 0.2), 0.016, 5)
	for y: float in [0.2, 1.1, 2.0]:
		gk.box("iron", g + Vector3(0, y, 0), Vector3(0.05, 0.05, 1.5))
	gk.solid(g + Vector3(0, 1.4, 0), Vector3(0.12, 2.8, 1.6))
	var gate := Node3D.new()
	add_child(gate)
	gk.commit(gate, "TowerGate")
	tower_gate = [gate]
	# a landing that's there whatever's on
	var L1 := corner(0, r1) + Vector3.UP * 6.0
	_pad(L1, 2.1, M23Kit.ALL)
	steps.append([L1, -1])
	# once round on what's floating about
	var r2 := 4.1
	for i in 10:
		var t := (i + 1) * 4.0 / 11.0
		var k := int(t)
		var at := corner(k, r2).lerp(corner(k + 1, r2), t - k) + Vector3.UP * (6.0 + (i + 1) * 6.2 / 11.0)
		kit.on = MARS
		var yaw := 0.35 * sin(i * 2.3)
		kit.wall(["flags", "setts", "herring", "limestone", "oak"][i % 5], at - Vector3(0, 0.16, 0), Vector3(1.75, 0.32, 1.75), yaw)
		for j in 5:
			kit.box_b(["rubble", "brick", "ashlar"][j % 3], at + Vector3(sin(j * 2.1 + i) * 0.55, -0.42 - 0.12 * (j % 3), cos(j * 2.1 + i) * 0.55), Vector3.ONE * (0.55 - 0.07 * j), Basis.from_euler(Vector3(j, i, j * 0.5)))
		if i in [2, 6]:
			kit.cyl("iron", at + Vector3(0.6, 0, 0.6), 0.05, 2.2, 6)
			kit.box("black", at + Vector3(0.6, 2.3, 0.6), Vector3(0.26, 0.3, 0.26))
		kit.on = M23Kit.ALL
		steps.append([at, 2])
	var L2 := corner(0, 3.3) + Vector3.UP * 12.2
	_pad(L2, 1.9, M23Kit.ALL)
	steps.append([L2, -1])
	# and once round on a bit of each
	var r3 := 3.3
	var up := (TOP - 12.2) / 4.0
	for k in 4:
		var a := corner(k, r3) + Vector3.UP * (12.2 + up * k)
		var b := corner(k + 1, r3) + Vector3.UP * (12.2 + up * (k + 1))
		if k > 0:
			_pad(a, 1.25, M23Kit.ALL)
			steps.append([a, -1])
		match k:
			0, 3: _girders(a, b)
			1:
				for i in 2:
					var c := a.lerp(b, (i + 1) / 3.0) + (corner(k, 1.0) + corner(k + 1, 1.0) - TOWER * 2.0) * 0.35
					kit.on = MARS
					kit.wall("setts" if i else "flags", c - Vector3(0, 0.15, 0), Vector3(1.3, 0.3, 1.3), 0.3 - 0.6 * i)
					kit.box("rubble", c - Vector3(0, 0.45, 0), Vector3(0.8, 0.4, 0.8), 0.7)
					kit.on = M23Kit.ALL
					steps.append([c, 2])
			2:
				_flight(a, b, 1.05, THEN)
				steps.append([a.lerp(b, 0.5), 0])
	var L3 := corner(4, r3) + Vector3.UP * TOP
	_pad(L3, 1.45, M23Kit.ALL)
	steps.append([L3, -1])

## A flight of iron stairs from one corner to the next.
func _flight(a: Vector3, b: Vector3, w: float, stations: int) -> void:
	kit.on = stations
	var d := b - a
	var flat := Vector3(d.x, 0, d.z).normalized()
	var side := Vector3.UP.cross(flat)
	var p := a + flat * 0.6
	var q := b - flat * 0.6
	var mid := (p + q) * 0.5
	var v := q - p
	var bs := Basis(side, v.normalized().cross(side), -v.normalized())
	kit.solid(mid - bs.y * 0.06, Vector3(w, 0.12, v.length() + 0.12), bs)
	var n := maxi(4, int(roundf(v.y / 0.18)))
	for i in n:
		var c := p.lerp(q, (i + 0.5) / n)
		kit.box("iron", c + Vector3(0, 0.0, 0), Vector3(absf(side.x) * w + absf(flat.x) * 0.3, 0.035, absf(side.z) * w + absf(flat.z) * 0.3))
	for s: float in [-1.0, 1.0]:
		var o := side * (w * 0.5) * s
		kit.box_b("iron", mid + o - Vector3(0, 0.08, 0), Vector3(0.05, 0.2, v.length()), bs)
		if s * side.dot(mid - TOWER * Vector3(1, 0, 1) - Vector3(0, mid.y, 0)) > 0.0:       # a rail on the outside
			kit.rod("iron", p + o + Vector3(0, 0.75, 0), q + o + Vector3(0, 0.75, 0), 0.022)
			for i in 5:
				var c := p.lerp(q, i / 4.0) + o
				kit.rod("iron", c, c + Vector3(0, 0.75, 0), 0.015)
	kit.on = M23Kit.ALL

func _pad(at: Vector3, w: float, stations: int) -> void:
	kit.on = stations
	if stations == THEN:
		kit.wall("iron", at - Vector3(0, 0.05, 0), Vector3(w, 0.1, w))
	else:
		kit.wall("limestone", at - Vector3(0, 0.14, 0), Vector3(w, 0.28, w))
		var out := Vector3(at.x - TOWER.x, 0, at.z - TOWER.z)
		kit.box_b("ashlar", at - Vector3(0, 0.55, 0) - out * 0.22, Vector3(0.4, 0.4, out.length() * 0.9), Basis.looking_at(-(out.normalized() + Vector3.UP * 0.35).normalized()))
	kit.on = M23Kit.ALL

## Two lengths of the Exchange's steel, and a step across between them.
func _girders(a: Vector3, b: Vector3) -> void:
	kit.on = AFTER
	var d := b - a
	var flat := Vector3(d.x, 0, d.z).normalized()
	for i in 2:
		var p := a.lerp(b, 0.07 + 0.52 * i) - Vector3(0, 0.04, 0)
		var q := a.lerp(b, 0.41 + 0.52 * i) - Vector3(0, 0.04, 0)
		var v := (q - p).normalized()
		var side := Vector3.UP.cross(flat)
		var bs := Basis(side, v.cross(side), -v)
		var mid := (p + q) * 0.5
		kit.wall_b("steel", mid - bs.y * 0.05, Vector3(0.95, 0.1, (q - p).length() + 0.3), bs)
		for s: float in [-1.0, 1.0]:
			kit.box_b("steel", mid - bs.y * 0.05 + side * 0.44 * s, Vector3(0.08, 0.34, (q - p).length() + 0.3), bs)
		kit.rod("char", mid - bs.y * 0.1, TOWER + Vector3((mid.x - TOWER.x) * 0.4, mid.y - 1.7, (mid.z - TOWER.z) * 0.4), 0.05)
		steps.append([mid, 1])
	kit.on = M23Kit.ALL

# ---- the bandstand ------------------------------------------------------------------------------------------------------
func _bandstand() -> void:
	var p := BANDSTAND
	var r := 4.2
	kit.cyl("limestone", p, r, 0.9, 8)
	kit.cyl("deck", p + Vector3(0, 0.9, 0), r - 0.1, 0.04, 8)
	kit.on = AFTER
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		var q := p + Vector3(cos(a), 0, sin(a)) * (r - 0.35)
		var hh := 0.5 + 2.6 * float((i * 5) % 8) / 8.0
		kit.cyl("char", q + Vector3(0, 0.9, 0), 0.09, hh, 7)
	for i in 7:
		var a := i * 0.9
		kit.box_b("char" if i % 2 else "enam_red", p + Vector3(cos(a) * 1.7, 1.15 + 0.12 * i, sin(a) * 1.7), Vector3(3.4, 0.1, 1.5), Basis.from_euler(Vector3(0.35 * sin(i * 2.0), a, 0.42 * cos(i * 1.7))))
	kit.solid(p + Vector3(0.6, 1.5, 0.3), Vector3(4.4, 1.2, 4.4))
	kit.on = THEN | MARS
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		var q := p + Vector3(cos(a), 0, sin(a)) * (r - 0.35)
		kit.cyl("enam_cream", q + Vector3(0, 0.9, 0), 0.1, 3.2, 8)
		var q2 := p + Vector3(cos(a + TAU / 8.0), 0, sin(a + TAU / 8.0)) * (r - 0.35)
		if i != 6:                             # the way up
			kit.rod("enam_cream", q + Vector3(0, 1.75, 0), q2 + Vector3(0, 1.75, 0), 0.04)
			for k in 5:
				var u := (k + 0.5) / 5.0
				kit.rod("enam_cream", q.lerp(q2, u) + Vector3(0, 0.95, 0), q.lerp(q2, u) + Vector3(0, 1.75, 0), 0.02)
	kit.cone("enam_red", p + Vector3(0, 4.1, 0), r + 0.4, 1.7, 8)
	kit.cyl("enam_cream", p + Vector3(0, 4.0, 0), r + 0.42, 0.14, 8)
	# you can stand on it, if you can get up there
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		var v := (Vector3(0, 1.7, 0) - out * (r + 0.4)).normalized()
		var side := Vector3.UP.cross(out).normalized()
		var bs := Basis(side, v.cross(side).normalized(), -v)
		if bs.y.y < 0.0:
			bs = Basis(-side, -bs.y, -v)
		kit.solid(p + Vector3(0, 4.95, 0) + out * (r + 0.4) * 0.5 - bs.y * 0.08, Vector3(3.6, 0.16, (r + 0.4) * 1.09), bs)
	kit.on = M23Kit.ALL
	kit.on = M23Kit.ALL
	# steps on the plaza side
	for s in 3:
		var top := 0.3 * (s + 1)
		kit.wall("limestone", p + Vector3(-r - 0.9 + s * 0.4, top * 0.5, 0), Vector3(0.45, top, 2.2))
	# the solid bit of the stand itself
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = r
	cs.height = 0.9
	c.shape = cs
	body.add_child(c)
	add_child(body)
	body.position = p + Vector3(0, 0.45, 0)

# ---- the newsstand, at the corner of Exchange Street: open in 1923, burnt out in Ashfall, up to its shelves in sand on Mars
func _newsstand() -> void:
	var p := NEWSSTAND
	kit.on = THEN | MARS
	kit.wall("enam_green", p + Vector3(0.35, 0.55, 0), Vector3(1.0, 1.1, 2.6))
	kit.box("enam_green", p + Vector3(0.55, 1.6, 0), Vector3(0.6, 1.0, 2.6))
	kit.box("enam_green", p + Vector3(0.1, 2.3, 0), Vector3(1.8, 0.12, 3.0))
	for z: float in [-1.25, 1.25]:
		kit.box("enam_green", p + Vector3(0.35, 1.5, z), Vector3(1.0, 1.8, 0.08))
	kit.on = THEN
	for i in 5:
		kit.box("paper", p + Vector3(-0.1, 1.14 + (i % 2) * 0.02, -0.9 + i * 0.42), Vector3(0.36, 0.04 + 0.02 * (i % 3), 0.28))
	for i in 12:
		kit.box(["enam_red", "paper", "enam_navy", "enam_buff"][i % 4], p + Vector3(0.23, 1.55 + 0.32 * int(i / 6.0), -1.02 + 0.4 * (i % 6)), Vector3(0.02, 0.27, 0.2))
	kit.box("paper", p + Vector3(-0.2, 0.62, 0.62), Vector3(0.03, 0.8, 1.0))
	_sign("MAN  WALKS\nON  MARS", p + Vector3(-0.23, 0.66, 0.62), Vector3(-1, 0, 0), 0.2, Color(0.08, 0.06, 0.05), THEN).name = "Headline"
	kit.on = AFTER
	kit.wall("char", p + Vector3(0.35, 0.45, 0), Vector3(1.0, 0.9, 2.6))
	for z: float in [-1.2, 1.2]:
		kit.box_b("char", p + Vector3(0.4, 1.4, z), Vector3(0.09, 1.6, 0.09), Basis(Vector3.BACK, 0.12 * z))
	kit.box_b("char", p + Vector3(0.2, 2.05, 0.1), Vector3(1.6, 0.06, 2.7), Basis.from_euler(Vector3(0.1, 0.0, -0.35)))
	kit.on = M23Kit.ALL
	_sign("HERALD", p + Vector3(-0.82, 2.3, 0), Vector3(-1, 0, 0), 0.34, Color(0.95, 0.88, 0.62))
	mound(p + Vector3(-0.4, 0, 0.3), 1.9, 2.4, 0.85, MARS, 0.0, 0.0, 1.5, false)

var hoarding: Array = []
var semaphore: Node3D

func open_street(on: bool) -> void:
	_shut(hoarding, not on)
	semaphore.rotation.y = PI * 0.5 if on else 0.0

# ---- the hoarding across the avenue: a street closed in 1923, open since, and full of rocks on Mars ----------------------
func _gate() -> void:
	var z := GATE_Z
	var xa := -7.75
	var xb := 7.0
	var signs: Array[Node3D] = []
	var hk := _new_kit()
	hk.on = THEN
	hk.solid(Vector3((xa + xb) * 0.5, 2.5, z), Vector3(xb - xa, 5.0, 0.3))
	var n := 46
	for i in n:
		var x := lerpf(xa, xb, (i + 0.5) / n)
		hk.box("oak" if i % 5 else "timber", Vector3(x, 1.52 + 0.02 * sin(i * 3.7), z + 0.015 * sin(i * 5.1)), Vector3((xb - xa) / n - 0.012, 2.75 + 0.06 * sin(i * 2.9), 0.04))
	for y: float in [0.6, 2.4]:
		hk.box("timber", Vector3((xa + xb) * 0.5, y, z - 0.07), Vector3(xb - xa, 0.14, 0.09))
	hk.box("enam_cream", Vector3((xa + xb) * 0.5, 2.98, z), Vector3(xb - xa, 0.1, 0.14))
	hk.box("enam_navy", Vector3(-3.7, 1.95, z + 0.05), Vector3(4.6, 1.15, 0.03))
	signs.append(_sign("STREET CLOSED", Vector3(-3.7, 2.15, z + 0.075), Vector3(0, 0, 1), 0.62, Color(0.96, 0.9, 0.7), THEN))
	signs.append(_sign("THE MERIDIAN EXCHANGE CO. REGRETS", Vector3(-3.7, 1.68, z + 0.075), Vector3(0, 0, 1), 0.27, Color(0.96, 0.9, 0.7), THEN))
	for q: Array in [[2.0, "enam_red", "FOUNDERS DAY\nJUNE 1923"], [3.9, "paper", "POST\nNO BILLS"], [5.5, "enam_buff", "WMRD\nTONIGHT\nAND ALWAYS"]]:
		hk.box(q[1], Vector3(q[0], 1.7, z + 0.04), Vector3(1.15, 1.45, 0.02))
		signs.append(_sign(q[2], Vector3(q[0], 1.72, z + 0.055), Vector3(0, 0, 1), 0.23, Color(0.95, 0.88, 0.66) if q[1] != "paper" else Color(0.12, 0.1, 0.09), THEN))
	for x: float in [-6.6, -0.6, 6.3]:
		hk.ball("enam_red", Vector3(x, 3.17, z), 0.13)
	hoarding = [Node3D.new()]
	add_child(hoarding[0])
	hk.commit(hoarding[0], "Hoarding")
	for l in signs:
		l.reparent(hoarding[0])
	# what the policeman stands on, and his STOP and GO, on a pole you turn by hand
	kit.on = THEN
	kit.wall("enam_cream", Vector3(0.0, 0.14, z + 1.9), Vector3(1.0, 0.28, 1.0))
	kit.cyl("iron", Vector3(-0.95, 0, z + 1.9), 0.2, 0.08, 12)
	semaphore = Node3D.new()
	add_child(semaphore)
	semaphore.position = Vector3(-0.95, 0, z + 1.9)
	var pk := _new_kit()
	pk.on = THEN
	pk.rod("enam_cream", Vector3.ZERO, Vector3(0, 2.25, 0), 0.025)
	for k in 4:
		var a := k * PI * 0.5
		var way := Vector3(sin(a), 0, cos(a))
		pk.box("enam_red" if k % 2 == 0 else "enam_green", Vector3(0, 2.0, 0) + way * 0.25, Vector3(0.52, 0.32, 0.02), a)
	pk.commit(semaphore, "Semaphore")
	for k in 4:
		var a := k * PI * 0.5
		var way := Vector3(sin(a), 0, cos(a))
		var l := _sign("STOP" if k % 2 == 0 else "GO", Vector3(0, 2.0, 0) + way * 0.265, way, 0.2, Color(0.96, 0.92, 0.8), THEN)
		l.reparent(semaphore, false)
	# what's left of it
	kit.on = AFTER
	for i in 9:
		var x: float = [-7.4, -6.9, -6.2, -5.0, 3.9, 4.6, 5.4, 6.2, 6.7][i]
		kit.box_b("char", Vector3(x, 0.55 + 0.3 * (i % 3), z), Vector3(0.24, 1.1 + 0.6 * (i % 3), 0.05), Basis.from_euler(Vector3(0.12 * sin(i), 0.2 * cos(i), 0.16 * sin(i * 2.0))))
	kit.box_b("char", Vector3(-1.2, 0.09, z - 0.8), Vector3(5.0, 0.06, 0.3), Basis(Vector3.UP, 0.4))
	kit.box_b("char", Vector3(1.6, 0.07, z + 0.7), Vector3(3.0, 0.06, 0.24), Basis(Vector3.UP, -0.7))
	kit.on = M23Kit.ALL
	heap(Vector3(5.0, 0, z - 0.4), 2.5, 1.9, true)
	heap(Vector3(-6.4, 0, z + 0.3), 2.0, 1.5, false)
	# and Mars has had a landslip
	for q: Array in [[Vector3(-5.6, 0.7, z), 0.4, Vector3(2.4, 2.6, 2.2)], [Vector3(-2.2, 0.9, z - 0.4), 1.9, Vector3(2.6, 3.1, 2.3)], [Vector3(1.4, 0.8, z + 0.2), 3.3, Vector3(2.5, 2.8, 2.4)],
			[Vector3(4.8, 0.9, z - 0.2), 5.0, Vector3(2.7, 3.2, 2.3)], [Vector3(-0.3, 2.3, z), 2.6, Vector3(1.6, 1.6, 1.5)], [Vector3(3.1, 2.4, z), 0.9, Vector3(1.5, 1.7, 1.5)], [Vector3(-4.0, 2.3, z), 4.2, Vector3(1.5, 1.4, 1.5)]]:
		boulder(q[0], q[1], q[2])
	mound(Vector3(-0.4, 0, z), 8.6, 2.6, 1.7, MARS, 0.0, 0.12, 1.5, false)
	kit.on = MARS
	kit.solid(Vector3((xa + xb) * 0.5, 2.5, z), Vector3(xb - xa, 5.0, 1.6))
	kit.on = M23Kit.ALL

## One of Mars's own rocks (Props), here only when Mars is.
func boulder(at: Vector3, yaw: float, size: Vector3) -> void:
	var k: String = ["boulder_a", "boulder_b", "boulder_c"][int(absf(yaw * 10.0)) % 3]
	var m := Props.mesh(k)
	if m == null:
		return
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = Props.rock_material(k)
	var b := m.get_aabb()
	i.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(size / b.size), at)
	add_child(i)
	i.position -= i.basis * b.get_center()
	dial.add_fade(i, MARS)

# ---- Reg's fire, just past where the hoarding was -------------------------------------------------------------------------
var fire: Node3D

func _camp() -> void:
	var p := FIRE
	kit.on = AFTER
	for i in 9:
		var a := i * TAU / 9.0
		kit.box_b("rubble", p + Vector3(cos(a) * 0.55, 0.1, sin(a) * 0.55), Vector3(0.26, 0.22, 0.2), Basis(Vector3.UP, a * 1.7))
	for i in 5:
		var a := i * 1.3
		kit.rod("char", p + Vector3(cos(a) * 0.4, 0.05, sin(a) * 0.4), p + Vector3(cos(a + 0.4) * 0.08, 0.42, sin(a + 0.4) * 0.08), 0.045)
	# a pot over it, a crate for a table with a tin can radio on, a tarpaulin off the wall
	kit.rod("iron", p + Vector3(-0.8, 0, 0), p + Vector3(-0.8, 1.15, 0), 0.025)
	kit.rod("iron", p + Vector3(0.8, 0, 0), p + Vector3(0.8, 1.15, 0), 0.025)
	kit.rod("iron", p + Vector3(-0.8, 1.12, 0), p + Vector3(0.8, 1.12, 0), 0.02)
	kit.cyl("black", p + Vector3(0, 0.6, 0), 0.19, 0.26, 12)
	kit.wall("timber", p + Vector3(-1.9, 0.27, 0.7), Vector3(0.9, 0.54, 0.6), 0.2)
	kit.cyl("steel", p + Vector3(-1.95, 0.54, 0.7), 0.1, 0.24, 10)
	kit.rod("iron", p + Vector3(-1.95, 0.78, 0.7), p + Vector3(-1.75, 1.6, 0.55), 0.008)
	kit.box("brass", p + Vector3(-1.7, 0.6, 0.72), Vector3(0.2, 0.13, 0.12), 0.3)
	kit.wall("timber", p + Vector3(0.1, 0.2, -1.6), Vector3(1.7, 0.4, 0.4), 0.1)
	for i in 6:
		kit.box_b("canvas", p + Vector3(-2.5 + 0.02 * i, 2.5 - 0.22 * i, -1.6 + 0.62 * i), Vector3(2.6, 0.03, 0.72), Basis(Vector3.RIGHT, 0.34 + 0.05 * sin(i)))
	kit.rod("char", p + Vector3(-1.2, 0, 1.6), p + Vector3(-1.2, 1.4, 1.6), 0.04)
	kit.rod("char", p + Vector3(-1.2, 0, -1.6), p + Vector3(-1.2, 2.5, -1.6), 0.04)
	kit.on = M23Kit.ALL
	fire = flame(p + Vector3(0, 0.12, 0), 1.0)

## A fire. A light that can't keep still, and the flames.
func flame(at: Vector3, k: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	var f := CPUParticles3D.new()
	f.amount = 22
	f.lifetime = 0.75
	f.direction = Vector3.UP
	f.spread = 12.0
	f.gravity = Vector3(0, 1.6, 0)
	f.initial_velocity_min = 0.5 * k
	f.initial_velocity_max = 1.1 * k
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.2 * k
	f.scale_amount_min = 0.6 * k
	f.scale_amount_max = 1.2 * k
	var c := Curve.new()
	c.add_point(Vector2(0, 0.7))
	c.add_point(Vector2(0.3, 1.0))
	c.add_point(Vector2(1, 0.0))
	f.scale_amount_curve = c
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.86, 0.45, 0.85), Color(1.0, 0.45, 0.1, 0.7), Color(0.35, 0.06, 0.02, 0.0)])
	f.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://textures/puff.png")
	q.material = m
	f.mesh = q
	n.add_child(f)
	var l := OmniLight3D.new()
	l.name = "Glow"
	l.light_color = Color(1.0, 0.55, 0.22)
	l.light_energy = 2.4 * k
	l.omni_range = 7.0 * k
	n.add_child(l)
	l.position.y = 0.7
	dial.add_fade(n, AFTER)
	_flames.append(l)
	return n

var _flames: Array[OmniLight3D] = []

# ---- lampposts, and on seven of them a horn with WMRD coming out of it ---------------------------------------------------
func _lamps() -> void:
	var at: Array[Vector3] = []
	for z in range(-76, 46, 16):
		for side: float in [-1.0, 1.0]:
			at.append(Vector3(side * 6.2, 0, z + (8 if side > 0 else 0)))
	for h: Vector3 in HORNS:
		if not h in at:
			at.append(h)
	for p: Vector3 in at:
		if (p - Vector3(BANDSTAND.x, 0, BANDSTAND.z)).length() < 4.0:
			continue
		var bent := not p in HORNS and int(absf(p.z) + p.x) % 3 != 0      # in Ashfall most of them have been hit by something
		kit.cyl("iron", p, 0.16, 0.5, 8)
		for v in 2:
			if v == 1 and not bent:
				break
			kit.on = (THEN | MARS if v == 0 else AFTER) if bent else M23Kit.ALL
			var up := Vector3.UP if v == 0 else Vector3(0.45 * sin(p.z), 1.0, 0.5 * cos(p.z * 1.7)).normalized()
			var foot := p + Vector3(0, 0.5, 0)
			var L := 4.0 if v == 0 else 3.0
			kit.rod("iron", foot, foot + up * L, 0.08, 8)
			var head := foot + up * (L + 0.12)
			kit.box("black", head - Vector3(0, 0.17, 0), Vector3(0.34, 0.06, 0.34))
			kit.box("lantern", head + Vector3(0, 0.03, 0), Vector3(0.29, 0.36, 0.29))
			for cx: float in [-0.15, 0.15]:
				for cz: float in [-0.15, 0.15]:
					kit.box("black", head + Vector3(cx, 0.03, cz), Vector3(0.035, 0.36, 0.035))
			kit.cone("black", head + Vector3(0, 0.21, 0), 0.32, 0.3, 4)
		kit.on = M23Kit.ALL
	for i in HORNS.size() + 1:
		var roof := i == ROOF_HORN
		var p: Vector3 = BANDSTAND + Vector3(0, 5.8, 0) if roof else HORNS[i]
		# the horn faces the avenue, or the middle of the plaza
		var to := Vector3(-signf(p.x), 0, 0) if absf(p.x) < 10.0 or roof else (Vector3(-p.x, 0, -p.z + 3.0)).normalized()
		var top := p + Vector3(0, 0.9 if roof else 3.9, 0)
		if roof:
			kit.on = THEN | MARS
			kit.rod("iron", p, top, 0.06)
		kit.rod("brass", top, top + to * 0.55 + Vector3(0, 0.12, 0), 0.06)
		var bell := top + to * 0.55 + Vector3(0, 0.12, 0)
		kit.box("brass", bell + to * 0.15, Vector3(0.05, 0.05, 0.05))
		var horn := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.04
		cm.bottom_radius = 0.32
		cm.height = 0.7
		cm.radial_segments = 14
		horn.mesh = cm
		horn.material_override = M23Kit.mat("brass")
		add_child(horn)
		if roof:
			dial.add_fade(horn, THEN | MARS)
		horn.position = bell + to * 0.3
		horn.basis = Basis(Quaternion(Vector3.UP, -to))
		horn_tops.append(bell + to * 0.6)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.62, 0.3)
		glow.light_energy = 0.0
		glow.omni_range = 4.0
		add_child(glow)
		glow.position = bell + to * 0.5
		horn_lamps.append(glow)
		# its junction box at the foot, with a knife switch in it
		var side := Vector3(to.z, 0, -to.x)
		var bx := p + (Vector3(1.3, 0.05, 0.9) if roof else side * 0.35 + Vector3(0, 0.95, 0))
		kit.box("enam_green", bx, Vector3(0.36, 0.5, 0.36))
		kit.box("brass", bx + Vector3(0, 0.3, 0), Vector3(0.4, 0.06, 0.4))
		if roof:
			kit.rod("black", bx, p + Vector3(0, 0.2, 0), 0.02)
			kit.rod("iron", bx - Vector3(0, 0.7, 0), bx, 0.05)
		kit.on = M23Kit.ALL
		horn_boxes.append(bx)
	# the west box has a padlock on it, till it's rusted off with the door
	var w := horn_boxes[4]
	kit.on = THEN | MARS
	kit.box("brass", w + Vector3(0.2, 0.0, 0.0), Vector3(0.06, 0.12, 0.1))
	kit.on = AFTER
	kit.box_b("enam_green", w + Vector3(0.34, -0.2, 0.2), Vector3(0.03, 0.46, 0.34), Basis(Vector3.UP, 0.9))
	kit.on = M23Kit.ALL

## The horn's lamp, lit while it's on the air.
func horn_on(i: int, on: bool) -> void:
	if i >= 0 and i < horn_lamps.size():
		create_tween().tween_property(horn_lamps[i], "light_energy", 2.2 if on else 0.0, 0.25)

# ---- traffic: a streetcar at its stop, a Model T at the kerb, a delivery wagon, a horse --------------------------------
func _traffic() -> void:
	streetcar = Node3D.new()
	add_child(streetcar)
	streetcar.position = Vector3(0, 0, -58.0)
	var k := _new_kit()
	var sf := M23Facade.new()
	var L := 12.0
	# its body: a skirt with a cream band, posts between the windows, a clerestory roof, and rounded ends
	k.wall("enam_red", Vector3(0, 1.36, 0), Vector3(2.44, 1.1, L - 2.4))
	k.box("enam_cream", Vector3(0, 1.98, 0), Vector3(2.5, 0.16, L - 2.3))
	k.box("gold", Vector3(0, 0.98, 0), Vector3(2.47, 0.03, L - 2.4))
	k.box("gold", Vector3(0, 1.8, 0), Vector3(2.47, 0.03, L - 2.4))
	k.box("oak", Vector3(0, 2.96, 0), Vector3(2.44, 0.3, L - 2.4))
	k.box("enam_cream", Vector3(0, 3.16, 0), Vector3(2.62, 0.12, L - 0.7))
	k.box("oak", Vector3(0, 3.36, 0), Vector3(1.5, 0.3, L - 2.6))
	k.box("enam_cream", Vector3(0, 3.55, 0), Vector3(1.66, 0.1, L - 2.3))
	k.box("black", Vector3(0, 0.5, 0), Vector3(1.9, 0.42, L - 3.6))
	k.box("oak", Vector3(0, 0.84, 0), Vector3(2.2, 0.08, L - 0.9))
	k.solid(Vector3(0, 1.6, 0), Vector3(2.5, 3.2, L - 0.4))
	for s: float in [-1.0, 1.0]:
		for i in 7:
			var z := -L * 0.5 + 1.9 + i * 1.37
			sf.add(M23Facade.INWIN, Vector3(s * 1.225, 2.42, z), Vector3(s, 0, 0), 1.16, 0.78, 0.3 + i * 0.05, M23Facade.CREAM)
			k.box("oak", Vector3(s * 1.22, 2.42, z - 0.685), Vector3(0.1, 0.82, 0.14))
			k.box("enam_navy", Vector3(s * 0.76, 3.37, z), Vector3(0.02, 0.18, 0.9))
		k.box("oak", Vector3(s * 1.22, 2.42, L * 0.5 - 1.32), Vector3(0.1, 0.82, 0.14))
		for i in 2:
			k.box("black", Vector3(s * 0.95, 0.42, (i * 2.0 - 1.0) * (L * 0.5 - 2.6)), Vector3(0.12, 0.22, 2.3))
			for e: float in [-0.62, 0.62]:
				k.cyl("iron", Vector3(s * 0.86, 0.36, (i * 2.0 - 1.0) * (L * 0.5 - 2.6) + e), 0.36, 0.1, 16, Basis(Vector3.BACK, PI * 0.5))
	for e: float in [-1.0, 1.0]:
		# a platform at each end, its bowed dash, three windows round it, the lamp and the fender
		for i in 5:
			var a := (i - 2) * 0.52
			var o := Vector3(sin(a) * 1.18, 0, e * (L * 0.5 - 1.25 + cos(a) * 1.0))
			var yaw := a if e > 0.0 else PI - a
			var bs := Basis(Vector3.UP, yaw)
			k.box("enam_red", o + Vector3(0, 1.42, 0), Vector3(0.66, 1.1, 0.07), yaw)
			k.box("enam_cream", o + Vector3(0, 2.0, 0), Vector3(0.68, 0.12, 0.1), yaw)
			k.box("oak", o + Vector3(0, 2.96, 0), Vector3(0.68, 0.3, 0.09), yaw)
			sf.add(M23Facade.INWIN, o + Vector3(0, 2.42, 0) + bs.z * 0.02, bs.z, 0.56, 0.78, 0.5 + 0.07 * i, M23Facade.VARNISH)
			k.box("oak", o + Vector3(0, 2.42, 0) + bs.x * 0.31, Vector3(0.08, 0.82, 0.1), yaw)
		k.cyl("gold", Vector3(0, 1.5, e * (L * 0.5 - 0.24)), 0.2, 0.14, 14, Basis(Vector3.RIGHT, PI * 0.5 * e))
		k.cyl("paper", Vector3(0, 1.5, e * (L * 0.5 - 0.13)), 0.165, 0.05, 14, Basis(Vector3.RIGHT, PI * 0.5 * e))
		k.box("iron", Vector3(0, 0.42, e * (L * 0.5 - 0.05)), Vector3(1.9, 0.07, 0.34))
		for x: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
			k.rod("iron", Vector3(x, 0.44, e * (L * 0.5 + 0.1)), Vector3(x, 0.16, e * (L * 0.5 + 0.42)), 0.018, 4)
	k.rod("black", Vector3(0, 3.6, 2.0), Vector3(0, 7.2, -3.5), 0.03)
	k.box("black", Vector3(0, 3.36, L * 0.5 - 0.42), Vector3(1.6, 0.32, 0.06))
	k.commit(streetcar, "Streetcar")
	sf.commit(streetcar, "StreetcarFronts")
	_sign("FOUNDERS AVE  ·  WHARF", Vector3(0, 3.36, -58.0 + L * 0.5 - 0.38), Vector3(0, 0, 1), 0.23, Color(0.95, 0.86, 0.62))
	_sign("23", Vector3(0, 1.12, -58.0 + L * 0.5 - 0.2), Vector3(0, 0, 1), 0.3, Color(0.95, 0.8, 0.45))
	# the overhead wire it was on
	kit.rod("iron", Vector3(0, 7.2, STATION_Z), Vector3(0, 7.2, PLAZA.position.y), 0.012)
	for z in range(-80, -8, 16):
		kit.rod("iron", Vector3(-6.2, 6.0, z), Vector3(6.2, 7.3, z), 0.01)
	# a Model T, parked, a long time ago: its tub and seats, the bonnet and brass radiator, mudguards and running boards,
	# a windscreen, the hood up on its bows, wooden-spoked wheels
	var t := Vector3(5.0, 0, -30.0)
	var tk := _new_kit()
	tk.wall("black", Vector3(0, 0.95, -0.35), Vector3(1.3, 0.55, 2.0))
	tk.box("black", Vector3(0, 1.0, 1.15), Vector3(0.9, 0.45, 1.0))
	tk.box("black", Vector3(0, 1.24, 1.15), Vector3(0.7, 0.06, 1.0))
	tk.box("brass", Vector3(0, 1.0, 1.69), Vector3(0.82, 0.62, 0.08))
	tk.box("iron", Vector3(0, 1.0, 1.735), Vector3(0.66, 0.48, 0.02))
	tk.box("mahogany", Vector3(0, 1.3, -0.25), Vector3(1.2, 0.08, 0.6))
	tk.box("mahogany", Vector3(0, 1.3, -1.05), Vector3(1.2, 0.08, 0.6))
	tk.box("room_red", Vector3(0, 1.55, -0.55), Vector3(1.2, 0.5, 0.1))
	tk.box("room_red", Vector3(0, 1.55, -1.35), Vector3(1.2, 0.5, 0.1))
	tk.box("enam_cream", Vector3(0, 1.62, 0.55), Vector3(1.15, 0.5, 0.02))
	tk.box("black", Vector3(0, 2.08, -0.5), Vector3(1.35, 0.05, 1.9))
	for s_: float in [-1.0, 1.0]:
		tk.rod("brass", Vector3(s_ * 0.58, 1.3, 0.55), Vector3(s_ * 0.58, 1.9, 0.55), 0.015)
		tk.rod("black", Vector3(s_ * 0.66, 1.25, -1.45), Vector3(s_ * 0.66, 2.08, -1.25), 0.02)
		tk.rod("black", Vector3(s_ * 0.66, 1.25, 0.3), Vector3(s_ * 0.66, 2.08, 0.4), 0.02)
		tk.box("black", Vector3(s_ * 0.8, 0.55, 0.0), Vector3(0.26, 0.04, 2.0))
		for e: float in [-1.0, 1.0]:
			var wz := 1.2 if e > 0 else -1.15
			tk.cyl("iron", Vector3(s_ * 0.78, 0.4, wz), 0.4, 0.09, 16, Basis(Vector3.BACK, PI * 0.5))
			tk.cyl("oak", Vector3(s_ * 0.78, 0.4, wz), 0.3, 0.1, 10, Basis(Vector3.BACK, PI * 0.5))
			tk.cyl("brass", Vector3(s_ * 0.78, 0.4, wz), 0.07, 0.12, 8, Basis(Vector3.BACK, PI * 0.5))
			for sp in 6:
				var ang := sp * PI / 6.0
				tk.box_b("oak", Vector3(s_ * 0.78, 0.4, wz), Vector3(0.03, 0.6, 0.035), Basis(Vector3.RIGHT, ang))
			tk.box("black", Vector3(s_ * 0.78, 0.86, wz), Vector3(0.24, 0.05, 0.9))
	tk.ball("brass", Vector3(0.42, 1.12, 1.78), 0.09)
	tk.ball("brass", Vector3(-0.42, 1.12, 1.78), 0.09)
	var car := Node3D.new()
	add_child(car)
	car.position = t
	car.rotation.y = PI
	tk.commit(car, "ModelT")
	# the horse, on the lawn, looking for grass in the dust
	var horse := M23Horse.make(3)
	add_child(horse)
	horse.position = Vector3(-15.0, 0.2, 8.2)
	horse.rotation.y = 2.2
	horse.graze()
	dial.add_fade(horse, THEN)

# ---- the Harbor Line's train at the platform: a 4-4-0, its tender and one coach ----------------------------------------
func _train() -> void:
	train = Node3D.new()
	train.name = "Train"
	add_child(train)
	train.position = Vector3(6.0, 0, PLATFORM_Z - 3.0)
	var k := _new_kit()
	var tf := M23Facade.new()
	# the engine, facing +X
	k.cyl("black", Vector3(-1.5, 2.15, 0), 0.72, 6.2, 16, Basis(Vector3.BACK, -PI * 0.5))
	k.cyl("iron", Vector3(4.7, 2.15, 0), 0.76, 0.12, 16, Basis(Vector3.BACK, -PI * 0.5))
	k.cyl("black", Vector3(3.9, 2.8, 0), 0.22, 1.2, 10)
	k.cone("black", Vector3(3.9, 3.9, 0), 0.42, 0.35, 10)
	k.cyl("brass", Vector3(1.6, 2.8, 0), 0.3, 0.55, 10)
	k.ball("brass", Vector3(1.6, 3.35, 0), 0.3)
	k.cyl("brass", Vector3(0.2, 2.8, 0), 0.22, 0.4, 10)
	k.box("black", Vector3(-2.6, 2.6, 0), Vector3(2.0, 2.4, 2.4))
	k.box("black", Vector3(-2.6, 3.95, 0), Vector3(2.4, 0.1, 2.7))
	for s: float in [-1.0, 1.0]:
		k.box("enam_cream", Vector3(-2.6, 3.0, s * 1.21), Vector3(0.9, 0.7, 0.02))
		k.box("enam_red", Vector3(-1.0, 1.1, s * 0.95), Vector3(7.5, 0.25, 0.1))
		for i in 2:
			k.cyl("enam_red", Vector3(-2.7 + i * 1.9, 1.0, s * 0.95), 0.9, 0.12, 18, Basis(Vector3.RIGHT, PI * 0.5))
			k.cyl("brass", Vector3(-2.7 + i * 1.9, 1.0, s * 1.02), 0.12, 0.06, 8, Basis(Vector3.RIGHT, PI * 0.5))
		for i in 2:
			k.cyl("black", Vector3(2.4 + i * 1.1, 0.48, s * 0.95), 0.46, 0.12, 14, Basis(Vector3.RIGHT, PI * 0.5))
		k.rod("iron", Vector3(-2.7, 1.0, s * 1.1), Vector3(-0.8, 1.0, s * 1.1), 0.06)
		k.cyl("black", Vector3(3.6, 1.35, s * 0.85), 0.3, 0.9, 10, Basis(Vector3.BACK, -PI * 0.5))
	k.box("iron", Vector3(5.2, 0.6, 0), Vector3(1.0, 0.6, 2.2))
	k.box("iron", Vector3(5.3, 0.5, 0), Vector3(0.6, 0.12, 2.4))
	k.box("brass", Vector3(4.86, 2.7, 0), Vector3(0.1, 0.5, 0.5))
	k.box("black", Vector3(0.5, 1.35, 0), Vector3(9.2, 0.25, 1.6))
	# the tender
	k.box("black", Vector3(-6.2, 1.9, 0), Vector3(4.2, 1.8, 2.5))
	k.box("timber", Vector3(-6.4, 2.85, 0), Vector3(3.6, 0.2, 2.2))
	for s: float in [-1.0, 1.0]:
		for i in 2:
			k.cyl("black", Vector3(-7.6 + i * 2.8, 0.48, s * 0.95), 0.46, 0.12, 12, Basis(Vector3.RIGHT, PI * 0.5))
	_sign("HARBOR  LINE", Vector3(-6.2, 2.1, 1.27) + train.position, Vector3(0, 0, 1), 0.45, Color(0.95, 0.8, 0.45)).reparent(train)
	# the coach: an open saloon with real windows, seats facing, brass racks, lamps, and a platform at the back with a rail
	var cx := -15.5
	k.wall("enam_green", Vector3(cx, 0.98, 0), Vector3(12.0, 0.2, 2.8))
	k.box("oak", Vector3(cx, 1.1, 0), Vector3(11.6, 0.04, 2.6))
	for s: float in [-1.0, 1.0]:
		k.wall("enam_green", Vector3(cx, 1.42, s * 1.36), Vector3(12.0, 0.72, 0.08))
		k.box("mahogany", Vector3(cx, 1.42, s * 1.31), Vector3(11.8, 0.7, 0.03))
		k.box("gold", Vector3(cx, 1.74, s * 1.41), Vector3(11.9, 0.035, 0.02))
		k.box("mahogany", Vector3(cx, 1.8, s * 1.33), Vector3(11.9, 0.05, 0.16))
		k.box("enam_green", Vector3(cx, 3.05, s * 1.36), Vector3(12.0, 0.46, 0.08))
		k.box("mahogany", Vector3(cx, 3.02, s * 1.31), Vector3(11.9, 0.4, 0.03))
		k.solid(Vector3(cx, 2.4, s * 1.4), Vector3(12.0, 1.4, 0.1))
		for i in 8:
			k.box("enam_green", Vector3(cx - 5.9 + i * 1.686, 2.3, s * 1.36), Vector3(0.2, 1.1, 0.08))
			k.box("mahogany", Vector3(cx - 5.9 + i * 1.686, 2.3, s * 1.31), Vector3(0.18, 1.1, 0.03))
		k.rod("gold", Vector3(cx - 5.6, 2.92, s * 1.06), Vector3(cx + 5.6, 2.92, s * 1.06), 0.014)
		for i in 12:
			k.rod("gold", Vector3(cx - 5.5 + i, 2.92, s * 1.06), Vector3(cx - 5.5 + i, 2.96, s * 1.3), 0.008, 4)
		for i in 2:
			for e: float in [-0.55, 0.55]:
				k.cyl("black", Vector3(cx - 4.0 + i * 8.0 + e * 1.1, 0.42, s * 0.95), 0.42, 0.12, 14, Basis(Vector3.RIGHT, PI * 0.5))
	for e: float in [-1.0, 1.0]:                # ends, with a doorway
		for s: float in [-1.0, 1.0]:
			k.wall("enam_green", Vector3(cx + e * 5.96, 2.15, s * 0.9), Vector3(0.08, 2.2, 0.98))
		k.box("enam_green", Vector3(cx + e * 5.96, 3.12, 0), Vector3(0.08, 0.3, 0.9))
	k.box("enam_cream", Vector3(cx, 3.32, 0), Vector3(12.3, 0.1, 3.0))
	k.box("enam_cream", Vector3(cx, 3.5, 0), Vector3(11.0, 0.3, 1.5))
	k.box("enam_green", Vector3(cx, 3.68, 0), Vector3(11.3, 0.08, 1.8))
	k.box("black", Vector3(cx, 0.6, 0), Vector3(11.0, 0.5, 2.0))
	for q: Array in [[cx - 4.4, 1.0], [cx - 2.6, -1.0], [cx - 1.0, 1.0], [cx + 0.8, -1.0], [cx + 2.4, 1.0], [cx + 4.2, -1.0]]:      # seats, in pairs, face to face
		for s: float in [-1.0, 1.0]:
			k.box("room_red", Vector3(q[0], 1.42, s * 0.82), Vector3(0.5, 0.16, 0.9))
			k.box("room_red", Vector3(float(q[0]) - 0.25 * float(q[1]), 1.76, s * 0.82), Vector3(0.12, 0.62, 0.9))
			k.box("mahogany", Vector3(q[0], 1.24, s * 0.82), Vector3(0.44, 0.24, 0.86))
			k.box("mahogany", Vector3(float(q[0]) - 0.25 * float(q[1]), 2.09, s * 0.82), Vector3(0.15, 0.06, 0.94))
	for i in 3:
		k.rod("gold", Vector3(cx - 3.6 + i * 3.6, 3.27, 0), Vector3(cx - 3.6 + i * 3.6, 3.05, 0), 0.015)
		k.ball("enam_cream", Vector3(cx - 3.6 + i * 3.6, 2.98, 0), 0.1)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.8, 0.52)
	glow.light_energy = 1.1
	glow.omni_range = 6.5
	train.add_child(glow)
	glow.position = Vector3(cx, 2.9, 0)
	# the platform at the back, where there's headroom
	k.wall("oak", Vector3(cx - 7.2, 0.98, 0), Vector3(2.4, 0.2, 2.6))
	for s: float in [-1.0, 1.0]:
		k.rod("gold", Vector3(cx - 6.0, 1.95, s * 1.22), Vector3(cx - 8.3, 1.95, s * 1.22), 0.022)
		for i in 7:
			k.rod("iron", Vector3(cx - 6.1 - i * 0.36, 1.08, s * 1.22), Vector3(cx - 6.1 - i * 0.36, 1.95, s * 1.22), 0.012, 4)
	k.rod("gold", Vector3(cx - 8.3, 1.95, -1.22), Vector3(cx - 8.3, 1.95, 1.22), 0.022)
	for i in 8:
		k.rod("iron", Vector3(cx - 8.3, 1.08, -1.2 + i * 0.34), Vector3(cx - 8.3, 1.95, -1.2 + i * 0.34), 0.012, 4)
	for s: float in [-1.0, 1.0]:
		k.solid(Vector3(cx - 7.2, 2.0, s * 1.24), Vector3(2.4, 2.0, 0.08))
	k.solid(Vector3(cx - 8.34, 2.0, 0), Vector3(0.08, 2.0, 2.5))
	k.wall("mahogany", Vector3(cx + 5.9, 2.0, 0), Vector3(0.06, 1.9, 0.94))
	k.ball("gold", Vector3(cx + 5.84, 2.0, 0.34), 0.04)
	k.cyl("enam_red", Vector3(cx - 8.36, 1.6, 0.8), 0.12, 0.1, 10, Basis(Vector3.BACK, PI * 0.5))
	k.commit(train, "Engine")
	tf.commit(train, "CoachFronts")
	engine_steam = CPUParticles3D.new()
	engine_steam.amount = 26
	engine_steam.lifetime = 3.2
	engine_steam.direction = Vector3.UP
	engine_steam.spread = 18.0
	engine_steam.initial_velocity_min = 1.2
	engine_steam.initial_velocity_max = 2.2
	engine_steam.gravity = Vector3(0.3, 0.25, 0)
	engine_steam.scale_amount_min = 0.6
	engine_steam.scale_amount_max = 1.6
	var sm := QuadMesh.new()
	sm.size = Vector2(1, 1)
	var smat := StandardMaterial3D.new()
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var pg := Gradient.new()
	pg.set_color(0, Color(1, 1, 1, 1))
	pg.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = pg
	smat.albedo_texture = puff
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.albedo_color = Color(0.95, 0.9, 0.86, 0.22)
	smat.vertex_color_use_as_albedo = true
	sm.material = smat
	engine_steam.mesh = sm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.8))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	engine_steam.color_ramp = ramp
	train.add_child(engine_steam)
	engine_steam.position = Vector3(3.9, 4.2, 0)

# ---- the rest of the town, streets away: there in 1923, broken off in Ashfall, and not at all on Mars -------------------
func _skyline() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	kit.on = THEN | AFTER
	kit.ruin = true
	for side: float in [-1.0, 1.0]:
		for row in 3:
			var z := -150.0
			while z < 130.0:
				var w := r.randf_range(11.0, 21.0)
				var x := side * (EDGE + 13.0 + row * 23.0 + r.randf_range(-3.0, 3.0))
				var cross: bool = CROSS.any(func(c): return z < c + 5.0 and z + w > c - 5.0)
				if side > 0.0 and z + w > PLATFORM_Z - 12.0 and z < PLATFORM_Z + 6.0:
					cross = true                        # the line goes out this way
				if not cross:
					var h := roundf(r.randf_range(3.0, 6.0 + row * 2.4)) * 4.0
					kit.box(["far_stone", "far_brick", "far_tan"][r.randi() % 3], Vector3(x, h * 0.5, z + w * 0.5), Vector3(r.randf_range(12.0, 18.0), h, w - 0.4))
					if r.randf() < 0.3:
						kit.box("far_brick", Vector3(x + r.randf_range(-3, 3), h + 1.5, z + w * 0.5), Vector3(3.0, 3.0, 3.0))
				z += w
	# on south, down the avenue
	for side: float in [-1.0, 1.0]:
		var z := SOUTH - 4.0
		while z < SOUTH + 88.0:
			var w := r.randf_range(9.0, 14.0)
			var h := roundf(r.randf_range(3.0, 6.0)) * 4.0
			kit.box(["far_tan", "far_stone", "far_brick"][r.randi() % 3], Vector3(side * (WALK + 9.0), h * 0.5, z + w * 0.5), Vector3(18.0, h, w - 0.2))
			z += w
	# behind the station
	for i in 13:
		var h := roundf(r.randf_range(3.0, 7.0)) * 4.0
		kit.box(["far_brick", "far_stone", "far_tan"][i % 3], Vector3(-78.0 + i * 11.6, h * 0.5, -142.0 - 9.0 * (i % 2)), Vector3(11.4, h, 14.0))
	# a spire at the end of the avenue, a dome to the west, and the harbour's cranes
	kit.box("far_stone", Vector3(0, 12.0, SOUTH + 96.0), Vector3(12.0, 24.0, 12.0))
	kit.cone("copper", Vector3(0, 24.0, SOUTH + 96.0), 6.0, 24.0, 8)
	kit.cyl("far_stone", Vector3(-86.0, 0, -30.0), 11.0, 26.0, 16)
	kit.ball("copper", Vector3(-86.0, 26.0, -30.0), 11.0)
	kit.ruin = false
	kit.on = M23Kit.ALL

# ---- Ashfall: what came down, what grew, and what's still warm ----------------------------------------------------------
var pools: Array[Vector3] = []            # x, z and how wide: don't stand in these

func _ashes() -> void:
	for q: Array in [[Vector3(-6.0, 0, -45.0), 2.3, 1.7], [Vector3(6.4, 0, -29.4), 2.0, 1.2], [Vector3(-6.3, 0, -57.5), 1.9, 1.3], [Vector3(6.2, 0, -63.0), 2.6, 2.1], [Vector3(-5.9, 0, 26.0), 2.4, 1.8],
			[Vector3(6.0, 0, 34.0), 2.0, 1.4], [Vector3(-18.0, 0, 11.5), 3.0, 1.9], [Vector3(22.0, 0, -5.0), 3.2, 2.2], [Vector3(-24.0, 0, -4.0), 2.8, 2.4], [Vector3(-14.5, 0, -73.5), 3.4, 2.0],
			[Vector3(15.0, 0, -76.0), 3.0, 1.7], [Vector3(-6.4, 0, 43.5), 2.4, 2.0], [Vector3(20.0, 0, -36.0), 3.5, 2.6], [Vector3(-20.0, 0, 18.0), 3.6, 2.8], [Vector3(23.0, 0, 18.5), 3.2, 2.2], [Vector3(-22.0, 0, -36.5), 3.4, 2.4]]:
		heap(q[0], q[1], q[2], int(q[0].z) % 2 == 0)
	# the ones that glow
	for q: Array in [[Vector3(2.0, 0, -40.0), 1.5], [Vector3(-1.9, 0, 23.0), 1.3], [Vector3(-9.6, 0, -1.6), 1.2], [Vector3(1.6, 0, -68.0), 1.5]]:
		pool(q[0], q[1])
	# dead trees where the live ones were, poles down, a wire
	kit.on = AFTER
	for t: Vector3 in TREES:
		_stump(t)
	kit.rod("char", Vector3(-6.0, 0.3, 31.0), Vector3(2.5, 0.5, 33.6), 0.13, 8)
	kit.rod("char", Vector3(6.4, 0.2, -47.0), Vector3(-1.0, 0.35, -53.0), 0.13, 8)
	kit.solid(Vector3(2.7, 0.2, -50.0), Vector3(0.3, 0.35, 9.4), Basis(Vector3.UP, 0.89))
	kit.on = M23Kit.ALL
	for q: Array in [[Vector3(-3.0, 0, 38.0), 0.7], [Vector3(20.0, 0, 4.0), 0.8], [Vector3(3.2, 0, -58.5), 0.7]]:
		kit.on = AFTER
		kit.cyl("steel", q[0], 0.3, 0.85, 12)
		kit.solid(Vector3(q[0]) + Vector3(0, 0.45, 0), Vector3(0.5, 0.9, 0.5))
		kit.on = M23Kit.ALL
		flame(Vector3(q[0]) + Vector3(0, 0.8, 0), q[1])

## Where 1923's trees are.
const TREES := [Vector3(-18.6, 0.1, -3.2), Vector3(-9.4, 0.1, 11.8), Vector3(20.6, 0.1, -3.8), Vector3(9.0, 0.1, -4.6), Vector3(-22.5, 0.1, 9.4), Vector3(-6.0, 0.14, -70.4), Vector3(6.0, 0.14, -76.2),
	Vector3(-6.1, 0.14, 24.4), Vector3(6.1, 0.14, 38.4), Vector3(-6.1, 0.14, -52.0), Vector3(-18.0, 0.1, -76.0), Vector3(18.0, 0.1, -74.0), Vector3(6.1, 0.14, 46.0), Vector3(-6.1, 0.14, 45.0)]

func _stump(t: Vector3) -> void:
	var h := 2.2 + fposmod(t.x * 3.1 + t.z, 2.4)
	kit.rod("bark", t, t + Vector3(0.12, h, 0.08), 0.13, 7)
	for i in 5:
		var a := i * 2.1 + t.z
		var y := h * (0.45 + 0.12 * i)
		var e := t + Vector3(cos(a) * 1.1, y + 0.8, sin(a) * 1.1)
		kit.rod("bark", t + Vector3(0.06, y, 0.04), e, 0.05, 5)
		kit.rod("bark", e, e + Vector3(cos(a + 0.7) * 0.6, 0.5, sin(a + 0.7) * 0.6), 0.025, 4)

func pool(at: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.03
	c.radial_segments = 22
	mi.mesh = c
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/m23_pool.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = at + Vector3(0, 0.03, 0)
	dial.add_only(mi, AFTER)
	var l := OmniLight3D.new()
	l.light_color = Color(0.55, 1.0, 0.25)
	l.light_energy = 1.5
	l.omni_range = 4.5
	add_child(l)
	l.position = at + Vector3(0, 0.6, 0)
	dial.add_fade(l, AFTER)
	pools.append(Vector3(at.x, at.z, r))
	kit.on = AFTER
	for i in 11:
		var a := i * TAU / 11.0
		kit.box_b("setts", at + Vector3(cos(a) * (r + 0.1), 0.05, sin(a) * (r + 0.1)), Vector3(0.42, 0.16, 0.3), Basis.from_euler(Vector3(0.3 * sin(i * 2.0), a, 0.4)))
	kit.on = M23Kit.ALL

# ---- Mars: sand against every wall that'd stop it, and heaps of it where you'll want one ---------------------------------
func _sand() -> void:
	# up the back of the bandstand, near enough its roof to jump
	mound(Vector3(20.6, 0, 6.6), 5.6, 6.6, 4.0, MARS, 0.0, 0.0, 1.35)
	for q: Array in [[Vector3(-6.7, 0, 32.0), 1.6, 7.0, 1.3], [Vector3(6.7, 0, 26.0), 1.5, 6.0, 1.1], [Vector3(-6.8, 0, -52.0), 1.7, 8.0, 1.5], [Vector3(6.8, 0, -60.0), 1.5, 5.0, 1.0], [Vector3(6.9, 0, -23.0), 1.4, 6.5, 1.2],
			[Vector3(-25.4, 0, 2.0), 3.0, 7.5, 2.2], [Vector3(25.6, 0, -4.0), 2.6, 4.0, 1.8], [Vector3(-22.0, 0, -83.0), 7.0, 2.6, 2.0], [Vector3(20.0, 0, -83.2), 8.0, 2.4, 1.6], [Vector3(-3.0, 0, 48.0), 9.0, 4.0, 1.7],
			[Vector3(3.6, 0, -57.0), 1.6, 7.0, 0.8], [Vector3(-13.0, 0, 13.0), 6.0, 2.0, 1.0], [Vector3(-34.0, 0, -36.0), 5.0, 5.0, 2.4], [Vector3(34.0, 0, 18.0), 5.0, 5.0, 2.4]]:
		mound(q[0], q[1], q[2], q[3], MARS)
	for i in 9:
		var a := _heaps.randf() * TAU
		boulder(Vector3([-5.2, 5.0, -21.0, 23.0, 5.5, -5.4, 12.0, -12.0, 5.3][i], 0.2, [40.0, 30.5, -7.0, 10.5, -70.0, -66.0, -73.0, -78.5, 43.0][i]), a, Vector3.ONE * _heaps.randf_range(0.5, 1.2))

# ---- June 1923 is Founders Day, and it's going to go on being ------------------------------------------------------------
func _holiday() -> void:
	kit.on = THEN
	# bunting, over the avenue and round the plaza
	for q: Array in [[Vector3(-7, 7.4, 24), Vector3(7, 7.4, 27)], [Vector3(-7, 7.2, 38), Vector3(7, 7.6, 36)], [Vector3(-7, 7.4, -42), Vector3(7, 7.6, -45)], [Vector3(-7, 7.6, -58), Vector3(7, 7.2, -55)], [Vector3(-7.4, 6.2, -24), Vector3(7, 7.4, -22)],
			[Vector3(-1.9, 9.0, 3), Vector3(-26, 8.0, -4)], [Vector3(-1.9, 9.0, 4), Vector3(-26, 8.0, 10)], [Vector3(1.9, 9.0, 3), Vector3(26, 8.0, -4)], [Vector3(1.9, 9.0, 4), Vector3(13.5, 5.9, 7)]]:
		bunting(q[0], q[1])
	# flags on the station and the bank, tubs of flowers, a cart of them in the plaza, papers on the steps
	for q: Vector3 in [Vector3(-13.5, 14.0, STATION_Z), Vector3(13.5, 14.0, STATION_Z), Vector3(-25.0, 17.0, 0.0), Vector3(24.0, 13.0, 4.0)]:
		kit.rod("enam_cream", q, q + Vector3(0, 5.0, 0), 0.05)
		kit.ball("gold", q + Vector3(0, 5.05, 0), 0.12)
		for i in 7:
			kit.box_b("enam_navy" if i % 2 else "enam_red", q + Vector3(0.2 + i * 0.34, 4.3 + 0.05 * sin(i * 1.3), 0.1 * sin(i * 1.1)), Vector3(0.36, 1.2, 0.03), Basis(Vector3.UP, 0.3 * cos(i * 1.1)))
	for q: Vector3 in [Vector3(-6.6, 0.14, 21.0), Vector3(6.6, 0.14, 21.0), Vector3(-7.2, 0.12, 15.2), Vector3(7.6, 0.12, 14.2), Vector3(-2.6, 0.12, -7.0), Vector3(2.8, 0.12, -7.0), Vector3(-6.6, 0.14, -41.0), Vector3(-10.6, 0.14, -82.4), Vector3(-7.4, 0.14, -82.4), Vector3(7.4, 0.14, -82.4), Vector3(10.6, 0.14, -82.4), Vector3(6.4, 0.14, -13.0), Vector3(6.4, 0.14, -17.0)]:
		flowers(q)
	kit.on = M23Kit.ALL

# ---- the trees, out in leaf; and everybody who lives here ---------------------------------------------------------------
var folk: Array[Node3D] = []              # the ones standing about in 1923

func _trees() -> void:
	for i in TREES.size():
		for far in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = M23People.tree(i, far == 1)
			mi.material_override = M23People.leaves()
			add_child(mi)
			mi.position = TREES[i]
			mi.rotation.y = i * 2.4
			mi.scale = Vector3.ONE * (0.62 + 0.05 * (i % 4))
			if far:
				mi.visibility_range_begin = 38.0
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				mi.visibility_range_end = 38.0
			dial.add_only(mi, THEN)

## In June 1923 they're stood where they were when the last programme finished. In Ashfall there's a hat where each of them
## was. On Mars it's the first crew's suits, who've found the hats.
func _people() -> void:
	for i in PEOPLE.size():
		var q: Array = PEOPLE[i]
		var n := M23People.stander(q[2], THEN, dial)
		add_child(n)
		n.position = q[0]
		n.rotation.y = q[1]
		folk.append(n)
		var c := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.24
		cap.height = 1.7
		cs.shape = cap
		cs.position.y = 0.85
		c.add_child(cs)
		add_child(c)
		c.position = q[0]
		dial.add_solid(c, THEN | MARS if i % 2 == 0 else THEN)
		var kind: String = M23People.HATS[int(q[2]) % 10]
		var hat := M23People.hat(kind, AFTER, dial, 1.0)
		add_child(hat)
		hat.position = Vector3(q[0]) + Vector3(0.1, 0.03, 0.05)
		hat.rotation = Vector3(0.14 * sin(i), i * 1.9, 0.14 * cos(i))
		if i % 2 == 0:
			var b := CrewBody.make("human")
			b.treads = false
			add_child(b)
			b.position = q[0]
			b.rotation.y = float(q[1]) + PI
			dial.add_fade(b, MARS)
			_stand.call_deferred(b, kind, i)
	# the operators, at their boards, and somebody on a bench
	for z: float in [-25.6, -28.6]:
		var n := M23People.stander(8, THEN, dial)
		add_child(n)
		n.position = Vector3(BOARD.x + 1.0, 0.09, z)
		kit.cyl("oak", Vector3(BOARD.x + 1.16, 0, z), 0.19, 0.5, 10)
		n.rotation.y = -PI * 0.5
		folk.append(n)
	var s := M23People.stander(9, THEN, dial)
	add_child(s)
	s.position = Vector3(-13.6, 0.12, 5.9)
	s.rotation.y = 0.0

func _stand(b: CrewBody, kind: String, i: int) -> void:
	if not b.is_node_ready():
		await b.ready
	b.play("Idle" if i % 4 else "Idle_Talking", 1.0, 0.0)
	b.anim.advance(0.4 * i)
	b.anim.advance(0.0)
	b.set_process(false)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/void_glass.gdshader")
	if b.glass:
		b.glass.material_override = m
	M23Hats.top(b, kind, dial, 0.1 if i % 3 else -0.12)

func bunting(a: Vector3, b: Vector3) -> void:
	var n := int(a.distance_to(b) / 0.62)
	var d := (b - a)
	var yaw := atan2(-d.z, d.x)
	var was := a
	for i in n:
		var t := (i + 1.0) / n
		var p := a.lerp(b, t) - Vector3(0, 1.1 * sin(t * PI), 0)
		kit.rod("paper", was, p, 0.008, 3)
		var c := (was + p) * 0.5
		kit._put(["enam_red", "paper", "enam_navy", "enam_buff"][i % 4], M23Kit._prim("prism"), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(0.36, 0.42, 0.012)), c - Vector3(0, 0.22, 0)))
		was = p

func flowers(p: Vector3) -> void:
	kit.cyl("oak", p, 0.34, 0.46, 12)
	kit.cyl("brass", p + Vector3(0, 0.34, 0), 0.35, 0.04, 12)
	kit.ball("lawn", p + Vector3(0, 0.56, 0), 0.36)
	for i in 26:
		var a := i * 2.4
		var e := 0.12 + 1.2 * fposmod(i * 0.618, 1.0)
		kit.ball(["enam_red", "paper", "enam_buff", "paper", "enam_red"][int(absf(p.x) + absf(p.z) + (i % 3)) % 5], p + Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * 0.36 + Vector3(0, 0.56, 0), 0.055)

# ---- the Harbor Line, out of town: what goes by the window ---------------------------------------------------------------
const LINE_Z := PLATFORM_Z - 3.0

func _line() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	# the rails, on their ballast, and poles beside them
	for i in 22:
		var x := 40.0 + i * 20.0
		kit.box("rubble", Vector3(x, -0.04, LINE_Z), Vector3(20.0, 0.12, 3.6))
		for s: float in [-0.72, 0.72]:
			kit.box("iron", Vector3(x, 0.08, LINE_Z + s), Vector3(20.0, 0.12, 0.08))
		kit.on = THEN | MARS if i % 3 else M23Kit.ALL
		kit.rod("bark", Vector3(x, 0, LINE_Z - 5.0), Vector3(x, 6.4, LINE_Z - 5.0), 0.1)
		kit.box("bark", Vector3(x, 5.9, LINE_Z - 5.0), Vector3(0.1, 0.1, 1.5))
		kit.on = M23Kit.ALL
	# June 1923: the harbour. Sea to the north, white sails on it, hedges and poplars, a farm
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1300, 1200)
	sea.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/m23_sea.gdshader")
	sea.material_override = sm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	sea.position = Vector3(700, -1.7, LINE_Z - 618.0)
	dial.add_only(sea, THEN)
	kit.on = THEN
	for i in 9:
		var p := Vector3(186.0 + i * 36.0 + r.randf_range(-10, 10), -1.4, LINE_Z - r.randf_range(80.0, 220.0))
		var yaw := r.randf_range(-0.7, 0.7)
		var b := Basis(Vector3.UP, yaw)
		kit.box("enam_navy", p, Vector3(7.0, 1.2, 1.8), yaw)
		kit.rod("oak", p, p + Vector3(0, 11.0, 0), 0.09)
		kit._put("paper", M23Kit._prim("prism"), Transform3D(b * Basis.from_scale(Vector3(5.4, 9.5, 0.08)), p + Vector3(0, 6.0, 0)))
	for i in 26:
		var p := Vector3(58.0 + i * 15.0, 0, LINE_Z - 15.0 - r.randf_range(0.0, 10.0))
		if p.x < 190.0 or i % 4 == 0:
			_poplar(p, r.randf_range(6.5, 11.0))
		for j in 3:
			kit.ball("leafage", p + Vector3(3.0 + j * 1.9, 0.35, 5.0 + r.randf_range(-0.3, 0.3)), r.randf_range(0.8, 1.15))
	for q: Array in [[Vector3(128, 0, LINE_Z - 22.0), 0.2], [Vector3(236, 0, LINE_Z - 26.0), -0.3]]:
		_cottage(q[0], q[1])
	kit.on = M23Kit.ALL                       # the harbour light, on its rock: it's the one thing out here all three agree about
	var hl := Vector3(306, -7.4, LINE_Z - 84.0)
	for i in 4:
		boulder(hl + Vector3(cos(i * 1.7) * 4.0, 1.5, sin(i * 1.7) * 4.0), i * 1.3, Vector3(7.0, 6.5, 6.0))
	for i in 6:
		kit.cyl("limestone" if i % 2 == 0 else "enam_red", hl + Vector3(0, 6.0 + i * 3.0, 0), 2.3 - i * 0.16, 3.02, 14)
	kit.cyl("black", hl + Vector3(0, 24.0, 0), 2.1, 0.3, 14)
	kit.cyl("gold", hl + Vector3(0, 24.3, 0), 1.1, 1.9, 10)
	kit.cone("black", hl + Vector3(0, 26.2, 0), 1.6, 1.4, 12)
	# Ashfall: the same cottages with their roofs in, dead poplars, pylons; and a window with a light in it
	kit.on = AFTER
	for i in 20:
		_stump(Vector3(60.0 + i * 19.0, 0, LINE_Z - 13.0 - r.randf_range(0.0, 16.0)))
	for x: float in [96.0, 176.0, 262.0, 340.0]:
		var p := Vector3(x, 0, LINE_Z - 48.0)
		for e: Vector3 in [Vector3(-2, 0, -2), Vector3(2, 0, -2), Vector3(-2, 0, 2), Vector3(2, 0, 2)]:
			kit.rod("steel", p + e, p + Vector3(0.5, 24.0, 0.0), 0.14, 4)
		kit.rod("steel", p + Vector3(-6, 19.0, 0), p + Vector3(7, 20.0, 0), 0.14, 4)
	kit.on = M23Kit.ALL
	for q: Vector3 in [Vector3(236, 1.9, LINE_Z - 22.6)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.36)
		l.light_energy = 5.0
		l.omni_range = 14.0
		add_child(l)
		l.position = q
		dial.add_fade(l, AFTER)
		kit.on = AFTER
		kit.box("gold", q + Vector3(0, 0, -0.5), Vector3(1.0, 1.1, 0.1))
		kit.on = M23Kit.ALL
	# Mars: rocks and dunes; and right at the end, the thing he's really asleep in
	for i in 24:
		var p := Vector3(52.0 + i * 16.0, 0.3, LINE_Z - 9.0 - r.randf_range(0.0, 30.0))
		boulder(p, r.randf() * 6.0, Vector3.ONE * r.randf_range(1.0, 4.6) * Vector3(1.2, 0.9, 1.0))
	for i in 9:
		mound(Vector3(66.0 + i * 40.0, 0, LINE_Z - 24.0 - r.randf_range(0.0, 20.0)), 13.0, 8.0, r.randf_range(2.0, 4.0), MARS, r.randf_range(-0.4, 0.4), 0.0, 1.5, false)

## A Lombardy poplar: tall, narrow, and leaning a very little.
func _poplar(p: Vector3, h: float) -> void:
	kit.rod("bark", p, p + Vector3(0, h * 0.3, 0), 0.13, 5)
	var lean := Basis(Vector3.BACK, sin(p.x) * 0.05)
	for i in 4:
		var u := i / 3.0
		var w := (0.85 + 0.5 * sin(u * PI * 0.9 + 0.35)) * (1.0 - u * 0.45) * h * 0.105
		kit._put("leafage", M23Kit._prim("sphere"), Transform3D(lean * Basis.from_scale(Vector3(w * 2.0, h * 0.42, w * 2.0)), p + lean * Vector3(sin(i * 2.4 + p.x) * 0.12, h * (0.3 + u * 0.52), cos(i * 1.9) * 0.12)))

func _cottage(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	kit.on = M23Kit.ALL
	kit.box("stucco", p + Vector3(0, 1.6, 0), Vector3(8.0, 3.2, 5.0), yaw)
	for x: float in [-2.6, 2.6]:
		front.add(M23Facade.SASH, p + b * Vector3(x, 1.7, 2.53), b.z, 1.0, 1.4, 0.4 + x * 0.05, M23Facade.GREEN, 3)
	front.add(M23Facade.DOOR, p + b * Vector3(0, 1.25, 2.53), b.z, 1.1, 2.4, 0.3, M23Facade.OXBLOOD, 1)
	kit.box("brick", p + b * Vector3(3.2, 4.6, 0), Vector3(0.9, 3.0, 0.9), yaw)
	kit.on = THEN | MARS
	kit.gable("brick_dark", p + Vector3(0, 3.2, 0), 5.8, 2.6, 8.6, yaw + PI * 0.5)
	kit.on = AFTER
	for i in 5:
		kit.box_b("char", p + b * Vector3(-3.4 + i * 1.5, 4.0, 0.7), Vector3(0.16, 3.2, 0.16), b * Basis(Vector3.RIGHT, 0.75 if i % 2 else -0.7))
	kit.on = M23Kit.ALL

func _process(dt: float) -> void:
	_t += dt
	_cloud += dt * 0.0028
	sky.set_shader_parameter("drift", _cloud)
	for l in _flames:
		if l.is_visible_in_tree():
			l.light_energy = 2.1 + 0.55 * sin(_t * 9.0 + l.global_position.x) + 0.35 * sin(_t * 23.0)
	if cage:
		var rope := get_node_or_null("Rope") as MeshInstance3D
		if rope:
			var top := 14.5
			rope.position = Vector3(HOIST.x, (top + cage.position.y + 2.2) * 0.5, HOIST.z)
			rope.scale = Vector3(1, maxf(0.05, top - cage.position.y - 2.2), 1)
