extends "res://scripts/world/stage_set.gd"
## The Meridian's trunk exchange. West recesses are outside the scanner.
## The old cable gallery runs back to the lift under glass on the east.
const INK := Color("153337")
const TEAL := Color("256568")
const WOOD := Color("773629")
const BRASS := Color("bb8c4e")
const TILE := Color("31353d")
const BOOTHS := [-9.,-16.,-23.,-30.,-37.,-44.]
const WIRES := [-37.,-16.]
const BOOK := Vector3(0,.88,3.22)
const KEYS := Vector3(3.05,.95,-51.6)
const GLASS := 3.38
const STOOL := .21
const SHELTER := -3.50
var nibs: CrewBody
var buttons: CrewBody
var zebra: CrewBody
var copy: CrewBody
var sweepers: Array[Node3D] = []
var warnings: Array[Label3D] = []
var rails: Array[MeshInstance3D] = []
var lamps: Array[MeshInstance3D] = []
var labels: Array[Label3D] = []
var phones: Array[Vector3] = []
var seals: Array[MeshInstance3D] = []
var messages: Label3D
var line_light: MeshInstance3D
var lift_door := Node3D.new()
var display: Label3D
var sign_: Label3D
var cabinet: MeshInstance3D
var fingers: Array[Node3D] = []
var palm := Node3D.new()
var lure: Node3D
var _sleeping := false
var _wire_state := [-1,-1]
var _mat: StandardMaterial3D

func _skin(col: Color, texture: Texture2D, repeat: float, strength: float) -> void:
	var m := coat(col)
	m.normal_enabled = true
	m.normal_texture = texture
	m.normal_scale = strength
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE*repeat

func build(archives: Array) -> void:
	cell = 9.0
	_shapes[1].height = 1
	_shapes[1].radial_segments = 16
	_shapes[2].radial_segments = 12
	_shapes[2].rings = 6
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9fc4da")
	env.ambient_light_energy = .44
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_density = .012
	env.fog_light_color = Color("285264")
	env.fog_light_energy = .7
	world.environment = env
	add_child(world)
	skins = {WOOD: ["wood",0.53,0.0,1.0,0.7], TILE: ["tread",0.87,1.0,0.7,0.8], TEAL: ["panel",0.33,1.0,0.8,0.8], INK: ["panel",0.62,1.0,0.8,0.8]}
	_skin(WOOD,preload("res://textures/g_wood.png"),.53,.48)
	_skin(TILE,preload("res://textures/g_tread.png"),.87,.36)
	_skin(TEAL,preload("res://textures/g_panel.png"),.33,.42)
	_skin(INK,preload("res://textures/g_rib.png"),.62,.32)
	coat(BRASS).metallic = .6
	coat(BRASS).roughness = .31
	coat(TILE).roughness = .44
	wall(Vector3(0,-.18,-25),Vector3(14,.36,61),TILE)
	wall(Vector3(0,2.7,5.3),Vector3(14,5.4,.32),INK)
	wall(Vector3(0,2.7,-55.3),Vector3(14,5.4,.32),INK)
	wall(Vector3(6.48,2.7,-25),Vector3(.24,5.4,61),TEAL)
	piece(Vector3(0,5.4,-25),Vector3(14,.25,61),HULL)
	for x in [-2.95,-1.1,1.1,2.92,4.88]:
		piece(Vector3(x,.006,-25),Vector3(.052,.012,60),BRASS)
		piece(Vector3(x,4.59,-25),Vector3(.15,60,.15),BRASS if absf(x)>2 else STEEL,1,Vector3(PI/2,0,0))
	for i in 30:
		var z := 4.-i*2.
		piece(Vector3(0,.002,z),Vector3(12.5,.007,.016),BLACK)
		for x in [-1.,1.]:
			piece(Vector3(x*.22,.014,z),Vector3(.51,.009,.055),IVORY,0,Vector3(0,-x*.47,0))
	# Overhead cable bridges and enamel switch racks.
	for i in 9:
		var z := 3.-7.*i
		piece(Vector3(0,4.34,z),Vector3(13,.22,.37),STEEL)
		piece(Vector3(0,4.16,z),Vector3(2.6,.17,.5),INK)
		piece(Vector3(0,4.05,z),Vector3(2.4,.04,.29),IVORY if i%2 else ICE)
		light(Vector3(.5,3.59,z),Color("95d6ef") if i%2 else Color("ffbe89"),2.0,6.6)
		_bank(z)
	wall(Vector3(-4.91,2.38,-1.1),Vector3(3.32,4.76,12.8),INK)
	wall(Vector3(-4.91,2.38,-50.45),Vector3(3.32,4.76,9.5),INK)
	for i in BOOTHS.size():
		_booth(i,i in archives)
		if i<BOOTHS.size()-1:
			var z: float = BOOTHS[i]-3.5
			wall(Vector3(-4.91,2.38,z),Vector3(3.32,4.76,3.6),INK)
			_jacks(z)
	_partition()
	_console()
	_scanners()
	_countdown()
	batch(self,74.)
	buttons = _actor("buttons")
	nibs = _actor("nibs")
	zebra = _actor("zebra")
	copy = _actor("buttons")
	zebra.position = Vector3(-1.84,0,2.86)
	zebra.rotation.y = -1.24
	nibs.position = Vector3(4.42,STOOL,KEYS.z)
	nibs.rotation.y = PI*.5
	buttons.visible = false
	copy.visible = false

