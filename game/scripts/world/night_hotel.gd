extends "res://scripts/world/stage_set.gd"
## The company motel. One continuous set from the reception desk to room 8.
const BRASS := Color("bf915e")
const WINE := Color("6b2430")
const OAK := Color("713d28")
const GREEN := Color("1e4c4b")
const PADS := [-15.0,-32.0]
const PIPES := [-9.0,-24.0,-29.0]
const TAPES := [Vector3(-6.35,1.4,-12),Vector3(6.35,1.4,-31)]
const DESK := Vector3(0,1.15,3.25)
const DOORS := [-4.0,0.0,4.0]
const END := -47.5
var gates: Array[StaticBody3D] = []
var lights: Array[OmniLight3D] = []
var pads: Array[MeshInstance3D] = []
var marks: Array[Label3D] = []
var jets: Array[Node3D] = []
var warnings: Array[MeshInstance3D] = []
var seals: Array[MeshInstance3D] = []
var lamps: Array[MeshInstance3D] = []
var panels: Array[Label3D] = []
var hatch: Array[MeshInstance3D] = []
var zebra: CrewBody
var pilot: CrewBody
var guide: CrewBody
var clock: Label3D
var bell: MeshInstance3D
var belt: MeshInstance3D
var emergency := false
var _t := 0.0
var exits: Array[MeshInstance3D] = []
var _last := [-1,-1,-1]
var _contact: PlaneMesh

# A soft footprint on the flat carpet and belt without a shadow map on
# every chandelier. Follow the actor, including when the reel hides them.
func ground(actor: Node3D, width: float) -> void:
	if _contact==null:
		var ramp := GradientTexture2D.new()
		ramp.gradient = Gradient.new()
		ramp.gradient.offsets = PackedFloat32Array([0,0.52,1.0])
		ramp.gradient.colors = PackedColorArray([Color(0,0,0,0.72),Color(0,0,0,0.30),Color(0,0,0,0)])
		ramp.fill = GradientTexture2D.FILL_RADIAL
		ramp.fill_from = Vector2(0.5,0.5)
		ramp.fill_to = Vector2(1.0,0.5)
		var shade := StandardMaterial3D.new()
		shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shade.albedo_texture = ramp
		_contact = PlaneMesh.new()
		_contact.size = Vector2(1.0,0.78)
		_contact.material = shade
	var footprint := MeshInstance3D.new()
	footprint.mesh = _contact
	footprint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	footprint.scale = Vector3(width,1,width)
	footprint.position.y = 0.019
	actor.add_child(footprint)

func _prop(key: String, point: Vector3, size: float, yaw := 0.0) -> Node3D:
	var model := Props.put(self,key,point,yaw)
	var b := Props.box(model)
	model.scale = Vector3.ONE*size/b.size[b.size.max_axis_index()]
	return Props.place_base(model,point)

