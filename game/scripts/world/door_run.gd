extends "res://scripts/world/saucer_parts.gd"
## The hotel, folded flat: rows of three doors with nothing behind them. One in each row's been left on the latch.
const WOOD := Color("7c3a2a")
const TRIM := Color("b98d50")
const ROWS := 4
const WIDE := 37.0
const TALL := 58.0
const GAP := 64.0
var axis := Vector3.FORWARD
var pitch := 420.0
var rows: Array[Node3D] = []
var opens: Array[int] = []
var slabs: Array = []                    # row -> three slabs on hinges
var glows: Array = []
var signs: Array = []
var _last := 1
var _rng := RandomNumberGenerator.new()
var _wreck: Array = []                   # what's been hit, and which way it's going

func build(seed_: int, toward: Vector3, layer: int) -> void:
	_rng.seed = seed_
	axis = toward.normalized()
	materials()
	skins = {WOOD: ["wood", 0.045, 0.0, 1.0, 0.0], TRIM: ["plate", 0.05, 0.0, 1.0, 0.0]}
	for r in ROWS:
		var row := Node3D.new()
		add_child(row)
		rows.append(row)
		opens.append(1)
		slabs.append([])
		glows.append([])
		signs.append([])
		for k in 3:
			var x := (k - 1) * GAP
			for s: float in [-1.0, 1.0]:
				piece(Vector3(x + s * (WIDE * 0.5 + 2.6), 0, 0), Vector3(5.2, TALL + 9.0, 6.4), TRIM)
				piece(Vector3(x + s * (WIDE * 0.5 + 6.6), 0, 0.6), Vector3(2.8, TALL + 15.0, 4.0), WOOD)
			piece(Vector3(x, TALL * 0.5 + 2.6, 0), Vector3(WIDE, 5.2, 6.4), TRIM)
			piece(Vector3(x, -TALL * 0.5 - 2.6, 0), Vector3(WIDE, 5.2, 6.4), TRIM)
			piece(Vector3(x, TALL * 0.5 + 11.0, 0), Vector3(21.0, 9.6, 2.4), INK)
			var hinge := Node3D.new()
			row.add_child(hinge)
			hinge.position = Vector3(x - WIDE * 0.5, 0, 0)
			dynamic(hinge, Vector3(WIDE * 0.5, 0, 0), Vector3(WIDE, TALL, 2.6), WOOD)
			for y in [-0.24, 0.20]:
				dynamic(hinge, Vector3(WIDE * 0.5, TALL * y, 1.6), Vector3(WIDE * 0.72, TALL * (0.36 if y > 0 else 0.34), 0.8), Color("632c20"))
			dynamic(hinge, Vector3(WIDE * 0.88, -2.0, 3.0), Vector3(2.6, 2.6, 2.6), TRIM, 2)
			slabs[r].append(hinge)
			var lit := Node3D.new()                                   # the light's been left on in there
			row.add_child(lit)
			for s: float in [-1.0, 1.0]:
				dynamic(lit, Vector3(x + s * (WIDE * 0.5 - 0.5), 0, 2.4), Vector3(1.5, TALL, 1.5), AMBER)
			dynamic(lit, Vector3(x, TALL * 0.5 - 0.5, 2.4), Vector3(WIDE, 1.5, 1.5), AMBER)
			dynamic(lit, Vector3(x, -TALL * 0.5 + 0.5, 2.4), Vector3(WIDE, 1.5, 1.5), AMBER)
			glows[r].append(lit)
			var tag := word(Vector3(x, TALL * 0.5 + 11.0, 1.6), "00", 18.0, 0.0, AMBER)
			tag.pixel_size = 0.16
			tag.visibility_range_end = 0
			tag.reparent(row, false)
			signs[r].append(tag)
		batch(row, 6000.0)
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		g.layers = layer
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Hang them all again, starting this far in front.
func begin(at: Vector3, ahead := 520.0) -> void:
	for r in ROWS:
		_hang(r, at + axis * (ahead + pitch * r))

func _hang(r: int, at: Vector3) -> void:
	var row := rows[r]
	row.position = at
	row.basis = Basis.looking_at(axis, Vector3.UP)
	var k := _rng.randi_range(0, 2)
	if k == _last:
		k = (k + _rng.randi_range(1, 2)) % 3
	_last = k
	opens[r] = k
	for i in 3:
		var h: Node3D = slabs[r][i]
		h.show()
		h.rotation = Vector3(0, 1.85 if i == k else 0.0, 0)
		glows[r][i].visible = i == k
		signs[r][i].text = "%02d" % (_rng.randi_range(1, 7) if i != k else 8)
		signs[r][i].modulate = AMBER if i == k else IVORY
	_wreck = _wreck.filter(func(w): return is_instance_valid(w[0]) and w[3] != r)

func shift(by: Vector3) -> void:
	for row in rows:
		row.position += by

## Which row's next, seen from here.
func next(from: Vector3) -> int:
	var best := 0
	var d := INF
	for r in ROWS:
		var a := (rows[r].position - from).dot(axis)
		if a > 4.0 and a < d:
			d = a
			best = r
	return best

func way(from: Vector3) -> Vector3:
	var r := next(from)
	return rows[r].position + rows[r].basis.x * (opens[r] - 1) * GAP

## From one place to another. 1: through the open one. -1: through one that wasn't. 0: neither.
func cross(a: Vector3, b: Vector3) -> int:
	var got := 0
	for r in ROWS:
		var p := rows[r].position
		var za := (p - a).dot(axis)
		var zb := (p - b).dot(axis)
		if za > 0.0 and zb <= 0.0:
			var q := a.lerp(b, za / maxf(0.01, za - zb)) - p
			var x := q.dot(rows[r].basis.x)
			if absf(q.y) < TALL * 0.5 + 6.0:
				for i in 3:
					if absf(x - (i - 1) * GAP) < WIDE * 0.5 + 9.0:
						if i == opens[r] and absf(x - (i - 1) * GAP) < WIDE * 0.5 - 1.0 and absf(q.y) < TALL * 0.5 - 1.0:
							got = 1
						else:
							got = -1
							if i != opens[r]:
								knock_down(r, i)
		if zb < -90.0:
			var far := -INF
			for o in ROWS:
				far = maxf(far, (rows[o].position - b).dot(axis))
			_hang(r, _ahead(b, far + pitch))
	return got

func _ahead(from: Vector3, d: float) -> Vector3:
	return from + axis * d

func knock_down(r: int, i: int) -> void:
	_wreck.append([slabs[r][i], axis * 190.0 + Vector3(_rng.randf_range(-60, 60), _rng.randf_range(20, 70), 0), Vector3(_rng.randf_range(-3, 3), _rng.randf_range(-2, 2), _rng.randf_range(-4, 4)), r])

func _process(dt: float) -> void:
	for w: Array in _wreck:
		var h: Node3D = w[0]
		h.position += rows[w[3]].basis.inverse() * (w[1] as Vector3) * dt
		h.rotation += (w[2] as Vector3) * dt