func _actor(who: String) -> CrewBody:
	var actor := CrewBody.make(who)
	add_child(actor)
	actor.play("Idle")
	actor.treads = false
	return actor

func _bank(z: float) -> void:
	piece(Vector3(6.14,1.85,z),Vector3(.34,3.7,5.7),INK)
	for i in 7:
		var p := Vector3(5.92,1.9,z+.77*(i-3))
		piece(p,Vector3(.1,3.46,.72),BLACK)
		for j in 6:
			var r := p+Vector3(-.07,.53*(j-2.5),0)
			piece(r,Vector3(.052,.475,.69),HULL)
			piece(r+Vector3(-.04,.03,.09),Vector3(.04,.26,.36),INK)
			piece(r+Vector3(-.04,.11,-.18),Vector3(.04,.07,.064),AMBER if (i+j)%3==0 else JADE)
			piece(r+Vector3(-.04,-.04,-.18),Vector3(.04,.07,.064),ICE if (i+2*j)%5==0 else STEEL)

func _jacks(z: float) -> void:
	piece(Vector3(-3.18,1.7,z),Vector3(.16,3.1,2.85),WOOD)
	for i in 3:
		var p := Vector3(-3.07,1.75,z+(i-1)*.88)
		piece(p,Vector3(.09,2.75,.82),BLACK)
		for j in 10:
			var r := p+Vector3(.06,.26*(j-4.5),0)
			piece(r,Vector3(.02,.212,.765),STEEL if j==9 else TEAL)
			for k in 4:
				var c := r+Vector3(.03,0,(k-1.5)*.169)
				var lit := (j*3+k*2+i+int(-z))%11
				piece(c,Vector3(.088,.038,.088),ICE if lit==0 else (AMBER if lit==1 else BLACK),1,Vector3(0,0,PI/2))
	# A horn faces the aisle. During the escort it flashes when used as bait.
	piece(Vector3(-3.05,3.32,z),Vector3(.45,.45,.45),BRASS,1,Vector3(0,0,PI/2))
	piece(Vector3(-2.815,3.32,z),Vector3(.39,.04,.39),BLACK,1,Vector3(0,0,PI/2))

