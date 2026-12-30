class_name MorphCity
extends MarsLook
## Off the Dial: Meridian, June 1923, as the radio describes it and as Buttons dreams it, put up on Mars. Founders
## Avenue runs from Union Station (north, -Z) past the Meridian Exchange and the Hotel Royale to the plaza and its clock
## tower, and on south to where the song runs out and the city stops: red sand, and pieces of street in the air.
## The sky, the light and the dust are Mars's (MarsLook); the stone, the glass and the awnings are Ashfall's 1923.

const AVE := 4.0                          # half the avenue's roadway
const WALK := 7.0                         # the building line, either side
const NORTH := -118.0
const SOUTH := 50.0
const EDGE := 36.0                        # east and west, the street ends
const CROSS := [-36.0, 18.0]              # Exchange Street and Harbor Street
const PLAZA := Rect2(-26.0, -8.0, 52.0, 22.0)
const TOWER := Vector3(0, 0, 3.0)
const BANDSTAND := Vector3(13.5, 0, 7.0)
const NEWSSTAND := Vector3(5.7, 0, -44.2)
const BOARD := Vector3(-8.25, 0, -20.0)  # the Exchange's switchboard, against the avenue
const DECK := Vector3(-13.0, 12.15, -13.5)
const HOIST := Vector3(-9.6, 0, -12.4)
const PLATFORM_Z := -106.0
const STATION_Z := -84.0
## Where the horns are: lampposts up the avenue and round the plaza, each with WMRD on it.
const HORNS := [Vector3(-6.2, 0, -72.0), Vector3(6.2, 0, -56.0), Vector3(-6.2, 0, -26.0), Vector3(6.2, 0, -12.0),
	Vector3(-17.0, 0, -4.5), Vector3(17.0, 0, 12.0), Vector3(-6.2, 0, 30.0)]
const PLAZA_HORNS := [4, 5, 3]            # the three the bandstand's on
## Shop signs: [name, west or east, z from, z to]
const SHOPS := [["LUNCH ROOM", -1, -64.0, -55.0], ["TELEGRAPH", -1, -54.0, -42.0], ["BAKERY", 1, -64.0, -57.0], ["FLORIST", 1, -56.5, -49.0],
	["NEWS & CIGARS", 1, -48.5, -40.0], ["DRUGS & SODA", 1, -21.0, -10.0], ["BANK", -1, -6.0, 6.0], ["WATCHES & CLOCKS", 1, 0.0, 8.0],
	["GROCER", -1, 23.0, 32.0], ["BOOKS", -1, 32.5, 42.0], ["HABERDASHER", 1, 23.0, 33.0], ["MILLINERY", 1, 33.5, 42.0]]

var kit := M23Kit.new()
var front := M23Facade.new()
var hands: Array[Node3D] = []             # the clock's hands, all four faces: [minute, hour] pairs
var horn_tops: Array[Vector3] = []       # where each horn's sound comes from
var horn_lamps: Array[OmniLight3D] = []
var horn_boxes: Array[Vector3] = []      # the junction box at the foot of each
var cage: Node3D                          # the Exchange's builders' hoist
var jacks: Array[Label3D] = []           # the switchboard's six
var lamp_lights: Array[OmniLight3D] = []
var train: Node3D
var engine_steam: CPUParticles3D
var streetcar: Node3D
var cards: Array[Vector3] = []           # where the three request cards are left
var font: Font
var _t := 0.0
var _drift := 0.0

func setup() -> void:
	add_to_group("dust")
	data = {"n": 2, "x0": -2000.0, "z0": -2000.0, "cell": 4000.0}
	heights = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	font = load("res://fonts/m23_playfair.woff2")
	_light()
	set_dusk(0.12)
	env.adjustment_contrast = 1.18
	env.adjustment_saturation = 1.08
	M23Facade.light(0.85, 0.0, Color(0.6, 0.45, 0.33), Color(0.84, 0.64, 0.47))
	_ground()
	_streets()
	_blocks()
	_station()
	_exchange()
	_hotel()
	_plaza()
	_tower()
	_bandstand()
	_newsstand()
	_lamps()
	_traffic()
	_train()
	_edge()
	front.commit(self, "Fronts")
	kit.commit(self, "City")

