extends Node3D
## Photographs things: godot --path game res://tests/stage.tscn -- OUT.jpg what [args]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.2, 0.13)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.62, 0.55)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, 145, 0)
	sun.light_color = Color(1, 0.88, 0.72)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, -40, 0)
	rim.light_color = Color(0.55, 0.7, 1)
	rim.light_energy = 0.9
	add_child(rim)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.45, 0.22, 0.12)
	fl.material_override = fm
	add_child(fl)
	var cam := Camera3D.new()
	add_child(cam)
	await call(a[1], cam, a.slice(2))
	for i in (8 if a[1] == "mars" else 24):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(a[0], 0.9)
	get_tree().quit()

func crew(cam: Camera3D, _x: Array) -> void:
	var i := 0
	for w in ["nibs", "buttons", "gary", "reg", "zebra", "ares", "kepler", "human"]:
		var b := CrewBody.make(w)
		add_child(b)
		b.position = Vector3(-3.9 + i * 1.12, 0, 0)
		b.rotation.y = PI
		i += 1
	cam.position = Vector3(0, 1.75, 6.6)
	cam.look_at(Vector3(0, 1.62, 0))
	cam.fov = 36

func face(cam: Camera3D, x: Array) -> void:
	var i := 0
	for w: String in x:
		var b := CrewBody.make(w)
		add_child(b)
		b.position = Vector3(i * 0.95 - (x.size() - 1) * 0.475, 0, 0)
		b.rotation.y = PI + 0.35
		await get_tree().process_frame
		var y := b.skel.get_bone_global_rest(b._head).origin.y
		b.position.y = 1.5 - y
		var k: float = 1.0 / (CrewBody.INFO[w][0] * CrewBody.INFO[w][1]) * 0.24
		b.scale = Vector3.ONE * k
		b.position.y = 1.5 - y * k
		b.gaze = Vector3(b.position.x, 1.5, 4)
		i += 1
	cam.position = Vector3(0, 1.52, 2.1)
	cam.look_at(Vector3(0, 1.46, 0))
	cam.fov = 40 if x.size() > 3 else 30

func heads(cam: Camera3D, x: Array) -> void:
	var i := 0
	for w: String in x[0].split(","):
		var b := CrewBody.make(w, true)
		add_child(b)
		b.rotation.y = PI + float(x[1])
		await get_tree().process_frame
		var y := b.skel.get_bone_global_rest(b._head).origin.y
		var k: float = 1.0 / (CrewBody.INFO[w][0] * CrewBody.INFO[w][1]) * 0.24
		b.scale = Vector3.ONE * k
		b.position = Vector3((i % 4) * 0.42 - 0.63, 1.5 - y * k - 0.42 * (i / 4), 0)
		b.gaze = cam
		b.droop = float(x[2]) if x.size() > 2 else 0.0
		i += 1
	cam.position = Vector3(0, 1.32, 1.7)
	cam.look_at(Vector3(0, 1.32, 0))
	cam.fov = 31

func mars(cam: Camera3D, x: Array) -> void:
	for c in get_children():
		if c != cam:
			c.queue_free()
	var m := MarsLook.new()
	add_child(m)
	m.setup()
	m.set_dusk(float(x[0]))
	var p := m.on_ground(float(x[1]), float(x[2]), float(x[3]))
	cam.position = p
	cam.far = 6000
	cam.fov = 62
	cam.rotation_degrees = Vector3(float(x[5]), float(x[4]), 0)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	if x.size() > 6:
		for i in 3:
			var b := CrewBody.make(["zebra", "nibs", "kepler"][i])
			add_child(b)
			b.position = m.on_ground(p.x - 1.5 + i * 1.6, p.z - 6.0 - i)
			b.rotation.y = PI


func hands(cam: Camera3D, x: Array) -> void:
	Game.testing = true
	cam.current = false
	var p := Player.new()
	add_child(p)
	p.setup("ares")
	p.free = false
	p.looking = false
	p.set_physics_process(false)
	var a := Arms.new()
	a.player = p
	p.cam.add_child(a)
	a.set(x[0], 1.0)
	if x.size() > 1:
		a.set(x[1], 1.0)
	p.air = 0.7
	p.face(2.5)
	for i in 3:
		var b := CrewBody.make(["nibs", "zebra", "buttons"][i])
		add_child(b)
		b.position = Vector3(1.2 + i * 1.1, 0, 3.3 - i * 0.5)
		b.rotation.y = 0.3
	for i in 60:
		await get_tree().process_frame

