class_name Arms
extends Node3D
## Ares's hands, seen by Ares: the radio comes up to talk, the wrist comes up when the air is low or you look down at it,
## and there's a thumbs-up, which does nothing.

var player: Player
var radio: MeshInstance3D
var gauge: MeshInstance3D
var thumb: MeshInstance3D
var hold: MeshInstance3D
var needle: Node3D
var carried: Node3D
var talking := 0.0                         # 1 while the radio's up
var show_thumb := 0.0
var show_gauge := 0.0
var show_hold := 0.0
var _t := 0.0
var _sway := Vector2.ZERO
var _last := Vector2.ZERO
var _light: OmniLight3D
var _y := {}

static func _mat(n: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var p := "res://models/hands/hand_%s_" % n
	m.albedo_texture = load(p + "col.png")
	m.normal_enabled = true
	m.normal_texture = load(p + "nor.png")
	var orm: Texture2D = load(p + "orm.png")
	m.ao_enabled = true
	m.ao_texture = orm
	m.ao_light_affect = 0.5
	m.roughness_texture = orm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = orm
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	return m

func _part(n: String) -> MeshInstance3D:
	var s := (load("res://models/hand_%s.glb" % n) as PackedScene).instantiate()
	var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	m.owner = null
	m.get_parent().remove_child(m)
	s.free()
	m.material_override = _mat(n)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = Vector3(0, -0.5, 0)
	return m

func _ready() -> void:
	radio = _part("radio")
	gauge = _part("gauge")
	thumb = _part("thumb")
	hold = _part("hold")
	var q: Array = Game.read_json("res://data/needle.json")
	var v := func(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
	needle = Node3D.new()
	gauge.add_child(needle)
	needle.transform = Transform3D(Basis(v.call(q[1]), v.call(q[2]), v.call(q[3])), v.call(q[0]))
	var n := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.0022, 0.036, 0.0012)
	n.mesh = b
	n.position.y = 0.012
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.09, 0.04)
	n.material_override = m
	needle.add_child(n)
	carried = Props.put(hold, "tape", Vector3(0.13, -0.205, -0.455), 2.7, 1.0, 100.0)
	carried.rotation = Vector3(0.5, 2.9, 0.1)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.6, 1.0, 0.75)
	_light.light_energy = 0.0
	_light.omni_range = 0.5
	_light.position = Vector3(0.17, -0.08, -0.38)
	add_child(_light)

func _process(dt: float) -> void:
	_t += dt
	var look := Vector2(player.yaw + player._loose.x, player.pitch + player._loose.y)
	var d := look - _last
	d.x = wrapf(d.x, -PI, PI)
	_last = look
	_sway = _sway.lerp(Vector2(clampf(d.x, -0.1, 0.1), clampf(d.y, -0.1, 0.1)) * 0.35, 1.0 - exp(-dt * 10.0))
	var ease_ := 1.0 - exp(-dt * 7.0)
	var up := {radio: talking, gauge: show_gauge, thumb: show_thumb, hold: show_hold}
	var breathe := sin(_t * (1.5 + player.strain * 2.0)) * (0.003 + player.strain * 0.004)
	for m: MeshInstance3D in up:
		_y[m] = lerpf(_y.get(m, -0.5), lerpf(-0.42, 0.0, up[m]) + breathe, ease_)
		var y: float = _y[m]
		var home := Vector3(0.09, 0.17, -0.12) if m == gauge else Vector3.ZERO
		m.position = home + Vector3(_sway.x * 0.5, y + _sway.y * 0.4 - player.cam.position.y * 0.35, -player.cam.position.x * 0.6)
		m.rotation = Vector3((1.0 - smoothstep(-0.42, 0.0, y)) * -0.4, 0, _sway.x * 0.6)
		m.visible = y > -0.40
	_light.light_energy = move_toward(_light.light_energy, 0.25 * talking, dt)
	# 125 degrees either side: empty on the left, full on the right. It never lies.
	var shake := sin(_t * 31.0) * 0.012 * player.strain
	(needle.get_child(0) as Node3D).position = Vector3(sin(deg_to_rad(-125.0 + 250.0 * player.air)), cos(deg_to_rad(-125.0 + 250.0 * player.air)), 0) * 0.012
	(needle.get_child(0) as Node3D).rotation.z = -deg_to_rad(-125.0 + 250.0 * player.air) + shake
