extends Level
## Chapter 8, "Ares Actual". There's a ship. It wants power, a crew, and one voice on the radio, and you've got a big voice.
## So you talk, and they come to you instead. Then you have to stop, and get to the ship, and be believed.

const SPEECH := ["b01", "b02", "b03", "b04", "b05", "b06", "b07", "b08", "b09", "b10", "b11", "b12", "b13", "b14", "b15", "b16", "b17", "b18"]
# after this many lines, somebody's aboard: [line, who, what Gary says]
const ABOARD := [[4, "zebra", "a31"], [7, "kepler", "a32"], [9, "reg", "a33"], [12, "buttons", "a34"], [15, "nibs", "a35"], [18, "", "a36"]]
const HALF := 9
const TRUTH := ["a60", "a61", "a62", "a63", "a64"]
const DOOR := {"a53": ["\"It's me!\"", "x10"], "a54": ["\"Everything's fine!\"", "x2"], "a55": ["\"Ask me something!\"", "x7"]}
# the copies that follow him about, once he's stopped
const ENCORE := ["c9", "c10", "c11"]
const ORDER_ := ["buttons", "zebra", "nibs", "kepler", "reg"]

var stage := 0                            # 0 round the hatch, 1 the board, 2 the talk, 3 not a word, 4 the tunnel, 5 the door, 6 it clicked, 7 in
var hall: Hall
var tube: Tube
var outside: Outside
var board: Board
var arms: Arms
var crew := {}
var things := {}
var hosts: Array[Host] = []
var gone := []
var phone: Node3D
var line := 0                             # how far through the speech
var truth := 0
var tried := []
var answered := 0                         # how many times he's talked to the thing that isn't Mission Control
var aboard := []
var _walkers: Array = []                  # [body, places to go, how fast]
var _loops := {}
var _busy := false
var _lamp: SpotLight3D
var _grid: AStarGrid2D
var _below := 0                           # how many are still to come up the ladder
var _climber: Host
var _going := ""                          # the line he's in the middle of
var _going_t := 0.0
var _going_l := 0.0
var _gap := 0.0
var _ring := []                           # what Gary's waiting to say
var _ringing := false
var _encore := 0.0
var _speaker: Host
var _fake := 0
var _fake_t := 0.0
var _fake_on := false
var _fake_at: Vector3
var _asked := false
var _thumbed := false
var _snap := 0.0
var _voice_wait := 0.0
var _hush_t := 0.0
var _boxes: Array[Vector3] = []

func _ready() -> void:
	chapter = "actual"
	base("ares")
	process_priority = 5
	places.ares = player
	for k in ["kepler", "nibs", "reg"]:
		if bool(Game.progress.done.get("lost_" + k, false)):
			gone.append(k)
	Voice.started.connect(_mouths)
	arms = Arms.new()
	arms.player = player
	player.cam.add_child(arms)
	hud.claims = {}
	hud.vitals = []
	for b in ["radio", "ability", "thumb"]:
		hud.touch.buttons[b][3] = false
	hud.touch.buttons.ability[0] = "TALK"
	var cp := Game.checkpoint
	match cp:
		0: _morning()
		1: _at_the_board()
		2, 3, 4: _on_stage(cp)
		5: _under()
		_: _at_the_ship()

func _exit_tree() -> void:
	Voice.thin_air(false)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if crew.has(l.who) and is_instance_valid(crew[l.who]):
		crew[l.who].say(id)
	if outside and outside.faces.has(l.who):
		outside.faces[l.who].say(id)

func _here(k: String) -> bool:
	return not k in gone

func loop_(k: String, n: String, db: float, bus := "World", on: Node = null) -> void:
	if Game.testing:
		return
	if not _loops.has(k) or not is_instance_valid(_loops[k]):
		_loops[k] = Sfx.loop(n, on if on else self, db, bus)

func hush_(k: String, secs := 0.8) -> void:
	if _loops.has(k) and is_instance_valid(_loops[k]):
		var p: Node = _loops[k]
		var t := create_tween()
		t.tween_property(p, "volume_db", -60.0, secs)
		t.tween_callback(p.queue_free)
	_loops.erase(k)

func _headlamp(energy: float, reach := 14.0) -> void:
	if _lamp == null or not is_instance_valid(_lamp):
		_lamp = SpotLight3D.new()
		_lamp.light_color = Color(1.0, 0.93, 0.80)
		_lamp.spot_angle = 34.0
		_lamp.spot_attenuation = 0.8
		_lamp.light_specular = 2.0             # tells the ship's walls this one lights them properly
		_lamp.position = Vector3(0.12, 0.10, -0.05)
		player.cam.add_child(_lamp)
	_lamp.spot_range = reach
	create_tween().tween_property(_lamp, "light_energy", energy, 0.6)

## Down the wire. Nothing that listens to the air can hear a wire.
func ring(id: String) -> void:
	if phone:
		await Voice.speak(id, phone, "Radio", 2.0)
	else:
		await Voice.speak(id, null, "Radio")

# ---- the hall ----------------------------------------------------------------------------------------------------------

