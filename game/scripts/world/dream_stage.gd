extends "res://scripts/world/stage_set.gd"
## The sound stage has three sets on the same footprint. Only doors change
## collision, and the director won't call a change with anyone in a doorway.
const PRESS := 0
const CABIN := 1
const DISH := 2
const SETS := ["PRESS","CABIN","DISH"]
const TINT := [AMBER,ICE,RED]
const DIVIDES := [-9.0,-23.0,-44.0]
const COLOURS := [Color("643033"),Color("234355"),Color("80382b")]
const PODIUM := Vector3(0,1.12,3.4)
const CLOCK := Vector3(0,1.15,9.47)
const DESKS := [Vector3(-8.5,1.03,-16),Vector3(8.5,1.03,-16)]
const PLATES := [Vector3(-6,0,-36),Vector3(6,0,-36)]
const TWIN := Vector3(0,0,-54)
const NOTES := [Vector3(-5.25,1.0,0.5),Vector3(8.65,1.0,-20),Vector3(-8.65,1.0,-29)]
const INK := Color("201c2c")
const BRASS := Color("be9361")
const WOOD := Color("774736")
var sets: Array[Node3D] = []
var shutters: Array[StaticBody3D] = []
var signals: Array[MeshInstance3D] = []
var captions: Array[Label3D] = []
var lamps: Array[OmniLight3D] = []
var punches: Array[MeshInstance3D] = []
var flags: Array[MeshInstance3D] = []
var _parts := {}
var _audience_batches: Array = []
var eyes: Array[Node3D] = []
var leaves: Array[Node3D] = []
var headlines: Array[Label3D] = []
var clock: Label3D
var sky: Environment
var twin: CrewBody
var _elapsed := 0.0
var returning := false
var watching: Node3D
var _here := PRESS
var _cue := 0.0

func _prop(parent: Node3D, id: String, point: Vector3, size: float, yaw := 0.0) -> Node3D:
	var model := Props.put(parent,id,point,yaw)
	var bounds := Props.box(model)
	model.scale = Vector3.ONE * size / maxf(0.01,bounds.size[bounds.size.max_axis_index()])
	return Props.place_base(model,point)

