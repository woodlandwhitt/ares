extends SceneTree
# Bakes Ashfall: Meridian's 1923 people, hats and trees into plain meshes for the ARES crossover.
const OUT := "res://out/"
const PEOPLE := [
	["man", {"hat": "fedora"}, 5, "Idle", 0.6, 1.0], ["woman", {"fem": true, "hat": "cloche"}, 9, "Idle_Talking", 1.1, 1.0],
	["man", {"hat": "boater", "cut": "suit", "coat": Color(0.62, 0.56, 0.42)}, 31, "Idle", 1.6, 1.0], ["woman", {"fem": true, "hat": "cloche", "cut": "frock"}, 22, "Idle_FoldArms", 0.8, 1.0],
	["man", {"hat": "bowler", "cut": "suit"}, 47, "Walk", 0.42, 1.0], ["woman", {"fem": true, "hat": "cloche", "cut": "frock2"}, 63, "Walk", 1.05, 1.0],
	["man", {"hat": "cap", "coat": Color(0.09, 0.12, 0.2), "cut": "uniform"}, 71, "Idle", 0.2, 1.0], ["kid", {"hat": "flatcap", "cut": "vest"}, 88, "Idle_No", 0.7, 0.70],
	["operator", {"fem": true, "hat": "", "cut": "frock"}, 104, "Sitting_Idle", 0.5, 1.0], ["sitter", {"hat": "fedora", "cut": "vest"}, 120, "Sitting_Talking", 1.2, 1.0]]
var DL: GDScript
var HD: GDScript

func _initialize() -> void:
	await process_frame
	DL = load("res://scripts/dream_life.gd")
	HD = load("res://scripts/head_hd.gd")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "town" in only: await town()
	if only.is_empty() or "warden" in only: await warden()
	if only.is_empty() or "addie" in only: await addie()
	if only.is_empty() or "hats" in only: await hats()
	if only.is_empty() or "trees" in only: trees()
	quit()

func lod(m: ArrayMesh, keep_shapes := false, surfaces := 9) -> ArrayMesh:
	var im := ImporterMesh.new()
	if keep_shapes:
		for b in m.get_blend_shape_count():
			im.add_blend_shape(m.get_blend_shape_name(b))
		im.set_blend_shape_mode(m.blend_shape_mode)
	for i in mini(surfaces, m.get_surface_count()):
		var a := m.surface_get_arrays(i)
		if a[Mesh.ARRAY_INDEX] == null or a[Mesh.ARRAY_INDEX].is_empty():
			var st := SurfaceTool.new()
			st.create_from(m, i)
			st.index()
			a = st.commit_to_arrays()
		var sh: Array[Array] = []
		if keep_shapes:
			sh = m.surface_get_blend_shape_arrays(i)
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, sh, {}, null, "s", 0)
	im.generate_lods(60.0, 25.0, [])
	var out := im.get_mesh()
	var n := []
	for i in im.get_surface_count():
		n.append(im.get_surface_lod_count(i))
	print("   lods ", n)
	return out

func mats(mi: MeshInstance3D) -> Array:
	var out := []
	for i in mi.mesh.get_surface_count():
		var m: Material = mi.get_active_material(i)
		var d := {}
		if m is ShaderMaterial:
			for u in (m as ShaderMaterial).shader.get_shader_uniform_list():
				var v: Variant = m.get_shader_parameter(u.name)
				if v != null and not v is Texture:
					d[u.name] = v
				elif v is Texture:
					d["_" + u.name] = (v as Texture).resource_path
			d["_shader"] = (m as ShaderMaterial).shader.resource_path.get_file()
		elif m:
			d["_class"] = m.get_class()
		out.append(d)
	return out

func kind(n: String) -> String:
	if n == "HeadHD": return "Head"
	if n.begins_with("Hair"): return "Hair"
	if n.begins_with("_Mesh") or n.begins_with("@Mesh"): return "Clothes"
	return n