func _build_hall() -> void:
	hall = Hall.new()
	add_child(hall)
	Gnome.hide_in(self, hall)
	player.surface = "hull"
	air_of("air_hall")
	Voice.thin_air(false)
	for b: Dictionary in hall.bones:
		if not b.got:
			b.node.visible = false
	var hx := float(hall.data.hatch[0])
	var hz := float(hall.data.hatch[1])
	var hr := float(hall.data.hatch[2])
	board = Board.new()
	add_child(board)
	board.position = Vector3(3.7, 0, 59.2)
	board.rotation.y = -2.52
	Props.chest(self, Vector3(1.75, 0, 58.9), -0.95, 1.25)
	var top := Vector3(1.75, 0.594, 58.9)
	phone = (load("res://models/phone.glb") as PackedScene).instantiate()
	add_child(phone)
	for m: MeshInstance3D in phone.find_children("*", "MeshInstance3D", true, false):
		m.material_override = MarsLook.hull_material(1.2, 0.35)
	phone.position = Vector3(1.75, top.y, 58.9)
	phone.rotation.y = -2.52
	# the wire: up out of the hatch, along the floor, to the telephone, and on to the board
	var b := board.to_global(Vector3(-1.5, 0.012, 0.75))
	var w: Array[Vector3] = [Vector3(hx + 0.6, -4.0, hz + hr - 0.05), Vector3(hx + 0.6, 0.05, hz + hr - 0.05), Vector3(hx + 0.62, 0.15, hz + hr + 0.06), Vector3(hx + 0.66, 0.02, hz + hr + 0.35)]
	w.append_array([Vector3(1.0, 0.013, 57.4), Vector3(1.5, 0.013, 57.9), Vector3(2.35, 0.013, 58.0), b])
	Wire.lay(self, w, 0.009)
	Wire.lay(self, [Vector3(1.5, 0.013, 57.9), Vector3(1.45, 0.02, 58.42), Vector3(1.46, top.y * 0.6, 58.46), Vector3(1.52, top.y + 0.02, 58.60), phone.to_global(Vector3(-0.05, 0.012, -0.09))] as Array[Vector3], 0.007)
	# a rail round the hole, so that nobody's own feet decide it
	var yellow := hall._mat(Color("c89030"), 0.55, 0.3)
	var fence := StaticBody3D.new()
	add_child(fence)
	var r := hr + 0.22
	for a: Array in [[Vector3(-r, 0, -r), Vector3(r, 0, -r)], [Vector3(-r, 0, -r), Vector3(-r, 0, r)], [Vector3(r, 0, -r), Vector3(r, 0, r)]]:
		var p: Vector3 = Vector3(hx, 0, hz) + a[0]
		var q: Vector3 = Vector3(hx, 0, hz) + a[1]
		for y in [0.52, 1.02]:
			hall._part(self, hall._cube(Vector3(maxf(0.035, absf(q.x - p.x)), 0.035, maxf(0.035, absf(q.z - p.z)))), yellow, (p + q) * 0.5 + Vector3.UP * y)
		for t in [0.0, 0.5, 1.0]:
			hall._part(self, hall._cube(Vector3(0.045, 1.04, 0.045)), yellow, p.lerp(q, t) + Vector3.UP * 0.52)
		hall._block(fence, (p + q) * 0.5 + Vector3.UP * 0.6, Vector3(maxf(0.1, absf(q.x - p.x)), 1.2, maxf(0.1, absf(q.z - p.z))), 0.0)
	# open where the ladder is. Nobody goes near it until they mean to
	hall._block(fence, Vector3(hx, 0.6, hz + r), Vector3(r * 2.0, 1.2, 0.1), 0.0)
	# what's standing about in here is solid, as of today
	for a: Array in [[3.4, 3.4, 0.32, 0.9], [4.0, 3.9, 0.32, 0.9], [-3.6, 4.6, 0.55, 0.9], [-5.2, 0.5, 0.45, 1.6], [4.6, 0.5, 0.45, 1.6], [6.0, 0.55, 0.45, 1.0], [3.35, 12.05, 0.42, 0.6], [-4.8, 17.0, 0.32, 0.9], [-5.3, 17.2, 0.32, 0.9], [4.4, 24.4, 0.4, 0.8], [-3.9, 32.0, 0.42, 0.5], [3.6, 52.5, 0.22, 0.6], [-7.4, 0.6, 0.7, 1.9], [-2.4, 49.7, 0.32, 0.9], [1.75, 58.9, 0.42, 0.7]]:
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = a[2]
		s.height = a[3]
		c.shape = s
		c.position = Vector3(a[0], float(a[3]) * 0.5, a[1])
		fence.add_child(c)
	var bb := StaticBody3D.new()
	board.add_child(bb)
	hall._block(bb, Vector3(0, 1.1, 0), Vector3(2.1, 2.2, 0.42), 0.0)
	things.tp1 = _recording(Vector3(2.55, 0, 37.7), "tp1", true)
	things.tp2 = _recording(board.to_global(Vector3(1.55, 0, 0.35)), "tp2", true)
	things.tp3 = _recording(Props.top(hall.recorder_tray), "tp3", false)
	_map()

## Somebody's recorder, left where they were standing. It's a voice, so it's also something to be looked for.
func _recording(at: Vector3, id: String, box: bool) -> Thing:
	var y := at.y
	if box:
		Props.chest(self, at, 0.7, 1.0)
		_boxes.append(at)
		y += 0.475
	var base_ := Vector3(at.x,y,at.z)
	var recorder := Props.place_base(Props.put(self,"tape",base_,2.0,1.0,40.0),base_)
	var t := Thing.put(self, Props.center(recorder), "Play the recording", func(): pass, 1.7)
	t.used = func():
		t.on = false
		Sfx.ui("button", -6.0)
		Controls.buzz(16, 0.4)
		await Radio.say(id, t, {"world": true, "tape": false})
		if is_instance_valid(t) and not over:
			t.on = true
	return t

## Where there's room to walk, half a metre at a time.
func _map() -> void:
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(-25, 1, 51, 122)
	_grid.cell_size = Vector2(0.5, 0.5)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var fill := func(x0: float, z0: float, x1: float, z1: float, by := 0.42) -> void:
		for i in range(floori((x0 - by) * 2.0), ceili((x1 + by) * 2.0) + 1):
			for j in range(floori((z0 - by) * 2.0), ceili((z1 + by) * 2.0) + 1):
				if i * 0.5 > x0 - by and i * 0.5 < x1 + by and j * 0.5 > z0 - by and j * 0.5 < z1 + by and _grid.is_in_boundsv(Vector2i(i, j)):
					_grid.set_point_solid(Vector2i(i, j))
	for s: Array in hall.data.solids:
		if s[1] - s[4] * 0.5 < 1.8 and s[1] + s[4] * 0.5 > 0.2:
			fill.call(s[0] - s[3] * 0.5, s[2] - s[5] * 0.5, s[0] + s[3] * 0.5, s[2] + s[5] * 0.5)
	fill.call(-2.8, 25.2, 3.4, 27.6)                         # the one that came down
	var hz := float(hall.data.hatch[1])
	fill.call(-1.5, hz - 1.5, 1.5, hz + 1.5, 0.30)
	fill.call(2.6, 58.2, 4.8, 60.2, 0.35)
	for a: Array in [[3.4, 3.4], [4.0, 3.9], [-3.6, 4.6], [3.35, 12.05], [-5.0, 17.1], [4.4, 24.4], [-3.9, 32.0], [3.6, 52.5], [-2.4, 49.7], [1.75, 58.9]]:
		fill.call(a[0] - 0.3, a[1] - 0.3, a[0] + 0.3, a[1] + 0.3, 0.50)
	for b in _boxes:
		fill.call(b.x - 0.35, b.z - 0.35, b.x + 0.35, b.z + 0.35, 0.45)

func _cell(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0)).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)
	if not _grid.is_point_solid(c):
		return c
	for r in range(1, 9):
		var best := c
		var bd := INF
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r:
					continue
				var q := c + Vector2i(i, j)
				if _grid.is_in_boundsv(q) and not _grid.is_point_solid(q):
					var d := Vector2(q.x * 0.5 - p.x, q.y * 0.5 - p.z).length()
					if d < bd:
						bd = d
						best = q
		if bd < INF:
			return best
	return c

func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if tube:
		if outside and (from.z > 80.0 or to.z > 84.0):
			var r := PackedVector3Array([from])
			if from.z < 84.5:
				r.append(Vector3(tube._mid(84.0) + clampf(to.x - tube._mid(84.0), -3.0, 3.0), 0, 85.5))
			r.append(to)
			return r
		return tube.path(from, to, false, 82.0)
	var a := _grid.get_id_path(_cell(from), _cell(to), true)
	var o := PackedVector3Array([from])
	for i in a.size():
		if i == 0 and a.size() > 1:
			continue
		# straight runs don't need every step
		if i > 0 and i < a.size() - 1 and a[i] - a[i - 1] == a[i + 1] - a[i]:
			continue
		o.append(Vector3(a[i].x * 0.5, 0, a[i].y * 0.5))
	if not a.is_empty() and Vector2(to.x - a[-1].x * 0.5, to.z - a[-1].y * 0.5).length() < 0.6 and open_at(to):
		o.append(Vector3(to.x, 0, to.z))
	return o