func build(lanes: Array) -> void:
	cell = 14.0
	skins = {WOOD: ["wood",0.55,0.0,1.0,0.5], INK: ["pad",0.6,1.0,0.5,0.6]}
	for c: Color in COLOURS:
		skins[c] = ["cloth",0.8,0.0,0.2,0.4]
	_shapes[1].height = 1.0
	_shapes[1].radial_segments = 16
	_shapes[2].rings = 6
	_shapes[2].radial_segments = 14
	sky = Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = INK
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("fee6cb")
	sky.ambient_light_energy = 0.38
	sky.fog_enabled = true
	sky.fog_density = 0.023
	sky.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	sky.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = sky
	we.add_to_group("costly")
	add_child(we)
	# Soundproof shell, continuous carpet runners and brass trim.
	wall(Vector3(0,-0.22,-24),Vector3(22,0.44,68),INK)
	wall(Vector3(0,7.2,-24),Vector3(22,0.4,68),BLACK)
	for z in [9.9,-57.9]:
		wall(Vector3(0,3.5,z),Vector3(22,7,0.4),INK)
	for side in [-1,1]:
		wall(Vector3(side*10.8,3.5,-24),Vector3(0.4,7,68),BLACK)
		for i in 17:
			var z := 8.0-4*i
			piece(Vector3(side*10.38,3.5,z),Vector3(0.52,7,0.37),BRASS)
			piece(Vector3(side*10.08,2.3,z),Vector3(0.12,2.8,0.16),AMBER)
			piece(Vector3(side*1.53,0.009,z),Vector3(0.055,0.018,3.99),BRASS)
			if side==1:
				piece(Vector3(0,6.78,z),Vector3(21.2,0.51,0.34),STEEL)
				piece(Vector3(0,6.48,z),Vector3(3,0.12,0.21),IVORY)
				for end in [-1,1]:
					piece(Vector3(end*9.6,6.82,z),Vector3(0.22,0.45,0.52),BRASS)
		for z in [4,-14,-30,-48]:
			lamps.append(light(Vector3(side*4,4.4,z),AMBER,2.5,13.5))
	for k in 3:
		_arch(k,lanes[k])
	# The same clock, whatever Buttons sees.
	piece(Vector3(0,1.85,9.62),Vector3(5.1,3.7,0.2),WOOD)
	piece(Vector3(0,1.85,9.49),Vector3(4.75,3.42,0.1),BLACK)
	word(Vector3(0,2.57,9.41),"RETURN TO CAMP",4.0,PI,IVORY)
	clock = word(Vector3(0,1.39,9.41),"06   :   55",4,PI,AMBER)
	# A common footprint lets every room transform around a stationary player.
	_table(Vector3(0,0,3.4),Vector3(2.35,0.86,1.05))
	_prop(self,"kettle",Vector3(0.66,0.86,3.4),0.48)
	_mic(Vector3(-0.15,0.86,3.4))
	word(Vector3(0,0.48,3.94),"ARES   /   LIVE",1.93)
	for i in 2:
		var pos: Vector3 = DESKS[i]
		_table(Vector3(pos.x,0,pos.z),Vector3(2.5,0.79,2.3))
		_prop(self,"radio",Vector3(pos.x,0.79,pos.z),0.87,1.57 if i==0 else -1.57)
		word(Vector3(pos.x,0.44,pos.z+1.17),"LINE "+str(i+1),1.68,0,ICE)
		_plate(i)
	for i in NOTES.size():
		var p: Vector3 = NOTES[i]
		_table(Vector3(p.x,0,p.z),Vector3(1.33,0.77,1.1))
		var lamp := dynamic(self,Vector3(p.x,0.8,p.z),Vector3(1.36,0.065,1.13),AMBER)
		flags.append(lamp)
		_prop(self,["press_camera","notepads","photo"][i],Vector3(p.x,0.83,p.z),0.75)
		word(Vector3(p.x,0.47,p.z+0.56),"OFF AIR",1.07)
	_finale()
	batch(self)
	for phase in 3:
		var layer := Node3D.new()
		add_child(layer)
		sets.append(layer)
		_decor(layer,phase)
		batch(layer)
	_audience()
	change(0)

func _table(p: Vector3,size: Vector3) -> void:
	piece(p+Vector3.UP*size.y*0.5,Vector3(size.x-0.15,size.y,size.z-0.1),WOOD)
	piece(p+Vector3.UP*(size.y-0.05),Vector3(size.x,0.1,size.z),BRASS)
	solid(p+Vector3.UP*size.y*0.5,size)

func _mic(p: Vector3) -> void:
	piece(p+Vector3.UP*0.035,Vector3(0.26,0.07,0.26),BLACK,1)
	piece(p+Vector3.UP*0.19,Vector3(0.039,0.34,0.039),STEEL,1)
	piece(p+Vector3.UP*0.36,Vector3(0.16,0.25,0.16),BLACK,2)
	piece(p+Vector3.UP*0.33,Vector3(0.16,0.027,0.16),RED,1)

func _arch(i: int, lane: int) -> void:
	var z: float = DIVIDES[i]
	wall(Vector3(0,5.18,z),Vector3(21.6,3.66,0.56),INK)
	for x in [-9.25,-3.0,3.0,9.25]:
		wall(Vector3(x,1.68,z),Vector3(3.3 if absf(x)>5 else 2.8,3.36,0.56),WOOD)
	for j in 3:
		var x := float(j-1)*6.0
		var gate := solid(Vector3(x,1.675,z),Vector3(3.2,3.35,0.52))
		shutters.append(gate)
		dynamic(gate,Vector3.ZERO,Vector3(3.19,3.35,0.48),JADE if j==lane else HULL)
		for side in [-1,1]:
			dynamic(gate,Vector3(0,0,0.25*side),Vector3(0.055,3.35,0.025),BRASS)
			piece(Vector3(x+1.64*side,1.7,z),Vector3(0.11,3.4,0.72),BRASS)
		signals.append(dynamic(self,Vector3(x,3.43,z),Vector3(3.2,0.14,0.73),RUST))
		if j==lane:
			for side in [-1,1]:
				captions.append(word(Vector3(x,4.12,z+side*0.31),"ASLEEP",4.7,0 if side==1 else PI,AMBER))
			piece(Vector3(x,0.015,z),Vector3(3.18,0.03,1.5),BRASS)
		else:
			for side in [-1,1]:
				word(Vector3(x,4.12,z+side*0.31),"REPLAY",3.25,0 if side==1 else PI,STEEL)
	batch(self)