func set_dusk(v: float) -> void:
	super(v)
	env.fog_density = lerpf(0.0008, 0.0015, dusk)

## Nothing here's on a slope: the town's been laid down flat.
func height(_x: float, _z: float) -> float:
	return 0.0

# ---- the ground: Martian sand past the kerbs, under everything ---------------------------------------------------------
func _ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 48
	var size := 900.0
	var h := func(x: float, z: float) -> float:
		# flat where the town is, dunes beyond it, rising into hills a long way off
		var away := maxf(absf(x) - EDGE - 6.0, maxf(z - SOUTH - 4.0, NORTH - 8.0 - z))
		var k := smoothstep(0.0, 120.0, away)
		return k * (2.5 * sin(x * 0.031 + z * 0.017) + 1.6 * sin(z * 0.052 - x * 0.012) + 22.0 * smoothstep(120.0, 420.0, away))
	for j in n:
		for i in n:
			var q := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			for c: Vector2 in q:
				var x := (c.x / n - 0.5) * size
				var z := (c.y / n - 0.5) * size - 30.0
				var y: float = h.call(x, z) - 0.02
				var nx: float = h.call(x - 1.0, z) - h.call(x + 1.0, z)
				var nz: float = h.call(x, z - 1.0) - h.call(x, z + 1.0)
				st.set_normal(Vector3(nx, 2.0, nz).normalized())
				# grit near the town (green), bare rock further out (red), open sky everywhere (blue)
				st.set_color(Color(clampf(absf(y) * 0.05, 0.0, 0.7), 0.55, 1.0, 0.0))
				st.add_vertex(Vector3(x, y, z))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	for k in ["dust", "ripple", "gravel", "strata"]:
		m.set_shader_parameter(k, load("res://textures/g_%s.png" % k))
	m.set_shader_parameter("macro", load("res://textures/macro.png"))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	ground = mi
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(400, 1, 400)
	c.shape = s
	c.position = Vector3(0, -0.5, -30)
	b.add_child(c)
	add_child(b)
	# the edge of the dream: you can't walk out of a song
	for q: Array in [[Vector3(EDGE + 1.0, 10, -34), Vector3(2, 40, 180)], [Vector3(-EDGE - 1.0, 10, -34), Vector3(2, 40, 180)],
			[Vector3(0, 10, SOUTH + 1.0), Vector3(80, 40, 2)], [Vector3(0, 10, NORTH - 1.0), Vector3(80, 40, 2)]]:
		var w := StaticBody3D.new()
		var wc := CollisionShape3D.new()
		var ws := BoxShape3D.new()
		ws.size = q[1]
		wc.shape = ws
		w.add_child(wc)
		add_child(w)
		w.position = q[0]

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
	# the station's forecourt
	kit.box("flags", Vector3(0, 0.07, STATION_Z + 9.0), Vector3(46.0, 0.14, 14.0))

# ---- the blocks either side of the avenue ------------------------------------------------------------------------------
func _blocks() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1923
	# [west/east, z from, z to, floors, walling]
	var rows := [[-1, -66.0, -40.0, 3, "stucco"], [1, -66.0, -40.0, 4, "brick"], [-1, -8.0, 14.0, 4, "ashlar"], [1, -8.0, 14.0, 3, "brick_dark"],
		[-1, 22.0, 44.0, 3, "brick_tan"], [1, 22.0, 44.0, 3, "stucco_rose"]]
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