func build(side: int) -> void:
	skins = {WINE: ["cloth",0.9,0.0,0.0,0.5], OAK: ["wood",0.55,0.0,1.0,0.7], GREEN: ["panel",0.45,1.0,0.6,0.7]}
	_shapes[1].height = 1
	_shapes[1].radial_segments = 20
	_shapes[2].radial_segments = 12
	_shapes[2].rings = 6
	cell = 9.0
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("93a9c3")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_density = 0.008
	env.fog_light_color = Color("524453")
	env.fog_light_energy = 0.4
	world.environment = env
	add_child(world)
	coat(OAK).normal_enabled = true
	coat(OAK).normal_texture = preload("res://textures/g_wood.png")
	coat(OAK).normal_scale = 0.35
	coat(BRASS).metallic = 0.5
	coat(BRASS).roughness = 0.35
	coat(WINE).normal_enabled = true
	coat(WINE).normal_texture = preload("res://textures/g_weave.png")
	coat(WINE).uv1_scale = Vector3(5,47,1)
	wall(Vector3(0,-0.16,-21),Vector3(14,0.32,55),OAK)
	piece(Vector3(0,0,-21),Vector3(8.9,0.018,54),WINE)
	piece(Vector3(0,5,-21),Vector3(14,0.35,55),GREEN)
	wall(Vector3(0,2.5,5.85),Vector3(14,5,0.4),GREEN)
	wall(Vector3(0,2.5,-48.2),Vector3(14,5,0.32),GREEN)
	_corridor()
	piece(Vector3(0,0.02,-2.75),Vector3(13.4,0.025,0.12),ICE)
	_desk()
	_rooms()
	for i in 2:
		_gate(i,side if i==0 else -side)
		var pos: Vector3 = TAPES[i]
		piece(pos,Vector3(1,0.95,0.33),OAK)
		piece(pos+Vector3(0,0.48,0),Vector3(1,0.08,0.36),BRASS)
		_prop("radio",pos+Vector3(0,0.52,0),0.69)
		wall(pos-Vector3(0,0.7,0),Vector3(1,1.4,0.48),GREEN)
		seals.append(dynamic(self,pos+Vector3(0,0,0.19),Vector3(0.7,0.12,0.04),AMBER))
		word(pos+Vector3(0,-0.23,0.18),"TAPE %02d"%(i+1),0.79)
		light(pos+Vector3(0,1,0.5),AMBER,1.6,3)
	for z: float in PIPES:
		_steam(z)
	batch(self,80)
	zebra = CrewBody.make("zebra")
	pilot = CrewBody.make("gary")
	guide = CrewBody.make("nibs")
	for c in [zebra,pilot,guide]:
		add_child(c)
		c.play("Idle")
		ground(c,1.2 if c==zebra else (0.86 if c==pilot else 0.59))
		c.visible = false
		c.treads = false
	guide.position = Vector3(-2.3,0,2.3)
	guide.rotation.y = -0.5

func _corridor() -> void:
	for side in [-1,1]:
		wall(Vector3(side*7,2.5,-21),Vector3(0.42,5,55),GREEN)
		for y in [0.18,1.12,1.29,4.43]:
			piece(Vector3(side*6.74,y,-21),Vector3(0.15,0.07,53.6),BRASS)
		for x in [3.96,4.14,4.36]:
			piece(Vector3(x*side,0.01,-21),Vector3(0.052,0.013,53.1),BRASS)
		for i in 27:
			piece(Vector3(4.25*side,0.014,5-i*2),Vector3(0.15,0.013,0.15),IVORY,0,Vector3(0,PI/4,0))
		for i in 7:
			var z := 0.5-i*7
			var x: float = 6.62*side
			piece(Vector3(x,1.42,z),Vector3(0.38,2.84,1.92),OAK)
			piece(Vector3(x-side*0.2,1.6,z),Vector3(0.08,1.2,1.43),BLACK)
			piece(Vector3(x-side*0.23,1.65,z),Vector3(0.1,0.89,1.2),GREEN)
			word(Vector3(x-side*0.30,1.67,z),"%02d"%(i+1),0.75,-side*PI/2,IVORY)
			piece(Vector3(x-side*0.27,1.01,z+0.67),Vector3(0.18,0.14,0.15),BRASS,2)
			for n in [-1,1]:
				piece(Vector3(x,1.53,z+n),Vector3(0.5,3.06,0.1),BRASS)
			piece(Vector3(x,3.02,z),Vector3(0.5,0.12,2.14),BRASS)
			piece(Vector3(x,3.25,z),Vector3(0.42,0.13,0.83),AMBER)
			piece(Vector3(x,2.3,z-2.55),Vector3(0.37,4.6,0.35),OAK)
			piece(Vector3(side*5.8,4.22,z-2.55),Vector3(2.2,0.38,0.39),OAK,0,Vector3(0,0,side*-0.65))
	for i in 9:
		var z := 3.5-i*6.0
		piece(Vector3(0,4.68,z),Vector3(13.6,0.3,0.6),OAK)
		piece(Vector3(0,4.28,z),Vector3(0.07,0.68,0.07),BRASS)
		for n in 3:
			piece(Vector3(0,4.02-0.12*n,z),Vector3.ONE*(1.72-n*0.39)*Vector3(1,0.13,1),BRASS if n==0 else AMBER,1)
		lights.append(light(Vector3(0,3.55,z),Color("ffb274"),3.8,8.8))
		for side in [-1,1]:
			piece(Vector3(side*5,0.018,z),Vector3(0.09,0.035,1.1),JADE)
	belt = dynamic(self,Vector3(5.49,0.025,-22),Vector3(1.4,0.065,46),BLACK)
	var mat := coat(BLACK).duplicate() as StandardMaterial3D
	mat.normal_enabled = true
	mat.normal_texture = preload("res://textures/g_tread.png")
	mat.uv1_scale = Vector3(1,36,1)
	belt.material_override = mat
	for x in [4.76,6.22]:
		piece(Vector3(x,0.03,-22),Vector3(0.07,0.1,46),BRASS)
	for i in 30:
		piece(Vector3(5.49,0.06,-43.7+i*1.5),Vector3(1.25,0.02,0.04),IVORY)
	for i in 3:
		_prop("suitcase",Vector3(-5.9,0,3.95-i*0.66),0.85,i*0.2)
	solid(Vector3(-5.9,0.44,3.3),Vector3(1,0.88,2.1))

