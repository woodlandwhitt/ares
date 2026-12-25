class_name Wire
extends RefCounted
## A length of wire through a list of places.

static func lay(on: Node, pts: Array[Vector3], r := 0.007, c := Color("d9622a"), sides := 6) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := Vector3.UP
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if absf(d.dot(u)) > 0.95:
			u = Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.BACK
		u = (u - d * u.dot(d)).normalized()
		var v := d.cross(u)
		for k in sides:
			var a := TAU * k / sides
			var n := u * cos(a) + v * sin(a)
			st.set_normal(n)
			st.add_vertex(pts[i] + n * r)
	for i in pts.size() - 1:
		for k in sides:
			var a := i * sides + k
			var b := i * sides + (k + 1) % sides
			for q: int in [a, b, a + sides, b, b + sides, a + sides]:
				st.add_index(q)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	var i := MeshInstance3D.new()
	i.mesh = st.commit()
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(i)
	return i

## Points between two places, hanging by `sag` in the middle.
static func hang(a: Vector3, b: Vector3, sag: float, n := 10) -> Array[Vector3]:
	var r: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / n
		r.append(a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t))
	return r