func _sign(text: String, at: Vector3, n: Vector3, size: float, col := Color(0.93, 0.8, 0.5)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 96
	l.pixel_size = size * 0.0062
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.visibility_range_end = 70.0
	add_child(l)
	l.position = at
	l.rotation.y = atan2(n.x, n.z)
	return l

# ---- Union Station, across the top of the avenue -----------------------------------------------------------------------
func _station() -> void:
	var z := STATION_Z
	var depth := 4.0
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
	kit.box("copper", Vector3(0, 7.2, pz + 1.0), Vector3(54.0, 0.2, 14.0))
	kit.box("iron", Vector3(0, 6.95, pz + 5.8), Vector3(54.0, 0.3, 0.2))
	kit.box("timber", Vector3(0, -0.05, pz - 3.0), Vector3(60.0, 0.1, 6.0))
	for side: float in [-1.0, 1.0]:
		kit.box("iron", Vector3(0, 0.08, pz - 3.0 + side * 0.72), Vector3(60.0, 0.12, 0.08))
	kit.wall("brick_dark", Vector3(0, 4.0, pz - 7.0), Vector3(56.0, 8.0, 1.0))
	kit.wall("brick_dark", Vector3(-27.5, 4.0, (pz + z) * 0.5 - 3.0), Vector3(1.0, 8.0, 30.0))
	kit.wall("brick_dark", Vector3(27.5, 4.0, (pz + z) * 0.5 - 3.0), Vector3(1.0, 8.0, 30.0))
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
	# the office along the avenue, brick, open-fronted while they build
	kit.wall("brick", Vector3(-11.5, 2.0, -31.0), Vector3(7.0, 4.0, 1.0))
	kit.wall("brick", Vector3(-14.5, 2.0, -20.5), Vector3(1.0, 4.0, 22.0))
	kit.box("brick", Vector3(-11.5, 4.3, -20.5), Vector3(7.0, 0.6, 22.0))
	kit.box("oak", Vector3(-11.5, 0.12, -20.5), Vector3(6.0, 0.04, 21.0))
	_sign("THE MERIDIAN EXCHANGE", Vector3(-7.85, 3.7, -20.5), Vector3(1, 0, 0), 0.62)
	_sign("TELEPHONES  ·  OPENING 1924", Vector3(-7.85, 3.15, -20.5), Vector3(1, 0, 0), 0.32)
	# the frame: columns every 5.5 m, beams at every floor, four floors of it, and planks on the third
	var levels := 4
	for i in 5:
		for j in 5:
			var x := lerpf(x0, x1, i / 4.0)
			var z := lerpf(z0, z1, j / 4.0)
			if x > -15.0 and z > -31.5 and z < -9.5 and j > 0 and j < 4:
				continue                       # not through the office
			_ibeam(Vector3(x, 0, z), Vector3(x, levels * 4.0 + 0.4, z), 0.28)
	for f in range(1, levels + 1):
		var y := f * 4.0
		for j in 5:
			var z := lerpf(z0, z1, j / 4.0)
			_ibeam(Vector3(x0, y, z), Vector3(x1, y, z), 0.24)
		for i in 5:
			var x := lerpf(x0, x1, i / 4.0)
			_ibeam(Vector3(x, y, z0), Vector3(x, y, z1), 0.24)
	# the deck Kepler's on, and the crane on top
	kit.wall("timber", Vector3(-14.5, 12.08, -14.5), Vector3(11.0, 0.16, 9.0))
	kit.box("timber", Vector3(-22.0, 8.08, -20.0), Vector3(10.0, 0.16, 12.0))
	_ibeam(Vector3(-25.0, 16.4, -26.0), Vector3(-25.0, 22.0, -26.0), 0.22)
	_ibeam(Vector3(-25.0, 21.6, -26.0), Vector3(-11.0, 21.6, -26.0), 0.18)
	kit.rod("iron", Vector3(-11.5, 21.5, -26.0), Vector3(-11.5, 17.0, -26.0), 0.015)
	kit.box("steel", Vector3(-11.5, 16.8, -26.0), Vector3(0.9, 0.3, 0.3))
	for s: float in [-1.0, 1.0]:
		kit.rod("iron", Vector3(-25.0, 22.0, -26.0), Vector3(-25.0 + s * 6.0, 16.4, -26.0 + s * 3.0), 0.02)
	# the hoist: a cage on a rope between two guides, from the pavement to the deck
	for s: float in [-1.0, 1.0]:
		_ibeam(Vector3(HOIST.x + s * 0.95, 0, HOIST.z - 0.95), Vector3(HOIST.x + s * 0.95, 14.5, HOIST.z - 0.95), 0.12)
	kit.box("steel", Vector3(HOIST.x, 14.6, HOIST.z - 0.95), Vector3(2.4, 0.3, 0.3))
	cage = Node3D.new()
	add_child(cage)
	cage.position = Vector3(HOIST.x, DECK.y, HOIST.z)
	var ck := M23Kit.new()
	ck.wall("timber", Vector3(0, -0.06, 0), Vector3(1.8, 0.12, 1.8))
	for cx: float in [-0.85, 0.85]:
		for cz: float in [-0.85, 0.85]:
			ck.box("steel", Vector3(cx, 1.1, cz), Vector3(0.06, 2.2, 0.06))
	for y: float in [1.1, 2.2]:
		ck.box("steel", Vector3(0, y, -0.85), Vector3(1.76, 0.06, 0.06))
		ck.box("steel", Vector3(-0.85, y, 0), Vector3(0.06, 0.06, 1.76))
		ck.box("steel", Vector3(0.85, y, 0), Vector3(0.06, 0.06, 1.76))
	ck.box("steel", Vector3(0, 2.2, 0), Vector3(1.8, 0.06, 1.8))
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
	kit.wall("oak", p + Vector3(-0.45, 0.5, 0), Vector3(0.9, 1.0, 2.4))
	kit.box("mahogany", p + Vector3(-0.15, 1.02, 0), Vector3(1.4, 0.06, 2.5))
	kit.box("oak", p + Vector3(-0.75, 1.75, 0), Vector3(0.3, 1.5, 2.4))
	kit.box("black", p + Vector3(-0.59, 1.75, 0), Vector3(0.02, 1.3, 2.2))
	kit.box("oak", p + Vector3(-0.75, 2.55, 0), Vector3(0.42, 0.12, 2.5))
	for i in 6:
		var z := p.z - 0.9 + i * 0.36
		kit.cyl("brass", Vector3(p.x - 0.58, 1.55, z), 0.05, 0.03, 8, Basis(Vector3.BACK, PI * 0.5))
		var l := Label3D.new()
		l.font = font
		l.text = "W"
		l.font_size = 64
		l.pixel_size = 0.0028
		l.modulate = Color(0.95, 0.86, 0.6)
		l.shaded = false
		l.fixed_size = false
		add_child(l)
		l.position = Vector3(p.x - 0.57, 1.85, z)
		l.rotation.y = PI * 0.5
		jacks.append(l)
		kit.rod("black", Vector3(p.x - 0.1, 1.06, z), Vector3(p.x - 0.4, 1.3, z + 0.1), 0.012)
		kit.cyl("brass", Vector3(p.x - 0.1, 1.05, z), 0.03, 0.06, 6)
	# the operator's stool, her headset on the hook, and the lamp
	kit.cyl("oak", p + Vector3(0.6, 0, 0.3), 0.2, 0.62, 10)
	kit.box("black", p + Vector3(-0.6, 2.25, 0.95), Vector3(0.1, 0.18, 0.04))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.48)
	lamp.light_energy = 1.6
	lamp.omni_range = 5.0
	add_child(lamp)
	lamp.position = p + Vector3(0.2, 2.6, 0)