func deck(cam: Camera3D, x: Array) -> void:
	for c in get_children():
		if c != cam:
			c.queue_free()
	Game.testing = true
	cam.current = false
	Game.checkpoint = 0
	var l = load("res://scenes/deck.tscn").instantiate()
	add_child(l)
	await get_tree().process_frame
	Game.fade(0.0, 0.0)
	l.player.set_physics_process(false)
	l.player.looking = false
	l.player.global_position = Vector3(float(x[0]), 0.02, float(x[1]))
	l.player.face(deg_to_rad(float(x[2])), deg_to_rad(float(x[3])))
	l.hud.playing = true
	if x.size() > 4:
		l.look.want = Vector2(float(x[4]), float(x[4]))
	if x.size() > 5:
		l.over = false
		for h in l.hosts.values():
			h.glow = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_2X
	for i in 12:
		await get_tree().process_frame


func scene(cam: Camera3D, x: Array) -> void:
	for c in get_children():
		if c != cam:
			c.queue_free()
	cam.current = false
	Game.settings.quality = 0
	var l = load("res://scenes/%s.tscn" % x[0]).instantiate()
	add_child(l)
	Game.testing = false
	for i in int(x[1]):
		await get_tree().process_frame
	Game.fade(0.0, 0.0)


func host(cam: Camera3D, _x: Array) -> void:
	await deck(cam, ["12.2", "8.6", "-90", "2", "0"])
	var l = get_child(get_child_count() - 1)
	var h: Host = l.hosts.h_neck
	l.hud.subs.clear()
	for i in 12:
		h.glow = 1.0
		h.set_physics_process(false)
		h.global_position = Vector3(14.1, 0, 8.6)
		h.rotation.y = PI * 0.5
		h.body.suit.gaze = l.player.cam
		h.body.walk(1.0)
		await get_tree().process_frame

func camp(cam: Camera3D, x: Array) -> void:
	for c in get_children():
		if c != cam:
			c.queue_free()
	cam.current = false
	Game.testing = true
	Game.checkpoint = 1
	Game.progress.done = {}
	Game.settings.quality = 0
	var l = load("res://scenes/mars.tscn").instantiate()
	add_child(l)
	await get_tree().process_frame
	l.player.set_physics_process(false)
	l.player.looking = false
	l.player.global_position = l.look.on_ground(float(x[0]), float(x[1]))
	l.player.face(deg_to_rad(float(x[2])), deg_to_rad(float(x[3])))
	l.look.set_dusk(float(x[4]))
	l.dusk = float(x[4])
	if x.size() > 5:
		l.stage = 3
		l._ridge_cast()
	for i in 14:
		await get_tree().process_frame
	Game.fade(0.0, 0.0)
	print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " vram MB ", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0))


func icon(cam: Camera3D, _x: Array) -> void:
	for c in get_children():
		if c is MeshInstance3D:
			c.visible = false
	var b := CrewBody.make("ares")
	add_child(b)
	b.rotation.y = PI + 0.42
	b.gaze = Vector3(0.4, 1.75, 6)
	cam.position = Vector3(0, 1.62, 1.55)
	cam.look_at(Vector3(0.0, 1.60, 0))
	cam.fov = 31


## film OUT mars 60,120 ... : play a scene as it really is and photograph it at those frames.
func film(cam: Camera3D, x: Array) -> void:
	for c in get_children():
		if c != cam:
			c.queue_free()
	cam.current = false
	Game.settings.quality = 0
	Game.testing = false
	Controls.touch_active = true
	Game.checkpoint = int(x[1])
	Game.progress.done = {}
	var l = load("res://scenes/%s.tscn" % x[0]).instantiate()
	add_child(l)
	var at := Array(x[2].split(",")).map(func(q): return int(q))
	for i in at[-1] + 1:
		await get_tree().process_frame
		if i in at:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("/tmp/film_%s_%d.jpg" % [x[0], i], 0.9)
		if x.size() > 3 and i == int(x[3]):
			Controls.press("radio")
			Controls.release("radio")


