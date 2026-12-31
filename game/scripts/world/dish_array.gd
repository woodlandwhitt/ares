extends "res://scripts/world/stage_set.gd"
## The far side. An 82 m service bridge over a ravine and a two-axis antenna.
const MOTOR := Vector3(0,2.25,-74.4)
const GATE := Vector3(0,2.1,4.35)
const LOGS := [Vector3(-6.5,2.18,-21),Vector3(6.5,2.18,-51)]
const TRACKS := [-13.0,-32.0,-46.0,-64.0]
const AXIS := Vector3(0,31,-117)
const COPPER := Color("a57550")
var turn := Node3D.new()
var bowl := Node3D.new()
var cranes: Array[Node3D] = []
var seals: Array[MeshInstance3D] = []
var keys: Array[MeshInstance3D] = []
var pocket: OmniLight3D
var mast: MeshInstance3D
var bulbs: Array[MeshInstance3D] = []
var nibs: CrewBody
var kepler: CrewBody
var sky: MarsLook

func build() -> void:
	_shapes[1].height = 1.0
	# No lander on this side. Only the horizon mesh and sky from Mars.
	sky = MarsLook.new()
	add_child(sky)
	sky.data = Game.read_json("res://data/mars.json")
	sky.heights = FileAccess.get_file_as_bytes("res://data/mars_height.bin").to_float32_array()
	sky.position = Vector3(0,-32,80)
	sky._ground()
	sky._light()
	sky.set_dusk(0.94)
	sky.sky.set_shader_parameter("night",0.55)
	sky.env.ambient_light_energy = 1.25
	sky.env.fog_density = 0.0025
	sky.sun.light_energy = 1.32
	_bridge()
	_stations()
	_telescope()
	nibs = CrewBody.make("nibs")
	add_child(nibs)
	nibs.position = Vector3(-1.38,0,1.0)
	nibs.rotation.y = -0.75
	nibs.play("Idle")
	kepler = CrewBody.make("kepler")
	add_child(kepler)
	kepler.position = Vector3(0.58,0,-0.86)
	kepler.rotation.y = PI-0.6
	kepler.play("Idle")
	kepler.reflector = nibs
	nibs.reflector = kepler
	kepler.gaze = nibs
	nibs.gaze = kepler.position+Vector3.UP*3.4

