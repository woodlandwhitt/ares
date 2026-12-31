extends "res://scripts/world/saucer_parts.gd"
## A fixed port in planet coordinates. Its local Y axis is the radial normal.
const Pilot := preload("res://scripts/levels/ocean_pilot.gd")
const WINCH := [Vector3(-2.32,1.14,-26),Vector3(2.32,1.14,-37)]
const SIGNS := ["FRONT DESK    /    NIGHT SERVICE","GALE    /    HYDROPHONES","KEEL SOUND    /    RECOVERY"]
const STATION := Vector3(0,1.34,-46.)
const HATCH := Vector3(0,1.19,-14.6)
const PIER := Color("314956")
const GLASS := Color("102934")
const CORAL := Color("cd6333")
var site := 0
var bodies: Array[StaticBody3D] = []
var winches: Array[MeshInstance3D] = []
var cradle: Node3D
var raised := 0
var cam := Camera3D.new()
var beacon: Node3D
var rooms: Array[MeshInstance3D] = []
var clock := 0.
var heard := false
var lit := true

func build(index: int) -> void:
	site = index
	transform = Transform3D(Pilot.frame(site),Pilot.anchor(site))
	materials()
	_shapes[1].radial_segments = 48
	var steel := coat(PIER)
	steel.normal_enabled = true
	steel.normal_texture = preload("res://textures/g_plate.png")
	steel.normal_scale = .65
	steel.uv1_triplanar = true
	steel.uv1_scale = Vector3.ONE*.51
	steel.metallic = .39
	steel.roughness = .52
	add_child(cam)
	cam.near = .12
	cam.far = 3200.
	_deck()
	match site:
		0: _hotel()
		1: _array()
		2: _wreck()
	_stacks()
	batch(self,1100.)
	for dims in [Vector3(12.8,6.,0.),Vector3(19.,1.,-.5)]:
		var support := StaticBody3D.new()
		add_child(support)
		var col := CollisionShape3D.new()
		col.shape = CylinderShape3D.new()
		col.shape.radius = dims.x
		col.shape.height = dims.y
		col.position.y = dims.z
		support.add_child(col)

	for mesh: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false): mesh.layers = 2
	for lamp: Light3D in find_children("*","Light3D",true,false): lamp.light_cull_mask = 2
	for body: StaticBody3D in find_children("*","StaticBody3D",true,false):
		bodies.append(body)
		body.collision_mask = 0
	walkable(false)

func walkable(on: bool) -> void:
	for body in bodies: body.collision_layer = 1 if on else 0