func set_(cam: Camera3D, x: Array) -> void:
	for c in get_children():
		if c != cam:
			c.queue_free()
	var b := Baked.new()
	add_child(b)
	b.setup(x[0], 1.0 if x[0] in ["hall", "tube", "quarters"] else 0.0, Color(1.0, 0.86, 0.68), {"cabin": 2.0, "hall": 7.0, "tube": 7.0, "quarters": 5.5}.get(x[0], 1.3), Baked.WRECK if x[0] in ["hall", "tube", "quarters"] else Baked.TINS)
	if x[0] in ["hall", "tube"]:
		for i in range(1, 4):
			cam.set_meta("wide", true)
	b.lights(x[0])
	b.set_power(float(x[1]))
	var sp := Space.new()
	add_child(sp)
	sp.height = 1.0
	sp.earth.visible = true
	sp.earth.position = Vector3(-230, 20, 40)
	sp.mars.visible = true
	sp.mars.position = Vector3(20, 0, -420)
	sp.env.ambient_light_color = Color(0.6, 0.6, 0.65)
	sp.env.ambient_light_energy = 0.35
	cam.position = Vector3(float(x[2]), float(x[3]), float(x[4]))
	cam.rotation_degrees = Vector3(float(x[6]), float(x[5]), 0)
	cam.fov = 78
	cam.far = 2000
	cam.near = 0.03
	if x.size() > 7:
		var sj: Dictionary = Game.read_json("res://data/cabin.json")
		for k: String in sj.seats:
			if k == x[7]: continue
			var q: Array = sj.seats[k]
			var c := CrewBody.make(k, true)
			b.add_child(c)
			c.sit(Vector3(q[0], 0.40 * q[2] + 0.22 * q[2], q[1] - 0.10))
			if k == "kepler": c.neck = 0.85
	get_viewport().msaa_3d = Viewport.MSAA_2X


## pilot OUT opening|launch checkpoint frame,frame,...: run a scene at a few frames a second and keep those frames.
func pilot(cam: Camera3D, x: Array) -> void:
	for c in get_children():
		if c != cam:
			c.queue_free()
	cam.current = false
	Game.settings.quality = 1
	get_viewport().msaa_3d = Viewport.MSAA_2X
	get_viewport().scaling_3d_scale = 1.0
	Game.testing = false
	Controls.touch_active = true
	Game.checkpoint = int(x[1])
	Game.progress.done = {}
	var l = load("res://scenes/%s.tscn" % x[0]).instantiate()
	add_child(l)
	var at := Array(x[2].split(",")).map(func(q): return int(q))
	for i in at[-1] + 1:
		await get_tree().process_frame
		if x[0] == "wreck" and "still" in x and l.player: l.player.set_physics_process(false)
		if "auto" in x and l.stage > 0 and not l.over:
			if l.energy >= 1.0 and l.lids > 0.9: l.bot = true
			if l.spent: l.bot = false
		if x.size() > 3:
			for w: String in x.slice(3):                 # "60:player.yaw=1.2"
				if w.begins_with("%d:" % i):
					var e := Expression.new()
					e.parse(w.split(":", true, 1)[1], ["l", "C", "S"])
					e.execute([l, Controls, self])
					if e.has_execute_failed(): print("bad: ", w, " ", e.get_error_text())
		if i in at:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("/tmp/p_%s_%d.jpg" % [x[0], i], 0.9)
	print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " vram MB ", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0))


## quarters OUT x y z yaw pitch power exposure: the crew quarters, from anywhere.
func quarters(cam: Camera3D, x: Array) -> void:
	for c in get_children():
		if c != cam:
			c.queue_free()
	var b := Baked.new()
	add_child(b)
	b.setup("quarters", 1.0, Color(0.86, 0.94, 1.0), float(x[6]), Baked.WRECK, 14.0)
	b.lights("quarters", 0.2, 4.5)
	b.set_power(float(x[5]))
	for k in ["suits", "galley", "bunks", "radio"]:
		b.parts["vx_cut_" + k].visible = float(x[5]) > 0.0
		b.parts["vx_door_" + k].visible = float(x[5]) == 0.0
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.008, 0.009, 0.012)
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_energy = 0.1
	e.glow_enabled = true
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.1
	we.environment = e
	add_child(we)
	var lamp := SpotLight3D.new()
	lamp.light_energy = 2.2
	lamp.spot_range = 12.0
	lamp.spot_angle = 34.0
	lamp.light_specular = 1.0
	lamp.position = Vector3(0.1, 0.1, 0)
	cam.add_child(lamp)
	cam.position = Vector3(float(x[0]), float(x[1]), float(x[2]))
	cam.rotation_degrees = Vector3(float(x[4]), float(x[3]), 0)
	cam.fov = 80
	cam.near = 0.03
	get_viewport().msaa_3d = Viewport.MSAA_2X
	await get_tree().process_frame
	print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


