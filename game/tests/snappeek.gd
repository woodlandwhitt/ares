extends Node
## Chapter 5's photographs, all of them. args: folder
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = false
	Game.checkpoint = 1
	var L: Node = (load("res://scenes/climb.tscn") as PackedScene).instantiate()
	add_child(L)
	for i in 6: await get_tree().process_frame
	L.stage = 0
	L.hud.bars = 0.0
	get_viewport().scaling_3d_scale = 0.25
	var spots := [[149.5, "loaf"], [150.0, "spoons"], [20.0, "camp"], [232.0, "devil"], [262.0, "star"], [272.0, "moon"]]
	var n := 0
	for s: Array in spots:
		L.player.global_position = L.look.way(s[0], 0.0) + Vector3.UP * 0.1
		L._u = s[0]
		L.stage = 2 if s[0] > 200.0 else 0
		for i in 3: await get_tree().physics_frame
		await get_tree().process_frame
		var at: Vector3 = L._where(L.lovely.filter(func(l): return l.id == s[1])[0])
		var d: Vector3 = (at - L.player.cam.global_position).normalized()
		L.player.yaw = atan2(-d.x, -d.z)
		L.player.pitch = asin(d.y)
		L.player.velocity = Vector3.ZERO
		await get_tree().process_frame
		await get_tree().process_frame
		var sub: String = L.snaps._subject()
		L.snaps.nice[s[1]] = true
		n = L.snaps.nice.size()
		L.snaps._cam.global_transform = L.player.cam.global_transform
		L.snaps._somebody(n)
		await L.snaps._expose()
		L.snaps._now.picture.get_image().save_jpg("%s_%d_%s.jpg" % [a[0], n, sub])
		print(n, " ", s[1], " saw ", sub)
		if s[1] == "loaf":
			L.snaps._out("Loaf")
			for i in 60: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s_x.jpg" % a[0])
	await L.snaps._behind()
	L.snaps._now.picture.get_image().save_jpg("%s_7_me.jpg" % a[0])
	L.snaps._cam.global_transform = L.player.cam.global_transform
	L.snaps._somebody(7)
	await L.snaps._expose()
	L.snaps._now.picture.get_image().save_jpg("%s_8_face.jpg" % a[0])
	get_tree().quit()