func _bridge() -> void:
	wall(Vector3(0,-0.34,-35),Vector3(14.5,0.68,82),HULL)
	# A work grating with physical scale independent of the deck mesh.
	var floor_ := dynamic(self,Vector3(0,-0.035,-35),Vector3(13.7,0.08,82),STEEL)
	var mat := coat(STEEL).duplicate() as StandardMaterial3D
	mat.normal_enabled = true
	mat.normal_texture = preload("res://textures/g_grate.png")
	mat.normal_scale = 0.71
	mat.uv1_scale = Vector3(6,38,1)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	floor_.material_override = mat
	for side in [-1,1]:
		solid(Vector3(7.15*side,4,-35),Vector3(0.3,8,82))
		for y in [0.21,1.2]:
			piece(Vector3(7*side,y,-35),Vector3(0.16,0.14,82),STEEL)
		piece(Vector3(2.75*side,0,-35),Vector3(0.105,0.026,82),IVORY)
		for i in 21:
			var z := 5.0-i*4
			piece(Vector3(side*7,0.68,z),Vector3(0.22,1.36,0.18),RUST)
			piece(Vector3(side*7,1.39,z),Vector3(0.24,0.1,0.21),ICE if i%3 else AMBER)
			piece(Vector3(side*3.1,0,z),Vector3(0.31,0.031,1.0),COPPER)
			piece(Vector3(side*6,-27,z),Vector3(0.75,54,1.04),HULL)
		for i in 7:
			piece(Vector3(side*6.8,3.04,-i*12),Vector3(0.32,6.08,0.32),HULL)
			piece(Vector3(side*6.8,6.1,-i*12),Vector3(0.62,0.2,0.62),AMBER)
	for z in [5.6,-75.8]:
		solid(Vector3(0,4,z),Vector3(14,8,0.4))
		wall(Vector3(0,0.78,z),Vector3(14,1.56,0.36),HULL)
	for z: float in TRACKS:
		for side in [-1,1]:
			piece(Vector3(side*6.98,3.47,z),Vector3(0.4,6.94,0.53),STEEL)
		piece(Vector3(0,6.9,z),Vector3(14.4,0.55,0.53),HULL)
		piece(Vector3(0,6.63,z),Vector3(13.6,0.09,0.31),AMBER)
		for i in 21:
			piece(Vector3((i-10)*0.61,0,z),Vector3(0.26,0.04,1.64),RUST,0,Vector3(0,-0.25,0))
	batch(self,156)
	for z: float in TRACKS:
		var trolley := Node3D.new()
		add_child(trolley)
		cranes.append(trolley)
		trolley.position.z = z
		piece(Vector3(0,6.51,0),Vector3(2,0.4,0.87),STEEL)
		for x in [-0.64,0.64]:
			piece(Vector3(x,4.93,0),Vector3(0.08,3.22,0.08),BLACK)
		piece(Vector3(0,3.04,0),Vector3(3.26,1.46,1.2),RUST)
		for x in [-1.36,-0.84,-0.32,0.2,0.72,1.24]:
			piece(Vector3(x,3.02,0),Vector3(0.24,1.27,1.24),BLACK,0,Vector3(0,0,-0.28))
		piece(Vector3(0,2.32,0),Vector3(3.45,0.16,1.33),RED)
		batch(trolley,94)
		var lamp := light(Vector3.ZERO,RED,1.9,4.1)
		lamp.reparent(trolley,false)
		lamp.position = Vector3(0,2.2,0)

func _stations() -> void:
	wall(Vector3(0,2.6,5.05),Vector3(5.9,5.2,0.6),HULL)
	piece(Vector3(0,2.32,4.69),Vector3(3.2,4.56,0.17),JADE)
	piece(Vector3(0,2.33,4.54),Vector3(0.08,4.6,0.2),BLACK)
	word(Vector3(0,3.14,4.50),"AIRLOCK   07",2.3,PI)
	mast = dynamic(self,Vector3(0,4.72,4.68),Vector3(2.48,0.24,0.3),AMBER)
	pocket = light(Vector3(0,3.3,2.6),AMBER,4,7)
	light(Vector3(-2,1.9,-1.9),ICE,1.75,5)
	wall(Vector3(0,1.42,-75.17),Vector3(4.45,2.84,1.15),STEEL)
	piece(Vector3(0,2.09,-74.52),Vector3(4.08,1.2,0.19),BLACK)
	word(Vector3(0,2.25,-74.408),"AZ    +    EL      /      FAR SIDE",3.65,0,ICE)
	for i in 9:
		keys.append(dynamic(self,Vector3((i-4)*0.43,1.79,-74.41),Vector3(0.32,0.085,0.09),JADE))
	light(Vector3(0,3,-73.4),ICE,2.1,6)
	for i in 2:
		var at: Vector3 = LOGS[i]
		var side := signf(at.x)
		piece(Vector3(6.94*side,1.54,at.z),Vector3(0.41,3.08,1.73),HULL)
		piece(at+Vector3.RIGHT*side*0.14,Vector3(0.33,1.22,1.55),BLACK)
		seals.append(dynamic(self,at+Vector3.UP*0.49,Vector3(0.18,0.1,1.29),AMBER))
		word(at+Vector3.LEFT*side*0.04,"PATCH  0%d"%(i+1),1.26,-side*PI/2,AMBER)
		light(at-Vector3.RIGHT*side,AMBER,1.6,4)
		for z in [-25,-56]:
			var x := side*6.87
			piece(Vector3(x,2,z),Vector3(0.26,4,0.29),HULL)
			piece(Vector3(x,3.7,z),Vector3(0.5,0.6,0.66),JADE)
			for j in 4:
				piece(Vector3(x,3.52+0.113*j,z),Vector3(0.54,0.036,0.46),ICE)
	batch(self,115)