## night OUT x z up yaw pitch: the wreck after dark.
func night(cam: Camera3D, x: Array) -> void:
	for c in get_children():
		if c != cam:
			c.queue_free()
	var m := MarsLook.new()
	add_child(m)
	m.setup()
	m.set_night()
	cam.position = m.on_ground(float(x[0]), float(x[1]), float(x[2]))
	cam.rotation_degrees = Vector3(float(x[4]), float(x[3]), 0)
	cam.far = 6000
	cam.fov = 75
	var l := SpotLight3D.new()
	l.light_energy = 5.0
	l.spot_range = 40.0
	l.spot_angle = 32.0
	cam.add_child(l)


func put(l: Node, x: float, y: float, z: float, yaw: float, pitch: float) -> void:
	l.player.global_position = Vector3(x, y, z)
	l.player.reset_physics_interpolation()
	l.player.face(deg_to_rad(yaw), deg_to_rad(pitch))


func suit(l: Node, x: float, z: float, yaw: float, g: float) -> void:
	l._place_suit(Vector3(x, 0, z), yaw)
	if g > 0.0:
		l.suit.rotation.x = 0.42
		l.suit.listen(l.player.cam.global_position, g)


## garyhand OUT: Gary's hand with the spool on it, a few ways.
func garyhand(cam: Camera3D, _x: Array) -> void:
	cam.position = Vector3(0, 1.4, 0)
	cam.fov = 68
	var L = load("res://scripts/levels/bones.gd").new()
	var hand: MeshInstance3D = L._model("sloth", true)
	cam.add_child(hand)
	var sp: Node3D = L.spool()
	cam.add_child(sp)
	var n := 0
	for v: Array in [[Vector3(-0.25, -0.17, -0.42), Vector3(0.10, -0.45, 0.0), Vector3(0.10, -0.115, -0.16)], [Vector3(-0.22, -0.20, -0.46), Vector3(0.35, -0.55, 0.15), Vector3(0.09, -0.10, -0.17)], [Vector3(-0.27, -0.16, -0.38), Vector3(-0.1, -0.35, -0.2), Vector3(0.08, -0.14, -0.17)], [Vector3(-0.24, -0.15, -0.44), Vector3(0.45, -0.35, 0.3), Vector3(0.06, -0.12, -0.18)]]:
		hand.position = v[0]
		hand.rotation = v[1]
		hand.scale = Vector3(-1, 1, 1)
		sp.position = v[0] + v[2]
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/p_gh_%d.jpg" % n, 0.9)
		n += 1
	L.free()

func red(l: Node) -> void:
	for b: CrewBody in l.crew.values():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.RED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		print(b.who, " ", b.patch.is_visible_in_tree(), " ", b.patch.global_transform, " ", b.patch.mesh, " layers ", b.patch.layers, " parent ", b.patch.get_parent(), " interp ", b.patch.physics_interpolation_mode)
		b.patch.material_override = m

func family(cam: Camera3D, x: Array) -> void:
	var at := {"cub": [Vector3(0, 0, 0.6), "Idle"], "ian": [Vector3(-0.8, 0, 0), "Idle_Talking"], "shelby": [Vector3(0.75, 0, 0), "Idle_Talking"], "ares": [Vector3(1.9, 0, 0), "Idle"]}
	for w: String in at:
		var b := CrewBody.make(w, true)
		add_child(b)
		b.position = at[w][0]
		b.rotation.y = PI
		b.play(at[w][1])
		b.gaze = cam
	var v: String = x[0] if x.size() else "all"
	match v:
		"all":
			cam.position = Vector3(0.4, 1.25, 4.4)
			cam.look_at(Vector3(0.4, 0.95, 0))
			cam.fov = 40
		"cub":
			cam.position = Vector3(0.45, 0.62, 1.9)
			cam.look_at(Vector3(0, 0.38, 0.6))
			cam.fov = 34
		"cubside":
			cam.position = Vector3(1.5, 0.6, 0.2)
			cam.look_at(Vector3(0, 0.36, 0.6))
			cam.fov = 34
		"ian":
			cam.position = Vector3(-0.6, 1.6, 1.3)
			cam.look_at(Vector3(-0.8, 1.6, 0))
			cam.fov = 40
		"shelby":
			cam.position = Vector3(0.55, 1.5, 1.3)
			cam.look_at(Vector3(0.75, 1.45, 0))
			cam.fov = 40
