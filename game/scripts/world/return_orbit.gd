extends "res://scripts/world/saucer_parts.gd"
const Disc := preload("res://scripts/world/saucer.gd")
const Ninth := preload("res://scripts/world/ninth.gd")
const SUN := Vector3(.71,.37,.58)
const MARS := Vector3(0,-1010,-650)
const TIDE := Vector3(0,0,-1830)
const COPY := Vector3(-1630,240,-3280)
const GATE := Vector3(440,180,-1720)
const AIRFIELD := Vector3(20,-112,-544)
const DIM := [Vector3(-510,195,-880),Vector3(440,-190,-1200),Vector3(215,440,-620)]
const BUOYS := [Vector3(-336,117,-660),Vector3(313,-64,-1160)]
const LISTEN := [Vector3(-890,122,-1370),Vector3(-1170,-245,-2250),Vector3(-690,182,-3040)]
const EXIT := Vector3(0,0,-2050)
const PATH := [Vector3(-126,-98,-649),Vector3(230,139,-1345),Vector3(35,-23,-2110)]
var space := Space.new()
var sector := Node3D.new()
var outside := Node3D.new()
var planet: Node3D
var lit := DirectionalLight3D.new()
var sky := ShaderMaterial.new()
var ground_sky := ShaderMaterial.new()
var holo := Ninth.new()
var twin := Disc.new()
var chase := Camera3D.new()
var ours := Disc.new()
var origin := Vector3.ZERO
var marks: Array[Node3D] = []
var rocks: Array[Vector4] = []
var debris := Node3D.new()
var gauge := Node3D.new()
var system := ""
var ring: MeshInstance3D
var time := 0.
var _planet_shader := ShaderMaterial.new()
var _sky_surface := false

func build(eye: Vector3) -> void:
	materials()
	origin = eye
	add_child(space)
	space.set_process(false)
	sky.shader = preload("res://shaders/fold_sky.gdshader")
	ground_sky.shader = preload("res://shaders/sky_mars.gdshader")
	space.env.sky.sky_material = sky
	add_child(outside)
	outside.add_child(sector)
	outside.add_child(lit)
	lit.light_cull_mask = 2
	lit.light_energy = 1.62
	lit.shadow_enabled = false
	planet = space._planet(695.,{"day":"mars"},Color(.2,.85,1.),.84,0.)
	_planet_shader.shader = preload("res://shaders/pelagic.gdshader")
	_planet_shader.set_shader_parameter("cloud",preload("res://textures/planet_earth_cloud.jpg"))
	_planet_shader.set_shader_parameter("coast",preload("res://textures/planet_mars.jpg"))
	planet.get_node("Ball").material_override = _planet_shader
	for body: Node3D in [planet,space.earth,space.mars]:
		body.reparent(sector,false)
	planet.position = TIDE
	space.mars.position = MARS
	space.mars.scale = Vector3.ONE*8.1
	space.earth.position = Vector3(-1260,311,-2970)
	space.earth.scale = Vector3.ONE*4.3
	sector.add_child(twin)
	twin.position = COPY
	twin.gear.hide()
	sector.add_child(holo)
	holo.scale = Vector3.ONE*845.
	holo.position = Vector3(0,0,-1095)
	sector.add_child(debris)
	sector.add_child(gauge)
	_make_ring()
	_make_marks()
	outside.add_child(ours)
	ours.gear.hide()
	ours.position = eye
	chase.position = eye+Vector3(0,11.8,34.)
	chase.rotation.x = -.195
	chase.fov = 66.
	chase.far = 18000.
	chase.near = .35
	add_child(chase)
	for child: GeometryInstance3D in outside.find_children("*","GeometryInstance3D",true,false):
		child.layers = 2
	ours.hide()
	surface(true)

func _make_ring() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 120:
		for j in [0,1,2,2,1,3]:
			var a: float = TAU*(i+int(j/2.))/120.
			st.set_uv(Vector2(j%2,0.))
			st.add_vertex(Vector3(sin(a),0,cos(a))*(871.+j%2*369.))
	ring = MeshInstance3D.new()
	ring.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/return_ring.gdshader")
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.rotation = Vector3(.29,.07,-.22)
	ring.position = TIDE
	sector.add_child(ring)

func _make_marks() -> void:
	for i in 3:
		var node := Node3D.new()
		sector.add_child(node)
		marks.append(node)
		hoop(Vector3.ZERO,22.,1.8,SLATE,true,28)
		hoop(Vector3.ZERO,20.5,.85,ICE,true,28)
		for j in 3:
			var a := TAU*j/3
			var v := Vector3(cos(a),sin(a),0)
			beam(v*18.,v*28.,2.85,FOIL)
			piece(v*28.,Vector3.ONE*3.54,AMBER,2)
		for j in i+1: piece(Vector3((j-i*.5)*5,14,0),Vector3(2.2,5.,2.),ICE)
		batch(node,9400.)
	hoop(Vector3.ZERO,48,2.4,AMBER,true,44)
	hoop(Vector3.ZERO,52,1.4,ICE,true,44)
	batch(gauge,9400.)