func _panel(r: float, angle: float) -> Vector3:
	return Vector3(r*cos(angle),r*sin(angle),r*r/68.0)

func _bar(a: Vector3,b: Vector3,d: float,col: Color) -> void:
	var axis := (b-a).normalized()
	piece((a+b)*0.5,Vector3(d,a.distance_to(b)+d*0.3,d),col,0,Basis(Quaternion(Vector3.UP,axis)).get_euler())

func _telescope() -> void:
	piece(Vector3(0,-14,-117),Vector3(16,81,16),HULL,1)
	for i in 10:
		piece(Vector3(0,24-i*5,-117),Vector3(17,0.89,17),STEEL,1)
	piece(Vector3(0,26,-117),Vector3(20,1,20),RUST,1)
	batch(self,250)
	add_child(turn)
	turn.position = AXIS
	turn.add_child(bowl)
	piece(Vector3(0,-4.2,0),Vector3(15,1.8,15),STEEL,1)
	for x in [-5.5,5.5]:
		piece(Vector3(x,-2.2,-1.9),Vector3(2.3,5.6,3.9),HULL)
		piece(Vector3(x,0,-1.9),Vector3(2.78,2.78,2.78),RUST,2)
	batch(turn,252)
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 64:
		var a := i*TAU/64.0
		var b := a+TAU/64.0
		for j in 8:
			var r := 4.0*j
			var pts := [_panel(r,a),_panel(r,b),_panel(r+4,b),_panel(r+4,a)]
			for n in ([0,2,3] if j==0 else [0,1,2,0,2,3]):
				var p: Vector3 = pts[n]
				skin.set_normal(Vector3(-p.x/34,-p.y/34,1).normalized())
				skin.set_uv(Vector2(p.x,p.y)*0.29)
				skin.set_color(Color("aabcbe") if (i/4+j)%2 else Color("dde1ca"))
				skin.add_vertex(p)
			_bar(pts[2],pts[3],0.37 if j==7 else 0.12,STEEL)
			if i%2==0:
				_bar(pts[0],pts[3],0.2,STEEL)
		if i%16==0:
			_bar(_panel(28,a),Vector3(0,0,17),0.45,COPPER)
			bulbs.append(dynamic(bowl,_panel(32,a),Vector3.ONE*1.22,RED,2))
	piece(Vector3(0,0,17),Vector3(2.64,2.64,4),BLACK)
	piece(Vector3(0,0,19),Vector3(2.2,2.2,0.4),ICE)
	piece(Vector3(0,0,-1.7),Vector3(14,14,3.7),STEEL,2)
	batch(bowl,250)
	skin.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = skin.commit()
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.vertex_color_is_srgb = true
	metal.normal_enabled = true
	metal.normal_texture = preload("res://textures/g_plate.png")
	metal.normal_scale = 0.6
	metal.roughness = 0.47
	metal.metallic = 0.36
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = metal
	bowl.add_child(m)
	point(Vector2.ZERO)

func point(aim: Vector2) -> void:
	turn.rotation.y = aim.x*0.84
	bowl.rotation.x = -(0.42+aim.y*0.39)
	for i in keys.size():
		keys[i].material_override = coat(ICE if i==roundi(4+aim.x*4) else JADE)

func signal_change(home: bool,blackout: bool) -> void:
	pocket.light_energy = 0.05 if blackout else 4.0
	mast.material_override = coat(BLACK if blackout else (RED if home else AMBER))
	for bulb in bulbs:
		bulb.material_override = coat(ICE if home else RED)
