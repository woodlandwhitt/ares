extends Node3D
## The ventilation exchange below the diner. A pressure lock, three wind tunnels,
## an animal quarantine ward and the little space behind its return grille.
const HULL := Color("373f49")
const BLACK := Color("141923")
const STEEL := Color("637076")
const JADE := Color("356c71")
const IVORY := Color("d3bd95")
const RUST := Color("af5027")
const AMBER := Color("ffb965")
const ICE := Color("77ede6")
const RED := Color("ff5941")
const MOUTH := [Vector3(-8,1.45,-9.6),Vector3(0,1.45,-9.6),Vector3(8,1.45,-9.6)]
const PIPES := [Vector3(-13.3,1.45,-37),Vector3(-13.3,1.45,-54),Vector3(13.3,1.45,-54),Vector3(13.3,1.45,-37)]
const ROCKS := [Vector3(-10.2,0,2.6),Vector3(10.2,0,-3.4),Vector3(-10.6,0,-46),Vector3(10.6,0,-46)]
const CAGE := Vector3(0,1.36,-46)
const NEST := Vector3(0,1.12,-66)
const HOME := Vector3(0,1.35,9.58)
var witnesses: Array[Vector3] = []
var doors: Array[StaticBody3D] = []
var horns: Array[MeshInstance3D] = []
var fans: Array[Node3D] = []
var airflow: Array[MeshInstance3D] = []
var beacons: Array[MeshInstance3D] = []
var lamps: Array[OmniLight3D] = []
var memory: Node3D
var dial: Label3D
var _paint := {}
var _batches := {}
var _shapes := [BoxMesh.new(), CylinderMesh.new(), SphereMesh.new()]
var _pulse := 0.0
var _source := -1
var _desk := -1
var _gust := 0.0
var _time := 0.0

func coat(color: Color) -> StandardMaterial3D:
	if not _paint.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.76
		if color in [AMBER,ICE,RED]:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 1.65
		elif color == STEEL:
			mat.metallic = 0.4
		_paint[color] = mat
	return _paint[color]

func piece(at: Vector3, dims: Vector3, color: Color, shape := 0, rot := Vector3.ZERO) -> void:
	var key := [color,shape]
	if not _batches.has(key):
		var poses: Array[Transform3D] = []
		_batches[key] = poses
	_batches[key].append(Transform3D(Basis.from_euler(rot)*Basis.from_scale(dims),at))

func batch(parent: Node3D) -> void:
	for k: Array in _batches:
		Props.many(parent, _shapes[k[1]], coat(k[0]), _batches[k], 65, false)
	_batches.clear()