func _deck() -> void:
	piece(Vector3(0,-1.43,0),Vector3(38.,2.86,38.),SLATE,1)
	for r in [18.6,17.92,15.3]:
		hoop(Vector3(0,.016,0),r,.125,AMBER if r==17.92 else PORCELAIN,false,80)
	for i in 36:
		var a := i*TAU/36.
		var d := Vector3(sin(a),0,cos(a))
		piece(d*16.5+Vector3.UP*.018,Vector3(.19,.032,.91),IVORY,0,Vector3(0,a,0))
		if i in [17,18,19]: continue
		var p := d*18.8
		beam(p,p+Vector3.UP*.62,.12,STEEL)
		piece(p+Vector3.UP*.69,Vector3(.19,.18,.19),ICE,1)
	solid(Vector3(0,-.41,-33),Vector3(6.,.82,32.))
	for i in 15:
		var p := Vector3(0,.002,-19.95-i*2.)
		piece(p,Vector3(5.66,.015,.049),INK)
		for x in [-2.12,2.12]:
			piece(p+Vector3(x,.009,.127),Vector3(.09,.022,.09),STEEL,1)
	for j in 32:
		var z := -17.5-j
		if j>=2: piece(Vector3(0,-.236,z),Vector3(5.98,.47,.986),PIER if j%4 else PANEL)
		for s in [-1.,1.]:
			piece(Vector3(2.37*s,.011,z),Vector3(.09,.02,.84),IVORY)
			if j%3: continue
			var a := Vector3(2.83*s,0,z)
			beam(a-Vector3.UP*3.4,a+Vector3.UP*1.17,.18,STEEL)
			piece(a+Vector3.UP*1.21,Vector3(.24,.18,.24),AMBER,1)
			beam(a-Vector3.UP*2.7,a+Vector3(0,-.4,2.8),.2,FOIL)
			if j%9==0:
				beam(a,a+Vector3.UP*3.6,.11,FOIL)
				beam(a+Vector3.UP*3.6,a+Vector3(-.72*s,3.63,0),.09,STEEL)
				piece(a+Vector3(-.58*s,3.53,0),Vector3(.38,.115,.2),ICE)
	for s in [-1.,1.]:
		for y in [.54,1.06]:
			beam(Vector3(2.83*s,y,-17.5),Vector3(2.83*s,y,-48),.064,FOIL)
		solid(Vector3(s*2.91,.61,-33.),Vector3(.22,1.22,31.))
		for j in range(4,27,2):
			var q := Vector3((.44+.14*pow(-1.,j/2))*s,.018,-16.-j)
			piece(q,Vector3(.16,.016,.36),INK,1,Vector3(0,s*.21,0))
			piece(q+Vector3(-.23*s,0,-.8),Vector3(.16,.016,.34),INK,1)
	var base := Vector3(0,0,-46.5)
	wall(base+Vector3.UP*.67,Vector3(2.44,1.34,1.),PANEL)
	piece(base+Vector3.UP*1.43,Vector3(2.32,.19,.98),INK)
	stencil(base+Vector3(0,1.11,.513),SIGNS[site],2.07,.13,0,ICE)
	for i in 7:
		piece(base+Vector3((i-3)*.272,.76,.52),Vector3(.173,.114,.062),AMBER)
	prop("radio",base+Vector3.UP*1.53,.52)
	prop("kettle",base+Vector3(.84,1.53,0),.37)
	light(base+Vector3(0,2.6,1.),ICE,2.,5.)
	stencil(Vector3(0,1.3,-13.74),"07    /    BOARD",1.63,.19,PI,ICE)
	wall(Vector3(0,1.29,-13.45),Vector3(2.3,2.58,.5),INK)
	for x in [-1.,1.]: beam(Vector3(x,.02,-13.72),Vector3(x,2.51,-13.72),.066,ICE)

func _hotel() -> void:
	var foot := Vector3(0,0,-113)
	for i in 15:
		var x := (i-7)*5.
		var p := foot+Vector3(x,0,absf(x)*.19)
		var floors := 8 if i in [0,7,14] else (6 if i%3==0 else 5)
		piece(p+Vector3.UP*(floors*1.7-8.),Vector3(5.,floors*3.4+16.,11.),PIER)
		piece(p+Vector3.UP*floors*3.4,Vector3(5.1,.49,11.8),FOIL)
		for j in floors:
			var b := p+Vector3(0,j*3.4+1.5,5.54)
			piece(b,Vector3(4.68,2.91,.17),PANEL)
			for k in [-1,0,1]:
				piece(b+Vector3(k*1.39,0,.13),Vector3(1.24,2.37,.21),GLASS)
			piece(b+Vector3(0,-1.47,.55),Vector3(5.,.27,1.83),PORCELAIN)
			for h in [.18,.51,.91]: piece(b+Vector3(0,h-1.4,1.35),Vector3(4.93,.069,.065),STEEL)
			if j==2 and i%2==1:
				rooms.append(dynamic(self,b+Vector3(0,0,.27),Vector3(3.93,2.24,.062),AMBER))
	var marquee := foot+Vector3(0,22,8.1)
	piece(marquee,Vector3(36.,4.67,1.29),INK)
	var sign_ := stencil(marquee+Vector3.BACK*.71,"M  E  R  I  D  I  A  N",32.,3.,0,AMBER)
	sign_.font_size = 96
	sign_.pixel_size = .036
	Fit.label(sign_,32.)
	sign_.visibility_range_end = 540.
	for side in [-1.,1.]:
		piece(marquee+Vector3(0,2.16*side,.69),Vector3(35.,.087,.08),AMBER)
		for n in 9:
			var q := foot+Vector3(side*(7.+n*3.36),.36,10.)
			beam(q+Vector3(0,16.,-2.6),q+Vector3(0,16.2,1.),.115,STEEL)
			beam(q,q+Vector3.UP*16.2,.123,FOIL)
			piece(q+Vector3.UP*16.2,Vector3(.24,.52,.24),ICE,1)
	var at := Vector3(23,0,-66)
	piece(at-Vector3.UP*5.5,Vector3(8.1,8.,8.1),STEEL,1)
	for i in 7: piece(at+Vector3.UP*(i*3.8-1),Vector3(7.-i*.48,3.81,7.-i*.48),PORCELAIN if i%2==0 else CORAL,1)
	piece(at+Vector3.UP*23.93,Vector3(6.3,.74,6.3),SLATE,1)
	hoop(at+Vector3.UP*25,2.91,.11,FOIL)
	for i in 12:
		var q := at+Vector3(sin(i*PI/6),0,cos(i*PI/6))*1.91
		beam(q+Vector3.UP*24.,q+Vector3.UP*28.,.14,STEEL)
	piece(at+Vector3.UP*28.,Vector3(5.4,.64,5.4),INK,1)
	beam(at+Vector3.UP*28.,at+Vector3.UP*36.,.2,STEEL)
	piece(at+Vector3.UP*36,Vector3.ONE*.51,RED,2)
	beacon = Node3D.new()
	add_child(beacon)
	beacon.position = at+Vector3.UP*26.
	dynamic(beacon,Vector3.ZERO,Vector3(3.,2.6,3.),AMBER,1)
	for side in [-1.,1.]:
		var lamp := SpotLight3D.new()
		beacon.add_child(lamp)
		lamp.rotation.y = PI if side>0 else 0.
		lamp.spot_range = 100.
		lamp.spot_angle = 12.
		lamp.light_energy = 17.
		lamp.light_color = Color("ffc679")

