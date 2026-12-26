extends Node
## peek OUT scene checkpoint frames views... ; view = "feet:who[:angle]" or "at:x,y,z:x,y,z:fov" or "body:who:angle"; also "N:expr"
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.settings.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 1
	Game.testing = false
	if OS.has_environment("SET"):
		for q in JSON.parse_string(OS.get_environment("SET")).keys(): Game.settings[q] = JSON.parse_string(OS.get_environment("SET"))[q]
	Game.set_meta("safe", true)
	Controls.touch_active = false
	Game.checkpoint = int(a[2])
	Game.progress.done = JSON.parse_string(OS.get_environment("DONE")) if OS.has_environment("DONE") else {"words": 1}
	var l = load("res://scenes/%s.tscn" % a[1]).instantiate()
	add_child(l)
	get_viewport().scaling_3d_scale = 0.2         # nobody's looking yet
	for i in int(a[3]):
		await get_tree().process_frame
		for w: String in a.slice(4):
			if w.begins_with("%d:" % i):
				var e := Expression.new()
				e.parse(w.split(":", true, 1)[1], ["l", "C", "S"])
				e.execute([l, Controls, self])
				if e.has_execute_failed(): print("bad: ", w, " ", e.get_error_text())
	get_viewport().scaling_3d_scale = 1.0
	var n := 0
	if not OS.has_environment("HUD"):
		for c in l.find_children("*", "CanvasLayer", true, false): c.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.near = 0.03
	cam.far = 3000
	for w: String in a.slice(4):
		var q := w.split(":")
		if q[0] == "feet" or q[0] == "body":
			for b: CrewBody in get_tree().get_nodes_in_group("crew"):
				if (b.who != q[1] and q[1] != "all") or not b.is_visible_in_tree(): continue
				var y := b.global_rotation.y + (float(q[2]) if q.size() > 2 else 0.6)
				var k: float = CrewBody.BODY[b.who][0] if CrewBody.BODY.has(b.who) else 1.0
				var f := Vector3(-sin(y), 0, -cos(y))
				if q[0] == "feet":
					var m := (b.skel.global_transform * b.skel.get_bone_global_pose(b.skel.find_bone("foot_l")).origin + b.skel.global_transform * b.skel.get_bone_global_pose(b.skel.find_bone("foot_r")).origin) / 2.0
					cam.global_position = m + f * 1.25 + Vector3.UP * 0.42
					cam.look_at(m)
					cam.fov = 38
				else:
					cam.global_position = b.global_position + f * 2.6 * k + Vector3.UP * 1.3 * k
					cam.look_at(b.global_position + Vector3.UP * 0.8 * k)
					cam.fov = 55
				await _snap(cam, a[0], n)
				print(n, " ", b.who, " ", b.anim.current_animation, " ", b.global_position)
				n += 1
				if q[1] == "all" and n > 11: break
				if q[1] != "all": break
		elif q[0] == "near":                       # near:who:angle:how far:how high:fov[:look height]
			for b: CrewBody in get_tree().get_nodes_in_group("crew"):
				if b.who != q[1] or not b.is_visible_in_tree(): continue
				var y := b.global_rotation.y + float(q[2])
				cam.global_position = b.global_position + Vector3(-sin(y), 0, -cos(y)) * float(q[3]) + Vector3.UP * float(q[4])
				cam.look_at(b.global_position + Vector3.UP * (float(q[6]) if q.size() > 6 else 1.0))
				cam.fov = float(q[5])
				await _snap(cam, a[0], n)
				n += 1
				break
		elif q[0] == "as":                         # just as it is
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s_%02d.jpg" % [a[0], n], 0.9)
			n += 1
		elif q[0] == "devil":
			var dv: Vector3 = l.look.devil.global_position
			cam.global_position = l.player.cam.global_position
			cam.look_at(dv + Vector3.UP * 18.0)
			cam.fov = float(q[1])
			print("devil ", cam.global_position.distance_to(dv))
			await _snap(cam, a[0], n)
			n += 1
		elif q[0] == "find":                       # find:kind:how far
			for b: Node in l.find_children("*", "RigidBody3D", true, false):
				if b.get("kind") == q[1]:
					var fc: Vector3 = b.global_position
					var ln: Array = [fc, l.look.height(fc.x, fc.z) if l.get("look") and l.look.has_method("height") else 0.0]
					print(q[1], " ", ln)
					cam.global_position = fc + Vector3(1, 0.35, 1).normalized() * float(q[2])
					cam.look_at(fc)
					cam.fov = 45
					await _snap(cam, a[0], n)
					n += 1
		elif q[0] == "me":
			var pc: Camera3D = l.player.cam
			cam.global_position = pc.global_position
			cam.global_rotation = Vector3(float(q[2]) if q.size() > 2 else 0.0, pc.global_rotation.y + float(q[1]), 0)
			cam.fov = pc.fov
			await _snap(cam, a[0], n)
			n += 1
		elif q[0] == "at":
			var p := q[1].split_floats(",")
			var t := q[2].split_floats(",")
			cam.global_position = Vector3(p[0], p[1], p[2])
			cam.look_at(Vector3(t[0], t[1], t[2]))
			cam.fov = float(q[3]) if q.size() > 3 else 60.0
			await _snap(cam, a[0], n)
			n += 1
	get_tree().quit()

func _snap(cam: Camera3D, out: String, n: int) -> void:
	cam.current = true
	for i in 3:
		await get_tree().process_frame
		cam.current = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s_%02d.jpg" % [out, n], 0.9)