func _booth(i: int, archive: bool) -> void:
	var z: float = BOOTHS[i]
	var c := AMBER if archive else ICE
	wall(Vector3(-6.43,2.37,z),Vector3(.34,4.74,3.53),WOOD)
	for side in [-1.,1.]:
		piece(Vector3(-3.21,1.49,z+1.64*side),Vector3(.2,2.98,.135),BRASS)
		piece(Vector3(-3.09,1.5,z+1.64*side),Vector3(.036,2.64,.052),c)
		piece(Vector3(-3.16,2.13,z+1.667*side),Vector3(.89,.47,.096),BLACK)
		word(Vector3(-3.16,2.13,z+1.72*side),"%02d"%(i+1),.57,PI if side<0 else 0.,c).pixel_size = .008
	piece(Vector3(-3.31,3.61,z),Vector3(.36,1.55,3.42),WOOD)
	piece(Vector3(-3.09,3.19,z),Vector3(.09,.51,3.32),BLACK)
	word(Vector3(-3.03,3.21,z),"STAFF RECORDS" if archive else "QUIET BOOTH",2.54,PI/2,c)
	piece(Vector3(-4.74,.015,z),Vector3(2.99,.021,3.2),TEAL)
	piece(Vector3(SHELTER,.03,z),Vector3(.071,.034,3.22),c)
	piece(Vector3(-5.05,3,z),Vector3(2.18,.1,.25),c)
	for x in [-5.91,-4.19]:
		piece(Vector3(x,4.15,z),Vector3(.055,2.26,.055),BRASS)
	light(Vector3(-4.67,2.41,z),c,1.5,4.5)
	wall(Vector3(-5.97,.385,z),Vector3(.78,.77,2.3),WOOD)
	piece(Vector3(-5.98,.78,z),Vector3(.84,.06,2.34),BRASS)
	var phone := preload("res://models/phone.glb").instantiate() as Node3D
	add_child(phone)
	for m: MeshInstance3D in phone.find_children("*","MeshInstance3D",true,false):
		m.material_override = MarsLook.hull_material(1.2,.35)
	phone.rotation.y = PI/2
	phone.scale = Vector3.ONE*.49/Props.box(phone).size[Props.box(phone).size.max_axis_index()]
	Props.place_base(phone,Vector3(-5.92,.81,z-.46))
	if archive:
		var radio := Props.put(self,"radio",Vector3.ZERO,PI/2)
		var size_ := Props.box(radio).size
		radio.scale = Vector3.ONE*.68/size_[size_.max_axis_index()]
		Props.place_base(radio,Vector3(-5.9,.81,z+.46))
		phones.append(Vector3(-5.49,1.01,z+.46))
		seals.append(dynamic(self,Vector3(-5.53,.7,z+.46),Vector3(.08,.07,.81),AMBER))
	word(Vector3(-6.23,1.83,z),"FAMILY LINE    /    %02d"%(i+1),2.39,PI/2,c)

func _partition() -> void:
	# The panes are continuous except at the lift. The openings on the other
	# side of the glass are private to Nibs.
	solid(Vector3(GLASS,2,-24.91),Vector3(.14,4.,60.42))
	for y in [.08,2.94]:
		piece(Vector3(GLASS,y,-24.91),Vector3(.16,.16,60.42),BRASS)
	piece(Vector3(GLASS,3.99,-24.91),Vector3(.23,2.04,60.42),INK)
	for i in 16:
		var z := 4.15-3.84*i
		if absf(z-KEYS.z)>1.55 and absf(z-1.72)>1.62:
			piece(Vector3(GLASS,1.48,z),Vector3(.14,2.96,.12),STEEL)
			piece(Vector3(GLASS-.081,1.39,z),Vector3(.03,.2,.12),AMBER)
	var pane := dynamic(self,Vector3(GLASS,1.53,-27.23),Vector3(.019,2.79,55.77),ICE)
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(.12,.37,.44,.11)
	_mat.roughness = .18
	pane.material_override = _mat
	pane.visibility_range_end = 0
	var end := dynamic(self,Vector3(GLASS,1.53,4.),Vector3(.019,2.79,2.44),ICE)
	end.material_override = _mat
	add_child(lift_door)
	lift_door.position = Vector3(GLASS,0,1.72)
	dynamic(lift_door,Vector3(0,1.49,0),Vector3(.11,2.94,2.17),TEAL)
	for side in [-1.,1.]:
		dynamic(lift_door,Vector3(-.075,1.49,.97*side),Vector3(.08,2.94,.04),BRASS)
	dynamic(lift_door,Vector3(-.064,1.01,0),Vector3(.03,.065,1.82),ICE)
	for i in WIRES.size():
		var z: float = WIRES[i]
		for x in [3.72,5.52]:
			piece(Vector3(x,1.41,z),Vector3(.29,2.82,.38),INK)
			for j in 5:
				piece(Vector3(x,.31+.41*j,z),Vector3(.38,.07,.42),BRASS)
		var bar := dynamic(self,Vector3(4.61,.44,z),Vector3(1.68,.09,.094),ICE)
		rails.append(bar)
		warnings.append(word(Vector3(3.23,1.86,z),"CLEAR",1.27,-PI/2))
		warnings[-1].pixel_size = .009
		piece(Vector3(3.29,1.85,z),Vector3(.08,.46,1.91),BLACK)
		for side in [-1.,1.]:
			piece(Vector3(4.62,.012,z+.69*side),Vector3(1.94,.022,.09),AMBER)
	for z in [-11.,-27.,-42.]:
		word(Vector3(3.24,3.49,z),"CABLE WALK    /    08",3.6,-PI/2)
		light(Vector3(4.49,1.96,z),Color("ffa963"),1.25,4.9)