static func basalt(mesh_: Mesh) -> StandardMaterial3D:
	var rock := mesh_.surface_get_material(0).duplicate() as StandardMaterial3D
	rock.albedo_color = Color("5f848c")
	rock.roughness = .48
	rock.metallic = .15
	return rock

func _stacks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4197+site*29
	for key in ["boulder_b","rock_a","boulder_d"]:
		var rock := Props.mesh(key)
		var box := rock.get_aabb()
		var poses: Array[Transform3D] = []
		for i in 34:
			var a := rng.randf_range(0.,TAU)
			var r := rng.randf_range(95.,192.) if i>8 else rng.randf_range(29.,91.)
			var p := Vector3(sin(a)*r,-3.-r*r/(2.*Pilot.R),cos(a)*r)
			if absf(p.x)<22. or (p.z> -35. and absf(p.x)<52.): continue
			if p.z< -44. and p.z> -141. and absf(p.x)<49.: continue
			var tall := minf(20.,r*rng.randf_range(.08,.32))
			var scale_ := Vector3(rng.randf_range(.41,1.2),1.,.87)*tall
			var basis_ := Basis(Vector3.UP,a).scaled(scale_/box.size)
			poses.append(Transform3D(basis_,p-basis_*box.get_center()))
		Props.many(self,rock,basalt(rock),poses,700.,false)

func _array() -> void:
	# Three parabolic hydrophone relays, collecting the same burst out of phase.
	for i in 3:
		var center := Vector3((i-1)*38.,0,-89.+absf(i-1)*19.)
		var h := 31.-absf(i-1)*14.
		var r := 15.-absf(i-1)*5.
		piece(center+Vector3.UP*(h*.5-7.),Vector3(4.6,h+14.,4.6),PIER,1)
		for j in 4:
			var u := Vector3(sin(j*PI*.5),0,cos(j*PI*.5))
			beam(center+u*9.-Vector3.UP*12.,center+Vector3.UP*(h-6.),.92,FOIL)
		for j in 6: piece(center+Vector3.UP*(h-7.-j*3.),Vector3(4.92,.5,4.92),ICE if j==0 else PORCELAIN,1)
		var axis := Basis.from_euler(Vector3(.65,-.42*(i-1),0))
		center.y = h
		piece(center,Vector3.ONE*5.3,STEEL,2)
		piece(center-Vector3.UP*2.7,Vector3(5.4,.49,5.4),AMBER,1)
		for j in 32:
			var az := TAU*j/32.
			var ray := Vector3(sin(az),0,cos(az))
			for k in 5:
				var a := float(k)/5.
				var b := a+.2
				var p := center+axis*(ray*a+Vector3.UP*a*a*.38)*r
				var q := center+axis*(ray*b+Vector3.UP*b*b*.38)*r
				beam(p,q,maxf(.15,r*b*.202),PORCELAIN if j%4 else PANEL,0,.29)
				if k==4: piece(q,Vector3.ONE*.48,ICE,2)
			if j%8==0: beam(center+axis*(ray+Vector3.UP*.38)*r,center+axis.y*r,.22,STEEL)
		piece(center+axis.y*r,Vector3.ONE*1.68,AMBER,2)