func gates(lanes: Array, need: Array, ready: Array) -> void:
	for i in 3:
		var enabled: bool = ready[i]
		var open: bool = enabled and _here==int(need[i])
		for j in 3:
			var id := i*3+j
			var target: bool = int(lanes[i])==j
			shutters[id].visible = not (open and target)
			shutters[id].collision_layer = 1 if shutters[id].visible else 0
			signals[id].material_override = coat((ICE if open else AMBER) if target and enabled else RUST)
		for j in 2:
			var sign_ := captions[i*2+j]
			sign_.text = (SETS[int(need[i])] if enabled else ["ON AIR","LINE BUSY","NO WEIGHT"][i])
			sign_.modulate = ICE if open else AMBER
			Fit.label(sign_,4.7)

func _plate(i: int) -> void:
	var p: Vector3 = PLATES[i]
	piece(p+Vector3.UP*0.015,Vector3(3.12,0.03,3.12),BLACK)
	punches.append(dynamic(self,p+Vector3.UP*0.033,Vector3(2.92,0.021,2.92),RUST))
	piece(p+Vector3.UP*0.049,Vector3(2.54,0.021,2.54),HULL)
	piece(p+Vector3.UP*6.1,Vector3(0.065,1.89,0.065),BRASS,1)
	piece(p+Vector3.UP*5.12,Vector3(1.44,0.39,1.44),BLACK,1)
	for j in 3:
		piece(p+Vector3.UP*(5.01-0.13*j),Vector3(1.28-0.18*j,0.15,1.28-0.18*j),STEEL,1)
	piece(p+Vector3.UP*4.72,Vector3(0.82,0.09,0.82),AMBER,1)
	piece(p+Vector3.UP*4.31,Vector3(2.48,0.84,0.12),INK)
	headlines.append(word(p+Vector3(0,4.32,0.08),"STANDBY",2.23,0,AMBER))

func mark_plate(which: int, held: bool) -> void:
	for i in 2:
		punches[i].material_override = coat((ICE if held else AMBER) if i==which else RUST)
		headlines[i].text = ("OPEN" if held else "WAKE") if i==which else "SPARE"
		headlines[i].modulate = (ICE if held else AMBER) if i==which else STEEL

func _finale() -> void:
	for j in 3:
		piece(Vector3(0,0.008+j*0.004,-54),Vector3(7-j*0.66,0.016+j*0.008,7-j*0.66),BRASS if j==1 else INK,1)
	piece(Vector3(0,2.7,-57.61),Vector3(12.8,5.4,0.26),WOOD)
	piece(Vector3(0,2.7,-57.44),Vector3(12.25,5.1,0.13),INK)
	for side in [-1,1]:
		for y in [0.6,4.8]:
			piece(Vector3(side*5.79,y,-57.54),Vector3(0.17,0.17,0.43),BRASS)
	word(Vector3(0,4.12,-57.36),"FIRST FRONTIER",9.0)
	word(Vector3(0,3.26,-57.36),"QUESTIONS   /   07",6.54,0,RED)
	twin = CrewBody.make("buttons")
	add_child(twin)
	twin.position = TWIN + Vector3.UP*0.03
	twin.rotation.y = PI
	twin.play("Idle",0.75)
	solid(TWIN+Vector3.UP*0.57,Vector3(0.8,1.14,0.8))
	light(TWIN+Vector3(0,2.5,1.4),IVORY,2.2,6.5)

