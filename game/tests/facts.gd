extends Node3D
func _ready() -> void:
	var o := ""
	for f in DirAccess.get_files_at("res://props"):
		if f.ends_with(".glb") or f.ends_with(".glb.import"):
			var n := f.trim_suffix(".import").trim_suffix(".glb")
			if o.contains(" %s:" % n):
				continue
			var s := Props.scene(n).instantiate() as Node3D
			var b := AABB()
			var first := true
			for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
				var t := m.transform
				var p := m.get_parent()
				while p != s and p is Node3D:
					t = (p as Node3D).transform * t
					p = p.get_parent()
				var a := t * m.mesh.get_aabb()
				b = a if first else b.merge(a)
				first = false
			o += " %s: y %.2f..%.2f size %.2fx%.2f" % [n, b.position.y, b.end.y, b.size.x, b.size.z]
	print(o)
	get_tree().quit()
