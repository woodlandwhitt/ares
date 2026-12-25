extends Node
## Do the bones stay the size they were made? args: scene checkpoint seconds
func _ready() -> void:
	var a: Array = OS.get_cmdline_user_args()
	if a.is_empty():
		a = ["aboard", "1", "150"]
	var bad := false
	Game.testing = true
	Game.set_meta("safe", true)
	Game.checkpoint = int(a[1])
	Game.progress.done = {"words": 1, "ending": "dead"}
	add_child(load("res://scenes/%s.tscn" % a[0]).instantiate())
	var t := 0.0
	var next := 0.0
	while t < float(a[2]):
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > next:
			next += float(a[2]) / 6.0
			var worst := 0.0
			var who := ""
			for b: CrewBody in get_tree().get_nodes_in_group("crew"):
				for n in ["neck_01", "Head", "upperarm_r", "lowerarm_r", "hand_r", "thigh_l", "calf_l", "foot_l"]:
					var s := b.skel.get_bone_pose_scale(b.skel.find_bone(n))
					var d := maxf(absf(s.x - 1.0), maxf(absf(s.y - 1.0), absf(s.z - 1.0)))
					if d > worst or is_nan(d):
						worst = d
						who = b.who + " " + n
			bad = bad or not worst < 0.01
			print("  %s %4.0fs  worst %.6f %s" % ["FAIL" if not worst < 0.01 else "ok  ", t, worst, who])
	get_tree().quit(1 if bad else 0)
