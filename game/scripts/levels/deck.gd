extends Level
## Deck C of the Providence: the proof of the rule. Nibs is locked in the control booth, Zebra is at the outer hatch,
## and the only way through is to be careful about who's talking. The map is data/deck_c.json, one letter to a metre.

const CELL := 0.5
const SOLID := "#WSTBl"
const ZONES := {"h_comms": Rect2(10, 1, 7, 6), "h_neck": Rect2(1, 8, 12.6, 8), "h_stores": Rect2(14, 8, 9, 11), "h_a": Rect2(4, 21, 26, 23), "h_b": Rect2(4, 21, 26, 23),
	"h_c": Rect2(4, 21, 26, 23)}

var map: Dictionary
var rows: Array
var grid := AStarGrid2D.new()
var spk := {}
var hosts := {}
var decoy: Decoy
var has_decoy := false
var has_fuse := false
var breakers := 0
var shutter_open := false
var lobby := false
var real_side := "l"
var decoy_thing: Thing
var doors := {}
var hushed := 0.0
var chatter := 14.0
var nibs_here := true
var things := {}
var said_stop := false
var look: Node3D                                   # the dressed ship, when it's there
var finished := false
var ramble := 0
var intro_done := false

func _ready() -> void:
	map = Game.read_json("res://data/deck_c.json")
	rows = map.rows
	chapter = "deck"
	base("ares")
	player.speed_scale = 0.84                  # a suit's no good for corners
	for k in map.speakers:
		spk[k] = Vector3(map.speakers[k][0], 2.5, map.speakers[k][1])
	places.nibs = Vector3(map.nibs[0], 4.0, map.nibs[1])
	places.zebra = Vector3(21.5, 1.5, 47.0)
	_build()
	_grid()
	decoy = Decoy.new()
	decoy.visible = false
	add_child(decoy)
	for h in map.hosts:
		var n := Host.new()
		n.id = h.id
		n.level = self
		n.position = Vector3(h.at[0], 0, h.at[1])
		n.rotation.y = deg_to_rad(h.face)
		n.awake = false
		n.zone = ZONES[h.id]
		add_child(n)
		hosts[h.id] = n
	_things()
	dress()
	air_of("air_deck")
	real_side = ["l", "r"][randi() % 2]
	if Game.checkpoint <= 0:
		player.global_position = Vector3(map.start[0], 0.02, map.start[1])
		player.face(deg_to_rad(map.start[2]))
		_begin()
	else:
		_resume(Game.checkpoint)

func at(k: String, y := 1.2) -> Vector3:
	return Vector3(map.points[k][0], y, map.points[k][1])

func ch(x: int, z: int) -> String:
	if z < 0 or z >= rows.size() or x < 0 or x >= String(rows[0]).length():
		return "#"
	return String(rows[z])[x]

# ---- the room itself -------------------------------------------------------------------------------------------------

func _box(p: Vector3, s: Vector3, layer := 1) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	c.shape = sh
	b.add_child(c)
	add_child(b)
	b.global_position = p
	if not ResourceLoader.exists("res://models/deck_c.glb"):
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = s
		m.mesh = bm
		b.add_child(m)
	return b

func _build() -> void:
	var w := String(rows[0]).length()
	var d := rows.size()
	_box(Vector3(w * 0.5, -0.5, d * 0.5), Vector3(w, 1, d))
	var height := {"#": 9.0, "W": 9.0, "S": 2.5, "T": 2.4, "B": 9.0, "l": 1.1}
	for k: String in height:
		var seen := {}
		for z in d:
			for x in w:
				if ch(x, z) != k or seen.has(Vector2i(x, z)):
					continue
				var x2 := x
				while ch(x2 + 1, z) == k and not seen.has(Vector2i(x2 + 1, z)) and x2 + 1 < w:
					x2 += 1
				var z2 := z
				var ok := true
				while ok and z2 + 1 < d:
					for i in range(x, x2 + 1):
						if ch(i, z2 + 1) != k or seen.has(Vector2i(i, z2 + 1)):
							ok = false
					if ok:
						z2 += 1
				for zz in range(z, z2 + 1):
					for xx in range(x, x2 + 1):
						seen[Vector2i(xx, zz)] = true
				var h: float = height[k]
				_box(Vector3((x + x2 + 1) * 0.5, h * 0.5, (z + z2 + 1) * 0.5), Vector3(x2 - x + 1, h, z2 - z + 1))
	doors.stores = _box(Vector3(17.5, 1.5, 19.5), Vector3(1.0, 3.0, 0.3))
	doors.neck = _box(Vector3(13.5, 4.7, 8.5), Vector3(0.3, 3.0, 1.0))
	doors.shutter = _box(Vector3(21.5, 2.0, 39.5), Vector3(3.0, 4.0, 0.3))

