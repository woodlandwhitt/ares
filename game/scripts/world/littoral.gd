extends "res://scripts/world/saucer_parts.gd"
## The drowned Meridian. Local sea level stays below the landing deck.
const Disc := preload("res://scripts/world/saucer.gd")
const STATION := Vector3(0,1.34,-46.)
const HATCH := Vector3(0,1.19,-14.6)
const PIER := Color("314956")
const GLASS := Color("102934")
const CORAL := Color("cd6333")
var disc := Disc.new()
var cam := Camera3D.new()
var sky := ShaderMaterial.new()
var sea := ShaderMaterial.new()
var beacon := Node3D.new()
var rooms: Array[MeshInstance3D] = []
var clock := 0.
var heard := false
var lit := true

func build() -> void:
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
	sky.shader = preload("res://shaders/squall.gdshader")
	sky.set_shader_parameter("vapour",preload("res://textures/planet_earth_cloud.jpg"))
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1200,1200)
	water.extra_cull_margin = 1800.
	plane.subdivide_depth = 160
	plane.subdivide_width = 160
	water.mesh = plane
	water.position.y = -2.3
	sea.shader = preload("res://shaders/riptide.gdshader")
	sea.set_shader_parameter("ripple",preload("res://textures/g_rock.png"))
	water.material_override = sea
	add_child(water)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-18,-151,0)
	sun.light_color = Color("ffd1aa")
	sun.light_energy = 2.16
	sun.shadow_enabled = false
	_deck()
	_hotel()
	_stacks()
	batch(self,720.)
	add_child(disc)
	disc.position = Vector3(0,3.5,0)
	disc.rotation.y = PI
	disc.power(0.)
	for dims in [Vector3(12.8,6.,0.),Vector3(19.,1.,-.5)]:
		var support := StaticBody3D.new()
		add_child(support)
		var col := CollisionShape3D.new()
		col.shape = CylinderShape3D.new()
		col.shape.radius = dims.x
		col.shape.height = dims.y
		col.position.y = dims.z
		support.add_child(col)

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
	stencil(base+Vector3(0,1.11,.513),"FRONT DESK    /    NIGHT SERVICE",2.07,.13,0,ICE)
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
		piece(p+Vector3.UP*(floors*1.7-3.),Vector3(5.,floors*3.4+6.,11.),PIER)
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
	for i in 7: piece(at+Vector3.UP*(i*3.8-1),Vector3(7.-i*.48,3.81,7.-i*.48),PORCELAIN if i%2==0 else CORAL,1)
	piece(at+Vector3.UP*23.93,Vector3(6.3,.74,6.3),SLATE,1)
	hoop(at+Vector3.UP*25,2.91,.11,FOIL)
	for i in 12:
		var q := at+Vector3(sin(i*PI/6),0,cos(i*PI/6))*1.91
		beam(q+Vector3.UP*24.,q+Vector3.UP*28.,.14,STEEL)
	piece(at+Vector3.UP*28.,Vector3(5.4,.64,5.4),INK,1)
	beam(at+Vector3.UP*28.,at+Vector3.UP*36.,.2,STEEL)
	piece(at+Vector3.UP*36,Vector3.ONE*.51,RED,2)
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

func _stacks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4197
	for key in ["boulder_b","rock_a","boulder_d"]:
		var rock := Props.mesh(key)
		var box := rock.get_aabb()
		var poses: Array[Transform3D] = []
		for i in 48:
			var a := rng.randf_range(0.,TAU)
			var r := rng.randf_range(95.,398.) if i>8 else rng.randf_range(29.,91.)
			var p := Vector3(sin(a)*r,-4.,cos(a)*r)
			if absf(p.x)<22. or (p.z> -35. and absf(p.x)<52.): continue
			if p.z< -44. and p.z> -141. and absf(p.x)<49.: continue
			var tall := r*rng.randf_range(.05,.41)
			var scale_ := Vector3(rng.randf_range(.41,1.2),1.,.87)*tall
			var basis_ := Basis(Vector3.UP,a).scaled(scale_/box.size)
			poses.append(Transform3D(basis_,p-basis_*box.get_center()))
		Props.many(self,rock,Props.rock_material(key),poses,700.,false)

func _process(dt: float) -> void:
	if not visible: return
	clock += dt
	beacon.rotation.y += dt*.76
	sky.set_shader_parameter("clock",clock)
	sea.set_shader_parameter("clock",clock)
	for i in rooms.size():
		rooms[i].visible = lit and (heard or fmod(clock,6.)>.45*i)