# ---- the Hotel Royale, with WMRD on its roof -----------------------------------------------------------------------------
func _hotel() -> void:
	var x0 := WALK
	var x1 := EDGE - 2.0
	var z0 := -32.0
	var z1 := -9.0
	var h := 6 * 4.0
	kit.wall("brick_tan", Vector3((x0 + x1) * 0.5, h * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, h, z1 - z0))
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
	_sign("HOTEL ROYALE", Vector3(x0 - 0.2, h + 2.3, (z0 + z1) * 0.5), Vector3(-1, 0, 0), 1.4, Color(0.98, 0.84, 0.5))
	# the station's mast, its aerial strung to the next roof, and the studio's little hut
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
	_sign("W M R D", m + Vector3(0, 19.4, 0.0), Vector3(-1, 0, 0), 1.2, Color(1.0, 0.55, 0.3))
	var beacon := OmniLight3D.new()
	beacon.light_color = Color(1.0, 0.4, 0.25)
	beacon.light_energy = 2.0
	beacon.omni_range = 9.0
	add_child(beacon)
	beacon.position = m + Vector3(0, 18.4, 0)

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
			kit.box("hedge", lc + Vector3(s * 7.9, 0.45, 0), Vector3(0.7, 0.9, 7.0))
		kit.box("hedge", lc + Vector3(0, 0.45, 3.2 * q.y), Vector3(16.0, 0.9, 0.7))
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
	cards.append(fc + Vector3(0.6, 1.24, 0.3))