func _desk() -> void:
	wall(Vector3(0,0.5,3.87),Vector3(4.85,1,1.0),OAK)
	piece(Vector3(0,1.04,3.87),Vector3(5.04,0.09,1.15),BRASS)
	for i in 24:
		piece(Vector3(i*0.2-2.3,0.48,3.35),Vector3(0.038,0.84,0.04),BRASS)
	for i in 12:
		for j in 3:
			var p := Vector3(-2.75+0.5*i,1.5+0.44*j,5.48)
			piece(p,Vector3(0.47,0.42,0.33),OAK)
			piece(p-Vector3(0,0,0.18),Vector3(0.4,0.35,0.05),BLACK)
			if (i+j)%4:
				piece(p-Vector3(0,0,0.23),Vector3(0.085,0.19,0.07),BRASS)
	word(Vector3(0,3.53,5.48),"THE    M E R I D I A N",7,PI,AMBER)
	clock = word(Vector3(0,2.97,5.48),"FRONTIER   •   STAFF LODGING",4,PI,ICE)
	_prop("binder",Vector3(0,1.09,3.73),0.72,PI-0.16)
	_prop("plant",Vector3(-1.92,1.09,3.95),1.28)
	_prop("alarm",Vector3(1.63,1.09,3.86),0.47,PI)
	bell = dynamic(self,Vector3(0.85,1.17,3.55),Vector3(0.24,0.15,0.24),BRASS,2)
	light(Vector3(0.2,2.15,2.8),AMBER,2.3,5)

func _gate(i: int, side: int) -> void:
	var z := float(PADS[i])
	var bar := solid(Vector3(0,2.37,z-3),Vector3(13.6,4.78,0.24))
	gates.append(bar)
	dynamic(bar,Vector3.ZERO,Vector3(13.62,4.8,0.26),GREEN)
	for j in 16:
		dynamic(bar,Vector3(j*0.84-6.3,0,0.15),Vector3(0.04,4.8,0.08),BRASS)
	for s in [-1,1]:
		var x: float = s*3.0
		piece(Vector3(x,0.023,z),Vector3(2.76,0.035,2.76),BRASS)
		piece(Vector3(x,0.047,z),Vector3(2.46,0.02,2.46),BLACK)
		pads.append(dynamic(self,Vector3(x,0.064,z),Vector3(2.2,0.024,2.2),AMBER if s==side else HULL))
		var label := word(Vector3(x,2.22,z-2.8),("WEST" if s<0 else "EAST")+("   /   BOOT" if s==side else "   /   OFF"),4.7,0,AMBER if s==side else IVORY)
		label.reparent(bar)
		marks.append(label)
		light(Vector3(x,2,z-1.65),AMBER if s==side else ICE,1.55,4.9)