func dynamic(parent: Node3D, pos: Vector3, dims: Vector3, col: Color, shape := 0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _shapes[shape]
	m.material_override = coat(col)
	m.scale = dims
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func solid(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	col.shape = b
	body.add_child(col)
	add_child(body)
	body.position = at
	return body

func wall(at: Vector3, dims: Vector3, color := HULL) -> void:
	piece(at,dims,color)
	solid(at,dims)

func word(at: Vector3, line: String, width: float, yaw := 0.0, tint := IVORY) -> Label3D:
	var tag := Label3D.new()
	tag.text = line
	tag.font = Game.font("bold")
	tag.font_size = 48
	tag.pixel_size = 0.013
	tag.outline_size = 3
	tag.modulate = tint
	tag.visibility_range_end = 30
	add_child(tag)
	tag.position = at
	tag.rotation.y = yaw
	return Fit.label(tag,width)

func light(at: Vector3, color: Color, power: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = power
	lamp.omni_range = reach
	lamp.shadow_enabled = false
	add_child(lamp)
	lamp.position = at
	return lamp

func build() -> void:
	_shapes[1].height = 1.0
	_shapes[1].radial_segments = 14
	_shapes[2].rings = 6
	_shapes[2].radial_segments = 12
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a1019")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9aaebf")
	env.ambient_light_energy = 0.33
	env.fog_enabled = true
	env.fog_light_color = Color("283449")
	env.fog_density = 0.035
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	var sky := WorldEnvironment.new()
	sky.environment = env
	sky.add_to_group("costly")
	add_child(sky)
	wall(Vector3(0,-0.2,-29),Vector3(29,0.4,79),BLACK)
	wall(Vector3(0,7.3,-29),Vector3(29,0.6,79),BLACK)
	for i in 39:
		var z := 9.0-2*i
		for side in [-1,1]:
			piece(Vector3(side*7,0.005,z),Vector3(13.98,0.01,1.98),HULL if i%3 else STEEL)
			piece(Vector3(side*13.7,3.5,z),Vector3(0.3,7,0.23),STEEL)
			for x in [2.4,5.8]:
				piece(Vector3(side*x,6.8,z),Vector3(0.42,2.02,0.42),RUST if x>3 else STEEL,1,Vector3(PI/2,0,0))
		if i%3==0:
			piece(Vector3(0,6.43,z),Vector3(28,0.36,0.35),STEEL)
			piece(Vector3(0,6.22,z),Vector3(4.5,0.07,0.18),AMBER if i%2 else ICE)
	for side in [-1,1]:
		wall(Vector3(side*14,3.5,-29),Vector3(0.6,7,79),JADE)
		for height in [0.45,3.2,4.9]:
			piece(Vector3(side*13.54,height,-29),Vector3(0.33,78,0.33),STEEL,1,Vector3(PI/2,0,0))
		for z in [0,-40,-52]:
			piece(Vector3(side*13.61,2.15,z),Vector3(0.26,3.32,0.26),BLACK)
			piece(Vector3(side*13.42,2.15,z),Vector3(0.16,3,0.15),AMBER)
	wall(Vector3(0,3.5,10),Vector3(28,7,0.6))
	wall(Vector3(0,3.5,-68),Vector3(28,7,0.6))
	piece(Vector3(0,1.7,9.65),Vector3(4.6,3.4,0.16),RUST)
	piece(Vector3(0,1.7,9.55),Vector3(0.09,3.4,0.05),BLACK)
	word(Vector3(0,2.75,9.53),"ALL NIGHT DINER",4.0,PI)
	dial = word(Vector3(0,1.45,9.51),"SERVICE ACCESS",3.7,PI,AMBER)
	for x in [-12.0,-4.0,4.0,12.0]:
		wall(Vector3(x,3.5,-21),Vector3(4,7,22),JADE)
	wall(Vector3(0,5.4,-10.3),Vector3(28,3.2,0.6))
	word(Vector3(0,5.2,-9.98),"01     /     AIR EXCHANGE",11)
	for lane in 3:
		var x: float = MOUTH[lane].x
		_shutter(x,-10.3,4)
		_horn(MOUTH[lane],Vector3.BACK)
		word(Vector3(x,4.2,-9.96),["A    •    LAUNDRY","B    •    MESS","C    •    CLINIC"][lane],3.8)
		# A header over the ward end of each passage doubles as a wayfinding light.
		piece(Vector3(x,4.02,-31.86),Vector3(4,0.94,0.40),BLACK)
		word(Vector3(x,4.1,-32.09),["A","B","C"][lane]+"   /   DINER",3.3,PI)
		beacons.append(dynamic(self,Vector3(x,3.63,-32.08),Vector3(3.7,0.12,0.09),RUST))
		for i in 6:
			var z := -11.7-i*3.7
			for side in [-1,1]:
				piece(Vector3(x+side*1.93,2,z),Vector3(0.2,4,0.23),STEEL)
				piece(Vector3(x+side*1.8,0.56,z),Vector3(0.08,0.18,0.18),AMBER)
				piece(Vector3(x+side*1.6,0.018,z),Vector3(0.09,0.02,3.59),IVORY)
			piece(Vector3(x,4,z),Vector3(4,0.26,0.27),STEEL)
			airflow.append(dynamic(self,Vector3(x,3.86,z),Vector3(2.4,0.07,0.10),ICE))
			if i in [1,4]:
				_rotor(Vector3(x+1.84,2.05,z-1.45),-PI/2)
		light(Vector3(x,2.8,-22),AMBER,1.6,11)
	batch(self)
	_ward()
	batch(self)
	_vent()
	batch(self)
	for i in ROCKS.size():
		var p: Vector3 = ROCKS[i]
		var boulder := Props.place_base(Props.put(self,"boulder_b",p,i*0.67,0.79),p)
		witnesses.append(Props.center(boulder))
		var bounds := boulder.transform*Props.box(boulder)
		solid(bounds.get_center(),bounds.size*0.87)
		var tag := Props.support(self,p+Vector3(0,0.11,1.0),Vector3(0.61,0.22,0.13),BLACK)
		word(tag.position+Vector3(0,0,0.067),"EXHIBIT  0%d"%(i+1),0.52,0,AMBER)
	light(Vector3(0,4,4),AMBER,2.5,14)
	light(Vector3(0,4,-7),ICE,1.7,13)

func _shutter(x: float,z: float,w: float) -> void:
	batch(self)
	var gate := solid(Vector3(x,1.9,z),Vector3(w,3.8,0.38))
	doors.append(gate)
	for j in 12:
		piece(Vector3(0,(j-5.5)*0.316,0),Vector3(w,0.302,0.33),RUST if j in [0,10] else STEEL)
	for side in [-1,1]:
		piece(Vector3(side*(w*0.5-0.18),0,0.18),Vector3(0.17,3.8,0.07),BLACK)
	batch(gate)

func open_gate(index: int, snap := false) -> void:
	var gate := doors[index]
	if gate.has_meta("open"):
		return
	gate.set_meta("open",true)
	if index<3:
		beacons[index].material_override = coat(ICE)
	if gate.position.y > 5:
		return
	if snap:
		gate.position.y = 5.82
	else:
		Sfx.at("shutter",gate.position,-6)
		create_tween().tween_property(gate,"position:y",5.82,1.0).set_trans(Tween.TRANS_SINE)

func _horn(at: Vector3, normal: Vector3) -> void:
	var yaw := atan2(normal.x,normal.z)
	var rot := Vector3(PI/2,yaw,0)
	# The intake speakers slide up with their shutters.
	var parent: Node3D = doors.back() if horns.size()<3 else self
	var p := parent.to_local(at)
	var mount := dynamic(parent,p-normal*0.26,Vector3(1.14,0.73,1.14),BLACK,1)
	mount.rotation = rot
	var lens := dynamic(parent,p+normal*0.12,Vector3(0.94,0.06,0.94),IVORY,1)
	lens.rotation = rot
	horns.append(lens)
	for i in 5:
		var bar := dynamic(parent,p+normal*0.17+Vector3.UP*(i-2)*0.14,Vector3(0.84,0.062,0.05),BLACK)
		bar.rotation.y = yaw

func _rotor(at: Vector3,yaw: float) -> void:
	batch(self)
	var base_ := Node3D.new()
	add_child(base_)
	base_.position = at
	base_.rotation.y = yaw
	var disk := dynamic(base_,Vector3(0,0,-0.1),Vector3(2.22,0.2,2.22),BLACK,1)
	disk.rotation.x = PI/2
	var rotor := Node3D.new()
	base_.add_child(rotor)
	fans.append(rotor)
	for i in 7:
		var angle := i*TAU/7
		piece(Vector3(cos(angle),sin(angle),0)*0.55,Vector3(0.95,0.24,0.065),STEEL,0,Vector3(0,0,angle))
	piece(Vector3.ZERO,Vector3(0.36,0.36,0.15),RUST,2)
	batch(rotor)
	# Two guard rails tie every slat into the fan housing, clear of the blades.
	for side in [-1,1]:
		var x: float = 0.54*side
		piece(Vector3(x,0,0.102),Vector3(0.055,2.24,0.053),RUST)
		for end in [-1,1]:
			piece(Vector3(x,end*1.09,-0.079),Vector3(0.08,0.08,0.44),BLACK)
	for i in 9:
		var y := (i-4)*0.23
		var width := 2*sqrt(1.13*1.13-y*y)
		piece(Vector3(0,y,0.092),Vector3(width,0.036,0.04),STEEL)
	batch(base_)

func _ward() -> void:
	# The fourth gate is the animal-sized service return, enlarged for maintenance.
	for side in [-1,1]:
		wall(Vector3(side*8,3.5,-60),Vector3(12,7,0.58),RUST)
		wall(Vector3(side*4.5,3.5,-64),Vector3(1,7,8))
		for j in 5:
			var x: float = side*(3.0+2.3*j)
			piece(Vector3(x,2.35,-59.6),Vector3(2.1,3.6,0.25),BLACK)
			for k in 5:
				piece(Vector3(x,1.0+k*0.56,-59.43),Vector3(1.92,0.12,0.15),STEEL)
			piece(Vector3(x,4.15,-59.43),Vector3(1.4,0.06,0.12),AMBER)
		for z in [-33,-59]:
			piece(Vector3(side*8,5,z),Vector3(11.5,0.4,0.36),RUST)
			piece(Vector3(side*13.45,2.52,z),Vector3(0.45,5.05,0.42),RUST)
			piece(Vector3(side*2.48,5.98,z),Vector3(0.29,2.1,0.3),RUST)
		for j in 13:
			piece(Vector3(side*2.25,0.012,-33-2*j),Vector3(0.10,0.011,1.37),IVORY)
		light(Vector3(side*10,3.2,-46),ICE,1.6,11)
	wall(Vector3(0,5.4,-60),Vector3(4.1,3.2,0.58),BLACK)
	word(Vector3(0,4.69,-59.69),"RETURN",3.7,0,AMBER)
	_shutter(0,-60,4)
	for i in PIPES.size():
		var p: Vector3 = PIPES[i]
		var n := Vector3(-signf(p.x),0,0)
		piece(p+Vector3.UP*0.82-n*0.29,Vector3(0.32,4.56,2.72),BLACK)
		_horn(p,n)
		word(p+Vector3.UP*1.12-n*0.11,["WATER","SEED","NIGHT","LIGHT"][i],2.4,PI/2*n.x,ICE)
	# An oversized suspended birdcage in the cone of the exam lamp.
	var at := Vector3(0,0,-46)
	piece(at+Vector3.UP*0.11,Vector3(2.5,0.22,2.5),STEEL,1)
	piece(at+Vector3.UP*0.6,Vector3(1.66,0.85,1.66),JADE,1)
	solid(at+Vector3.UP*0.7,Vector3(2.0,1.4,2.0))
	for y in [1.04,2.75]:
		piece(at+Vector3.UP*y,Vector3(2,0.14,2),IVORY,1)
	for i in range(3,30):
		var ang := i*TAU/32.0
		piece(at+Vector3(0.94*sin(ang),1.89,0.94*cos(ang)),Vector3(0.032,1.74,0.032),IVORY,1)
	for side in [-1,1]:
		piece(at+Vector3(0.53*side,1.9,1.17),Vector3(0.048,1.72,0.86),RUST)
	piece(at+Vector3.UP*1.53,Vector3(0.086,1.94,0.086),IVORY,1,Vector3(0,0,PI/2))
	piece(at+Vector3.UP*4.9,Vector3(0.09,4.24,0.09),STEEL,1)
	piece(at+Vector3.UP*3.5,Vector3(1.34,0.14,1.34),AMBER,1)
	piece(at+Vector3(0,0.69,0.82),Vector3(1.13,0.36,0.13),BLACK)
	word(at+Vector3(0,0.69,0.89),"WARD   /   07",1.0)
	lamps.append(light(at+Vector3(0,2.25,0.63),AMBER,3.7,10))
	lamps.append(light(at+Vector3(0,4,-10),AMBER,2,12))
	lamps.append(light(at+Vector3(0,4,10),ICE,2,12))

func _vent() -> void:
	var p := Vector3(0,0,-66)
	wall(p+Vector3.UP*0.49,Vector3(3.8,0.98,1.4),JADE)
	piece(p+Vector3.UP*0.99,Vector3(3.9,0.08,1.45),STEEL)
	piece(p+Vector3(0,2.34,-1.62),Vector3(6,2.7,0.24),BLACK)
	word(p+Vector3(0,3.02,-1.49),"PROVIDENCE    /    52",4.4,0,AMBER)
	word(p+Vector3(0,2.42,-1.49),"PRUITT   •   OKAFOR   •   HALE",4.85)
	word(p+Vector3(0,1.93,-1.49),"MARSH   •   LINDQVIST   •   DELACROIX",4.85)
	for i in 24:
		var a := i*TAU/24
		var radius := 0.34+0.025*(i%4)
		var twig := Vector3(radius*sin(a),1.063+0.014*(i%4),radius*cos(a))
		piece(p+twig,Vector3(0.45,0.067,0.056),IVORY if i%3 else RUST,0,Vector3(0,a,0.14))
	# A counterweighted tin weather vane on a stand. Its head turns towards the sound.
	piece(p+Vector3.UP*1.33,Vector3(0.04,0.62,0.04),STEEL,1)
	batch(self)
	memory = Node3D.new()
	add_child(memory)
	memory.position = p+Vector3.UP*1.62
	piece(Vector3.ZERO,Vector3(0.6,0.31,0.28),IVORY,2,Vector3(0,0,0.31))
	piece(Vector3(0.19,0.18,0),Vector3.ONE*0.26,AMBER,2)
	piece(Vector3(0.31,0.15,0),Vector3(0.15,0.12,0.1),RUST,2)
	for side in [-1,1]:
		piece(Vector3(0.23,0.20,0.117*side),Vector3.ONE*0.037,BLACK,2)
		piece(Vector3(-0.07,0,0.12*side),Vector3(0.46,0.19,0.065),JADE,2,Vector3(0,0,0.18))
	for k in 3:
		piece(Vector3(0.10+0.036*k,0.327,0),Vector3(0.035,0.22,0.033),IVORY,2,Vector3(0,0,0.82-k*0.18))
	piece(Vector3(-0.37,-0.104,0),Vector3(0.46,0.07,0.12),RUST,0,Vector3(0,0,0.19))
	batch(memory)
	light(p+Vector3(0,2.94,0.76),AMBER,2.5,8)

func desk(i: int,on: bool) -> void:
	_desk = i+3 if on else -1
	horns[i+3].material_override = coat(AMBER if on else IVORY)

func pulse(index: int) -> void:
	if _source>=0:
		horns[_source].material_override = coat(AMBER if _source==_desk else IVORY)
	_source = index
	_pulse = 2.9
	horns[index].material_override = coat(ICE)

func gust(active: bool) -> void:
	_gust = 1 if active else 0
	for panel in airflow:
		panel.material_override = coat(RED if active else ICE)

func emergency(on: bool) -> void:
	for lamp in lamps:
		lamp.light_energy = 0.18 if on else 2.0
	dial.text = "PUSH TO EXIT" if on else "SERVICE ACCESS"

func _process(dt: float) -> void:
	_time += dt
	for rotor in fans:
		rotor.rotate_z(-dt*(0.7+5.3*_gust))
	if _pulse>0:
		_pulse -= dt
		if _pulse<=0:
			horns[_source].material_override = coat(AMBER if _source==_desk else IVORY)
	memory.rotation.y = 0.4*sin(_time*1.6)+(_pulse*0.4 if _pulse>0 else 0.0)