# a skinned mesh, held in the pose its skeleton's in now
func posed(mi: MeshInstance3D, sk: Skeleton3D) -> ArrayMesh:
	var out := ArrayMesh.new()
	var B: Array[Transform3D] = []
	for i in mi.skin.get_bind_count():
		var b := mi.skin.get_bind_bone(i)
		if b < 0:
			b = sk.find_bone(mi.skin.get_bind_name(i))
		B.append(sk.get_bone_global_pose(b) * mi.skin.get_bind_pose(i))
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var T: Variant = a[Mesh.ARRAY_TANGENT]
		var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var shapes := mi.mesh.surface_get_blend_shape_arrays(s)
		var k := bo.size() / V.size()
		for b in shapes.size():
			var w := mi.get_blend_shape_value(b)
			if absf(w) > 0.001:
				var SV: PackedVector3Array = shapes[b][Mesh.ARRAY_VERTEX]
				var base: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				for i in V.size():
					V[i] += (SV[i] - base[i]) * w if mi.mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED else SV[i] * w
		for i in V.size():
			var p := Vector3.ZERO
			var n := Vector3.ZERO
			var t := Vector3.ZERO
			for j in k:
				var w := we[i * k + j]
				if w > 0.0:
					var x := B[bo[i * k + j]]
					p += x * V[i] * w
					n += x.basis * N[i] * w
					if T:
						t += x.basis * Vector3(T[i * 4], T[i * 4 + 1], T[i * 4 + 2]) * w
			V[i] = p
			N[i] = n.normalized()
			if T:
				t = t.normalized()
				T[i * 4] = t.x
				T[i * 4 + 1] = t.y
				T[i * 4 + 2] = t.z
		a[Mesh.ARRAY_VERTEX] = V
		a[Mesh.ARRAY_NORMAL] = N
		a[Mesh.ARRAY_TANGENT] = T
		a[Mesh.ARRAY_BONES] = null
		a[Mesh.ARRAY_WEIGHTS] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out

func save(n: Node, nm: String) -> void:
	for c in n.find_children("*", "", true, false):
		c.owner = n
	var p := PackedScene.new()
	p.pack(n)
	ResourceSaver.save(p, OUT + nm + ".scn", ResourceSaver.FLAG_COMPRESS)
	print(nm, " ", FileAccess.get_file_as_bytes(OUT + nm + ".scn").size() / 1024, " KB")

func town() -> void:
	for i in PEOPLE.size():
		var q: Array = PEOPLE[i]
		var m: Node3D = DL.townsfolk(q[1], q[2])
		root.add_child(m)
		await process_frame
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		ap.play(q[3])
		ap.seek(q[4], true)
		ap.advance(0.0)
		var sk := m.find_child("Skeleton3D", true, false) as Skeleton3D
		sk.force_update_all_bone_transforms()
		var out := Node3D.new()
		out.name = "Town%d" % i
		var body := Node3D.new()
		body.name = "Body"
		body.scale = m.scale * float(q[5])
		out.add_child(body)
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree():
				continue
			var nm := kind(String(mi.name))
			if nm == "Hat" and String(q[1].hat) == "":
				continue
			var o := MeshInstance3D.new()
			o.name = nm
			if mi.skin:
				o.mesh = lod(posed(mi, sk), false, 1 if nm == "Head" else 9)
			else:
				o.mesh = lod(mi.mesh)
				var at := mi.get_parent() as BoneAttachment3D
				var t := mi.transform
				if at:
					t = sk.get_bone_global_pose(sk.find_bone(at.bone_name)) * mi.transform
				o.transform = t
			o.set_meta("mat", mats(mi))
			body.add_child(o)
		save(out, "town_%d" % i)
		m.queue_free()

func moving(m: Node3D, nm: String, anims: Array, shapes := false, skip: Array = []) -> void:
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk := m.find_child("Skeleton3D", true, false) as Skeleton3D
	var out := Node3D.new()
	out.name = nm.capitalize()
	var arm := Node3D.new()
	arm.name = "Armature"
	arm.scale = m.scale
	out.add_child(arm)
	var s2 := Skeleton3D.new()
	s2.name = "Skeleton3D"
	arm.add_child(s2)
	for i in sk.get_bone_count():
		s2.add_bone(sk.get_bone_name(i))
	for i in sk.get_bone_count():
		s2.set_bone_parent(i, sk.get_bone_parent(i))
		s2.set_bone_rest(i, sk.get_bone_rest(i))
		s2.set_bone_pose_position(i, sk.get_bone_pose_position(i))
		s2.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i))
		s2.set_bone_pose_scale(i, sk.get_bone_pose_scale(i))
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi in skip:
			continue
		var o := MeshInstance3D.new()
		o.name = kind(String(mi.name))
		o.mesh = lod(mi.mesh, shapes and mi.mesh.get_blend_shape_count() > 0, 1 if o.name == &"Head" else 9)
		o.set_meta("mat", mats(mi))
		if mi.skin:
			o.skin = mi.skin.duplicate()
			s2.add_child(o)
			o.skeleton = NodePath("..")
		else:
			var at := mi.get_parent() as BoneAttachment3D
			if at == null:
				continue
			var a2 := BoneAttachment3D.new()
			a2.name = "On" + o.name
			s2.add_child(a2)
			a2.bone_name = at.bone_name
			a2.add_child(o)
			o.transform = mi.transform
	var ap2 := AnimationPlayer.new()
	ap2.name = "AnimationPlayer"
	out.add_child(ap2)
	var lib := AnimationLibrary.new()
	for n: String in anims:
		var a := ap.get_animation(n).duplicate(true) as Animation
		a.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(n, a)
	ap2.add_animation_library("", lib)
	save(out, nm)