func _rooms() -> void:
	for i in 3:
		var x: float = DOORS[i]
		hatch.append(dynamic(self,Vector3(x,1.47,END),Vector3(3.0,2.94,0.43),OAK))
		piece(Vector3(x,3.14,END),Vector3(3.44,0.43,0.66),BRASS)
		for n in [-1,1]:
			piece(Vector3(x+n*1.6,1.46,END),Vector3(0.22,2.95,0.66),BRASS)
		word(Vector3(x,3.78,END),"08",1.42,0,AMBER)
		word(Vector3(x,3.15,END+0.35),["A","B","C"][i],0.65,0,IVORY)
		lamps.append(dynamic(self,Vector3(x,2.13,END+0.23),Vector3(0.35,0.35,0.08),JADE,2))
		panels.append(word(Vector3(x,1.42,END+0.24),"•",2.7,0,ICE))
		light(Vector3(x,2.3,END+1.7),Color("78c4c9"),2.3,5.4)
	solid(Vector3(0,2,END),Vector3(13.5,4,0.62))
	word(Vector3(5.48,0.27,-44.8),"BAGGAGE",1.35,0,ICE)
	piece(Vector3(5.48,0.27,-44.86),Vector3(1.48,0.54,0.1),BLACK)

func _steam(z: float) -> void:
	var vapor := Node3D.new()
	var safe := dynamic(self,Vector3(0,0.053,z),Vector3(5.6,0.023,0.38),ICE)
	safe.visible = false
	exits.append(safe)
	add_child(vapor)
	vapor.position.z = z
	jets.append(vapor)
	piece(Vector3(0,0.016,z),Vector3(13.5,0.022,0.5),BLACK)
	warnings.append(dynamic(self,Vector3(0,0.042,z),Vector3(13.5,0.025,0.17),JADE))
	# Crossed transparent billows on a single multi-mesh per pipe.
	var roll := QuadMesh.new()
	roll.size = Vector2(1.18,2.73)
	var mist := ShaderMaterial.new()
	mist.shader = preload("res://shaders/hotel_steam.gdshader")
	mist.set_shader_parameter("puff",preload("res://textures/g_billow.png"))
	var poses: Array[Transform3D] = []
	for i in 26:
		poses.append(Transform3D(Basis.from_euler(Vector3(0,i%2*0.89-0.44,0.11*sin(i))),Vector3(i*0.52-6.5,1.25+0.16*cos(i),0)))
	Props.many(vapor,roll,mist,poses,45,false)
	vapor.visible = false

func vent(i: int, state: int) -> void:
	if _last[i]==state:
		return
	_last[i] = state
	warnings[i].material_override = coat([ICE,AMBER,RED][state])
	jets[i].visible = state==2
	if state==2:
		Sfx.at("thermal",Vector3(0,1,PIPES[i]),-9,1.28,6)

func race(side: int) -> void:
	emergency = true
	for i in PIPES.size():
		var direction := -side if i==1 else side
		vent(i,2)
		jets[i].scale.x = 0.58
		jets[i].position.x = -direction*2.9
		exits[i].position.x = direction*3.75
		exits[i].visible = true

func close_valves() -> void:
	emergency = false
	for i in PIPES.size():
		vent(i,0)
		exits[i].visible = false
	for l in lights:
		l.light_color = Color("ffb274")
		l.light_energy = 3.8

func open_gate(i: int, instant: bool) -> void:
	if gates[i].position.y>5:
		return
	for s in 2:
		pads[2*i+s].material_override = coat(ICE)
	if instant:
		gates[i].position.y = 7.4
	else:
		var bar := gates[i]
		create_tween().tween_property(bar,"position:y",7.4,0.85).set_trans(Tween.TRANS_SINE)

func _process(dt: float) -> void:
	_t += dt
	if emergency:
		for i in lights.size():
			lights[i].light_color = Color("ff643c")
			lights[i].light_energy = 3.5+sin(_t*3.9+i)*(0.16 if Game.settings.reduced_flash else 1.25)
		(belt.material_override as StandardMaterial3D).uv1_offset.y = -_t*1.86
	for v in jets:
		if v.visible:
			v.scale.y = 0.79+sin(_t*9+v.position.z)*0.13