func _wreck() -> void:
	# A split lifeboat hanging by its keel, with a recovery cage on the davit.
	var root := Vector3(-7.,-6.,-83.)
	for s in [-1.,1.]:
		light(Vector3(s*2.4,2.,-27.),AMBER,3.,10.)
		light(Vector3(s*2.4,2.,-37.),ICE,3.,9.)
	light(Vector3(1.,3.,-52.),AMBER,5.,10.)
	var lean := Basis.from_euler(Vector3(0,.19,.46))
	for j in 19:
		if j in [7,8,9]: continue
		var offset := float(j-9)
		var pos := root+lean.x*offset*4.5
		var radius := 13.-.077*offset*offset
		piece(pos,Vector3(6.91,radius*2.,radius*1.29),PIER if j%3 else CORAL,2,lean.get_euler())
		if j in [12,16]:
			beam(pos,pos+lean.y*19.,.81,IVORY)
			piece(pos+lean.y*19.,Vector3.ONE*1.02,RED,2)
		if j>10:
			beam(pos+lean.y*10.,pos+lean.y*10.+lean.x*4.57,.75,FOIL)
			beam(pos+lean.z*7.,pos+lean.z*7.+lean.x*4.57,1.14,STEEL)
		for k in 17:
			var a := k*.35
			var u := lean*Vector3(0,cos(a),.65*sin(a))
			beam(pos+u*radius,pos+(lean*Vector3(0,cos(a+.35),.65*sin(a+.35)))*radius,.43,STEEL)
			if k==4: piece(pos+u*radius,Vector3(3.,.55,.56),AMBER,0,lean.get_euler())
	for side in [-1.,1.]:
		var p := Vector3(side*9.,0.,-56.)
		beam(p-Vector3.UP*8.,p+Vector3.UP*12.,1.,FOIL)
		beam(p+Vector3.UP*12.,Vector3(0,14,-56.),.84,STEEL)
		beam(p+Vector3.UP*8.,Vector3(0,14,-56.),.36,IVORY)
		piece(p+Vector3.UP*12.6,Vector3.ONE*.65,RED,2)
		beam(Vector3(side*2.,14.,-56.),Vector3(side*2.,-4.,-56.),.08,IVORY)
	cradle = Node3D.new()
	add_child(cradle)
	cradle.position = Vector3(0,-6.,-56.)
	dynamic(cradle,Vector3.ZERO,Vector3(4.84,2.3,2.6),CORAL)
	for x in [-2.,2.]: dynamic(cradle,Vector3(x,0,0),Vector3(.22,2.53,2.83),ICE)
	for w: Vector3 in WINCH:
		wall(w-Vector3.UP*.53,Vector3(.67,1.16,1.14),PIER)
		winches.append(dynamic(self,w+Vector3.UP*.09,Vector3(.53,.12,.95),AMBER))

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	clock += dt
	if site==2:
		cradle.position.y = move_toward(cradle.position.y,-6.+raised*4.,dt*2.8)
		for j in 2: winches[j].material_override = coat(ICE if j<raised else AMBER)
	if site!=0: return
	beacon.rotation.y += dt*.76
	for i in rooms.size():
		rooms[i].visible = lit and (heard or fmod(clock,6.)>.45*i)
