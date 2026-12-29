extends "res://scripts/world/reel.gd"
## The public tape and the return feed run side by side. Nobody on Mars hears this.
const NAMES := ["ARES","NIBS","BUTTONS","KEPLER","REG","ZEBRA","GARY"]
var screens: Array[ShaderMaterial] = []
var order: Label3D
var counter: Label3D
var reels: Array[MeshInstance3D] = []
var leak: OmniLight3D
# Time between the two heartbeats closes with the two traces on the scope.
const PULSES := [0.02,0.84,1.66,2.48,3.30]

func booth() -> void:
	position.y = 400
	_shapes[1].height = 1.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("668091")
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	cam.environment = env
	_room()
	_deck()
	batch(self)

func _ready() -> void:
	booth()
	header = "EARTH    /    MISSION CONTROL     •     DELAYED RETURN"
	shots = [
		[Vector3(-1.3,2.2,8.5),Vector3(-0.5,1.8,7.9),Vector3(0,1.72,0),50,5.3,"j60",""],
		[Vector3(0.32,1.76,2.15),Vector3(-0.24,1.87,1.72),Vector3(0,1.92,0),39,4.2,"desk01",""],
		[Vector3(3.2,1.39,4.08),Vector3(2.86,1.35,3.92),Vector3(2.25,1.38,2.94),36,3.4,"f43",""],
		[Vector3(-0.33,1.64,4.2),Vector3(0.12,1.53,4.12),Vector3(0,1.37,2.96),38,4.8,"desk02",""],
		[Vector3(0.12,1.53,4.12),Vector3(0.04,1.39,3.86),Vector3(0,1.37,2.96),38,4.8,"desk03",""],
		[Vector3(-0.55,1.54,4.5),Vector3(-0.42,1.48,4.31),Vector3(0,1.37,2.98),33,2.35,"desk04",""],
		[Vector3(0.04,1.39,3.86),Vector3(0.1,1.38,3.83),Vector3(0,1.37,2.98),37,2.15,"desk05",""],
		[Vector3(-3.14,1.55,4.7),Vector3(-2.91,1.48,4.58),Vector3(-2.25,1.4,2.94),33,2.1,"desk06",""],
		[Vector3(-2.91,1.48,4.58),Vector3(-2.78,1.47,4.47),Vector3(-2.25,1.4,2.94),27,2.55,"desk07",""],
		[Vector3(1.0,1.74,7.8),Vector3(0.3,1.62,7.45),Vector3(0,1.89,0),52,3.8,"f03",""],
		[Vector3(0.2,1.98,1.7),Vector3(0,1.93,1.41),Vector3(0,1.91,0),36,3.7,"","[ An eighth heartbeat falls into step with Kepler’s. ]"]
	]
	roll()

func _room() -> void:
	piece(Vector3(0,-0.1,4),Vector3(12,0.2,11),BLACK)
	piece(Vector3(0,4.31,4),Vector3(12,0.2,11),HULL)
	piece(Vector3(0,2.1,-0.43),Vector3(12,4.2,0.2),HULL)
	piece(Vector3(0,2.1,9.1),Vector3(12,4.2,0.2),BLACK)
	for side in [-1,1]:
		piece(Vector3(5.9*side,2.1,4.35),Vector3(0.2,4.2,9.5),JADE)
		piece(Vector3(1.93*side,2.28,8.965),Vector3(3.75,1.08,0.07),AMBER)
	for x in [-3.2,0,3.2]:
		piece(Vector3(x,4.17,3.4),Vector3(2.4,0.08,0.32),ICE)
	piece(Vector3(0,3.78,4.6),Vector3(0.08,0.88,0.08),STEEL)
	piece(Vector3(0,3.32,4.6),Vector3.ONE*0.36,RED,2)
	for i in 7:
		var x := (i-3)*1.5
		piece(Vector3(x,1.18,-0.13),Vector3(1.47,2.36,0.41),BLACK)
		piece(Vector3(x,1.73,0.03),Vector3(1.43,1.19,0.2),STEEL)
		piece(Vector3(x,1.73,0.11),Vector3(1.36,1.13,0.13),HULL)
		word(Vector3(x,1.34,0.181),"%02d  %s"%[i+1,NAMES[i]],0.97,0,ICE)
		for j in 6:
			piece(Vector3(x-0.49+j*0.19,1.017,0.086),Vector3(0.12,0.069,0.04),AMBER if j==3 else JADE)
		var display := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1.29,0.73)
		display.mesh = quad
		display.position = Vector3(x,1.875,0.178)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/telemetry.gdshader")
		mat.set_shader_parameter("channel",float(i))
		mat.set_shader_parameter("origin_y",global_position.y)
		screens.append(mat)
		display.material_override = mat
		add_child(display)
	piece(Vector3(0,2.82,-0.12),Vector3(10.6,0.88,0.43),BLACK)
	counter = word(Vector3(0,2.82,0.106),"FIRST FRONTIER     /     07  RECEIVING",5.35,0,ICE)
	for pos in [-3.0,0.0,3.0]:
		light(Vector3(pos,2,1.08),ICE,1.5,3.7)