func _grid() -> void:
	var w := String(rows[0]).length()
	var d := rows.size()
	grid.region = Rect2i(0, 0, int(w / CELL), int(d / CELL))
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for j in grid.region.size.y:
		for i in grid.region.size.x:
			var c := Vector2((i + 0.5) * CELL, (j + 0.5) * CELL)
			for o in [Vector2(0.2, 0.2), Vector2(-0.2, 0.2), Vector2(0.2, -0.2), Vector2(-0.2, -0.2)]:
				if ch(int(floor(c.x + o.x)), int(floor(c.y + o.y))) in SOLID:
					grid.set_point_solid(Vector2i(i, j))
					break
	_door_cells(Rect2(17, 19, 1, 1), true)
	_door_cells(Rect2(20, 39, 3, 1), true)

func _door_cells(r: Rect2, shut: bool) -> void:
	for j in range(int(r.position.y / CELL), int(r.end.y / CELL)):
		for i in range(int(r.position.x / CELL), int(r.end.x / CELL)):
			grid.set_point_solid(Vector2i(i, j), shut)

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int(p.x / CELL), 0, grid.region.size.x - 1), clampi(int(p.z / CELL), 0, grid.region.size.y - 1))

func open_at(p: Vector3) -> bool:
	return not grid.is_point_solid(_cell(p))

func _open_near(c: Vector2i) -> Vector2i:
	if not grid.is_point_solid(c):
		return c
	for r in range(1, 8):
		var best := Vector2i(-1, -1)
		var bd := 1e9
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				var n := c + Vector2i(i, j)
				if grid.is_in_boundsv(n) and not grid.is_point_solid(n) and Vector2(i, j).length() < bd:
					bd = Vector2(i, j).length()
					best = n
		if best.x >= 0:
			return best
	return c

func clear_line(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / 0.2) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		for o in [Vector3(0.22, 0, 0), Vector3(-0.22, 0, 0), Vector3(0, 0, 0.22), Vector3(0, 0, -0.22)]:
			if not open_at(p + o):
				return false
	return true

func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var pts := grid.get_point_path(_open_near(_cell(from)), _open_near(_cell(to)), true)
	var out := PackedVector3Array([Vector3(from.x, 0, from.z)])
	var i := 0
	while i < pts.size():
		var j := mini(i + 14, pts.size() - 1)
		while j > i and not clear_line(out[-1], Vector3(pts[j].x, 0, pts[j].y)):
			j -= 1
		out.append(Vector3(pts[j].x, 0, pts[j].y))
		i = j + 1
	return out

# ---- things to use ---------------------------------------------------------------------------------------------------

