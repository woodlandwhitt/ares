extends RefCounted
## The way down. The ship draws hoops on the glass, one for each of them, and Ares counts everybody in.
const NAMES := ["ZEBRA", "KEPLER", "BUTTONS", "NIBS", "REG", "GARY", "ARES", "08"]
const SAYS := [["hb21"], ["hb22"], ["hb23"], ["hb24"], ["hb25"], ["hb26"], ["hb27", "hb28"], ["hb29"]]
const FROM := Vector3(-860, 470, -3180)
const BENT := Vector3(-690, 40, -1250)
const R := 34.0
const LIMIT := 62.0                       # there's air here
const FAST := 150.0                       # and there isn't, up there
var l
var hoops: Array[Node3D] = []
var next := 0
var clean := 0
var _was := Vector3.ZERO
var _t := 0.0
var _hush := -1.0
var heat := 0.0

static func along(f: float, to: Vector3) -> Vector3:
	return FROM.lerp(BENT, f).lerp(BENT.lerp(to, f), f)

func begin(level) -> void:
	l = level
	next = 0
	clean = 0
	heat = 0.0
	_hush = -1.0
	var made: PackedVector3Array = []
	for i in 9:
		made.append(along(0.34 + i * 0.073, l.Orbit.AIRFIELD))
	var ring := TorusMesh.new()
	ring.inner_radius = R - 0.9
	ring.outer_radius = R
	ring.rings = 64
	ring.ring_segments = 6
	for i in 8:
		var h := Node3D.new()
		l.orbit.sector.add_child(h)
		h.position = made[i]
		h.basis = Basis.looking_at((made[i + 1] - made[i]).normalized(), Vector3.UP)
		var col := Game.LISTENING if i == 7 else Color("77ede6")
		var m := MeshInstance3D.new()
		m.mesh = ring
		m.material_override = _light(col, 0.85 if i < 7 else 0.45)
		m.rotation.x = PI * 0.5
		h.add_child(m)
		for s: float in [-1.0, 1.0]:                             # which way up it is
			var b := MeshInstance3D.new()
			b.mesh = BoxMesh.new()
			b.material_override = m.material_override
			b.scale = Vector3(9.0, 0.7, 0.7)
			b.position = Vector3(s * (R + 6.0), 0, 0)
			h.add_child(b)
		var tag := Label3D.new()
		tag.text = NAMES[i]
		tag.font = Game.font("bold")
		tag.font_size = 48
		tag.pixel_size = 0.16
		tag.outline_size = 4
		tag.modulate = col
		tag.shaded = false
		tag.position = Vector3(0, R + 7.0, 0)
		h.add_child(tag)
		for g: GeometryInstance3D in h.find_children("*", "GeometryInstance3D", true, false):
			g.layers = 2
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hoops.append(h)
	_was = l.drive.pos
	l.drive.limit = FAST

func _light(c: Color, a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(c, a)
	m.disable_fog = true
	return m

func end() -> void:
	for h in hoops:
		if is_instance_valid(h):
			h.queue_free()
	hoops.clear()
	if l:
		l.drive.limit = 0.0

func done() -> bool:
	return next >= hoops.size()

func goal(last: Vector3) -> Vector3:
	return last if done() else hoops[next].position

## Everybody answers, wide or not. It's only the ship that minds.
func step(dt: float) -> void:
	_t += dt
	var d = l.drive
	var w := float(Game.settings.sway)
	if next == 0:                                              # in from the top, and it gets warm
		var far: float = hoops[0].position.distance_to(d.pos)
		d.limit = lerpf(LIMIT, FAST, smoothstep(240.0, 700.0, far))
		heat = move_toward(heat, 1.0 - absf(far - 430.0) / 430.0 if far < 860.0 else 0.0, dt * 0.8)
		d.impulse = maxf(d.impulse, heat * 0.35 * w)
	else:
		d.limit = LIMIT
		heat = move_toward(heat, 0.0, dt * 0.5)
	if not d.brake and d.velocity.length() > 20.0:                # weather
		d.velocity += (d.attitude.x * sin(_t * 0.9) + d.attitude.y * cos(_t * 1.37)) * dt * [5.0, 11.0, 17.0][int(Game.settings.difficulty)]
		d.impulse = maxf(d.impulse, 0.10 * w)
	if _hush >= 0.0:
		_hush += dt
		if _hush > 3.6 and l.quiet():
			_hush = -1.0
			l.chat(["hb30", "arc104"])
	if done():
		return
	var h := hoops[next]
	var out := -h.basis.z
	var za: float = (h.position - _was).dot(out)
	var zb: float = (h.position - d.pos).dot(out)
	_was = d.pos
	if zb > 0.0:
		return
	var off: float = (d.pos - h.position).slide(out).length()
	if off < R:
		clean += 1
		Sfx.ui("ping", -9, [0.75, 0.84, 0.94, 1.0, 1.12, 1.26, 1.5, 0.56][next])
		Controls.buzz(24, 0.3)
	else:
		l.hud.tell("Wide", 1.1)
	l.chat(SAYS[next])
	if next == 7:
		_hush = 0.0
	h.hide()
	next += 1
	if next == 7 and clean >= 7:
		Patches.give("rollcall")
	l.run.clean = clean