func _deck() -> void:
	piece(Vector3(0,0.48,2.75),Vector3(8.6,0.96,1.4),HULL)
	piece(Vector3(0,0.97,2.75),Vector3(8.74,0.08,1.52),STEEL)
	for x in [-2.25,2.25]:
		piece(Vector3(x,1.4,2.69),Vector3(1.63,0.79,0.41),BLACK)
		piece(Vector3(x,1.4,2.904),Vector3(1.58,0.74,0.038),JADE)
		for side in [-1,1]:
			var at := Vector3(x+side*0.37,1.42,2.967)
			piece(at,Vector3(0.61,0.1,0.61),BLACK,1,Vector3(PI/2,0,0))
			piece(at+Vector3.BACK*0.048,Vector3(0.55,0.024,0.55),STEEL,1,Vector3(PI/2,0,0))
			reels.append(dynamic(self,at+Vector3.BACK*0.065,Vector3(0.48,0.049,0.018),BLACK))
		word(Vector3(x,1.083,2.932),"CABIN   /   ROLL  07",0.82,0,AMBER)
	for i in 22:
		var x := (i-10.5)*0.37
		piece(Vector3(x,1.029,3.24),Vector3(0.23,0.04,0.16),RED if i%7==0 else JADE)
	piece(Vector3(0,1.36,2.7),Vector3(1.19,0.72,0.52),BLACK)
	piece(Vector3(0,1.37,2.968),Vector3(1.09,0.61,0.018),IVORY)
	order = word(Vector3(0,1.37,2.984),"FORM   40\nMISSING     07\nRESCUE     PENDING",0.88,0,BLACK)
	order.outline_size = 0
	order.line_spacing = 6
	light(Vector3(0,1.94,3.48),AMBER,1.5,2.6)
	leak = light(Vector3(2.73,1.62,3.48),AMBER,1.4,3.1)

func cut() -> void:
	match shot:
		0: cue("click_on",-5)
		1:
			header = "PRIVATE    /    MEDICAL TELEMETRY"
			cue("heart",-5)
		2: cue("switch",-6)
		3: cue("printer",-9)
		4:
			order.text = "FORM   40\nMISSING     00\nRECORD     ALL"
			order.modulate = Color("9d1816")
			counter.text = "NO CREW AT THIS LOCATION"
			counter.modulate = RED
			leak.light_color = RED
			cue("clunk",-4,0.68)
		5:
			order.text = "FORM   40\nLAST CONTACT\n__:__"
		6:
			order.text = "FORM   40\nLAST CONTACT\n04:10"
			cue("printer",-12)
		9:
			header = "PUBLIC    /    APPROVED FOR BROADCAST"
			cue("click_on",-5)
		10:
			header = "PRIVATE    /    INPUT 08     •     NO CALL SIGN"
			screens[3].set_shader_parameter("redacted",true)
			cue("breath",-9,0.7)

func _process(dt: float) -> void:
	super(dt)
	if shot==10:
		screens[3].set_shader_parameter("delay",_lag(elapsed))
		for beat: float in PULSES:
			if elapsed-dt<beat and elapsed>=beat:
				cue("heart",-10,1.07)
			var second := beat+_lag(beat)
			if elapsed-dt<second and elapsed>=second:
				cue("heart",-9,0.78)
	for spool in reels:
		spool.rotation.z -= dt*1.85

func _lag(t: float) -> float:
	return 0.46*(1.0-smoothstep(0.18,2.97,t))
