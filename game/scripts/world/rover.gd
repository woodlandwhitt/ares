extends Node3D
## The mail truck. Local forward is -Z.
const Stage := preload("res://scripts/world/stage_set.gd")
const RUST := Color("b54220")
const IVORY := Color("dbc699")
const BLACK := Color("26242a")
const STEEL := Color("626771")
var wheels: Array[Node3D] = []
var lamps: Array[SpotLight3D] = []
var tiller: MeshInstance3D
var gauge: Label3D
var body: StaticBody3D
var _blocks := {}

static func paint(col: Color, bright := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.69
	if bright:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.8
	return m

func panel(p: Vector3, s: Vector3, col: Color, tilt := 0.0) -> void:
	if not _blocks.has(col):
		var group: Array[Transform3D] = []
		_blocks[col] = group
	_blocks[col].append(Transform3D(Basis(Vector3.RIGHT, tilt) * Basis.from_scale(s), p))

func _mesh(parent: Node3D, obj: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	parent.add_child(m)
	m.mesh = obj
	m.material_override = material
	m.position = at
	return m

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	panel(Vector3(0,0.64,0), Vector3(2.48,0.48,4.82), RUST)
	panel(Vector3(0,0.98,0.95), Vector3(2.36,0.34,2.9), IVORY)
	panel(Vector3(0,1.35,1.73), Vector3(2.28,0.73,1.16), STEEL)
	panel(Vector3(0,1.68,1.73), Vector3(2.34,0.1,1.2), RUST)
	panel(Vector3(0,1.12,-1.99), Vector3(2.35,0.6,0.89), IVORY)
	panel(Vector3(0,1.37,-1.54), Vector3(2.35,0.20,0.36), BLACK)
	panel(Vector3(0,2.58,-0.78), Vector3(2.52,0.11,2.25), IVORY)
	panel(Vector3(0,1.65,0.28), Vector3(2.33,1.76,0.1), BLACK)
	panel(Vector3(0,0.7,-2.47), Vector3(2.6,0.23,0.22), BLACK)
	for i in 7:
		panel(Vector3(0,0.91+0.065*i,-2.445),Vector3(1.37,0.04,0.04),BLACK)
	var tire := TorusMesh.new()
	tire.outer_radius = 0.66
	tire.inner_radius = 0.17
	tire.rings = 24
	tire.ring_segments = 10
	var hub := CylinderMesh.new()
	hub.top_radius = 0.32
	hub.bottom_radius = 0.32
	hub.height = 0.46
	hub.radial_segments = 14
	var rubber := paint(Color("1d1918"))
	var alloy := paint(STEEL)
	for side: int in [-1,1]:
		panel(Vector3(side*1.16,1.18,-0.69),Vector3(0.14,0.67,1.94),RUST)
		panel(Vector3(side*1.14,2.0,-1.7),Vector3(0.09,1.19,0.12),STEEL,0.19)
		panel(Vector3(side*1.18,1.78,0.19),Vector3(0.1,1.56,0.19),IVORY)
		panel(Vector3(side*1.19,1.39,0),Vector3(0.52,0.06,4.61),IVORY)
		panel(Vector3(side*0.94,1.11,-2.45),Vector3(0.36,0.21,0.06),Game.CREAM)
		var beam := SpotLight3D.new()
		add_child(beam)
		beam.position = Vector3(side*0.98,1.20,-2.55)
		beam.rotation_degrees.x = -6
		beam.light_color = Color("ffdeaa")
		beam.light_energy = 4.0
		beam.spot_range = 39
		beam.spot_angle = 29
		lamps.append(beam)
		for z: float in [-1.76,0.32,1.76]:
			var wheel := Node3D.new()
			add_child(wheel)
			wheel.position = Vector3(side*1.24,0.64,z)
			wheels.append(wheel)
			_mesh(wheel,tire,Vector3.ZERO,rubber).rotation.z = PI/2
			_mesh(wheel,hub,Vector3.ZERO,alloy).rotation.z = PI/2
			var bolts: Array[Transform3D] = []
			for j in 6:
				var a := TAU*j/6
				bolts.append(Transform3D(Basis.from_scale(Vector3(0.06,0.08,0.08)),Vector3(side*0.23,cos(a)*0.21,sin(a)*0.21)))
			Props.many(wheel,BoxMesh.new(),rubber,bolts,16,false)
	panel(Vector3(-0.29,1.445,-1.36),Vector3(0.085,0.085,0.39),STEEL,-0.37)
	for c: Color in _blocks:
		Props.many(self,BoxMesh.new(),paint(c,true) if c == Game.CREAM else Stage.aged(c,0.55,0.35 if c in [STEEL,BLACK] else 0.05,0,["plate",0.5,0.0,1.0,1.0]),_blocks[c],100)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.18
	rim.outer_radius = 0.21
	tiller = _mesh(self,rim,Vector3(-0.29,1.51,-1.19),rubber)
	tiller.rotation.x = PI*0.37
	var bar := BoxMesh.new()
	bar.size = Vector3(0.38,0.037,0.04)
	_mesh(tiller,bar,Vector3.ZERO,alloy)
	gauge = Label3D.new()
	add_child(gauge)
	gauge.position = Vector3(0.18,1.39,-1.356)
	gauge.font = Game.font("mono")
	gauge.font_size = 42
	gauge.pixel_size = 0.0018
	gauge.modulate = Color("ffe2a0")
	body = StaticBody3D.new()
	add_child(body)
	var box := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(2.94,2.53,4.95)
	box.shape = s
	box.position.y = 1.28
	body.add_child(box)
	body.collision_layer = 0

func drive(sp: float, steer: float, dt: float) -> void:
	for w in wheels:
		w.rotation.x -= sp*dt/0.66
	tiller.basis = Basis(Vector3.RIGHT,PI*0.37)*Basis(Vector3.UP,steer*1.2)
	var label := "%02d MPH" % mini(4,roundi(sp/2.5))
	if gauge.text != label:
		gauge.text = label
