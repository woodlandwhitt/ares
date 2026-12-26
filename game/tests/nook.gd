extends Node
## Finds corners somebody could stand something in: free, on the floor, and with walls round it. args: scene checkpoint x0 x1 z0 z1 ytop
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.checkpoint = int(a[1])
	var L: Node = (load("res://scenes/%s.tscn" % a[0]) as PackedScene).instantiate()
	add_child(L)
	for i in 90: await get_tree().process_frame
	await get_tree().physics_frame
	var sp: PhysicsDirectSpaceState3D = L.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.24
	var out := []
	var x := float(a[2])
	while x <= float(a[3]):
		var z := float(a[4])
		while z <= float(a[5]):
			var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, float(a[6]), z), Vector3(x, float(a[6]) - 6.0, z), 1))
			if r and (r.normal as Vector3).y > 0.93:
				var p: Vector3 = r.position
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = ball
				q.collision_mask = 1
				q.transform.origin = p + Vector3.UP * 0.32
				if sp.intersect_shape(q, 1).is_empty():
					var shut := 0
					for i in 8:
						var d := Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8))
						if sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.4, p + Vector3.UP * 0.4 + d * 0.8, 1)): shut += 1
					if shut in [3, 4, 5]:
						out.append([shut, p.snapped(Vector3.ONE * 0.01), snappedf(p.distance_to(L.player.global_position), 0.1)])
			z += 0.4
		x += 0.4
	out.shuffle()
	print(a[0], " player ", L.player.global_position.snapped(Vector3.ONE * 0.1), " ", out.slice(0, 14))
	get_tree().quit()