func _console() -> void:
	var book := Props.put(self,"binder",Vector3.ZERO,-.12)
	var size_ := Props.box(book).size
	book.scale = Vector3.ONE*.68/size_[size_.max_axis_index()]
	Props.place_base(book,BOOK)
	wall(Vector3(0,.4,3.24),Vector3(2.05,.8,1.22),WOOD)
	piece(Vector3(0,.84,3.24),Vector3(2.12,.08,1.28),BRASS)
	piece(Vector3(0,.4,2.618),Vector3(1.9,.44,.034),INK)
	messages = word(Vector3(0,.42,2.59),"MESSAGES",1.49,PI,IVORY)
	line_light = dynamic(self,Vector3(-.69,.926,3.11),Vector3(.22,.12,.22),AMBER,2)
	piece(Vector3(-.69,.887,3.11),Vector3(.33,.04,.33),BLACK,1)
	piece(Vector3(0,2.45,4.98),Vector3(5,4.98,.26),WOOD)
	for side in [-1.,1.]:
		piece(Vector3(side*1.16,1.45,4.79),Vector3(2.28,2.87,.12),STEEL)
		piece(Vector3(side*1.86,1.45,4.7),Vector3(.045,2.87,.06),AMBER)
		piece(Vector3(side*.67,4.08,4.69),Vector3(.06,1.5,.14),BRASS)
	piece(Vector3(0,3.48,4.5),Vector3(4.72,.83,.35),BLACK)
	word(Vector3(0,3.48,4.31),"M E R I D I A N     /     L I F T",4.13,PI,AMBER)
	light(Vector3(-.8,2.54,1.25),Color("ffd593"),2.14,5.65)
	# Brass input rail. Buttons can reach the whole row from the centre.
	piece(Vector3(4.47,STOOL*.5,KEYS.z),Vector3(1.41,STOOL,1.53),TEAL)
	piece(Vector3(4.47,.09,KEYS.z+.775),Vector3(1.3,.05,.04),BRASS)
	wall(Vector3(3.15,.22,KEYS.z),Vector3(.45,.44,3.2),WOOD)
	for i in 3:
		var z := KEYS.z+(i-1)*.85
		piece(Vector3(3.06,.47,z),Vector3(.39,.12,.73),BLACK)
		var m := dynamic(self,Vector3(3.01,.528,z),Vector3(.28,.133,.28),JADE,1)
		lamps.append(m)
		piece(Vector3(2.915,.218,z),Vector3(.038,.305,.52),BLACK)
		labels.append(word(Vector3(2.89,.22,z),str(i+1),.29,-PI/2))
		labels[-1].pixel_size = .0056
	cabinet = dynamic(self,Vector3(3.29,1.54,KEYS.z),Vector3(.12,.38,3.81),BLACK)
	display = word(Vector3(3.21,1.54,KEYS.z),"REVERSE CHARGES",2.61,-PI/2,ICE)
	piece(Vector3(0,1.91,-54.87),Vector3(5.71,3.82,.36),WOOD)
	piece(Vector3(0,1.18,-54.64),Vector3(4.93,.64,.12),BLACK)
	sign_ = word(Vector3(0,1.18,-54.55),"08    /    FAMILY LINE   ›",4.36,0,ICE)
	_clock()
	light(Vector3(2.74,2.83,-52.33),Color("82d9ec"),2.32,5.66)
	light(Vector3(5.13,1.85,-50.57),Color("ffbd86"),1.47,4.84)