func open_at(p: Vector3) -> bool:
	if tube:
		if p.z > 83.0:
			if outside == null:
				return false
			var d := Vector2(p.x - outside.ship.position.x, p.z - outside.ship.position.z)
			return d.length() > 2.75
		return absf(p.x - tube._mid(p.z)) < tube.wide(p.z) * 0.86 and p.z > (1.2 if stage == 4 else 9.0)
	return not _grid.is_point_solid(Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0)).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE))

func _crew(bare: bool) -> void:
	for k in crew:
		crew[k].queue_free()
	crew.clear()
	var mid := Vector3(hall.data.hatch[0], 0, hall.data.hatch[1])
	var spots := {"zebra": [0.50, 2.75], "buttons": [-0.32, 2.65], "reg": [1.12, 2.75], "kepler": [-0.92, 3.5], "nibs": [-1.35, 2.55]}
	for k: String in spots:
		if not _here(k):
			continue
		var a: float = spots[k][0]
		var b := CrewBody.make(k, bare)
		add_child(b)
		b.position = mid + Vector3(sin(a), 0.0, cos(a)) * float(spots[k][1])
		b.rotation.y = atan2(b.position.x - mid.x, b.position.z - mid.z)
		b.play({"zebra": "Idle_Lantern", "reg": "Idle_FoldArms"}.get(k, "Idle"), 0.8)
		b.gaze = player.cam
		crew[k] = b
		places[k] = b
	if crew.has("nibs"):
		crew.nibs.shiver = 0.005
	crew.buttons.droop = 0.1

func _morning() -> void:
	stage = 0
	Game.reach("actual", 0)
	for k in ["answered"]:
		Game.progress.done.erase(k)
	_build_hall()
	_crew(true)
	hud.playing = true
	hud.helmet = true
	hud.display = 0.0
	player.global_position = Vector3(0.3, 0.03, 52.1)
	player.face(PI, 0.02)
	player.free = true
	loop_("murmur", "murmur", -15.0, "Ship", hall.lid)
	if not Game.testing:
		Game.fade(0.0, 0.0)
		await hud.chapter_title("actual", 3.4)
	if not await crane_down(13.0, 4.2, -4.0, 6.0):
		Game.fade(1.0, 0.0)
		Game.fade(0.0, 1.6)
	await wait(1.6)
	await ring("a01")
	await wait(0.4)
	_look_at("ares")
	await say("a02")
	await wait(0.3)
	_look_at("zebra")
	await say("a03")
	await wait(0.3)
	await say("a04")
	await wait(0.3)
	var teller := "reg" if _here("reg") else "zebra"
	_look_at(teller)
	await say("a05" if teller == "reg" else "a06")
	await wait(0.3)
	var next := "nibs" if _here("nibs") else "buttons"
	_look_at(next)
	await say("a07" if next == "nibs" else "a08")
	await wait(0.4)
	_look_at("zebra")
	await say("a09")
	await wait(0.7)
	_look_at("buttons")
	await say("a10")
	await wait(0.8)
	_look_at("ares")
	await say("a11")
	await wait(0.6)
	await say("a12")
	await wait(0.3)
	await say("a13")
	await wait(0.6)
	if _here("reg"):
		await say("a14")
		await wait(0.3)
		await say("a15")
		await wait(0.6)
	if _here("nibs"):
		_look_at("ares")
		await say("a16")
		await wait(0.4)
		await say("a17")
		await wait(0.6)
	if _here("kepler"):
		await say("a18")
		await wait(0.5)
	await say("a19")
	arms.show_thumb = 1.0
	for k: String in crew:
		var b: CrewBody = crew[k]
		create_tween().tween_method(func(v: float): b.aims.r = [Vector3(0.35, -0.55, -0.75), Vector3(0.0, 0.62, -0.78), v], 0.0, 1.0, 0.5 + randf() * 0.5)
	await wait(2.0)
	arms.show_thumb = 0.0
	if over:
		return
	await Game.fade(1.0, 0.35)
	_crew(false)
	Sfx.ui("latch", -8.0)
	Sfx.ui("latch", -10.0, 1.2)
	_off_they_go()
	await wait(0.5)
	Game.fade(0.0, 0.6)
	_to_the_board()

func _look_at(k: String) -> void:
	for c: String in crew:
		crew[c].gaze = player.cam if k == "ares" else (crew[k] if c != k else player.cam)

## Down the hall and out by the little lock, and not a word.
func _off_they_go() -> void:
	hall.open_door(1.0)
	var n := 0
	for k: String in ["zebra", "reg", "buttons", "nibs", "kepler"]:
		if not crew.has(k):
			continue
		var b: CrewBody = crew[k]
		b.aims = {}
		b.gaze = null
		b.position = Vector3([2.6, 3.4, 2.9, 3.6, 3.0][n], 0, 50.4 - n * 1.25)
		b.rotation.y = 0.0
		var off := [0.25, -0.35, 0.3, -0.2, 0.1][n] as float
		_walkers.append([b, [Vector3(4.6 + off, 0, 43.0), Vector3(4.6 + off, 0, 28.6), Vector3(5.6 + off * 0.5, 0, 26.0), Vector3(5.6 + off * 0.5, 0, 23.0), Vector3(1.4 + off, 0, 18.0), Vector3(off * 0.6, 0, 6.0), Vector3(0, 0, 0.6), Vector3(0, 0, -2.6)], 1.75])
		n += 1

func _walk(dt: float) -> void:
	for w: Array in _walkers.duplicate():
		var b: CrewBody = w[0]
		if not is_instance_valid(b) or w[1].is_empty():
			_walkers.erase(w)
			continue
		var to: Vector3 = w[1][0]
		var d := to - b.position
		if d.length() < 0.12:
			w[1].remove_at(0)
			continue
		b.position += d.normalized() * minf(d.length(), float(w[2]) * dt)
		b.rotation.y = lerp_angle(b.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * 5.0))
		if b.position.z < -0.9:
			b.visible = false
			for k in crew.keys():
				if crew[k] == b:
					crew.erase(k)
			b.queue_free()
			_walkers.erase(w)

# ---- the board ---------------------------------------------------------------------------------------------------------

func _at_the_board() -> void:
	_build_hall()
	loop_("murmur", "murmur", -15.0, "Ship", hall.lid)
	hall.open_door(0.05)
	player.global_position = Vector3(1.9, 0.03, 53.4)
	player.face(PI - 0.35, 0.0)
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 1.0)
	_to_the_board()

func _to_the_board() -> void:
	stage = 1
	Game.reach("actual", 1)
	hud.playing = true
	hud.helmet = true
	hud.display = 1.0
	player.free = true
	hud.claims = {"AIR": "ROOM", "MORALE": "HIGH", "WIRE": "0 OF 9"}
	for l: Array in Board.LOADS:
		var k: String = l[0]
		things[k] = Thing.put(self, board.to_global(board.spots[k]), "Cut the %s" % k, _throw.bind(k), 1.75)
	_horns()
	await wait(2.6)
	await say("a20")
	await wait(0.5)
	await say("a21")
	await wait(0.6)
	if board.left() < 1:
		await ring("a22")
	if stage == 1 and board.left() < Board.WANT:
		hud.tell("Pull the levers until the needle passes nine, at the red end. The ship needs nine.", 6.0)

