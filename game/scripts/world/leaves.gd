class_name Leaves
extends MultiMeshInstance3D
## Two hundred eucalyptus leaves in a cabin with no gravity. The vent wants them. You can brush them away, for a while.

const N := 210
const SLOTS := 84
const FREE := 0
const STUCK := 1
const GONE := 2

var lo := Vector3(-1.95, 0.12, -2.25)
var hi := Vector3(1.95, 2.34, 2.5)
var vent := Vector3(0, 2.41, 0.55)
var size_ := Vector2(0.46, 0.31)
var pull := 0.0                           # how hard the vent draws
var back := 18.0                          # seconds before a brushed leaf comes back
var stuck := 0
var swallow := false                      # the filter's working: they go in and don't come out
var pos := PackedVector3Array()
var vel := PackedVector3Array()
var ang := PackedVector3Array()
var spin := PackedVector3Array()
var big := PackedFloat32Array()
var state := PackedByteArray()
var rest := PackedFloat32Array()
var _buf := PackedFloat32Array()
var _tick := 0
var _t := 0.0
var _r := RandomNumberGenerator.new()

func _ready() -> void:
	_r.seed = 11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(0, 0, -0.085), Vector3(0.014, 0.007, -0.03), Vector3(-0.014, 0.007, -0.03), Vector3(0.012, 0.010, 0.03), Vector3(-0.012, 0.010, 0.03), Vector3(0.016, 0.0, 0.095), Vector3(0, -0.002, -0.03), Vector3(0, 0.002, 0.03)]
	for f in [[0, 1, 6], [0, 6, 2], [6, 1, 3], [6, 3, 7], [2, 6, 7], [2, 7, 4], [7, 3, 5], [4, 7, 5]]:
		for k in f:
			st.set_normal(Vector3(pts[k].x * 26.0, 1, 0).normalized())
			st.set_uv(Vector2(pts[k].x * 40.0, pts[k].z * 5.0))
			st.add_vertex(pts[k])
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.33, 0.47, 0.35)
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(0.10, 0.16, 0.06)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = st.commit()
	multimesh.instance_count = N
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-2.5, -0.5, -3), Vector3(5, 3.5, 7))
	_buf.resize(N * 16)
	for a in [pos, vel, ang, spin]:
		a.resize(N)
	big.resize(N)
	state.resize(N)
	rest.resize(N)
	for i in N:
		state[i] = GONE
		big[i] = _r.randf_range(0.75, 1.35)
		var g := _r.randf_range(0.75, 1.2)
		var c := Color(g * _r.randf_range(0.9, 1.25), g, g * _r.randf_range(0.85, 1.1))
		_buf[i * 16 + 12] = c.r
		_buf[i * 16 + 13] = c.g
		_buf[i * 16 + 14] = c.b
		_buf[i * 16 + 15] = 1.0
		_place(i)
	multimesh.buffer = _buf

func _v(a: float) -> Vector3:
	return Vector3(_r.randf_range(-a, a), _r.randf_range(-a, a), _r.randf_range(-a, a))

## The closet lets go of all of them at once.
func burst(from: Vector3, toward: Vector3) -> void:
	for i in N:
		state[i] = FREE
		pos[i] = from + Vector3(_r.randf_range(-0.35, 0.35), _r.randf_range(-0.8, 0.8), _r.randf_range(-0.3, 0.3))
		vel[i] = toward * _r.randf_range(0.8, 4.2) + _v(0.8)
		ang[i] = _v(PI)
		spin[i] = _v(7.0)
		rest[i] = _r.randf_range(0.5, 5.0)

## Already everywhere, for when the story picks up from here.
func fill() -> void:
	for i in N:
		state[i] = FREE
		pos[i] = Vector3(_r.randf_range(lo.x, hi.x), _r.randf_range(lo.y, hi.y), _r.randf_range(lo.z, hi.z))
		vel[i] = _v(0.1)
		ang[i] = _v(PI)
		spin[i] = _v(0.8)
		rest[i] = 0.0
	for i in SLOTS:
		_stick(i)

