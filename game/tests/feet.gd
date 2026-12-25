extends Node
## feet: how far below what you can see does each boot go? args: scene checkpoint seconds every [exprs]
var L: Node
var W := {}
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = false
	Game.set_meta("safe", true)
	Game.checkpoint = int(a[1])
	Game.progress.done = {"words": 1}
	L = load("res://scenes/%s.tscn" % a[0]).instantiate()
	add_child(L)
	for i in 20: await get_tree().process_frame
	_solid()
	var every := int(float(a[3]) * 60.0)
	for i in int(float(a[2]) * 60.0):
		await get_tree().process_frame
		for w: String in a.slice(4):
			if w.begins_with("%d:" % i):
				var e := Expression.new()
				e.parse(w.split(":", true, 1)[1], ["l", "C", "S"])
				e.execute([L, Controls, self])
				if e.has_execute_failed(): print("bad: ", w, " ", e.get_error_text())
		if i % every == 0:
			await get_tree().physics_frame
			_look(i / 60.0)
	print("== ", a[0], " ", a[1])
	var ks := W.keys()
	ks.sort_custom(func(p, q): return W[p][0] > W[q][0])
	for k in ks:
		var w: Array = W[k]
		print("%-26s worst in %5.1f cm (at %5.1fs, %s, on %s)  mean in %4.1f  mean lowest gap %5.1f  n=%d  bad=%d%%" % [k, w[0] * 100, w[1], w[2], w[3], w[4] / w[6] * 100, w[5] / w[6] * 100, w[6], 100 * w[7] / w[6]])
	get_tree().quit()

func _solid() -> void:
	for m: Node in L.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree() or m.mesh == null or m.skin or L.player.is_ancestor_of(m): continue
		var up := m as Node
		var skip := false
		while up and up != L:
			if up is CrewBody: skip = true
			up = up.get_parent()
		if skip: continue
		var mat: Material = m.material_override if m.material_override else (m.mesh.surface_get_material(0) if m.mesh.get_surface_count() else null)
		if mat is StandardMaterial3D and mat.transparency != 0: continue
		if mat is ShaderMaterial and mat.shader and mat.shader.resource_path.get_file() in ["sky_mars.gdshader", "sky_space.gdshader", "planet.gdshader", "helmet_glass.gdshader", "stormwall.gdshader", "print.gdshader", "echo.gdshader", "patch.gdshader", "icepane.gdshader", "void_glass.gdshader"]: continue
		var s := (m.mesh as Mesh).create_trimesh_shape()
		if s == null: continue
		s.backface_collision = true
		var b := StaticBody3D.new()
		b.collision_layer = 1 << 19
		b.collision_mask = 0
		b.set_meta("n", "%s/%s" % [m.get_parent().name, m.name])
		var c := CollisionShape3D.new()
		c.shape = s
		b.add_child(c)
		add_child(b)
		b.global_transform = m.global_transform

func _look(t: float) -> void:
	var sp := (L as Node3D).get_world_3d().direct_space_state if L is Node3D else get_viewport().find_world_3d().direct_space_state
	for b: CrewBody in get_tree().get_nodes_in_group("crew"):
		if not b.is_visible_in_tree() or b.adrift > 0.1: continue
		if b.global_position.distance_to(L.player.global_position) > 40.0: continue
		var id := b.who + (" (suit)" if b.who == "human" else "") + "/" + b.anim.current_animation
		for m: MeshInstance3D in b.find_children("suit*", "MeshInstance3D", true, false):
			var v := _skin(b, m)
			var x := Transform3D()
			var sk := b.skel
			for q in ["l", "r"]:
				var f: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("foot_" + q)).origin
				var worst := -9.0
				var on := "-"
				for i in range(0, v.size(), 1):
					var p := x * v[i]
					if Vector2(p.x - f.x, p.z - f.z).length() > 0.32 or p.y > f.y + 0.02 or p.y < f.y - 0.5: continue
					var r := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.45, p - Vector3.UP * 0.8, 1 << 19)
					r.hit_back_faces = true
					var h := sp.intersect_ray(r)
					if h:
						var d: float = h.position.y - p.y
						if d > worst:
							worst = d
							on = h.collider.get_meta("n")
				if worst < -8.0: continue
				if not W.has(id): W[id] = [-9.0, 0.0, "", "", 0.0, 0.0, 0, 0]
				var w: Array = W[id]
				if worst > w[0]:
					w[0] = worst; w[1] = t; w[2] = q + " " + str(b.global_position.snappedf(0.01)); w[3] = on
				w[4] += maxf(0, worst); w[5] += -worst; w[6] += 1
				if worst > 0.025: w[7] += 1

var S := {}
## the low part of the suit, skinned by hand (nothing's drawn here, so nobody else will do it)
func _skin(b: CrewBody, m: MeshInstance3D) -> PackedVector3Array:
	var sk := b.skel
	if not S.has(b):
		var a := m.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bo = a[Mesh.ARRAY_BONES]
		var we = a[Mesh.ARRAY_WEIGHTS]
		var n: int = bo.size() / v.size()
		var keep := []
		var seen := {}
		for i in v.size():
			if v[i].y < 0.16:
				var key := v[i].snappedf(0.012)
				if seen.has(key): continue
				seen[key] = 1
				var l := []
				for j in n:
					if we[i * n + j] > 0.01: l.append([bo[i * n + j], we[i * n + j]])
				keep.append([v[i], l])
		var binds := []
		for i in m.skin.get_bind_count():
			var bi := m.skin.get_bind_bone(i)
			if m.skin.get_bind_name(i) != &"": bi = sk.find_bone(m.skin.get_bind_name(i))
			binds.append([bi, m.skin.get_bind_pose(i)])
		S[b] = [keep, binds]
	var pose := []
	for q in S[b][1]: pose.append(sk.global_transform * sk.get_bone_global_pose(q[0]) * (q[1] as Transform3D))
	var o := PackedVector3Array()
	for k in S[b][0]:
		var p := Vector3.ZERO
		for l in k[1]: p += (pose[l[0]] * (k[0] as Vector3)) * l[1]
		o.append(p)
	return o
