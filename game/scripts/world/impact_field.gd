extends "res://scripts/world/saucer_parts.gd"
const Disc := preload("res://scripts/world/saucer.gd")
const CENTER := Vector3(0,3.5,-31)
const HATCH := Vector3(0,1.5,-16.04)
const HOTEL := Vector3(0,0,43)
const SALVAGE := [Vector3(-29,0,17),Vector3(24,0,4),Vector3(-17,0,-6)]
const LOGS := [Vector3(28,0,30),Vector3(-32,0,-24)]
const HORN := [Vector3(-22,3.88,32),Vector3(22,3.88,32)]
const DIRT := Color("b36b45")
const ASH := Color("5c3229")
var disc := Disc.new()
var hatch := Node3D.new()
var trail := Node3D.new()
var loads: Array[Node3D] = []
var tags: Array[MeshInstance3D] = []
var stations: Array[Vector3] = []
var flags: Array[MeshInstance3D] = []
var horns: Array[MeshInstance3D] = []
var sun := DirectionalLight3D.new()
var crash := Node3D.new()
var smoke: Array[MeshInstance3D] = []

func build(seed_: int) -> void:
	materials()
	var rng := RandomNumberGenerator.new()
	rng.seed = 28161
	_landscape(rng)
	_hotel()
	batch(self,340.)
	add_child(disc)
	disc.position = CENTER
	add_child(crash)
	add_child(hatch)
	var port := Vector3(0,0,-18.44)
	piece(port+Vector3(0,2.94,.67),Vector3(3.22,2.94,1.71),SLATE)
	piece(port+Vector3(0,2.8,1.58),Vector3(2.39,2.79,.154),INK)
	for i in 11:
		piece(port+Vector3(0,.13+i*.228,3.-.145*i),Vector3(2.24,.232,.23),STEEL if i%2 else HULL)
	for side in [-1.,1.]:
		beam(Vector3(1.2*side,.07,-15.27),Vector3(1.2*side,3.99,-17.24),.2,SLATE)
		beam(Vector3(1.23*side,.17,-15.27),Vector3(1.23*side,3.99,-17.19),.078,ICE)
	solid(Vector3(0,2,-16.66),Vector3(2.48,4.,2.38))
	var base := StaticBody3D.new()
	add_child(base)
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 12.08
	shape.height = 5.21
	col.shape = shape
	base.add_child(col)
	base.position = Vector3(0,2.5,-31)
	stencil(Vector3(0,3.93,-16.745),"0  0  0    /    7",2.12,.356,0,ICE).reparent(hatch)
	batch(hatch,320.)
	for i in 5:
		var p: Vector3 = SALVAGE[i] if i<3 else LOGS[i-3]
		if seed_%2: p.x *= -1
		stations.append(p)
		if i<3: _cache(i,p)
		else: _record(p,i-3)
	batch(self,440.)
	_burn()
	add_child(sun)
	sun.rotation_degrees = Vector3(-31,-128,0)
	sun.light_color = Color("ffcfaa")
	sun.light_energy = 1.84
	sun.shadow_enabled = Game.settings.quality>0
	sun.directional_shadow_max_distance = 76.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