func _things() -> void:
	things.panel = Thing.put(self, at("med_panel", 1.35), "Call the medical bay", _panel)
	things.tape = Thing.put(self, at("tape", 1.1), "Take the tape player", _take_tape)
	things.fuse = Thing.put(self, at("fuse", 1.3), "Pull the fuse", _take_fuse, 2.0)
	things.box = Thing.put(self, at("fusebox", 1.4), "Fuse box (empty)", _fuse_box)
	things.east = Thing.put(self, at("east", 1.4), "Throw the breaker", _breaker.bind("east"))
	things.west = Thing.put(self, at("west", 1.4), "Throw the breaker", _breaker.bind("west"))
	for i in 3:
		var n := i + 1
		things["log%d" % n] = Thing.put(self, at("log%d" % n, 0.9), "Play the recording (out loud)", _log.bind(n))
	things.lever = Thing.put(self, Vector3(23.7, 1.35, 40.7), "Drop the shutter", _drop_shutter)
	things.lever.on = false
	for s in ["l", "r"]:
		var p := at("hatch_" + s, 1.4)
		var in_ := 0.35 if s == "l" else -0.35
		things["ask_" + s] = Thing.put(self, p + Vector3(in_ * 0.4, 0.1, -1.1), "Listen", _listen.bind(s))
		things["open_" + s] = Thing.put(self, p + Vector3(in_ * 0.4, 0, 0.2), "Pull the hatch open", _hatch.bind(s))
		things["open_" + s].on = false
	decoy_thing = Thing.put(self, Vector3.ZERO, "Take back the tape player", _take_back, 2.6)
	decoy_thing.on = false

func _panel() -> void:
	if Radio.live.any(func(t): return t.id in ["s01", "s02"]):
		return
	Sfx.at("button", at("med_panel"), -4.0)
	hosts.h_neck.awake = true
	await say(["s01", "s02"][randi() % 2], {"at": spk.med})

func _take_tape() -> void:
	things.tape.on = false
	has_decoy = true
	Sfx.ui("pick", -6.0)
	Controls.buzz(20)
	hud.tell("The tape player keeps the last thing anybody said on the air. Throw it, and it says it again.", 7.0)

func _take_back() -> void:
	decoy.take()
	decoy_thing.on = false
	has_decoy = true
	Sfx.ui("pick", -6.0)
	Controls.buzz(20)

func _take_fuse() -> void:
	things.fuse.on = false
	has_fuse = true
	Sfx.ui("pick", -4.0)
	Controls.buzz(30)
	things.box.label = "Put the fuse in"
	for i in 3:                               # long enough to run, if you're quick
		Sfx.at("tick", at("fuse"), 2.0, 0.8)
		await wait(0.4)
	await say("s03", {"at": spk.fuse})
	await wait(2.4)
	if over:
		return
	player.strain = 0.6
	await say("d09")

func _fuse_box() -> void:
	if not has_fuse:
		Sfx.at("button", at("fusebox"), -6.0, 0.7)
		hud.tell("Nothing in it. Somebody took the fuse somewhere safe.", 3.0)
		return
	things.box.on = false
	has_fuse = false
	Sfx.at("breaker", at("fusebox"), 0.0)
	await wait(0.6)
	_open_door("stores", Rect2(17, 19, 1, 1), 2.4)
	await wait(1.5)
	_enter_hold()

func _open_door(k: String, r: Rect2, secs: float) -> void:
	var d: StaticBody3D = doors[k]
	Sfx.at("door", d.global_position, 2.0)
	var t := create_tween()
	t.tween_property(d, "global_position:y", d.global_position.y + 3.4, secs).set_trans(Tween.TRANS_SINE)
	await t.finished
	_door_cells(r, false)

func _breaker(k: String) -> void:
	things[k].on = false
	breakers += 1
	Sfx.at("breaker", at(k), 3.0)
	Controls.buzz(50, 0.8)
	player.shake = 0.25
	if look and look.has_method("power"):
		look.power(breakers)
	await wait(0.9)
	await say("s04" if breakers == 1 else "s05", {"at": spk[k]})
	chatter = minf(chatter, 3.0)

func _log(n: int) -> void:
	things["log%d" % n].on = false
	Game.progress.done["log%d" % n] = true
	await say("L%d" % n, {"at": at("log%d" % n, 0.9)})
	things["log%d" % n].on = true

# ---- the story -------------------------------------------------------------------------------------------------------

