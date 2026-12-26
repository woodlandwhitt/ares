extends Node
## Photographs of build 14's new places. args: OUT trams|roof|din
var L: Node
var out := ""
var n := 0
var cam: Camera3D

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	Game.testing = false
	Game.set_meta("safe", true)
	Game.progress.done = {"words": 5}
	var q: Array = {"trams": ["bones", 5], "roof": ["bones", 1], "din": ["hush", 4]}[a[1]]
	Game.checkpoint = q[1]
	L = (load("res://scenes/%s.tscn" % q[0]) as PackedScene).instantiate()
	add_child(L)
	get_viewport().scaling_3d_scale = 0.2
	cam = Camera3D.new()
	add_child(cam)
	cam.near = 0.03
	cam.far = 3000
	await call("_" + a[1])
	get_tree().quit()

func wait(k: int) -> void:
	for i in k: await get_tree().process_frame

func snap(from: Vector3, to: Vector3, fov := 60.0) -> void:
	for c in L.find_children("*", "CanvasLayer", true, false): c.visible = false
	cam.cull_mask = L.player.cam.cull_mask
	cam.current = true
	cam.global_position = from
	cam.look_at(to)
	cam.fov = fov
	await _shoot()

func eyes(hud := true) -> void:
	for c in L.find_children("*", "CanvasLayer", true, false): c.visible = hud
	L.player.cam.current = true
	await _shoot()

func _shoot() -> void:
	get_viewport().scaling_3d_scale = 1.0
	await wait(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s_%02d.jpg" % [out, n], 0.9)
	print("shot ", n)
	n += 1
	get_viewport().scaling_3d_scale = 0.2

func _trams() -> void:
	await wait(40)
	var t: Tube = L.tube
	var T: Trams = L.trams
	L.stage = 7
	L.player.free = true
	T.stop = 1
	await snap(t.at(9.5, 0.0) + Vector3.UP * 1.3, t.at(13.0, 0.25) + Vector3.UP * 0.9, 62)
	var g: Dictionary = T.gates[0]
	await snap(t.at(25.0, 0.1) + Vector3.UP * 1.4, Vector3(g.node.position.x, 1.4, 30.6), 66)
	L.player.global_position = t.at(20.0, 0.0)
	T._grab(L.hosts[0])
	await wait(30)
	L.player.face(PI, -0.05)
	await eyes()
	T.let_go()
	var h: Dictionary = T.gates[1]
	h.on = true
	h.fill = 0.95
	h.stream.visible = true
	L.player.global_position = t.at(57.0, 0.1) + Vector3.UP * 0.1
	L.player.face(PI * 0.9, 0.0)
	T._pat_n = 3
	await T._patience(h)
	h.on = false
	await wait(4)
	await snap(t.at(54.5, -0.1) + Vector3.UP * 1.3, t.at(59.0, 0.2) + Vector3.UP * 1.1, 66)
	L.player.face(atan2(-(T.patient.position.x - L.player.global_position.x), -(T.patient.position.z - L.player.global_position.z)), 0.25)
	await wait(3)
	await eyes()

func _roof() -> void:
	await wait(60)
	var b := Roof.BED
	await snap(Vector3(0, 6.2, 3.5), Vector3(0, 8.2, 12), 64)
	await snap(Vector3(0.5, 11.5, 20.0), Vector3(-1.0, 11.5, 36.0), 70)
	await snap(b + Vector3(2.6, 0.6, -2.8), b + Vector3(0, 0.6, 0), 60)
	await snap(b + Vector3(-0.72, 0.55, 0), b + Vector3(0.10, 2.2, 0), 74)
	await snap(Roof.NEST + Vector3(-0.9, 0.55, -0.8), Roof.NEST + Vector3(0, 0.05, 0), 45)

func _din() -> void:
	await wait(60)
	while L.din == null: await wait(5)
	for id in ["kettle", "clock3", "clock4", "clock2", "drip", "ares"]: L.din._start(id)
	L.din._stop("drip")
	L.den.lamp = 1.0
	await wait(20)
	await snap(L._d(0.2, 1.35, 1.3), L._d(-1.45, 0.5, 0.0), 60)
	await snap(L._d(-0.4, 1.3, 0.9), L._d(0.5, 0.15, 2.2), 60)
	await snap(L._d(-0.2, 1.4, 0.4), L._d(-0.3, 0.85, -1.9), 50)
	await snap(L._d(0.55, 1.25, 1.65), L._d(-0.2, 0.75, -0.6), 74)