## Up out of the hatch: thirty years of the same twelve things.
func _horns() -> void:
	var said := ["ring10", "ring2", "ring12", "ring4", "ring9", "ring6"]
	var n := 0
	while stage == 1 and board and board.on.horns and not over:
		await Voice.speak(said[n % said.size()], hall.lid, "Ship", -5.0)
		n += 1
		await wait(1.6)

func _throw(k: String) -> void:
	if stage != 1 or _busy:
		return
	board.throw(k)
	var on: bool = board.on[k]
	things[k].label = ("Cut the %s" if on else "Put the %s back") % k
	Sfx.at("breaker", things[k].global_position, 0.0, 1.0 if on else 0.86)
	Controls.buzz(34, 0.6)
	hud.claims["WIRE"] = "%d OF 9" % mini(9, board.left())
	match k:
		"lamps":
			_headlamp(0.0 if on else 1.6)
			create_tween().tween_method(func(v: float): hall.set_.set_power(1.0, v), 0.5 if on else 1.0, 1.0 if on else 0.5, 0.5)
		"air":
			Voice.thin_air(not on)
			hud.claims["AIR"] = "ROOM" if on else "SUIT ONLY"
			Sfx.ui("air_in" if on else "air_out", -10.0)
			if on:
				hush_("breath")
			else:
				loop_("breath", "breath", -25.0, "Suit")
		"heat":
			hud.claims["HEAT"] = "ON" if on else "NONE"
			for p: GPUParticles3D in hall.find_children("*", "GPUParticles3D", true, false):
				if p.amount == 34:
					p.emitting = on
		"crane": Sfx.at("power_down" if not on else "power_up", Vector3(1.8, 14, 36.5), -6.0)
		"horns":
			if on:
				loop_("murmur", "murmur", -15.0, "Ship", hall.lid)
				_horns()
			else:
				hush_("murmur", 0.25)
				Voice.hush(hall.lid)
				Sfx.at("power_down", hall.lid.global_position, 0.0, 0.8)
	_needle_talk()

func _needle_talk() -> void:
	var n := board.left()
	if n >= Board.WANT:
		_busy = true
		await wait(1.5)
		if board.left() < Board.WANT:
			_busy = false
			return
		_it_hums()
		return
	if n > 0 and once("bit"):
		_ring.append("a23")
	elif n > 4 and once("more"):
		_ring.append("a24")

func _it_hums() -> void:
	for l: Array in Board.LOADS:
		things[l[0]].on = false
	while _ringing or not _ring.is_empty():
		await get_tree().process_frame
	hud.tell("", 0.1)
	await ring("a25")
	await wait(0.8)
	await ring("a27")
	await wait(0.9)
	await say("a28")
	await wait(0.7)
	await ring("a29")
	await wait(0.6)
	await say("a30")
	_busy = false
	if not over:
		_on_stage(2)

# ---- ladies and gentlemen ----------------------------------------------------------------------------------------------

func _on_stage(cp: int) -> void:
	if hall == null:
		_build_hall()
		hall.open_door(0.05)
		for k in ["horns", "lamps", "heat", "crane"]:
			board.throw(k)
		hall.set_.set_power(1.0, 0.5)
		_headlamp(1.6)
		player.global_position = Vector3(3.0, 0.03, 48.0) if cp == 2 else Vector3(0.0, 0.03, 40.0)
		player.face(PI + (0.35 if cp == 2 else 0.0), 0.0)
		hud.playing = true
		hud.display = 1.0
		player.free = true
		Game.fade(1.0, 0.0)
		Game.fade(0.0, 1.0)
	stage = 2
	Game.reach("actual", cp)
	_below = 6
	line = 0
	aboard = []
	hud.claims.erase("WIRE")
	if cp >= 3:
		line = HALF if cp == 3 else SPEECH.size()
		for a: Array in ABOARD:
			if a[1] != "" and a[0] <= line and _here(a[1]):
				aboard.append(a[1])
		_below = 3 if cp == 3 else 0
		for i in 6 - _below:
			var h := _host(Vector3([-1.5, 1.9, 0.2, -4.4, 4.6, -2.0][i], 0, [57.9, 57.2, 60.0, 53.0, 54.6, 50.6][i]), 0.3 * i)
			h.awake = true
			h.pace = 0.5
	_tally()
	if cp == 4:
		player.global_position = Vector3(0.0, 0.03, 34.0)
		_that_was_the_show()
		return
	hud.touch.buttons.ability[0] = "TALK"
	hud.touch.buttons.ability[3] = true
	hud.tell("Hold TALK, and they'll come to you. Let go, and they stop." if Controls.on_phone() else "Hold F to talk, and they'll come to you. Let go, and they stop.", 7.0)
	if not Game.testing and not _loops.has("music"):
		_loops.music = Sfx.loop("music_actual" if cp == 2 else "music_true", self, -13.0 if cp == 2 else -17.0, "Music")

func _tally() -> void:
	hud.claims["ABOARD"] = "%d OF %d" % [aboard.size() + 1, 6 - gone.size()]
	hud.claims["CROWD"] = str(hosts.filter(func(h): return h.awake or h == _speaker).size())

func _host(at: Vector3, yaw: float) -> Host:
	var h := Host.new()
	h.level = self
	h.id = "h%d" % hosts.size()
	h.hears = 160.0
	h.pace = 0.66
	h.awake = false
	h.rotation.y = yaw
	add_child(h)
	h.position = at
	h._turn = yaw
	var b := HostBody.new()
	h.add_child(b)
	h.body = b
	hosts.append(h)
	return h

## Up the ladder, one at a time, while anybody's talking. In the middle of a word, if that's where he stopped.
func _ladder(dt: float) -> void:
	var hz := float(hall.data.hatch[1]) + float(hall.data.hatch[2])
	var on := Radio.busy() and not Game.has_meta("no_hosts")
	if _climber == null and _below > 0 and on:
		if hosts.any(func(h): return Vector2(h.position.x, h.position.z - hz).length() < 1.5):
			return
		_climber = _host(Vector3(0, -3.2 if hosts.size() else -1.9, hz - 0.42), PI)
		_below -= 1
		Sfx.at("step_metal_1", _climber.position, 0.0, 0.8)
	if _climber == null:
		return
	var h := _climber
	h.speaking = on
	if not on:
		if h.has_meta("moving"):
			h.remove_meta("moving")
			(h.body as HostBody).freeze()
		return
	h.set_meta("moving", true)
	var body := h.body as HostBody
	body.listen(player.cam.global_position, 1.0)
	var was := h.position.y
	h.position.y += dt * 1.15 * float(Game.difficulty().host) / 1.75
	var reach := h.position.y * 2.6
	for k in ["l", "r"]:                                     # hand over hand
		var s := 1.0 if k == "r" else -1.0
		var up := 0.5 + 0.5 * sin(reach + (0.0 if k == "r" else PI))
		body.suit.aims[k] = [Vector3(0.16 * s, lerpf(0.05, 0.75, up), -0.72).normalized(), Vector3(-0.06 * s, lerpf(0.35, 0.85, up), -0.55).normalized(), 1.0]
	if int(was * 3.2) != int(h.position.y * 3.2):
		Sfx.at("step_metal_%d" % (randi() % 4), h.global_position, -2.0, 0.75)
	if h.position.y >= 0.0:                                  # and over the top
		h.position.y = 0.0
		h.position.z += dt * 0.9
		body.suit.aims = {}
		body.walk(0.9)
		if h.position.z < hz + 0.72:
			return
		body.suit.aims = {}
		h.speaking = false
		h.awake = true
		_climber = null
		_tally()