func _begin() -> void:
	hud.playing = false
	player.free = false
	Game.fade(1.0, 0.0)
	if not Game.testing:
		hud.title("A PROOF OF THE RADIO", "DECK C", 3.4)
	Game.fade(0.0, 1.0)
	await wait(3.4)
	hud.playing = true
	player.free = true
	await talk(["d01", "d02", "d03"])
	hosts.h_comms.awake = true
	intro_done = true
	await wait(0.8)
	var i := 0
	while not over and player.global_position.x < 13.0 and i < 12:
		var id: String = ["p01", "p02", "p03"][i % 3]
		await say(id, {"at": spk.comms if i % 2 == 0 else Vector3(15.6, 2.4, 1.5)})
		if i == 0:
			await wait(0.6)
			if player.global_position.z < 7.5:
				await say("d04")
		elif i == 1:
			await wait(0.5)
			await say("d05")
		i += 1
		await wait(3.0)

func _resume(n: int) -> void:
	var p: Vector3 = [Vector3.ZERO, Vector3(16.5, 0.02, 8.6), Vector3(17.5, 0.02, 20.4), Vector3(21.5, 0.02, 40.6)][n]
	player.global_position = p
	player.face(deg_to_rad([0.0, -90.0, 180.0, 180.0][n]))
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 0.9)
	hud.playing = true
	if n >= 1:
		doors.neck.global_position.y = 1.5
		_door_cells(Rect2(13, 8, 1, 1), true)
		hosts.h_neck.global_position = Vector3(11.2, 0, 8.8)
		hosts.h_stores.awake = true
		said_stop = true
	if n >= 2:
		has_decoy = true
		things.tape.on = false
		things.fuse.on = false
		things.box.on = false
		doors.stores.global_position.y += 3.4
		_door_cells(Rect2(17, 19, 1, 1), false)
		for k in ["h_a", "h_b", "h_c"]:
			hosts[k].awake = true
	if n >= 3:
		breakers = 2
		things.east.on = false
		things.west.on = false
		shutter_open = true
		nibs_here = false
		if look and look.has_method("power"):
			look.power(2)
		_enter_lobby()
	elif Game.returning and Game.last_said != "":
		# it has been listening
		await wait(5.0)
		if not over and n == 2:
			await say(Game.last_said, {"at": spk.west, "copy": true, "world": true, "bus": "Ship", "tape": false, "mine": false})
	Game.returning = false

func _enter_hold() -> void:
	Game.reach("deck", 2)
	for k in ["h_a", "h_b", "h_c"]:
		hosts[k].awake = true
	await wait(1.0)
	await say("d12")
	chatter = 16.0

func _enter_lobby() -> void:
	if lobby:
		return
	lobby = true
	things.lever.on = Game.checkpoint < 3
	Game.reach("deck", 3)
	await wait(1.0)
	await say("d16")

func _physics_process(dt: float) -> void:
	var p := player.global_position
	if over:
		return
	# the one in the doorway only notices once you're in the hall
	if p.z > 8.0 and p.x > 3.0 and p.x < 13.0 and not hosts.h_neck.awake and intro_done:
		hosts.h_neck.awake = true
	if p.x > 14.2 and p.z < 12.0 and not said_stop:
		said_stop = true
		Game.reach("deck", 1)
		hosts.h_stores.awake = true
		if hosts.h_neck.global_position.x < 12.6:
			_drop_neck()
		_after_neck()
	if shutter_open and p.z > 40.2 and not lobby:
		_enter_lobby()
	if p.z > 21.0 and nibs_here:
		_nibs(dt)
	# being close to one is frightening whether it's moving or not
	var near := 99.0
	for h: Host in hosts.values():
		var d := h.global_position.distance_to(p)
		near = minf(near, d + (0.0 if h.walking else 2.0))
	if near < 6.0:
		player.strain = maxf(player.strain, (6.0 - near) / 6.0)
		if Engine.get_physics_frames() % 40 == 0 and near < 4.0:
			Controls.buzz(12, 0.3)
	if decoy.out:
		decoy_thing.global_position = decoy.global_position + Vector3.UP * 0.1
		decoy_thing.on = true