func _clock() -> void:
	var p := Vector3(0,2.57,-54.5)
	for ring in [[1.88,.122,BRASS],[1.73,.168,IVORY]]:
		piece(p,Vector3(ring[0],ring[1],ring[0]),ring[2],1,Vector3(PI/2,0,0))
	for i in 12:
		var a := -TAU*i/12.
		piece(p+Vector3(-sin(a)*.74,cos(a)*.74,.11),Vector3(.04,.12,.03),BLACK,0,Vector3(0,0,a))
	for h in [Vector2(4.17/12.,.44),Vector2(10./60.,.69)]:
		var a: float = -TAU*h.x
		piece(p+Vector3(-sin(a)*h.y*.5,cos(a)*h.y*.5,.135),Vector3(.062,h.y,.04),BLACK,0,Vector3(0,0,a))
	piece(p+Vector3(0,0,.16),Vector3(.15,.055,.15),RED,1,Vector3(PI/2,0,0))

func _scanners() -> void:
	for i in 3:
		var node := Node3D.new()
		add_child(node)
		sweepers.append(node)
		dynamic(node,Vector3(0,.15,0),Vector3(6.68,.054,.14),RED)
		dynamic(node,Vector3(0,.024,.27),Vector3(6.68,.025,.086),RED)
		var lamp := light(Vector3.ZERO,RED,1.45,3.38)
		lamp.reparent(node,false)
		lamp.position = Vector3(0,.48,0)
	lure = Node3D.new()
	add_child(lure)
	dynamic(lure,Vector3.ZERO,Vector3(.295,.074,.295),RED,1).rotation.z = PI/2
	var glow := light(Vector3.ZERO,RED,1.76,3.82)
	glow.reparent(lure,false)
	glow.position = Vector3(.38,0,0)
	lure.hide()

func snooze(off: bool) -> void:
	if off==_sleeping:
		return
	_sleeping = off
	for bar in sweepers:
		# The return path of a sleeping bar stays visible underfoot.
		bar.position.y = -.128 if off else 0.
		bar.get_child(0).material_override = coat(ICE if off else RED)
		bar.get_child(1).visible = not off
		bar.get_child(2).visible = not off

func _countdown() -> void:
	add_child(palm)
	palm.position = Vector3(3.458,1.09,-26.12)
	piece(palm.position+Vector3(.61,-1.,0),Vector3(1.15,.182,.46),BLACK)
	dynamic(palm,Vector3(.33,-.598,0),Vector3(.185,1.02,.191),HULL,1).rotation.z = .69
	# A print on the far side of the glass. Its dirty fingertips curl away
	# from the glass, one at a time, during the call.
	dynamic(palm,Vector3.ZERO,Vector3(.137,.253,.232),HULL,2)
	dynamic(palm,Vector3(0,-.164,0),Vector3(.14,.157,.21),WOOD,1)
	for i in 5:
		var joint := Node3D.new()
		palm.add_child(joint)
		joint.position = Vector3(-.021,.066 if i>0 else -.008,(i-2)*.051)
		joint.rotation.x = -.85 if i==0 else (i-2.5)*.096
		var h: float = [.135,.207,.23,.199,.156][i]
		dynamic(joint,Vector3(0,h*.48,0),Vector3(.046,h,.043),IVORY,1)
		dynamic(joint,Vector3(0,h,0),Vector3(.05,.056,.048),HULL,2)
		fingers.append(joint)
	palm.hide()

func countdown(n: float) -> void:
	for i in fingers.size():
		fingers[i].rotation.z = -2.44*smoothstep(i*.2,i*.2+.15,n)

func wire(i: int, state: int) -> void:
	if _wire_state[i]==state:
		return
	_wire_state[i] = state
	rails[i].material_override = coat([ICE,AMBER,RED][state])
	rails[i].position.y = [.066,.22,.44][state]
	warnings[i].text = ["CLEAR","WAIT","LIVE"][state]
	warnings[i].modulate = [ICE,AMBER,RED][state]
