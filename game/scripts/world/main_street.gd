extends Node3D
## A furnished town in a pressure tunnel. The shop windows face across each street.
const STREETS := ["ORCHARD", "FOUNDRY", "CRESCENT"]
const STORES := [["SUNRISE FLORIST","POST OFFICE"],["WESTERN ELECTRIC","MOON PICTURES"],["LUCKY LANES","THE LAST STOP"]]
const INK := Color("18212b")
const RED := Color("9a302b")
const JADE := Color("246160")
const TILE := Color("d4bc94")
const BRASS := Color("c89452")
const STEEL := Color("5b696b")
const PINK := Color("ff6545")
const ICE := Color("6be6dc")
const LIGHT := Color("ffcb85")
const Z := [0.0,-16.0,-32.0]
const BELL := Vector3(0,0.98,-46.5)
var _batches := {}
var _porcelain: ArrayMesh
var _shapes := [BoxMesh.new(),SphereMesh.new(),CylinderMesh.new()]
var _frame := Transform3D.IDENTITY
var _lit: Array[Node3D] = []
var _figures: Array[Node3D] = []
var keys := {}
var slips := {}
var digits := {}
var sign: Label3D
var meter: Label3D
var counter_items: Array[Node3D] = []
var special: Node3D
var env: Environment

## A street's cut into lengths, because one mesh can only be lit by eight lamps.
const CELL := 13.0

func _part(at: Vector3, dims: Vector3, color: Color, shape := 0, rot := Vector3.ZERO) -> void:
	if shape == 0 and dims.z > CELL * 1.5 and rot.x == 0.0 and rot.y == 0.0:
		var n := ceili(dims.z / CELL)
		for i in n:
			_part(at + Vector3(0,0,((i + 0.5) / n - 0.5) * dims.z), Vector3(dims.x,dims.y,dims.z / n), color, 0, rot)
		return
	var k := [color, shape, floori((_frame * at).z / CELL)]
	if not _batches.has(k):
		var group: Array[Transform3D] = []
		_batches[k] = group
	_batches[k].append(_frame * Transform3D(Basis.from_euler(rot)*Basis.from_scale(dims),at))

const Stage := preload("res://scripts/world/stage_set.gd")
const SKINS := {RED: ["pad",0.8,1.0,0.7,1.0], TILE: ["plate",0.9,1.0,0.8,1.0], INK: ["tread",0.62,1.0,0.6,1.0]}
var _done := {}

func _finish(color: Color, shape: int) -> Material:
	var key := [color,mini(shape,1)]
	if _done.has(key):
		return _done[key]
	var bright := color == STEEL or color == BRASS
	if color in [PINK, ICE, LIGHT]:
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.72
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 2.1
		_done[key] = m
	else:
		_done[key] = Stage.aged(color,0.32 if bright else 0.66,0.48 if bright else 0.0,shape,SKINS.get(color,[]))
	return _done[key]

func _flush(parent: Node) -> void:
	for k: Array in _batches:
		Props.many(parent,_shapes[k[1]],_finish(k[0],k[1]),_batches[k],78,false)
	_batches.clear()