func ability() -> void:
	pass

## What he says while it's held down. Let go in the middle of a line, and he has to say that one again.
func _talking(dt: float, script: Array, at: int) -> int:
	var want: bool = Controls.held("ability") and hud.playing and not _ringing and hud.touch.buttons.ability[3]
	if _going != "":
		_going_t += dt
		hud.ring = clampf(_going_t / _going_l, 0.0, 1.0)
		if _going_t >= _going_l:
			_going = ""
			_gap = 0.25
			hud.ring = -1.0
			return at + 1
		if not want:
			_hush_t += dt
			if _hush_t > 0.12:                       # a thumb slips. A tenth of a second isn't an ending
				if _going_l - _going_t < 0.55:
					return at
				_shut_up()
		else:
			_hush_t = 0.0
		return at
	_gap -= dt
	if want and _gap <= 0.0 and at < script.size():
		_going = script[at]
		_going_t = 0.0
		_going_l = Voice.length(_going)
		_hush_t = 0.0
		arms.talking = 1.0
		_say_it(_going)
	elif not want:
		arms.talking = 0.0
	return at

func _say_it(id: String) -> void:
	say(id, {"loud": false})

func _shut_up() -> void:
	Radio.cut("ares")
	Voice.shush(_going)
	Sfx.ui("click", -9.0)
	_going = ""
	_gap = 0.15
	hud.ring = -1.0
	arms.talking = 0.0

func _crowd(dt: float) -> void:
	if Game.dispatched(2):
		for h in hosts:
			h.pace = minf(h.pace,0.36)
		if once("amplifier"):
			Sfx.ui("breaker",-8)
			hud.tell("The amplifiers died. The suits can barely hear you.",4)
	_ladder(dt)
	var was := line
	line = _talking(dt, SPEECH, line)
	if line != was:
		if line == HALF:
			Game.reach("actual", 3)
			_no_more_organ()
			for h in hosts:
				h.pace = 0.56
		for a: Array in ABOARD:
			if a[0] == line and (a[1] == "" or _here(a[1])):
				if a[1] != "":
					aboard.append(a[1])
				_ring.append(a[2])
		_tally()
		if line >= SPEECH.size():
			hud.touch.buttons.ability[3] = false
			arms.talking = 0.0
			_that_was_the_show()
	if line >= HALF:
		for h in hosts:
			h.pace = minf(h.pace, 0.50)

## The act's over. What's left is only him.
func _no_more_organ() -> void:
	hush_("music", 3.5)
	await wait(3.0)
	if stage == 2 and not over and not Game.testing:
		_loops.music = Sfx.loop("music_true", self, -17.0, "Music")

func _phone_calls() -> void:
	if _ringing or _ring.is_empty() or _going != "" or over:
		return
	_ringing = true
	var id: String = _ring.pop_front()
	await wait(0.35)
	Sfx.at("tick", phone.global_position if phone else player.global_position, -4.0)
	await ring(id)
	await wait(0.15)
	_ringing = false

func _that_was_the_show() -> void:
	stage = 3
	Game.reach("actual", 4)
	_below = 0
	if _climber:                                             # whoever's on the ladder is coming up whether there's a show or not
		_climber.position = Vector3(0, 0, float(hall.data.hatch[1]) + float(hall.data.hatch[2]) + 0.72)
		(_climber.body as HostBody).suit.aims = {}
		(_climber.body as HostBody).freeze()
		_climber.speaking = false
		_climber.awake = true
		_climber = null
	while (_ringing or not _ring.is_empty()) and not over:
		await get_tree().process_frame
	await wait(0.6)
	if _loops.has("music") and is_instance_valid(_loops.music):
		create_tween().tween_property(_loops.music, "volume_db", -60.0, 4.0)
	await say("a37")
	things.hatch = Thing.put(self, Vector3(hall.data.hatch[0], 0.5, float(hall.data.hatch[1]) + 1.2), "Climb down", _down, 3.0)
	hud.tell("Not a word now. Back to the hatch.", 5.0)
	_encore = 5.0

## He's stopped. It hasn't.
func _not_a_word(dt: float) -> void:
	if _speaker:
		return
	_encore -= dt
	if _encore > 0.0 or hosts.is_empty() or _busy:
		return
	_encore = randf_range(5.0, 7.5) / maxf(0.6, float(Game.difficulty().host) / 1.75)
	var far: Host = hosts[0]
	for h in hosts:
		if h.global_position.distance_to(player.global_position) > far.global_position.distance_to(player.global_position):
			far = h
	_say_again(far)

func _say_again(h: Host) -> void:
	_speaker = h
	h.awake = false
	h.walking = false
	h.speaking = true
	(h.body as HostBody).freeze()
	# you get a moment: it lights up, and it breathes in, or does whatever it does
	Sfx.at("listen", h.global_position, 0.0, 1.0, 9.0)
	await wait(1.3)
	if stage != 3 or over or not is_instance_valid(h):
		_speaker = null
		return
	var id: String = ENCORE[randi() % ENCORE.size()]
	await Radio.say(id, h, {"world": true, "copy": true, "tape": false})
	if is_instance_valid(h):
		h.speaking = false
		h.awake = true
	_speaker = null
	if once("encore") and stage == 3:
		await wait(0.6)
		if stage == 3 and not over:
			await say("a38")

func _down() -> void:
	if _busy or stage != 3:
		return
	_busy = true
	things.hatch.on = false
	player.free = false
	player.watch(Vector3(hall.data.hatch[0], -2.0, hall.data.hatch[1]), 0.7)
	for i in 3:
		await wait(0.4)
		Sfx.ui("step_metal_%d" % i, -7.0)
		Controls.buzz(10, 0.3)
	await Game.fade(1.0, 0.8)
	if over:
		return
	Radio.cut()
	Voice.stop_all()
	_strike()
	player.let_go()
	_busy = false
	_under()

func _strike() -> void:
	for k in _loops.keys():
		hush_(k, 0.2)
	for k in things:
		if is_instance_valid(things[k]):
			things[k].queue_free()
	things.clear()
	for h in hosts:
		h.queue_free()
	hosts.clear()
	_walkers.clear()
	for k in crew:
		if is_instance_valid(crew[k]):
			crew[k].queue_free()
	crew.clear()
	_speaker = null
	_climber = null
	phone = null
	for n in get_children():                                 # the crate, the wire, the rail
		if n != player and n != hud and not n is AudioStreamPlayer and not n is AudioStreamPlayer3D:
			n.queue_free()
	hall = null
	board = null

# ---- the tunnel, with nobody in it -------------------------------------------------------------------------------------