func _stick(i: int) -> void:
	state[i] = STUCK
	stuck += 1
	pos[i] = vent + Vector3(_r.randf_range(-size_.x, size_.x), _r.randf_range(-0.05, 0.02), _r.randf_range(-size_.y, size_.y))
	vel[i] = Vector3.ZERO
	spin[i] = Vector3.ZERO
	ang[i] = Vector3(_r.randf_range(-0.7, 0.7), _r.randf_range(-PI, PI), _r.randf_range(-0.7, 0.7))

func clog() -> float:
	return float(stuck) / SLOTS

## A hand goes through them. Returns how many it moved.
func brush(eye: Vector3, dir: Vector3, side: Vector3, hard: float, dt: float) -> int:
	var n := 0
	for i in N:
		if state[i] == GONE:
			continue
		var d := pos[i] - eye
		var l := d.length()
		if l > 1.5 or l < 0.05 or d.dot(dir) / l < 0.90:
			continue
		if state[i] == STUCK:
			if _r.randf() > dt * 2.3 * hard:
				continue
			stuck -= 1
			n += 1
		state[i] = FREE
		rest[i] = back * _r.randf_range(0.7, 1.4)
		vel[i] = side * _r.randf_range(0.5, 1.4) * hard + Vector3(0, -0.45, 0) + _v(0.35)
		spin[i] = _v(6.0)
	return n

func _physics_process(dt: float) -> void:
	_t += dt
	_tick += 1
	var h := dt * 2.0
	var me := Vector3.INF
	var push := Vector3.ZERO
	var p := get_tree().get_first_node_in_group("player") as Player
	if p:
		me = p.cam.global_position
		push = p.velocity
	for i in range(_tick % 2, N, 2):
		if state[i] == GONE:
			continue
		if state[i] == STUCK:
			if swallow:
				rest[i] -= h
				pos[i].y += h * 0.25
				if pos[i].y > vent.y + 0.25:
					state[i] = GONE
					stuck -= 1
				_place(i)
			elif (_tick + i) % 7 == 0:
				ang[i].x += _r.randf_range(-0.06, 0.06)
				_place(i)
			continue
		var v := vel[i]
		var q := pos[i]
		rest[i] = maxf(0.0, rest[i] - h)
		v *= 1.0 - minf(0.9, h * (0.55 if v.length_squared() < 0.6 else 1.5))
		v += Vector3(sin(q.y * 3.1 + _t * 0.5), sin(q.z * 2.7 + _t * 0.4 + 1.0), sin(q.x * 2.9 + _t * 0.45 + 2.0)) * 0.05 * h
		if pull > 0.0 and rest[i] <= 0.0:
			var d := vent - q
			var l := d.length()
			v += d / maxf(l, 0.05) * pull * h * (0.35 + 0.5 / (0.4 + l))
			if l < 0.55 and absf(d.x) < size_.x and absf(d.z) < size_.y and d.y < 0.12:
				if swallow:
					state[i] = GONE
					_place(i)
					continue
				if stuck < SLOTS:
					_stick(i)
					_place(i)
					continue
		var m := q - me
		var ml := m.length_squared()
		if ml < 0.20:
			v += m.normalized() * h * 1.6 + push * h * 1.5
		q += v * h
		for k in 3:
			if q[k] < lo[k]:
				q[k] = lo[k]
				v[k] = absf(v[k]) * 0.4
			elif q[k] > hi[k]:
				q[k] = hi[k]
				v[k] = -absf(v[k]) * 0.4
		pos[i] = q
		vel[i] = v
		spin[i] *= 1.0 - minf(0.5, h * 0.35)
		ang[i] += spin[i] * h
		_place(i)
	multimesh.buffer = _buf

func _place(i: int) -> void:
	var o := i * 16
	var b := Basis.from_euler(ang[i]) * (0.0 if state[i] == GONE else big[i])
	var p := pos[i]
	_buf[o] = b.x.x; _buf[o + 1] = b.y.x; _buf[o + 2] = b.z.x; _buf[o + 3] = p.x
	_buf[o + 4] = b.x.y; _buf[o + 5] = b.y.y; _buf[o + 6] = b.z.y; _buf[o + 7] = p.y
	_buf[o + 8] = b.x.z; _buf[o + 9] = b.y.z; _buf[o + 10] = b.z.z; _buf[o + 11] = p.z