func _solid(at: Vector3, dims: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dims
	col.shape = box
	body.add_child(col)
	add_child(body)
	body.transform = _frame * Transform3D(Basis.IDENTITY,at)

func _word(parent: Node, at: Vector3, s: String, col: Color, width: float, pixels := 0.008) -> Label3D:
	var label := Label3D.new()
	parent.add_child(label)
	label.transform = _frame * Transform3D(Basis.IDENTITY,at)
	label.text = s
	label.font = Game.font("bold")
	label.font_size = 64
	label.modulate = col
	label.pixel_size = pixels
	label.outline_size = 6
	label.visibility_range_end = 54
	return Fit.label(label,width)

func _light(on: Node, at: Vector3, color: Color, power: float, reach: float) -> void:
	var l := OmniLight3D.new()
	on.add_child(l)
	l.position = _frame * at
	l.light_color = color
	l.light_energy = power
	l.omni_range = reach
	l.distance_fade_enabled = true
	l.distance_fade_begin = 24.0
	l.distance_fade_length = 9.0

func build(sides: Array) -> void:
	_shapes[1].radial_segments = 12
	_shapes[1].rings = 6
	_shapes[2].radial_segments = 16
	_shapes[2].height = 1.0
	var world := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("131621")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9eb6d8")
	env.ambient_light_energy = 0.43
	env.fog_enabled = true
	env.fog_light_color = Color("303246")
	env.fog_density = 0.022
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	world.environment = env
	world.add_to_group("costly")
	add_child(world)
	_part(Vector3(0,-0.16,-19),Vector3(35,0.32,62),INK)
	_solid(Vector3(0,-0.5,-19),Vector3(35,1,62))
	for end in [10,-49]:
		_part(Vector3(0,4,end),Vector3(34,10,1),JADE)
		_solid(Vector3(0,4,end),Vector3(34,10,1))
	# Vault ribs and maintenance pipes under the regolith.
	for i in 13:
		var a := (i-6)*PI/13
		var p := Vector3(sin(a)*16,-4+cos(a)*16,-19)
		_part(p,Vector3(4.02,0.62,62),INK,0,Vector3(0,0,-a))
		for j in 10:
			_part(p+Vector3(-sin(a)*0.42,-cos(a)*0.42,j*6.0-27),Vector3(3.87,0.38,0.32),STEEL,0,Vector3(0,0,-a))
	for side in [-1,1]:
		for i in 3:
			_part(Vector3(side*(3.4+0.55*i),9.5,-19),Vector3(0.38,61,0.38),RED if i==1 else STEEL,2,Vector3(PI/2,0,0))
		for j in 12:
			_part(Vector3(side*0.19,0.002,8-j*4),Vector3(0.07,0.008,2.6),BRASS)
		for gap in [7.0,-8.0,-24.0,-43.0]:
			var length := 6.0 if gap>0 else (14.0 if gap < -32 else 8.0)
			var mid := Vector3(side*11,3.5,gap)
			_part(mid,Vector3(12,7,length),JADE if gap==-8 else INK)
			_solid(mid,Vector3(12,7,length))
			for j in int(length):
				_part(Vector3(side*4.96,2.3,gap-length/2+j+0.5),Vector3(0.14,4.6,0.10),STEEL)
			for y in [0.25,3.5,5.4]:
				_part(Vector3(side*4.91,y,gap),Vector3(0.21,0.13,length),BRASS)
			_part(Vector3(side*4.81,0.19,gap),Vector3(0.06,0.055,length),LIGHT)
			_part(Vector3(side*4.96,3.27,gap),Vector3(0.10,0.12,length),RED)
		for j in 3:
			# Hangers extend from the sign to a crossbar under the vaulted roof.
			_part(Vector3(side*4.95,7.8,Z[j]),Vector3(0.19,3.6,0.19),STEEL)
			_part(Vector3(side*4.13,10.37,Z[j]),Vector3(0.15,2.13,0.15),STEEL)
			_part(Vector3(side*4.16,9.61,Z[j]),Vector3(2.0,0.21,0.35),STEEL)
	_flush(self)
	for i in 3:
		var lights := Node3D.new()
		add_child(lights)
		_lit.append(lights)
		var z: float = Z[i]
		_part(Vector3(0,5.8,z),Vector3(10.4,1.0,0.38),INK)
		_word(self,Vector3(0,5.8,z+0.20),STREETS[i]+"   /   0"+str(i+1),LIGHT,7)
		_part(Vector3(0,5.27,z),Vector3(9.8,0.08,0.2),LIGHT)
		_light(lights,Vector3(0,4,z),LIGHT,3.4,10)
		for side in [-1,1]:
			_frame = Transform3D(Basis(Vector3.UP,-side*PI/2),Vector3(side*12,0,z))
			_store(i,side,side==int(sides[i]),lights)
		_frame = Transform3D.IDENTITY
	_diner()
	_flush(self)

func _store(i: int, side: int, panel: bool, lights: Node3D) -> void:
	var paint: Color = [RED,JADE,BRASS][i]
	_part(Vector3(0,3,-2),Vector3(8.15,7,0.4),INK)
	_solid(Vector3(0,3,-1),Vector3(8.1,7,2.05))
	_part(Vector3(0,0.27,0),Vector3(8,0.54,0.28),paint)
	_part(Vector3(0,3.2,0),Vector3(8,1.6,0.34),paint)
	_part(Vector3(0,0.48,-0.85),Vector3(8,0.08,2),STEEL)
	for x in [-3.85,3.85]:
		_part(Vector3(x,1.7,0),Vector3(0.25,3.4,0.28),TILE)
	for j in 16:
		_part(Vector3(-3.75+j*0.5,2.5,0.45),Vector3(0.5,0.16,1.3),TILE if j%2 else paint,0,Vector3(0.18,0,0))
	var store: String = STORES[i][0 if side<0 else 1]
	_word(self,Vector3(0,3.23,0.19),store,TILE,6.9)
	for j in 3:
		_part(Vector3(0,0.004,2+j*0.4),Vector3(6.8,0.010,0.065),TILE)
	_flush(self)
	_part(Vector3(0,3.85,0.19),Vector3(7.9,0.10,0.10),ICE)
	_part(Vector3(0,2.37,0.42),Vector3(7.6,0.12,0.10),LIGHT)
	_light(lights,Vector3(0,2.1,0.9),LIGHT,2.2,6)
	_flush(lights)
	var window := Node3D.new()
	add_child(window)
	window.transform = _frame
	_figures.append(window)
	var saved := _frame
	_frame = Transform3D.IDENTITY
	for j in 3:
		_dummy(window,j)
	_frame = saved
	var at := Vector3(1.85 if panel else -1.85,0.84,0.48)
	_part(at+Vector3(0,-0.77,0),Vector3(1.48,0.15,0.52),STEEL)
	_part(at,Vector3(1.40,1.58,0.42),INK)
	_part(at+Vector3(0,0,0.22),Vector3(1.28,1.43,0.04),STEEL)
	_solid(at,Vector3(1.4,1.65,0.45))
	if panel:
		keys[i] = _frame * (at+Vector3(0,0,0.35))
		_word(self,at+Vector3(0,0.52,0.26),"GRID   0"+str(i+1),LIGHT,1.05)
		var labels: Array[Label3D] = []
		for j in 3:
			var p := at+Vector3((j-1)*0.39,0.06,0.30)
			_part(p,Vector3(0.32,0.47,0.1),INK)
			labels.append(_word(self,p+Vector3(0,0,0.06),str(j+1),TILE,0.24,0.004))
		digits[i] = labels
		_part(at+Vector3(0,-0.38,0.27),Vector3(1.15,0.055,0.08),PINK)
	else:
		slips[i] = _frame * (at+Vector3(0,0,0.35))
		_word(self,at+Vector3(0,0.4,0.26),"CLAIM CHECK",ICE,1.09)
		_part(at+Vector3(0,0.06,0.27),Vector3(0.8,0.1,0.10),INK)
		_part(at+Vector3(0,-0.09,0.35),Vector3(0.56,0.32,0.05),TILE,0,Vector3(-0.36,0,0))
		_part(at+Vector3(0,-0.38,0.27),Vector3(1.15,0.055,0.08),ICE)
	_flush(self)

func _dummy(window: Node3D, n: int) -> void:
	var figure := Node3D.new()
	window.add_child(figure)
	figure.rotation.y = (1-n)*0.24
	var model := MeshInstance3D.new()
	figure.add_child(model)
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.visibility_range_end = 36
	if _porcelain:
		model.mesh = _porcelain
		return
	_part(Vector3(0,0.22,0),Vector3(0.43,0.45,0.42),RED)
	_part(Vector3(0,0.76,0),Vector3(0.41,0.66,0.26),TILE,1)
	_part(Vector3(0,1.05,0),Vector3(0.13,0.18,0.13),BRASS,2)
	_part(Vector3(0,1.26,0.02),Vector3(0.27,0.36,0.29),TILE,1)
	for side in [-1,1]:
		_part(Vector3(0.054*side,1.285,0.154),Vector3(0.033,0.02,0.02),INK,1)
		_part(Vector3(0.218*side,0.84,0.03),Vector3(0.105,0.32,0.105),TILE,2,Vector3(-0.15,0,0))
		_part(Vector3(0.215*side,0.67,0.06),Vector3.ONE*0.105,BRASS,1)
		_part(Vector3(0.185*side,0.62,0.20),Vector3(0.085,0.30,0.085),TILE,2,Vector3(-1.27,0,side*0.18))
		_part(Vector3(0.14*side,0.57,0.37),Vector3(0.085,0.058,0.145),TILE,1)
		_part(Vector3(0.11*side,0.47,0.18),Vector3(0.15,0.44,0.15),TILE,2,Vector3(PI/2,0,0))
		_part(Vector3(0.11*side,0.25,0.38),Vector3(0.105,0.45,0.105),TILE,2)
	# One shared surface for all nineteen seated figures, including the diner guest.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: Array in _batches:
		var arrays: Array = _shapes[k[1]].surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for t: Transform3D in _batches[k]:
			var normal := t.basis.inverse().transposed()
			for index in indices:
				st.set_color(k[0])
				st.set_normal((normal*normals[index]).normalized())
				st.add_vertex(t*points[index])
	_batches.clear()
	st.index()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.36
	st.set_material(mat)
	_porcelain = st.commit()
	model.mesh = _porcelain

func _diner() -> void:
	for i in 12:
		for j in 14:
			_part(Vector3((i-5.5)*0.8,0.006,-37.75-j*0.8),Vector3(0.795,0.01,0.795),TILE if (i+j)%2 else INK)
	for side in [-1,1]:
		_part(Vector3(side*4.77,2.25,-37),Vector3(0.22,4.5,0.28),STEEL)
	_part(Vector3(0,4.5,-37),Vector3(10,1.4,0.3),RED)
	_part(Vector3(0,3.51,-37),Vector3(4.2,0.62,0.23),INK)
	meter = _word(self,Vector3(0,3.51,-36.877),"BASIN AIR   /   OFFLINE",ICE,3.96)
	_word(self,Vector3(0,4.5,-36.8),"ALL NIGHT DINER",LIGHT,8.8,0.012)
	for side in [-1,1]:
		for z in [-40,-43.6]:
			var p := Vector3(3.25*side,0,z)
			_part(p+Vector3.UP*0.83,Vector3(2.55,0.13,1.15),TILE)
			_part(p+Vector3.UP*0.4,Vector3(0.32,0.80,0.32),STEEL,2)
			_solid(p+Vector3.UP*0.65,Vector3(2.6,1.3,3.1))
			for edge in [-1,1]:
				_part(p+Vector3(0,0.09,1.12*edge),Vector3(2.32,0.18,0.56),STEEL)
				_part(p+Vector3(0,0.37,1.12*edge),Vector3(2.5,0.42,0.65),RED)
				_part(p+Vector3(0,0.8,1.4*edge),Vector3(2.5,0.85,0.23),RED)
				_part(p+Vector3(0,1.18,1.4*edge),Vector3(2.51,0.06,0.24),TILE)
				for seat in [-1,1]:
					var plate := p+Vector3(0.57*seat,0.92,edge*0.31)
					_part(plate,Vector3(0.36,0.05,0.36),STEEL,2)
					_part(plate+Vector3.UP*0.025,Vector3(0.31,0.03,0.31),TILE,2)
					_part(plate+Vector3(0.26,-0.016,0),Vector3(0.033,0.018,0.23),BRASS)
					_part(plate+Vector3(-0.27,0.065,0),Vector3(0.12,0.18,0.12),RED,2)
			_part(p+Vector3.UP*3.2,Vector3(0.8,0.3,0.8),LIGHT,2)
			_part(p+Vector3.UP*7.45,Vector3(0.05,8.60,0.05),STEEL,2)
	_part(Vector3(0,0.42,-47),Vector3(9.8,0.84,1.35),RED)
	_part(Vector3(0,0.86,-47),Vector3(9.8,0.10,1.41),TILE)
	_solid(Vector3(0,0.48,-47.4),Vector3(10,1,2.1))
	_part(BELL,Vector3(0.25,0.21,0.25),BRASS,1)
	_part(BELL+Vector3.UP*0.11,Vector3(0.065,0.08,0.065),LIGHT,2)
	_word(self,Vector3(0,3.42,-48.29),"TODAY'S SPECIAL",PINK,5.6)
	sign = _word(self,Vector3(0,2.80,-48.29),"BACK IN 30 YEARS",TILE,5)
	_light(self,Vector3(0,3,-44),PINK,2.3,9)
	_light(self,Vector3(0,3,-38),LIGHT,2.0,8)
	for item in ["kettle","radio"]:
		var at := Vector3(1.2 if item=="kettle" else -1.25,0.91,-46.9)
		counter_items.append(Props.place_base(Props.put(self,item,at),at))
	_flush(self)
	special = Node3D.new()
	add_child(special)
	_frame = Transform3D.IDENTITY
	_dummy(special,1)
	special.position = Vector3(0,0.016,-47.99)

func power(order: Array, step: int) -> void:
	for i in 3:
		_lit[i].visible = order.slice(0,step).any(func(id): return int(id)==i)
	for window in _figures:
		for j in 3:
			var person := window.get_child(j) as Node3D
			person.position = Vector3((j-1)*(2.74-step*0.72),0.525,-1.24+step*0.24)
			person.rotation.y = (1-j)*(0.25-step*0.08)
	meter.text = ["BASIN AIR   /   OFFLINE","BASIN AIR   /   AUX","BASIN AIR   /   READY","BASIN AIR   /   ONLINE"][step]
	special.visible = step==3
	sign.text = "SOUP   /   AGED 30 YEARS" if step==3 else "BACK IN 30 YEARS"
