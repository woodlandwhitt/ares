extends "res://scripts/world/saucer_parts.gd"
const Disc := preload("res://scripts/world/saucer.gd")
const Ninth := preload("res://scripts/world/ninth.gd")
const Glide := preload("res://scripts/levels/glide.gd")
const SUN := Vector3(.71,.37,.58)
const MARS := Vector3(0,-1010,-650)
const Globe := preload("res://scripts/world/quiet_side.gd")
const TIDE := Globe.TIDE
const COPY := Globe.COPY
const GATE := Vector3(440,180,-1720)
const AIRFIELD := Vector3(20,-112,-544)
const BUOYS := [Vector3(-336,117,-660),Vector3(313,-64,-1160)]
const ENTRY := Globe.ENTRY
const EXIT := Vector3(0,0,-2050)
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
var clouds := ShaderMaterial.new()
var ports := Node3D.new()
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
	planet = space._planet(Globe.R,{"day":"mars"},Color(.2,.85,1.),.84,0.)
	_planet_shader.shader = preload("res://shaders/pelagic.gdshader")
	_planet_shader.set_shader_parameter("ripple",preload("res://textures/g_rock.png"))
	planet.get_node("Ball").mesh.radial_segments = 176
	planet.get_node("Ball").mesh.rings = 168
	sector.add_child(ports)
	_planet_shader.set_shader_parameter("coast",preload("res://textures/planet_mars.jpg"))
	planet.get_node("Ball").material_override = _planet_shader
	var pads := PackedVector3Array()
	for i in 8: pads.append(Globe.axis(i))
	_planet_shader.set_shader_parameter("pads",pads)
	var air := ShaderMaterial.new()
	air.shader = preload("res://shaders/airglow.gdshader")
	planet.get_child(1).material_override = air
	planet.get_child(1).scale = Vector3.ONE*1.025
	var shell := MeshInstance3D.new()
	shell.mesh = SphereMesh.new()
	shell.mesh.radius = Globe.R+Globe.CLOUD
	shell.mesh.height = 2.*(Globe.R+Globe.CLOUD)
	shell.mesh.radial_segments = 112
	shell.mesh.rings = 56
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clouds.shader = preload("res://shaders/cloud_deck.gdshader")
	clouds.set_shader_parameter("vapour",preload("res://textures/planet_earth_cloud.jpg"))
	shell.material_override = clouds
	planet.add_child(shell)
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
	chase.far = 410000.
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
			st.add_vertex(Vector3(sin(a),0,cos(a))*(164000.+j%2*29000.))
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
	# Navigation satellites mark useful destinations without a flight obstacle.
	for i in 4:
		var node := gauge if i==3 else Node3D.new()
		if i!=3:
			sector.add_child(node)
			marks.append(node)
		var lamp := AMBER if i==3 else ICE
		piece(Vector3.ZERO,Vector3(5,7,5),FOIL,1)
		for y in [-3.5,3.5]: piece(Vector3(0,y,0),Vector3(5.6,.64,5.6),STEEL,1)
		for sign_ in [-1.,1.]:
			beam(Vector3.ZERO,Vector3(sign_*15.,0,0),.62,PORCELAIN)
			piece(Vector3(sign_*10.,0,0),Vector3(11.1,5.,.25),STEEL)
			for j in 5:
				for k in [-1.,1.]:
					piece(Vector3((5.7+j*2.16)*sign_,k*1.2,-.16),Vector3(2.02,2.21,.09),SLATE)
			piece(Vector3(15.7*sign_,0,0),Vector3(.46,5.3,.48),lamp)
		beam(Vector3.ZERO,Vector3(0,8,0),.27,PORCELAIN)
		piece(Vector3(0,8,0),Vector3.ONE*1.8,lamp,2)
		for j in i+1: piece(Vector3((j-i*.5)*.98,0,-2.48),Vector3(.68,2.7,.37),lamp)
		batch(node,9400.)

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
				p = TIDE+ring.basis*Vector3(sin(a),random.randf_range(-.18,.18),cos(a))*random.randf_range(164000.,193000.)
				if p.z>-1290. and Vector2(p.x+60.,p.y-25.).length()<215.: continue
			elif zone=="return": p.y += 70.
			if p.length()<90.: continue
			var clear := true
			for dest: Vector3 in BUOYS+[ENTRY,GATE,AIRFIELD,COPY]:
				if p.distance_to(dest)<122.: clear = false
			if zone=="return":                                       # the way down's been swept
				for k in 15:
					if p.distance_to(Glide.along(k/14.,AIRFIELD))<62.+size_: clear = false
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
	chase.position = origin+Vector3(0,11.8,34.)
	chase.rotation.x = -.195
	lit.light_energy = 1.62
	space.mars.visible = zone in ["mars","return"]
	planet.visible = zone=="tide"
	ring.visible = planet.visible
	ports.visible = planet.visible
	sky.set_shader_parameter("air",0.)
	sky.set_shader_parameter("mist",0.)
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
	if system=="tide": _atmosphere(at,attitude_)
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
		clouds.set_shader_parameter("clock",time)
		if twin.visible: twin.rotation.y = time*.055
	if not sector.visible or system in ["fold","nine","tide"]: sky.set_shader_parameter("clock",time)
	gauge.rotate_z(dt*.2)

func _atmosphere(at: Vector3,pose: Basis) -> void:
	var up := (at-TIDE).normalized()
	var h := at.distance_to(TIDE)-Globe.R
	var density := 1.-smoothstep(80.,Globe.EDGE,h)
	var mist := 1.-smoothstep(0.,760.,absf(h-Globe.CLOUD))
	var day := smoothstep(-.27,.51,up.dot(SUN))
	_planet_shader.set_shader_parameter("focus",Globe.basis_at(up,Vector3.UP))
	_planet_shader.set_shader_parameter("altitude",h)
	var anchor := (up*Globe.R/1000.).round()*1000.
	_planet_shader.set_shader_parameter("foot",up*Globe.R-anchor)
	sky.set_shader_parameter("radial",up)
	sky.set_shader_parameter("air",density)
	sky.set_shader_parameter("mist",mist)
	lit.light_energy = lerpf(1.62,.16+day*1.46,density)
	var env := space.env
	env.fog_enabled = density>.001
	env.fog_light_color = Color("466183").lerp(Color("9cc3d6"),day)
	env.fog_light_energy = .76
	env.fog_density = (.000009+.00026*(1.-smoothstep(12.,940.,h)))*density+.00142*mist
	env.ambient_light_energy = .32+density*.24
	env.tonemap_exposure = lerpf(1.25,.86,density*day)      # it's daylight down there
	env.ambient_light_color = Color("afc6e4").lerp(Color("76a3d4"),density*(1.-day))
	# Keep the trailing camera above the ocean on a steep climb.
	var eye := Vector3(0,11.8,34.)
	var local_up := pose.transposed()*up
	eye += local_up*maxf(0.,6.-h-eye.dot(local_up))
	chase.position = origin+eye
	chase.look_at(origin+Vector3.UP*4.8,Vector3.UP)
