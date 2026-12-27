extends Node
## Writes out every triangle near the player, so tools/floats can say what isn't touching anything.
## args: OUT.bin scene checkpoint seconds [radius] ["frame:expression", ...]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = false
	Game.measuring = true
	Game.set_meta("scan_placements",true)
	Game.set_meta("safe", true)
	Game.checkpoint = int(a[2])
	Game.progress.done = JSON.parse_string(OS.get_environment("DONE")) if OS.has_environment("DONE") else {"words": 1}
	var l: Node = load("res://scenes/%s.tscn" % a[1]).instantiate()
	add_child(l)
	var far := float(a[4]) if a.size() > 4 else 45.0
	for i in int(float(a[3]) * 60.0):
		await get_tree().process_frame
		for w: String in a.slice(5):
			if w.begins_with("%d:" % i):
				var e := Expression.new()
				e.parse(w.split(":", true, 1)[1], ["l", "C", "S"])
				e.execute([l, Controls, self])
				if e.has_execute_failed(): print("bad: ", w, " ", e.get_error_text())
	var f := FileAccess.open(a[0], FileAccess.WRITE)
	f.store_32(0)
	var n := 0
	var me: Vector3 = l.player.global_position
	for m: Node in l.find_children("*", "", true, false):
		if m is MeshInstance3D and m.is_visible_in_tree() and m.mesh:
			if l.player.is_ancestor_of(m):
				continue
			n += _out(f, m, m.mesh, m.global_transform, me, far)
		elif m is MultiMeshInstance3D and m.is_visible_in_tree() and m.multimesh and m.multimesh.mesh:
			var placements: Array = m.get_meta("placements", [])
			for i in (m.multimesh.instance_count if m.multimesh.visible_instance_count < 0 else m.multimesh.visible_instance_count):
				var local: Transform3D = placements[i] if i < placements.size() else m.multimesh.get_instance_transform(i)
				var t: Transform3D = m.global_transform * local
				if t.basis.get_scale().length() > 0.001 and t.origin.distance_to(me) < far:
					n += _out(f, m, m.multimesh.mesh, t, me, far)
	f.seek(0)
	f.store_32(n)
	f.close()
	get_tree().quit()

func _path(m: Node) -> String:
	var o := ""
	var p := m
	for i in 3:
		if p == null or p is Level:
			break
		var nm := String(p.name)
		if nm.begins_with("@"):
			nm = p.get_class().left(6)
		o = nm + ("/" + o if o != "" else "")
		p = p.get_parent()
	return o

func _out(f: FileAccess, m: GeometryInstance3D, mesh: Mesh, t: Transform3D, me: Vector3, far: float) -> int:
	var mat: Material = m.material_override
	if mat == null and mesh.get_surface_count() > 0:
		mat = mesh.surface_get_material(0)
	if mat is StandardMaterial3D and ((mat as StandardMaterial3D).billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or ((mat as StandardMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and (mat as StandardMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)):
		return 0
	var box := t * mesh.get_aabb()
	if box.size.length() > 900.0 or (box.get_support(me - box.get_center()).distance_to(me) > far and not box.has_point(me) and box.get_center().distance_to(me) - box.size.length() * 0.5 > far):
		return 0
	var sh := ((mat as ShaderMaterial).shader.resource_path.get_file() if mat is ShaderMaterial and (mat as ShaderMaterial).shader else "")
	if sh in ["sky_mars.gdshader", "sky_space.gdshader", "planet.gdshader", "helmet_glass.gdshader", "stormwall.gdshader", "print.gdshader", "echo.gdshader"]:
		return 0
	var mi := m as MeshInstance3D
	if mi and mi.skin and mi.get_node_or_null(mi.skeleton) is Skeleton3D:
		var b := mi.bake_mesh_from_current_skeleton_pose()
		if b:
			mesh = b
			t = mi.global_transform
	var v := mesh.get_faces()
	if v.is_empty():
		return 0
	var ground := box.size.x > 25.0 or box.size.z > 25.0 or sh == "ground.gdshader" or m.has_meta("ground")
	var o := PackedVector3Array()
	if ground:
		for i in range(0, v.size(), 3):
			var p := t * v[i]
			if p.distance_to(me) < far + 25.0:
				o.append_array([p, t * v[i + 1], t * v[i + 2]])
	else:
		o = t * v
	if o.is_empty():
		return 0
	var nm := _path(m).to_utf8_buffer()
	f.store_32(nm.size())
	f.store_buffer(nm)
	f.store_32(1 if ground else 0)
	f.store_32(o.size())
	f.store_buffer(o.to_byte_array())
	return 1