func _build_tube() -> void:
	tube = Tube.new()
	add_child(tube)
	tube.dim = 0.20
	tube._dim = 0.20
	player.surface = "dust"
	air_of("air_tube", -4.0)
	Voice.thin_air(false)
	for k: String in gone:
		tube.fill(k)
	outside = Outside.new()
	add_child(outside)
	outside.setup(tube)
	# the wire Gary carried, where he left it
	var w: Array[Vector3] = [tube.at(0.6) + Vector3.UP * 3.0, tube.at(0.9) + Vector3.UP * 0.02]
	var stakes := {}
	for z: float in [19.0, 34.0, 50.0, 66.0]:
		var p := _along(z)
		p.x += 0.75
		p.y = tube.height(p.x, p.z)
		stakes[z] = p + Vector3.UP * 0.86
		_stake(p)
	var z := 1.6
	while z < 83.6:
		var p := _along(z)
		var on := false
		for s: float in stakes:
			if absf(z - s) < 0.9:
				on = true
				if w[-1] != stakes[s]:
					w.append_array(Wire.hang(w[-1], stakes[s], 0.10, 4).slice(1))
		if not on:
			p.x += 0.30 * sin(z * 0.6) + 0.35
			p.y = (tube.height(p.x, p.z) if p.z < 76.0 else outside.floor_y(p.x, p.z)) + 0.02
			w.append(p)
		z += 0.6
	var leg := outside.ship.to_global(Vector3(-2.2, 0, -1.6))
	var a := w[-1]
	for i in 44:
		var t := (i + 1) / 44.0
		var x := lerpf(a.x, leg.x, t) + sin(t * PI * 2.0) * 0.8
		var zz := lerpf(a.z, leg.z, t)
		w.append(Vector3(x, outside.floor_y(x, zz) + 0.022, zz))
	w.append(outside.ship.to_global(Vector3(-1.55, 2.0, -0.7)))
	Wire.lay(self, w, 0.009)

func _along(z: float) -> Vector3:
	for i in tube.way.size() - 1:
		if tube.way[i].z <= z and tube.way[i + 1].z > z:
			var p: Vector3 = tube.way[i].lerp(tube.way[i + 1], (z - tube.way[i].z) / (tube.way[i + 1].z - tube.way[i].z))
			p.y = tube.height(p.x, p.z)
			return p
	return tube.at(z)

func _stake(p: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("c89030")
	m.roughness = 0.6
	m.metallic = 0.3
	var c := CylinderMesh.new()
	c.top_radius = 0.018
	c.bottom_radius = 0.018
	c.height = 1.1
	var i := MeshInstance3D.new()
	i.mesh = c
	i.material_override = m
	add_child(i)
	i.position = p + Vector3.UP * 0.35

func _under() -> void:
	stage = 4
	Game.reach("actual", 5)
	_build_tube()
	player.velocity = Vector3.ZERO
	player.global_position = tube.at(1.9) + Vector3.UP * 0.05
	player.face(PI, -0.05)
	player.free = true
	_headlamp(2.6, 20.0)
	hud.playing = true
	hud.helmet = true
	hud.display = 1.0
	hud.claims = {"AIR": "SUIT ONLY", "NOISE": "NONE"}
	for b in ["ability", "radio", "thumb"]:
		hud.touch.buttons[b][3] = false
	loop_("breath", "breath", -24.0, "Suit")
	_fake = 0
	_fake_on = false
	_fake_at = _head().node.global_position
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 1.6)
	await wait(2.0)
	if stage == 4:
		await say("a40")

func _head() -> Dictionary:
	return tube.heads.filter(func(q): return q.who == "okafor")[0]

## One of the helmets has got a line to Earth. It's a very good impression.
func _dark(dt: float) -> void:
	var p := player.global_position
	if p.z > 85.5 and not _busy and once("out"):
		_at_the_ship(true)
		return
	if _choosing:
		return
	if not _fake_on:
		if p.distance_to(tube.ring) < 13.0 and once("fake"):
			_fake_on = true
			_fake_t = 0.6
			tube.glow("okafor", true)
			Sfx.at("listen", _fake_at, -3.0)
		return
	_fake_t -= dt
	if _fake_t > 0.0 or Radio.busy():
		return
	if p.z > 66.0 or _fake >= 9:
		_fake_on = false
		tube.glow("okafor", false)
		hud.touch.buttons.radio[3] = false
		hud.choices = []
		if once("knows"):
			chat(["a46", "a47"])
		return
	_fake += 1
	_fake_t = 4.4
	if _fake == 1:
		hud.touch.buttons.radio[3] = true
	if _fake == 2:
		_coming_back()
	_pretend(["c1", "c4", "c2", "c3", "c4", "c2", "c1", "c3", "c4"][_fake - 1])

func _pretend(id: String) -> void:
	await Radio.say(id, _fake_at, {"world": true, "copy": true, "tape": false})

## And everybody he left upstairs comes back down.
func _coming_back() -> void:
	for i in 6:
		var h := _host(tube.at(2.2 + 1.1 * (i / 2), 0.16 * (1 if i % 2 else -1)), PI)
		h.pace = 0.80 if i < 3 else 0.68
		h.awake = true
	hud.tell("They heard that as well. Keep going.", 4.5)

func _answer(id: String, back: String) -> void:
	answered += 1
	Game.progress.done.answered = answered
	_fake_t = 99.0
	tube.glow("okafor", true)
	if hosts.is_empty():
		_coming_back()
	arms.talking = 1.0
	await say(id)
	arms.talking = 0.0
	await wait(0.5)
	if stage == 4 and not over:
		await _pretend(back)
	_fake_t = 2.8
	if answered == 1 and once("knows") and stage == 4:
		await wait(0.4)
		chat(["a46", "a47"])

func radio_choices() -> Array:
	if stage == 4 and _fake_on:
		var r := []
		for a: Array in [["\"Mission Control! We're alive!\"", "a42", "c2"], ["\"Can you send somebody?\"", "a43", "c4"], ["\"Who am I talking to?\"", "a44", "c1"], ["\"What happened to the first crew?\"", "a45", "c5"]]:
			if not a[1] in tried and r.size() < 3:
				r.append([a[0], _reply.bind(a[1], a[2])])
		return r
	if stage == 5 and not _busy and _asked and truth == 0 and tried.size() < 2:
		var r := []
		for k: String in DOOR:
			if not k in tried:
				r.append([DOOR[k][0], _plead.bind(k)])
		return r
	return []

func _reply(id: String, back: String) -> void:
	tried.append(id)
	await _answer(id, back)

# ---- the door ----------------------------------------------------------------------------------------------------------