func _landscape(rng: RandomNumberGenerator) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 471
	noise.frequency = .018
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-48,49):
		for j in range(-48,49):
			var p := Vector3(i*6.,0,j*6.)
			var n := noise.get_noise_2d(p.x,p.z)
			var crest := smoothstep(63.,123.,p.length())
			p.y = crest*(24.+n*37.+noise.get_noise_2d(p.x*3.,p.z*3.)*4.)
			st.set_uv(Vector2(p.x,p.z)*.235)
			st.set_color(DIRT.lerp(ASH,clampf(.24+n*.46+crest*.21,.03,.68)))
			st.add_vertex(p)
	for i in 96:
		for j in 96:
			var k := i*97+j
			for offset in [0,97,1,1,97,98]: st.add_index(k+offset)
	st.generate_normals()
	st.generate_tangents()
	var floor_ := MeshInstance3D.new()
	floor_.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.normal_enabled = true
	m.normal_scale = .68
	m.normal_texture = preload("res://textures/g_dust.png")
	m.roughness = .95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	floor_.material_override = m
	add_child(floor_)
	solid(Vector3(0,-.42,0),Vector3(121,.84,121))
	for side in [-1.,1.]:
		solid(Vector3(44.*side,4,0),Vector3(.8,9,110))
		solid(Vector3(0,4,50.3*side),Vector3(90,9,.8))
	for id in ["boulder_a","boulder_b","rock_c","stone_b"]:
		var mesh := Props.mesh(id)
		var box := mesh.get_aabb()
		var poses: Array[Transform3D] = []
		for j in 460:
			var a := rng.randf_range(.0,TAU)
			var r := rng.randf_range(4.,58.)
			var size_ := rng.randf_range(.046,.41)
			if j<100:
				r = rng.randf_range(56.,74.)
				size_ = rng.randf_range(2.,13.4)
			var p := Vector3(sin(a),0,cos(a))*r
			var b := Basis(Vector3.UP,a*18.).scaled(Vector3(1.,rng.randf_range(.63,1.6),1.)*size_/box.size[box.size.max_axis_index()])
			p -= b*Vector3(box.get_center().x,box.position.y,box.get_center().z)
			poses.append(Transform3D(b,p-Vector3.UP*.083*size_))
		Props.many(self,mesh,Props.rock_material(id),poses,174.,false)
	for side in [-1.,1.]:
		for i in 9:
			var p := Vector3(side*38,0,-37+i*10)
			beam(p,p+Vector3.UP*2.64,.123,STEEL)
			beam(p+Vector3.UP*2.2,p+Vector3.UP*2.51,.138,AMBER)
			if i<8: beam(p+Vector3.UP*.91,p+Vector3(0,.91,10),.061,FOIL)

func _hotel() -> void:
	wall(Vector3(0,3.4,48.4),Vector3(14,6.8,4.2),PANEL)
	for side in [-1.,1.]:
		piece(Vector3(1.11*side,1.96,46.21),Vector3(2.19,3.93,.27),STEEL)
		piece(Vector3(side*2.34,2,46.05),Vector3(.19,4.,.23),AMBER)
		piece(Vector3(side*5.09,3.12,46.27),Vector3(2.91,5.93,.47),SLATE)
		for j in 10:
			piece(Vector3(side*5.1,1.4+j*.34,45.98),Vector3(2.61,.188,.17),INK)
	piece(Vector3(0,5.43,46.14),Vector3(8.45,1.31,.56),INK)
	stencil(Vector3(0,5.43,45.83),"MERIDIAN   /   ROOF",7.8,.91,PI,AMBER)
	for p: Vector3 in HORN:
		var foot := Vector3(p.x,0,p.z)
		piece(foot+Vector3.UP*.24,Vector3(1.21,.48,1.21),HULL)
		beam(foot,p,.21,STEEL)
		piece(p,Vector3(.96,.91,.94),PANEL,1,Vector3(PI/2,0,0))
		piece(p+Vector3(0,0,-.48),Vector3(.82,.044,.82),INK,1,Vector3(PI/2,0,0))
		horns.append(dynamic(self,p+Vector3(0,.52,0),Vector3(.25,.22,.25),AMBER,2))
		solid(foot+Vector3.UP*1.8,Vector3(.55,3.6,.55))