func _decor(layer: Node3D, mood: int) -> void:
	for side in [-1,1]:
		for j in 16:
			var z := 6.0-4*j
			var x: float = side*10.49
			piece(Vector3(x,3.5,z),Vector3(0.25,7,3.84),COLOURS[mood])
			match mood:
				PRESS:
					# Velvet folds, gold braid and pockets of stage light.
					piece(Vector3(x-side*0.11,0.075,z),Vector3(0.53,0.15,3.87),BRASS)
					for k in 10:
						piece(Vector3(x-side*0.13,3.5,z-1.68+0.37*k),Vector3(0.3,7,0.4),COLOURS[mood] if k%2 else Color("52233a"),1)
					piece(Vector3(x-side*0.33,1.36,z),Vector3(0.08,0.085,3.85),BRASS)
				CABIN:
					for y in [1.05,3.24]:
						piece(Vector3(x-side*0.13,y,z),Vector3(0.37,1.8,3.74),STEEL)
						piece(Vector3(x-side*0.3,y,z),Vector3(0.13,1.56,3.45),BLACK)
						piece(Vector3(x-side*0.37,y-0.51,z),Vector3(0.21,0.34,3.42),IVORY)
						piece(Vector3(x-side*0.44,y-0.28,z+1.15),Vector3(0.17,0.19,0.91),JADE)
						piece(Vector3(x-side*0.42,y+0.66,z),Vector3(0.075,0.045,1.25),ICE)
				DISH:
					# Wide observation windows. Layer the horizon inside each frame.
					piece(Vector3(x-side*0.11,3.25,z),Vector3(0.31,5,3.85),RUST)
					piece(Vector3(x-side*0.27,3.42,z),Vector3(0.06,4.3,3.56),INK)
					piece(Vector3(x-side*0.31,2.01,z),Vector3(0.05,1.55,3.56),COLOURS[mood])
					for k in 6:
						var h := 1.35+0.47*sin(j*5+k)
						piece(Vector3(x-side*0.35,1.2+h*0.5,z-1.47+0.59*k),Vector3(0.08,h,0.6),RUST)
					piece(Vector3(x-side*0.36,2.85,z),Vector3(0.12,0.055,3.6),RED)
					if j%3==0:
						piece(Vector3(x-side*0.32,4.31,z-0.34),Vector3(1.06,0.065,1.06),AMBER,1,Vector3(0,0,PI/2))
		for z in [2,-12,-27,-49]:
			piece(Vector3(5.9*side,6.08,z),Vector3(3.36,1.95,0.1),COLOURS[mood])
			piece(Vector3(5.9*side,5.24,z),Vector3(3.38,0.13,0.14),TINT[mood])
			var sign_ := word(Vector3(5.9*side,6.13,z+0.065),["LIVE","06:55","LISTEN"][mood],2.8)
			sign_.reparent(layer,false)
	for i in 4:
		var z: float = [-3.7,-18.0,-32.5,-50.0][i]
		piece(Vector3(0,6.1,z),Vector3(0.08,1.86,0.08),STEEL)
		match mood:
			PRESS:
				piece(Vector3(0,5.09,z),Vector3(3.75,0.84,0.29),BLACK)
				var label := word(Vector3(0,5.13,z+0.16),"APPLAUSE",3.15,0,RED)
				label.reparent(layer,false)
			CABIN:
				for d in [-1,1]:
					piece(Vector3(d*2.0,5.24,z),Vector3(4.1,0.22,0.28),STEEL)
					piece(Vector3(d*2.0,5.1,z),Vector3(3.65,0.07,0.21),ICE)
			DISH:
				# Receiver suspended from the roof truss.
				piece(Vector3(0,5.55,z),Vector3(0.24,1.32,0.24),STEEL,1)
				for k in 7:
					piece(Vector3(0,5.13-0.12*k,z),Vector3(0.8+k*0.7,0.13,0.8+k*0.7),BRASS if k%2 else STEEL,1)
				piece(Vector3(0,4.14,z),Vector3(0.21,0.62,0.21),RED,1)

# All 24 reporters share a draw per shape and material. Retain animated
# pivots for the stems and eyes without a draw call per pupil.
func _part(pivot: Node3D, offset: Vector3, size: Vector3, colour: Color, shape: int, tilt := 0.0) -> void:
	var local := Transform3D(Basis(Vector3.BACK,tilt)*Basis.from_scale(size),offset)
	_parts.get_or_add([colour,shape],[]).append([pivot,local])