func _at_the_ship(walked := false) -> void:
	stage = 5
	if tube == null:
		_build_tube()
	Game.reach("actual", 6)
	tried = []
	truth = 0
	_going = ""
	hud.choices = []
	hud.touch.buttons.radio[3] = false
	tube.glow("okafor", false)
	_fake_on = false
	air_of("air_mars", -4.0)
	player.surface = "dust"
	_headlamp(0.5, 12.0)
	hud.claims = {"AIR": "SUIT ONLY", "ABOARD": "%d OF %d" % [6 - gone.size(), 7 - gone.size()]}
	outside.people(ORDER_.filter(_here).slice(0, 5) + (["gary"] if gone.size() > 1 else []))
	for h in hosts:
		h.queue_free()
	hosts.clear()
	things.climb = Thing.put(self, outside.foot + Vector3.UP * 1.3, "Climb up", _up, 2.6)
	var tz := outside.ship.to_global(Vector3(-1.75, 0, -3.35))
	tz.y = outside.height(tz.x, tz.z) - 0.02
	things.tp4 = _recording(tz, "tp4", true)
	if not walked:
		player.global_position = Vector3(tube._mid(83.6) + 0.6, outside.floor_y(tube._mid(83.6) + 0.6, 87.5) + 0.05, 87.5)
		player.face(PI - 0.2, 0.05)
		player.free = true
		hud.playing = true
		hud.helmet = true
		hud.display = 1.0
		loop_("breath", "breath", -24.0, "Suit")
		Game.fade(1.0, 0.0)
		Game.fade(0.0, 1.6)
		await wait(1.0)
	await settled()
	if stage == 5 and not _asked:
		await say("a50")