func _cache(i: int, p: Vector3) -> void:
	piece(p+Vector3.UP*.09,Vector3(2.45,.175,1.82),SLATE)
	piece(p+Vector3.UP*.514,Vector3(2.32,.71,1.61),INK)
	for side in [-1.,1.]:
		piece(p+Vector3(1.1*side,.654,0),Vector3(.12,1.14,1.79),STEEL)
		piece(p+Vector3(1.13*side,.304,0),Vector3(.18,.24,1.89),BRONZE)
	solid(p+Vector3.UP*.574,Vector3(2.33,1.14,1.63))
	var panel := Node3D.new()
	add_child(panel)
	panel.position = p+Vector3.UP*.87
	loads.append(panel)
	if i==0:
		for side in [-1.,1.]:
			dynamic(panel,Vector3(side*.32,.312,0),Vector3(.56,.64,.56),STEEL,1)
			dynamic(panel,Vector3(side*.32,.46,0),Vector3(.58,.12,.58),ICE,1)
		dynamic(panel,Vector3(0,.68,0),Vector3(1.04,.12,.22),INK)
	elif i==1:
		for j in 5:
			dynamic(panel,Vector3((j-2)*.27,.36,0),Vector3(.231,.72,.43),FOIL)
			dynamic(panel,Vector3((j-2)*.27,.621,0),Vector3(.24,.08,.48),AMBER)
	else:
		for ring in [[1.23,.28,STEEL],[1.04,.32,JADE],[.92,.34,ICE],[.82,.363,INK]]:
			dynamic(panel,Vector3(0,.61,0),Vector3(ring[0],ring[1],ring[0]),ring[2],1).rotation.x=PI*.5
	for s in [-1.,1.]:
		stencil(p+Vector3(0,.487,s*.833),["COOLANT    /    01","POWER    /    02","OPTICS    /    03"][i],1.96,.244,0 if s>0 else PI,ICE)
	beam(p+Vector3(.92,0,-.71),p+Vector3(.92,2.82,-.71),.086,STEEL)
	tags.append(dynamic(self,p+Vector3(.92,2.92,-.71),Vector3(.213,.34,.213),ICE,1))

func _record(p: Vector3, i: int) -> void:
	wall(p+Vector3.UP*.44,Vector3(1.77,.89,1.09),SLATE)
	prop("radio",p+Vector3.UP*.885,.71)
	flags.append(dynamic(self,p+Vector3(.694,.94,0),Vector3(.18,.13,.273),AMBER))
	beam(p-Vector3(.62,0,.19),p+Vector3(-.62,3.2,-.19),.084,STEEL)
	piece(p+Vector3(.03,2.66,-.19),Vector3(1.39,.86,.062),INK)
	for s in [-1.,1.]:
		stencil(p+Vector3(.031,2.66,-.19+s*.045),"F Z   /   0%d"%(i+1),1.27,.322,0 if s>0 else PI,AMBER)

func _burn() -> void:
	add_child(trail)
	for i in 19:
		var p := Vector3(-1.97*i,.007,-31.-.73*i)
		piece(p,Vector3(3.6,.043,7.46),ASH,0,Vector3(0,-.355,0))
		for side in [-1.,1.]:
			piece(p+Vector3(0,0,side*3.22),Vector3(3.52,.58,2.34),DIRT,2)
			if i%3==1: piece(p+Vector3(0,.048,side*2.78),Vector3(1.57,.083,.22),BRONZE)
	batch(crash,334.)
	for i in 8:
		var f := MeshInstance3D.new()
		f.mesh = QuadMesh.new()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/billow.gdshader")
		mat.set_shader_parameter("puff",preload("res://textures/puff.png"))
		mat.set_shader_parameter("seed",i*.077)
		mat.set_shader_parameter("age",3.)
		f.material_override = mat
		smoke.append(f)
		trail.add_child(f)

func impact(t: float) -> void:
	var d := clampf(t,0.,1.)
	var fall := pow(1.-smoothstep(.01,.84,d),1.24)
	var slide := pow(1.-smoothstep(.09,.992,d),1.42)
	disc.position = CENTER+Vector3(-132.*slide,41.*fall,-49.*slide)
	disc.rotation = Vector3(-.14*fall,slide*4.4,-.43*fall)
	disc.power(fall)
	trail.position = disc.position
	hatch.visible = d>.97
	crash.visible = d>.64
	plume(d*12.,1.-smoothstep(.85,1.,d))

func plume(t: float,heat := .0) -> void:
	for i in smoke.size():
		var f := smoke[i]
		var age := fposmod(i*.58+t,4.64)
		f.position = Vector3(-8.5-age*3.,-1.*(1.-heat)+age*2.17,-age)
		f.rotation.y = .3*sin(i*9.)
		f.scale = Vector3.ONE*(5.1+age*3.)
		f.material_override.set_shader_parameter("age",age*3.3 if age<3.4 else (4.64-age)*1.41)
		f.material_override.set_shader_parameter("fire",(.41+heat)*exp(-.63*age))