func _assemble() -> void:
	for key: Array in _parts:
		var transforms: Array[Transform3D] = []
		for item: Array in _parts[key]:
			transforms.append(item[0].global_transform*item[1])
		var group := Props.many(sets[PRESS],_shapes[key[1]],coat(key[0]),transforms,32,false)
		_audience_batches.append([group,_parts[key]])
	_parts.clear()

func _audience() -> void:
	var mounts: Array[Vector3] = []
	for side in [-1,1]:
		for row in 3:
			var at := Vector3(side*4.68,0,-1.85-row*2.25)
			_table(at,Vector3(5.86,0.7,1.28))
			for j in 4:
				var p := at+Vector3((j-1.5)*1.34,0.7,0)
				_mic(p+Vector3(0.38,0,0.29))
				piece(p+Vector3.UP*0.09,Vector3(0.4,0.18,0.4),BLACK,1)
				# The microphones and table stay. The person at the desk changes.
				var sprig := Node3D.new()
				sets[PRESS].add_child(sprig)
				sprig.position = p+Vector3.UP*0.16
				sprig.rotation.y = -side*0.42
				leaves.append(sprig)
				var scale_ := 0.7+0.15*((row+j)%4)
				_part(sprig,Vector3(0,0.56,0),Vector3(0.045,1.16,0.048),BRASS,1)
				_part(sprig,Vector3(0,0.77,0),Vector3(0.53,1.14,0.12),[Color("5d9971"),Color("799f69"),Color("3f8479")][(row+j)%3],2,side*0.24)
				sprig.scale = Vector3.ONE*scale_
				var leaf_key := Node3D.new()
				sprig.add_child(leaf_key)
				leaf_key.position = Vector3(-side*0.016,0.74,0.067)
				eyes.append(leaf_key)
				for k in [-1,1]:
					_part(leaf_key,Vector3(k*0.1,0,0),Vector3(0.142,0.106,0.054),IVORY,2)
					_part(leaf_key,Vector3(k*0.1,0,0.023),Vector3(0.061,0.08,0.035),BLACK,2)
				mounts.append(p)
	batch(self)
	_assemble()
	for p in mounts:
		piece(p+Vector3.UP*0.31,Vector3(0.18,0.32,0.18),ICE,1)
	batch(sets[CABIN])
	for p in mounts:
		piece(p+Vector3.UP*0.74,Vector3(0.04,1.15,0.04),STEEL,1)
		piece(p+Vector3.UP*1.31,Vector3(0.09,0.09,0.09),RED,2)
	batch(sets[DISH])

func change(phase: int) -> void:
	_here = phase
	for i in 3:
		sets[i].visible = i==phase
	sky.fog_light_color = [Color("47263a"),Color("162e39"),Color("552b27")][phase]
	sky.ambient_light_color = [Color("fee6cb"),Color("9de0ec"),Color("f4b898")][phase]
	for lamp in lamps:
		lamp.light_color = [AMBER,ICE,Color("ffa574")][phase]
		lamp.light_energy = [2.65,1.95,2.3][phase]

func react() -> void:
	_cue = 2.1

func _process(dt: float) -> void:
	if _here!=PRESS:
		return
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.z < -22:
		return
	_elapsed += dt
	_cue = maxf(0,_cue-dt)
	for i in leaves.size():
		if returning and is_instance_valid(watching):
			var to := watching.global_position-leaves[i].global_position
			leaves[i].rotation.y = lerp_angle(leaves[i].rotation.y,atan2(to.x,to.z),minf(1,dt*5))
		leaves[i].rotation.z = 0.095*sin(_elapsed*1.5+i*2.2) + (0.17*sin(_elapsed*10+i) if _cue>0 else 0.0)
		var close := not returning and fposmod(_elapsed+0.22*(i%4),4.5)<0.14
		eyes[i].scale.y = 0.08 if close else 1.0
	for entry: Array in _audience_batches:
		var group: MultiMeshInstance3D = entry[0]
		var pieces: Array = entry[1]
		var inv := group.global_transform.affine_inverse()
		for i in pieces.size():
			group.multimesh.set_instance_transform(i,inv*pieces[i][0].global_transform*pieces[i][1])
