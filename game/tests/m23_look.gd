extends Node
## m23_look OUT x,y,z:x,y,z[:fov] ... : pictures of Off the Dial's city on its own, from where you say, looking where you say.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = false
	var city := MorphCity.new()
	add_child(city)
	city.setup()
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 3000
	cam.current = true
	for i in 8:
		await get_tree().process_frame
	var n := 0
	for w: String in a.slice(1):
		var q := w.split(":")
		var f := q[0].split_floats(",")
		var t := q[1].split_floats(",")
		cam.position = Vector3(f[0], f[1], f[2])
		cam.look_at(Vector3(t[0], t[1], t[2]))
		cam.fov = float(q[2]) if q.size() > 2 else 62.0
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[0] % n, 0.88)
		print("shot ", a[0] % n)
		n += 1
	get_tree().quit()