func warden() -> void:
	var m: Node3D = DL.townsfolk({"hat": "fedora", "cut": "suit", "body": "#4a4a50", "skin": "#8a8a8a", "coat": Color(0.2, 0.2, 0.215)}, 1923)
	root.add_child(m)
	await process_frame
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if kind(String(mi.name)) == "Hair" or String(mi.name) in ["Eyes", "Eyebrows"]:
			mi.visible = false
	var old := m.find_child("Clothes", true, false)
	load("res://scripts/dream_dress.gd").put(m, "suit", {"coat": Color(0.2, 0.2, 0.215), "legs": Color(0.185, 0.185, 0.2), "shirt": Color(0.62, 0.62, 0.62), "tie": Color(0.05, 0.05, 0.055), "weave": 0, "shoe": Color(0.03, 0.03, 0.03), "brass": 0.0}, Color(0.75, 0.95, 1.15))
	HD.faceless(m.find_child("HeadHD", true, false) as MeshInstance3D)
	var hat := m.find_child("Hat", true, false) as MeshInstance3D
	if hat:
		(hat.get_active_material(0) as ShaderMaterial).set_shader_parameter("col", Color(0.17, 0.17, 0.185))
		(hat.get_active_material(0) as ShaderMaterial).set_shader_parameter("trim", Color(0.03, 0.03, 0.035))
	moving(m, "warden", ["Idle", "Walk_Formal", "Interact", "Zombie_Scratch"], false, [old])
	m.queue_free()

func addie() -> void:
	var m: Node3D = DL.townsfolk({"fem": true, "hat": "", "body": "#e8c858", "skin": "#e0b8a0", "cut": "frock", "coat": Color(0.86, 0.68, 0.22), "hair": "#6a4426"}, hash("addie"))
	root.add_child(m)
	await process_frame
	m.scale = Vector3.ONE * 0.76
	moving(m, "addie", ["Idle", "Idle_Talking", "Sitting_Idle", "Sitting_Talking", "Idle_No", "Yes"], true, m.find_children("Hat", "MeshInstance3D", true, false))
	m.queue_free()

func hats() -> void:
	var out := Node3D.new()
	out.name = "Hats"
	for h in ["fedora", "bowler", "boater", "cloche", "flatcap", "cap"]:
		var m: Node3D = DL.townsfolk({"hat": h, "fem": h == "cloche"}, hash(h))
		root.add_child(m)
		await process_frame
		var hat := m.find_child("Hat", true, false) as MeshInstance3D
		if hat == null:
			print("no ", h)
			continue
		var o := MeshInstance3D.new()
		o.name = h
		o.mesh = lod(hat.mesh)
		print(h, " ", hat.mesh.get_aabb(), " ", hat.transform)
		o.set_meta("mat", mats(hat))
		out.add_child(o)
		m.queue_free()
	save(out, "hats")

func trees() -> void:
	var out := Node3D.new()
	out.name = "Trees"
	for i in [1, 2, 3, 4]:
		var o := MeshInstance3D.new()
		o.name = "tree%d" % i
		o.mesh = DL.tree_mesh(i, 1)
		var far := MeshInstance3D.new()
		far.name = "far%d" % i
		far.mesh = DL.tree_mesh(i, 2)
		out.add_child(o)
		out.add_child(far)
		print("tree ", i, " ", o.mesh.get_faces().size() / 3, " far ", far.mesh.get_faces().size() / 3, " ", o.mesh.get_aabb())
	save(out, "trees")