func _rubble(zone: String) -> void:
	for n in debris.get_children(): n.queue_free()
	rocks.clear()
	if zone in ["nine","fold"]: return
	var random := RandomNumberGenerator.new()
	random.seed = 5842 if zone=="tide" else 8082
	for id in ["boulder_b","rock_a","boulder_d"]:
		var m := Props.mesh(id)
		var box := m.get_aabb()
		var poses: Array[Transform3D] = []
		for i in 61:
			var p := Vector3(random.randf_range(-1220.,1220.),random.randf_range(-556.,688.),random.randf_range(-2150.,650.))
			var size_ := random.randf_range(1.5,19.)
			if zone=="tide":
				var a := random.randf_range(.0,TAU)
				p = TIDE+ring.basis*Vector3(sin(a),random.randf_range(-.18,.18),cos(a))*random.randf_range(812.,1353.)
			elif zone=="return": p.y += 70.
			if p.length()<90.: continue
			var clear := true
			for dest: Vector3 in BUOYS+LISTEN+[GATE,AIRFIELD,COPY]:
				if p.distance_to(dest)<122.: clear = false
			if not clear: continue
			var b := Basis.from_euler(Vector3(p.x,p.z,p.y))*(2.*size_/box.size.length())
			poses.append(Transform3D(b,p-b*box.get_center()))
			rocks.append(Vector4(p.x,p.y,p.z,size_))
		Props.many(debris,m,Props.rock_material(id),poses,5900.,false).layers = 2

func surface(active: bool) -> void:
	_sky_surface = active
	outside.visible = not active
	space.env.sky.sky_material = ground_sky if active else sky
	space.env.ambient_light_color = Color("ffd0ae") if active else Color("afc6e4")
	space.env.ambient_light_energy = .52 if active else .32
	space.env.fog_enabled = active
	space.env.fog_light_color = Color("cb7644")
	space.env.fog_light_energy = 1.18
	space.env.fog_density = .0048 if active else 0.
	ground_sky.set_shader_parameter("dusk",.41)
	ground_sky.set_shader_parameter("sun",Vector3(-.67,.28,-.63))
	sky.set_shader_parameter("attitude",Basis.IDENTITY)
	sky.set_shader_parameter("sun",SUN)

func select(zone: String) -> void:
	surface(false)
	space.mars.visible = zone in ["mars","return"]
	planet.visible = zone=="tide"
	ring.visible = planet.visible
	twin.visible = false
	space.earth.visible = zone=="fold"
	holo.visible = zone in ["nine","fold"]
	sky.set_shader_parameter("ninth",1. if holo.visible else 0.)
	transit(0.)
	gauge.hide()
	ours.hide()
	for m in marks: m.hide()
	if system!=zone:
		system = zone
		_rubble(zone)

func update_view(at: Vector3, attitude_: Basis, engine: float) -> void:
	sector.basis = attitude_.transposed()
	sector.position = origin-sector.basis*at
	sky.set_shader_parameter("attitude",attitude_)
	var sun_dir := sector.basis*SUN
	lit.look_at_from_position(origin+sun_dir*5.,origin,Vector3.FORWARD if absf(sun_dir.y)>.93 else Vector3.UP)
	var which: Node3D = planet if system=="tide" else (space.earth if system=="fold" else space.mars)
	for mesh: MeshInstance3D in which.get_children():
		mesh.material_override.set_shader_parameter("sun",sun_dir)
	if ours.visible: ours.power(engine)
	for m in marks+[gauge]:
		if m.visible and at.distance_to(m.position)>.25:
			m.look_at(origin,Vector3.UP if absf((origin-m.global_position).normalized().y)<.98 else Vector3.FORWARD)

func transit(t: float) -> void:
	sky.set_shader_parameter("fold",t)
	sector.visible = t<=.68

func _process(dt: float) -> void:
	if _sky_surface or not outside.visible: return
	time += dt
	if system=="tide":
		_planet_shader.set_shader_parameter("time_",time)
		_planet_shader.set_shader_parameter("pulse",pow(.5+.5*sin(time*2.49),6.))
		planet.rotation.y = time*.008
		if twin.visible: twin.rotation.y = time*.055
	if not sector.visible or system in ["fold","nine"]: sky.set_shader_parameter("clock",time)
	gauge.rotate_z(dt*.2)