## The old bulkhead comes down behind you. Then something on the other side finds out.
func _drop_neck() -> void:
	hosts.h_neck.awake = false
	_door_cells(Rect2(13, 8, 1, 1), true)
	var t := create_tween()
	t.tween_property(doors.neck, "global_position:y", 1.5, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	Sfx.at("slam", doors.neck.global_position, 4.0)
	Controls.buzz(80, 1.0)
	player.shake = 0.35
	await wait(5.5)
	for i in 3:
		Sfx.at("knock", doors.neck.global_position, 2.0)
		await wait(0.55)

func _after_neck() -> void:
	await wait(0.6)
	await say("d07")
	await wait(1.2)
	await say("d08")

## Nibs can't stop talking. Being asked to helps, for a while.
func _nibs(dt: float) -> void:
	hushed = maxf(0.0, hushed - dt)
	if hushed > 0.0 or Radio.live.any(func(t): return t.who == "nibs"):
		return
	var close := false
	for h: Host in hosts.values():
		if Vector2(h.global_position.x - 8.0, h.global_position.z - 24.0).length() < 4.5:
			close = true
	chatter -= dt * (2.0 if close else 1.0)
	if chatter <= 0.0:
		chatter = randf_range(13.0, 21.0)
		say((["n1", "n3", "n5"] if close else ["n2", "n4", "n5"])[randi() % 3])

func radio_choices() -> Array:
	if lobby or not nibs_here:
		return [["Ask Zebra to say it again", func(): await _listen("l"); await wait(0.5); await _listen("r")]] if lobby else []
	var c := [["Keep talking, Nibs", _ask_talk], ["Quiet, Nibs", _ask_hush]]
	if player.global_position.z > 21.0:
		c.append(["Open the shutter", _ask_open])
	return c

func _ask_talk() -> void:
	Radio.cut("nibs")
	await say(["a1", "a2", "d10"][ramble % 3])
	await wait(0.35)
	hushed = 0.0
	if ramble == 0:
		await say("d11")
	await say("k%d" % (ramble % 3 + 1))
	ramble += 1
	chatter = 15.0

func _ask_hush() -> void:
	await say(["a3", "a4"][randi() % 2])
	Radio.cut("nibs")
	hushed = float(Game.difficulty().hush)

func _ask_open() -> void:
	await say("a5")
	await wait(0.3)
	if breakers < 2:
		await say("d15")
		return
	if shutter_open:
		return
	shutter_open = true
	await say("d13")
	var t := create_tween()
	t.tween_property(doors.shutter, "global_position:y", doors.shutter.global_position.y + 3.8, 13.0)
	Sfx.at("shutter", spk.shutter, 6.0)
	_door_cells(Rect2(20, 39, 3, 1), false)
	await say("s06", {"at": spk.shutter})
	if not over and not lobby:
		await say("s06", {"at": spk.shutter})
	nibs_here = false
	await wait(1.0)
	await say("d14")

## The lever by the door. It only works if nobody's standing in the way.
func _drop_shutter() -> void:
	for h: Host in hosts.values():
		var q := h.global_position
		if q.x > 19.6 and q.x < 23.4 and q.z > 38.7 and q.z < 40.2:
			Sfx.at("button", things.lever.global_position, -2.0, 0.6)
			hud.tell("It won't drop. One of them is in the way.", 3.0)
			return
	things.lever.on = false
	Sfx.at("breaker", things.lever.global_position, 0.0)
	_door_cells(Rect2(20, 39, 3, 1), true)
	var d: StaticBody3D = doors.shutter
	var t := create_tween()
	t.tween_property(d, "global_position:y", 2.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	Sfx.at("slam", d.global_position, 6.0)
	Controls.buzz(110, 1.0)
	player.shake = 0.5
	await wait(4.0)
	for i in 3:
		Sfx.at("knock", d.global_position, 2.0)
		await wait(0.55)

func _listen(s: String) -> void:
	var real := s == real_side
	var n := 1 if not Game.progress.done.get("asked_" + s, false) else 2
	Game.progress.done["asked_" + s] = not Game.progress.done.get("asked_" + s, false)
	things["open_" + s].on = true
	Sfx.at("button", spk["hatch_" + s], -4.0)
	await wait(0.4)
	await say(("zr%d" if real else "zf%d") % n, {"at": spk["hatch_" + s]})

func _hatch(s: String) -> void:
	if finished or over:
		return
	if s != real_side:
		Game.last_said = "zf2"
		Sfx.at("door", spk["hatch_" + s], 4.0)
		await wait(0.5)
		caught(null)
		return
	finished = true
	_end(s)

func _end(s: String) -> void:
	player.free = false
	hud.playing = false
	Radio.clear()
	for h: Host in hosts.values():
		h.awake = false
	Sfx.at("door", spk["hatch_" + s], 4.0)
	hud.bars = 1.0
	if look and look.has_method("hatch"):
		look.hatch(s)
	player.watch(at("hatch_" + s, 1.5), 1.0)
	await wait(1.6)
	await talk(["d17", "d18"], 0.7)
	await wait(0.8)
	await say("d19")
	await Game.fade(1.0, 0.05)
	Game.progress.done.deck = true
	Game.save()
	await wait(2.4)
	await Voice.speak("x1", null, "Ship")
	await wait(1.6)
	over = true
	if not Game.testing:
		Game.go("res://scenes/title.tscn", 0, 0.0)

func ability() -> void:
	if has_decoy:
		has_decoy = false
		var f := -player.cam.global_basis.z
		decoy.throw_from(player.eye() + f * 0.5 - Vector3.UP * 0.15, f * 5.2 + Vector3.UP * 1.1)
		Sfx.ui("throw", -6.0)
		return
	await say(["v1", "v2"][randi() % 2], {"loud": true})

func floor_at(_p: Vector3) -> String:
	return "grate"

func goal() -> Variant:
	var p := player.global_position
	if p.z < 9.9 and p.x < 13.0:
		return decoy_thing if decoy_thing.on else things.tape if things.tape.on else null
	if p.z < 19.0:
		return things.box if has_fuse or not things.fuse.on else things.fuse
	if lobby:
		return things.lever if things.lever.on else things["ask_l"]
	if breakers < 2:
		var on := ["east", "west"].filter(func(k): return things[k].on)
		on.sort_custom(func(a, b): return things[a].global_position.distance_to(p) < things[b].global_position.distance_to(p))
		return things[on[0]] if not on.is_empty() else null
	return null

func advice() -> Array:
	if player.global_position.z < 9.9 and player.global_position.x < 13.0:
		return ["Throw the tape player where you aren't. It'll go there instead.", "While the tape's playing, walk. When it stops, so does the suit."]
	return ["Ask Nibs to be quiet before you walk past one.", "It goes to whoever's talking. That can be somewhere you aren't."]

func hint() -> void:
	var h := "Nibs is up in that booth. I just have to walk there. Quietly."
	if player.global_position.z < 9.9 and player.global_position.x < 13.0:
		h = "It only moves when something's talking. So something else should talk."
	elif player.global_position.z < 19.0:
		h = "The door south wants a fuse. Somebody put the fuse at the end of the narrow aisle."
	elif lobby:
		h = "Zebra counted the pages. How many was it?" if not things.lever.on else "That lever drops the shutter. I'd like the shutter dropped."
	elif breakers < 2:
		h = "Two breakers. East wall, and the far corner. Then Nibs can open the shutter."
	else:
		h = "Both breakers are on. Ask Nibs for the shutter, then don't be standing in the way."
	hud.tell(h, 5.0)

func _process(dt: float) -> void:
	super(dt)
	hud.touch.buttons.ability[0] = "THROW" if has_decoy else "BIG VOICE"
	if has_decoy:
		var t: String = Voice.lines[Radio.tape].text
		hud.claims["TAPE"] = "\"%s\"" % (t if t.length() < 26 else t.substr(0, 24) + "...")
	else:
		hud.claims.erase("TAPE")

## Everything that makes it look like a ship. Without it, the level is gray boxes and plays exactly the same.
func dress() -> void:
	if ResourceLoader.exists("res://scripts/levels/deck_look.gd"):
		look = load("res://scripts/levels/deck_look.gd").new()
		add_child(look)
		look.setup(self)
	else:
		var l := DirectionalLight3D.new()
		l.rotation = Vector3(-1.0, 0.5, 0)
		add_child(l)