func _bench(at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	kit.box("oak", at + b * Vector3(0, 0.45, 0), Vector3(2.0, 0.06, 0.45), yaw)
	kit.box("oak", at + b * Vector3(0, 0.82, -0.22), Vector3(2.0, 0.4, 0.05), yaw)
	for s: float in [-0.85, 0.85]:
		kit.box("iron", at + b * Vector3(s, 0.22, 0), Vector3(0.06, 0.45, 0.48), yaw)

# ---- the clock tower, in the middle of it all, at a quarter to twelve ----------------------------------------------------
func _tower() -> void:
	var p := TOWER
	kit.wall("ashlar_grey", p + Vector3(0, 0.5, 0), Vector3(5.6, 1.0, 5.6))
	kit.wall("ashlar", p + Vector3(0, 9.0, 0), Vector3(3.8, 18.0, 3.8))
	for s in 4:
		var n := Vector3(sin(s * PI * 0.5), 0, cos(s * PI * 0.5))
		var t := Vector3.UP.cross(n)
		front.add(M23Facade.QUOIN, p + n * 1.93 + t * 1.6 + Vector3.UP * 9.0, n, 0.6, 16.0, 0.2, M23Facade.STONE, 0)
		front.add(M23Facade.QUOIN, p + n * 1.93 - t * 1.6 + Vector3.UP * 9.0, n, 0.6, 16.0, 0.2, M23Facade.STONE, 1)
		front.add(M23Facade.SASH, p + n * 1.93 + Vector3.UP * 7.0, n, 0.7, 1.6, 0.4 + s * 0.1, M23Facade.CREAM, 1)
		_clock(p + n * 1.95 + Vector3.UP * 15.6, n, 1.25)
	# a door on the south side, a ledge for the last of the request cards
	front.add(M23Facade.DOOR, p + Vector3(0, 1.5, 1.93), Vector3(0, 0, 1), 1.2, 2.2, 0.5, M23Facade.OXBLOOD, 0)
	kit.box("limestone", p + Vector3(0, 1.08, 2.15), Vector3(1.6, 0.12, 0.5))
	cards.append(p + Vector3(0.4, 1.16, 2.2))
	kit.box("limestone", p + Vector3(0, 18.2, 0), Vector3(4.4, 0.4, 4.4))
	for s in 4:
		var a := s * PI * 0.5
		kit.cyl("limestone", p + Vector3(sin(a) * 1.6 + cos(a) * 1.6, 18.4, cos(a) * 1.6 - sin(a) * 1.6), 0.18, 3.0, 8)
	kit.box("limestone", p + Vector3(0, 21.5, 0), Vector3(4.2, 0.35, 4.2))
	kit.cone("copper", p + Vector3(0, 21.7, 0), 2.1, 4.4, 8)
	kit.rod("iron", p + Vector3(0, 26.0, 0), p + Vector3(0, 28.0, 0), 0.03)
	kit.ball("brass", p + Vector3(0, 26.2, 0), 0.22)

# ---- the bandstand ------------------------------------------------------------------------------------------------------
func _bandstand() -> void:
	var p := BANDSTAND
	var r := 4.2
	kit.cyl("limestone", p, r, 0.9, 8)
	kit.cyl("deck", p + Vector3(0, 0.9, 0), r - 0.1, 0.04, 8)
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
	kit.cone("enam_red", p + Vector3(0, 4.1, 0), r + 0.4, 2.0, 8)
	kit.ball("brass", p + Vector3(0, 6.15, 0), 0.2)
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

# ---- the newsstand, at the corner of Exchange Street --------------------------------------------------------------------
func _newsstand() -> void:
	var p := NEWSSTAND
	kit.wall("enam_green", p + Vector3(0.35, 0.55, 0), Vector3(1.0, 1.1, 2.6))
	kit.box("enam_green", p + Vector3(0.55, 1.6, 0), Vector3(0.6, 1.0, 2.6))
	kit.box("enam_green", p + Vector3(0.1, 2.3, 0), Vector3(1.8, 0.12, 3.0))
	for z: float in [-1.25, 1.25]:
		kit.box("enam_green", p + Vector3(0.35, 1.5, z), Vector3(1.0, 1.8, 0.08))
	for i in 5:
		kit.box("enam_cream", p + Vector3(-0.1, 1.14 + (i % 2) * 0.02, -0.9 + i * 0.42), Vector3(0.36, 0.04 + 0.02 * (i % 3), 0.28))
	_sign("HERALD", p + Vector3(-0.22, 2.0, 0), Vector3(-1, 0, 0), 0.5, Color(0.95, 0.88, 0.62))
	var bill := _sign("MAN  WALKS\nON  MARS", p + Vector3(-0.21, 1.6, 0.72), Vector3(-1, 0, 0), 0.2, Color(0.1, 0.08, 0.06))
	bill.name = "Headline"
	kit.box("enam_cream", p + Vector3(-0.2, 1.6, 0.72), Vector3(0.02, 0.42, 0.9))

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
		kit.cyl("iron", p, 0.16, 0.5, 8)
		kit.cyl("iron", p + Vector3(0, 0.5, 0), 0.08, 4.0, 8)
		kit.rod("iron", p + Vector3(0, 4.2, 0), p + Vector3(0, 4.5, 0.0), 0.06)
		kit.box("black", p + Vector3(0, 4.62, 0), Vector3(0.36, 0.3, 0.36))
		kit.cone("black", p + Vector3(0, 4.77, 0), 0.32, 0.3, 4)
		kit.ball("enam_cream", p + Vector3(0, 4.62, 0), 0.15)
	for i in HORNS.size():
		var p: Vector3 = HORNS[i]
		# the horn faces the avenue, or the middle of the plaza
		var to := Vector3(-signf(p.x), 0, 0) if absf(p.x) < 10.0 else (Vector3(-p.x, 0, -p.z + 3.0)).normalized()
		var top := p + Vector3(0, 3.9, 0)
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
		var bx := p + side * 0.35 + Vector3(0, 1.1, 0)
		kit.box("enam_green", bx, Vector3(0.36, 0.5, 0.36))
		kit.box("brass", bx + Vector3(0, 0.3, 0), Vector3(0.4, 0.06, 0.4))
		horn_boxes.append(bx)

## The horn's lamp, lit while it's on the air.
func horn_on(i: int, on: bool) -> void:
	if i >= 0 and i < horn_lamps.size():
		create_tween().tween_property(horn_lamps[i], "light_energy", 2.2 if on else 0.0, 0.25)

# ---- traffic: a streetcar at its stop, a Model T at the kerb, a delivery wagon, a horse --------------------------------
func _traffic() -> void:
	streetcar = Node3D.new()
	add_child(streetcar)
	streetcar.position = Vector3(0, 0, -58.0)
	var k := M23Kit.new()
	var sf := M23Facade.new()
	var L := 12.0
	k.wall("enam_red", Vector3(0, 1.45, 0), Vector3(2.5, 1.9, L))
	k.box("enam_cream", Vector3(0, 2.75, 0), Vector3(2.4, 0.7, L - 0.6))
	k.box("enam_red", Vector3(0, 3.25, 0), Vector3(2.6, 0.12, L + 0.2))
	k.box("enam_red", Vector3(0, 3.45, 0), Vector3(1.4, 0.3, L - 2.0))
	k.box("black", Vector3(0, 0.45, 0), Vector3(2.0, 0.5, L - 1.6))
	for s: float in [-1.0, 1.0]:
		for i in 8:
			sf.add(M23Facade.INWIN, Vector3(s * 1.27, 2.6, -L * 0.5 + 0.9 + i * 1.46), Vector3(s, 0, 0), 1.05, 0.9, 0.3 + i * 0.05, M23Facade.CREAM)
		for e: float in [-1.0, 1.0]:
			k.cyl("black", Vector3(s * 0.72, 0.42, e * (L * 0.5 - 1.6)), 0.42, 0.12, 14, Basis(Vector3.BACK, PI * 0.5).rotated(Vector3.UP, 0))
	k.rod("black", Vector3(0, 3.6, 2.0), Vector3(0, 7.2, -3.5), 0.03)
	k.box("brass", Vector3(0, 3.0, L * 0.5 + 0.05), Vector3(0.9, 0.3, 0.05))
	k.commit(streetcar, "Streetcar")
	sf.commit(streetcar, "StreetcarFronts")
	var sign := _sign("FOUNDERS AVE  ·  WHARF", Vector3(0, 3.05, -58.0 + L * 0.5 + 0.1), Vector3(0, 0, 1), 0.28, Color(0.12, 0.1, 0.08))
	sign.reparent(streetcar)
	# the overhead wire it was on
	kit.rod("iron", Vector3(0, 7.2, STATION_Z), Vector3(0, 7.2, PLAZA.position.y), 0.012)
	for z in range(-80, -8, 16):
		kit.rod("iron", Vector3(-6.2, 6.0, z), Vector3(6.2, 7.3, z), 0.01)
	# a Model T, parked, a long time ago: its tub and seats, the bonnet and brass radiator, mudguards and running boards,
	# a windscreen, the hood up on its bows, wooden-spoked wheels
	var t := Vector3(5.0, 0, -30.0)
	var tk := M23Kit.new()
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

# ---- the Harbor Line's train at the platform: a 4-4-0, its tender and one coach ----------------------------------------
func _train() -> void:
	train = Node3D.new()
	train.name = "Train"
	add_child(train)
	train.position = Vector3(6.0, 0, PLATFORM_Z - 3.0)
	var k := M23Kit.new()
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
	# the coach
	var cx := -15.5
	k.wall("enam_green", Vector3(cx, 2.0, 0), Vector3(12.0, 2.4, 2.8))
	k.box("enam_green", Vector3(cx, 3.35, 0), Vector3(12.2, 0.3, 3.0))
	k.box("enam_cream", Vector3(cx, 3.6, 0), Vector3(10.0, 0.3, 1.6))
	k.box("black", Vector3(cx, 0.6, 0), Vector3(11.0, 0.6, 2.2))
	for s: float in [-1.0, 1.0]:
		for i in 2:
			k.cyl("black", Vector3(cx - 4.0 + i * 8.0, 0.48, s * 0.95), 0.46, 0.12, 12, Basis(Vector3.RIGHT, PI * 0.5))
		for i in 9:
			tf.add(M23Facade.INWIN, Vector3(cx - 5.0 + i * 1.25, 2.4, s * 1.42), Vector3(0, 0, s), 0.85, 0.9, 0.2 + i * 0.07, M23Facade.CREAM)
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

# ---- where the song runs out: the street stops, and pieces of it hang over the sand -------------------------------------
func _edge() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var k := M23Kit.new()
	k.shadows = false
	for i in 26:
		var a := r.randf_range(-PI, PI)
		var d := r.randf_range(70.0, 150.0)
		var c := Vector3(sin(a) * d * 0.7, r.randf_range(4.0, 26.0), -30.0 + cos(a) * d)
		if absf(c.x) < EDGE + 10.0 and c.z > NORTH - 10.0 and c.z < SOUTH + 10.0:
			continue
		var s := Vector3(r.randf_range(3.0, 9.0), r.randf_range(2.0, 7.0), r.randf_range(0.6, 3.0))
		var yaw := r.randf_range(-PI, PI)
		k.box(["ashlar", "brick", "stucco", "brick_tan", "setts", "flags"][i % 6], c, s, yaw)
		# with a window in it, or a lamppost, or a length of kerb
		if i % 3 == 0:
			k.cyl("iron", c + Vector3(0, s.y * 0.5, 0), 0.08, 4.0, 6)
		elif i % 3 == 1:
			k.box("limestone", c - Vector3(0, s.y * 0.5 + 0.1, 0), Vector3(s.x, 0.2, s.z + 0.3), yaw)
	k.commit(self, "Edge")
	# the far end of the avenue: the setts break up into the sand
	for i in 14:
		var z := SOUTH - 4.0 + r.randf_range(-2.0, 6.0)
		kit.box("setts", Vector3(r.randf_range(-6.0, 6.0), r.randf_range(-0.12, 0.0), z), Vector3(r.randf_range(0.8, 2.4), 0.16, r.randf_range(0.6, 1.6)), r.randf_range(-0.5, 0.5))

func _process(dt: float) -> void:
	_t += dt
	_drift += dt
	if cage:
		var rope := get_node_or_null("Rope") as MeshInstance3D
		if rope:
			var top := 14.5
			rope.position = Vector3(HOIST.x, (top + cage.position.y + 2.2) * 0.5, HOIST.z)
			rope.scale = Vector3(1, maxf(0.05, top - cage.position.y - 2.2), 1)