func _up() -> void:
	if _busy:
		return
	_busy = true
	things.climb.on = false
	things.tp4.on = false
	player.free = false
	player.velocity = Vector3.ZERO
	player.watch(outside.step + Vector3.UP * 1.4 - outside.out * 0.5, 0.8)
	var t := create_tween()
	t.tween_property(player, "global_position", outside.foot + outside.out * -0.10, 0.5)
	t.tween_property(player, "global_position", outside.step + outside.out * 0.42 + Vector3.UP * 0.1, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(player, "global_position", outside.step + Vector3.UP * 0.01, 0.6).set_trans(Tween.TRANS_SINE)
	player.seated = true                                     # the ladder has him
	for i in 7:
		await wait(0.44)
		Sfx.ui("step_metal_%d" % (i % 4), -6.0)
		Controls.buzz(10, 0.3)
	await wait(1.2)
	player.seated = false
	player.surface = "metal"
	player.let_go()
	player.free = true
	Sfx.ui("knock", -4.0)
	_busy = false
	things.door = Thing.put(self, outside.ship.to_global(Vector3(0, 4.0, -1.45)), "Put your helmet to the door", _listen, 2.0)

## Whatever's said in there comes through the hull, if you're touching it.
func inside(id: String) -> void:
	await Voice.speak(id, null, "Room" if stage >= 7 else "World", -1.0 if stage >= 7 else 1.0)

func _listen() -> void:
	if _busy:
		return
	_busy = true
	things.door.on = false
	Voice.thin_air(true)
	Sfx.ui("knock", -8.0, 1.5)
	player.watch(outside.window.global_position, 0.8)
	await wait(0.6)
	_followers()
	await inside("a51" if _here("nibs") else "a52")
	await wait(0.4)
	player.let_go()
	_asked = true
	_busy = false
	hud.touch.buttons.radio[3] = true
	hud.tell("Say something only Ares would say." , 5.0)

## They've come out into the daylight. They stand where the last word left them.
func _followers() -> void:
	if not hosts.is_empty():
		return
	for i in 6:
		var x := tube._mid(84.0) + [-3.2, 1.4, -1.0, 3.4, 0.2, -2.0][i] as float
		var z := [84.6, 85.8, 83.4, 83.8, 82.0, 81.2][i] as float
		var h := _host(Vector3(x, 0, z), PI + 0.2 * sin(i * 2.0))
		h.pace = [0.80, 0.86, 0.72, 0.70, 0.66, 0.62][i]
		h.awake = true

func _plead(k: String) -> void:
	_busy = true
	tried.append(k)
	hud.touch.buttons.radio[3] = false
	arms.talking = 1.0
	await say(k)
	arms.talking = 0.0
	await wait(0.7)
	# and one of them says it too
	var h: Host = hosts[tried.size() % hosts.size()]
	h.speaking = true
	h.awake = false
	await Radio.say(DOOR[k][1], h, {"world": true, "copy": true, "tape": false})
	h.speaking = false
	h.awake = true
	await wait(0.6)
	if tried.size() == 1:
		await inside("a56")
		await wait(0.3)
		await inside("a57")
		hud.touch.buttons.radio[3] = true
		_busy = false
		return
	await inside("a58")
	await wait(1.4)
	await say("a59")
	await wait(1.0)
	hud.touch.buttons.ability[3] = true
	hud.touch.buttons.ability[0] = "TALK"
	hud.tell("Hold TALK. Tell them something it's never heard." if Controls.on_phone() else "Hold F. Tell them something it's never heard.", 7.0)
	stage = 6
	_gap = 0.0
	_busy = false
	if not Game.testing:
		_loops.music = Sfx.loop("music_true", self, -12.0, "Music")

func _confess(dt: float) -> void:
	if truth >= TRUTH.size() or _busy:
		return
	var was := truth
	truth = _talking(dt, TRUTH, truth)
	if truth != was:
		hud.tell("", 0.1)
		if truth >= TRUTH.size():
			hud.touch.buttons.ability[3] = false
			arms.talking = 0.0
			_it_clicked()
	_rungs(dt)

## The nearest of them's on the ladder now, and its hand is on the step by the time he's finished.
func _rungs(dt: float) -> void:
	if not Radio.busy():
		if _climber and _climber.has_meta("moving"):
			_climber.remove_meta("moving")
			(_climber.body as HostBody).freeze()
			_climber.speaking = false
		return
	if _climber == null and truth >= 3 and not hosts.is_empty():
		var near: Host = hosts[0]
		for h in hosts:
			if h.global_position.distance_to(outside.foot) < near.global_position.distance_to(outside.foot):
				near = h
		if near.global_position.distance_to(outside.foot) < 3.5 or truth >= 4:
			_climber = near
			near.awake = false
			near.set_meta("up", 0.0)
	if _climber == null:
		return
	var h := _climber
	h.set_meta("moving", true)
	h.speaking = true
	var body := h.body as HostBody
	body.listen(player.cam.global_position, 1.0)
	var up := float(h.get_meta("up"))
	var foot := outside.ship.to_global(Vector3(0, 0, -3.02))
	foot.y = outside.height(foot.x, foot.z)
	if h.global_position.distance_to(foot) > 0.12 and up <= 0.0:
		var d := foot - h.global_position
		h.global_position += d.normalized() * minf(d.length(), dt * 2.0)
		body.walk(1.4)
		h.rotation.y = lerp_angle(h.rotation.y, atan2(-outside.out.x, -outside.out.z) + PI, 1.0 - exp(-dt * 4.0))
		return
	up = minf(1.42, up + dt * 0.34)
	h.set_meta("up", up)
	h.global_position = foot + Vector3.UP * up - outside.out * up * 0.27
	h.rotation.y = atan2(outside.out.x, outside.out.z)
	h._turn = h.rotation.y
	body.suit.play("Idle", 0.3)
	for k in ["l", "r"]:
		var s := 1.0 if k == "r" else -1.0
		var a := 0.5 + 0.5 * sin(up * 7.0 + (0.0 if k == "r" else PI))
		var high := 0.92 if k == "r" and up > 1.2 else lerpf(0.10, 0.80, a)
		body.suit.aims[k] = [Vector3(0.16 * s, high, -0.62).normalized(), Vector3(-0.04 * s, 0.75, -0.60).normalized(), 1.0]

func _it_clicked() -> void:
	_busy = true
	if _loops.has("music") and is_instance_valid(_loops.music):
		create_tween().tween_property(_loops.music, "volume_db", -34.0, 1.6)
	await wait(2.2)
	await inside("a65")
	await wait(0.6)
	await inside("a66")
	await wait(0.4)
	await inside("a67")
	await wait(0.2)
	await inside("a68")
	await wait(0.4)
	if _here("nibs"):
		await inside("a69")
		await wait(0.3)
	await inside("a70")
	await wait(0.7)
	hush_("breath", 1.0)
	player.watch(outside.window.global_position, 1.4)
	outside.open_shutter()
	await wait(1.5)
	await inside("a71")
	_busy = false
	hud.touch.buttons.thumb[3] = true
	_snap = 0.0
	player.let_go()

## Nobody can say anything. So.
func _waiting(dt: float) -> void:
	_snap += dt
	if _snap > 5.0 and once("nudge"):
		hud.tell("There's a button for this." if Controls.on_phone() else "Press T. There's a button for this.", 6.0)
	if not Controls.tapped("thumb") or _busy:
		return
	_thumbed = true
	_busy = true
	hud.touch.buttons.thumb[3] = false
	arms.show_thumb = 1.0
	Controls.buzz(20, 0.5)
	Sfx.ui("suit_move", -10.0)
	player.watch(outside.window.global_position, 0.9)
	await wait(2.4)
	for k: String in outside.faces:
		var b: CrewBody = outside.faces[k]
		create_tween().tween_method(func(v: float): b.aims.r = [Vector3(0.30, -0.10, -0.90), Vector3(-0.15, 0.95, -0.30), v], 0.0, 1.0, 0.6 + randf() * 0.4)
	await wait(1.6)
	stage = 7
	await inside("a72")
	await wait(0.7)
	await inside("a73")
	arms.show_thumb = 0.0
	player.watch(outside.ship.to_global(Vector3(0, 3.6, -1.5)), 0.8)
	outside.open_door()
	Controls.buzz(200, 0.6)
	await wait(1.5)
	Voice.thin_air(false)
	Sfx.ui("air_in", -8.0)
	_finish()

func _finish() -> void:
	over = true
	hud.playing = false
	Game.progress.done.actual_ = true
	Game.place("aboard", 0)
	if Game.testing:
		return
	await Game.fade(1.0, 1.2, Color(1.0, 0.86, 0.66))
	for k in _loops.keys():
		hush_(k, 0.4)
	Game.go("res://scenes/aboard.tscn", 0, 0.05)

# ---- every frame ------------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	super(dt)
	if over or player == null:
		return
	_walk(dt)
	if stage in [1, 2, 3]:
		_phone_calls()
	match stage:
		1:
			if player.target != null and player.target == things.get("horns") and board.on.horns and once("sees_horns"):
				chat(["a26"])
		2: _crowd(dt)
		3: _not_a_word(dt)
		4: _dark(dt)
		6:
			if not _busy and truth < TRUTH.size():
				_confess(dt)
			elif not _busy and hud.touch.buttons.thumb[3]:
				_waiting(dt)

## They're only standing there. Lean on one that's in the way, and it gives: excuse me, sorry, lovely crowd.
func _lean_past(dt: float) -> void:
	if not player.free or not stage in [2, 3, 4] or hosts.is_empty():
		return
	var m := Controls.move()
	if m.length() < 0.3:
		return
	var go := (Basis(Vector3.UP, player.yaw) * Vector3(m.x, 0, -m.y)).normalized()
	for h in hosts:
		if h.walking or h == _climber:
			continue
		var a := h.global_position - player.global_position
		a.y = 0
		if a.length() > 0.86 or a.length() < 0.01 or go.dot(a.normalized()) < 0.25:
			continue
		var side := Vector3(-go.z, 0, go.x)
		side *= signf(side.dot(a) + 0.001)
		for way: Vector3 in [side * 0.8 + go * 0.5, side, go]:
			var to := h.global_position + way.normalized() * dt * 0.9
			if open_at(to):
				h.global_position = to
				if _lean <= 0.0:
					_lean = 0.9
					Sfx.at("suit_move", h.global_position, -6.0, 0.7)
					Controls.buzz(12, 0.3)
				break
	_lean -= dt

var _lean := 0.0

func _physics_process(dt: float) -> void:
	_lean_past(dt)
	if tube == null:
		return
	for h in hosts:
		if h == _climber:
			continue
		h.position.y = tube.height(h.position.x, h.position.z) if h.position.z < 76.0 else outside.floor_y(h.position.x, h.position.z)
	var p := player.global_position
	if not player.free or player.seated:
		return
	if p.z < 83.6:
		var z := clampf(p.z, 1.0, 84.0)
		var w := tube.wide(z) * 0.90
		var x := clampf(p.x, tube._mid(z) - w, tube._mid(z) + w)
		if x != p.x or z != p.z:
			player.global_position = Vector3(x, p.y, z)
	else:                                                    # there's nothing out there but out there
		var c := Vector2(outside.ship.position.x - 2.0, outside.ship.position.z - 6.0)
		var d := Vector2(p.x, p.z) - c
		if d.length() > 21.0:
			d = d.normalized() * 21.0
			player.global_position = Vector3(c.x + d.x, p.y, c.y + d.y)

func caught(by: Node) -> void:
	if stage >= 5 or _busy:
		return
	super(by)

func floor_at(p: Vector3) -> String:
	if tube:
		if p.z > 83.6:
			return "dust"
		return "dust" if absf(p.x - tube._mid(p.z)) < 1.5 else "rock"
	return "hull"

func goal() -> Variant:
	match stage:
		1: return board.global_position + Vector3.UP * 1.3
		3: return things.get("hatch")
		4: return _along(minf(player.global_position.z + 9.0, 83.0)) + Vector3.UP * 1.2
		5: return things.climb if things.climb.on else things.get("door")
	return null

func unhurried() -> bool:
	return stage in [0, 7] or (stage == 2 and _going != "")

func advice() -> Array:
	match stage:
		2: return ["Say a bit, let go, walk round them, and say the next bit from the other side.", "Lead them away down the hall. There's sixty metres of it.", "The recorders count as voices too. Leave one talking behind you."]
		3: return ["Wait until it speaks, and see which way they go. Then go the other way.", "They can't move when it's quiet. You can walk right past them."]
		4: return ["You don't have to answer it.", "Every time it talks, they come. Keep walking."]
	return ["They only move while somebody's talking."]

func hint() -> void:
	match stage:
		1: hud.tell("The horns take four. The ship needs nine. Something else has to go as well.", 6.0)
		2: hud.tell("Hold TALK somewhere they aren't. Stop when they're close, and move.", 6.0)
		3: hud.tell("The hatch, at the window end of the hall. Not a word.", 5.0)
		4: hud.tell("Follow the orange wire.", 4.0)
		5:
			if things.climb.on:
				hud.tell("Round to the ladder.", 4.0)
			elif not _asked:
				hud.tell("Put your helmet to the door.", 4.0)
			else:
				hud.tell("Use the radio.", 4.0)
		6: hud.tell("Hold TALK and tell them the truth." if truth < TRUTH.size() else "Thumbs up.", 5.0)
