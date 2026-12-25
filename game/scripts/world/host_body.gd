class_name HostBody
extends Node3D
## What a Host looks like: a suit from the first crew, walking the way something would if it had only seen it done.

var suit: CrewBody
var glow := 0.0
var _mat: ShaderMaterial
var _light: OmniLight3D
var at_glass := false
var _moving := false

func _ready() -> void:
	suit = CrewBody.make("human")
	add_child(suit)
	suit.play(["Zombie_Idle", "Idle", "Zombie_Walk_Fwd"][get_index() % 3], 1.0, 0.0)
	suit.anim.advance(randf() * 2.0)
	suit.set_process(false)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/void_glass.gdshader")
	suit.glass.material_override = _mat
	suit.glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_light = OmniLight3D.new()
	_light.light_color = Game.LISTENING
	_light.omni_range = 2.4
	_light.light_energy = 0.0
	add_child(_light)
	_light.position = Vector3(0, 1.72, -0.45)
	var s := MeshInstance3D.new()          # it stands on the floor, not over it
	var p := PlaneMesh.new()
	p.size = Vector2(1.5, 1.5)
	s.mesh = p
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var r := Gradient.new()
	r.set_color(0, Color(0, 0, 0, 0.75))
	r.set_color(1, Color(0, 0, 0, 0))
	g.gradient = r
	m.albedo_texture = g
	s.material_override = m
	s.position.y = 0.012
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	_settle()

func walk(sp: float) -> void:
	if not _moving:
		_moving = true
		suit.set_process(true)
	suit.play("Zombie_Walk_Fwd", sp * 1.05, 0.12)

## Close enough to touch, and it knows. The arms come up.
func near(who: Node3D, d: float) -> void:
	var w := smoothstep(3.6, 1.3, d) * 0.92
	if w <= 0.01 or at_glass:
		if not suit.aims.is_empty() and not at_glass:
			for k in ["l", "r"]:
				if suit.aims.has(k):
					suit.aims[k][2] = maxf(0.0, float(suit.aims[k][2]) - 0.04)
		return
	suit.set_process(true)
	var to := suit.global_basis.inverse() * (who.global_position + Vector3.UP * 1.1 - (suit.global_position + Vector3.UP * 1.4))
	to = Vector3(clampf(to.x, -0.8, 0.8), clampf(to.y, -0.6, 0.6), minf(to.z, -0.4)).normalized()
	for k in ["l", "r"]:
		var s := 1.0 if k == "r" else -1.0
		var was := float(suit.aims[k][2]) if suit.aims.has(k) else 0.0
		suit.aims[k] = [(to + Vector3(0.16 * s, -0.10, 0)).normalized(), (to + Vector3(-0.10 * s, 0.10, 0)).normalized(), move_toward(was, w, 0.05)]

func reach_out() -> void:
	suit.set_process(true)
	if at_glass:                       # there's a window in the way
		suit.play("Idle", 0.5, 0.5)
		suit.aims.l = [Vector3(-0.30, 0.55, -0.75), Vector3(-0.05, 0.75, -0.65), minf(1.0, float(suit.aims.get("l", [0, 0, 0.0])[2]) + 0.02)]
		return
	suit.play("Zombie_Scratch", 0.55, 0.3)

## It finds its feet before it goes still. Otherwise it's standing where the floor would be, if there were no hills.
func _settle() -> void:
	for i in 24:
		await get_tree().process_frame
		if not is_instance_valid(suit):
			return
		if not suit.is_processing() and suit.is_visible_in_tree():
			suit._process(0.05)

func freeze() -> void:
	_moving = false
	suit.set_process(false)          # mid-step, if that's where it was

func listen(at: Vector3, g: float) -> void:
	suit.gaze = at
	glow = g
	suit.set_process(true)

func _process(dt: float) -> void:
	var h := get_parent() as Host
	if h:
		glow = h.glow
	_mat.set_shader_parameter("glow", glow)
	_light.light_energy = glow * 0.8
	_light.visible = glow > 0.02
