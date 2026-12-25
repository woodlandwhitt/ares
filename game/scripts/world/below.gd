class_name Below
extends Node3D
## The same place, as you see it from the ship's windows: the ground, the cliff, the hole in it, and who's standing about. Made so it can fall away.

var dawn: Dawn
var env: Environment
var suits: Array[HostBody] = []

## Put it so that the floor of the cabin is where the ship's floor is, looking the way the door looks.
func setup() -> void:
	var d: Dictionary = Game.read_json("res://data/rim.json")
	var door := Vector3(d.door[0], d.door[1], d.door[2])
	var world := Node3D.new()
	add_child(world)
	dawn = Dawn.new()
	world.add_child(dawn)
	dawn.setup(door, 21.0, 4.2)
	var gy := dawn.ground(door.x, 84.0)
	var rim: Array[Vector3] = []
	for a: Array in d.rim:
		rim.append(Vector3(a[0], a[1], a[2]))
	world.add_child(Outside.cliff(rim, Vector3(door.x, gy, 84.0), Outside.land_paint(dawn)))
	world.add_child(Outside.old_ship(Vector3(door.x, gy, 83.6)))
	# the dark in the hole
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := Vector3(door.x, gy + 2.6, 82.0)
	for i in rim.size():
		for v: Vector3 in [mid, rim[i], rim[(i + 1) % rim.size()]]:
			st.add_vertex(v)
	var hole := MeshInstance3D.new()
	hole.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.030, 0.016, 0.012)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	hole.material_override = m
	world.add_child(hole)
	var s := dawn.ship
	for a: Array in [[0.2, -3.5, 0.0], [-1.5, -5.2, 0.5], [1.9, -6.4, -0.3], [-0.6, -9.5, 0.1], [3.2, -12.0, -0.2]]:
		var b := HostBody.new()
		world.add_child(b)
		var p := s.transform * Vector3(a[0], 0, a[1])
		p.y = dawn.ground(p.x, p.z)
		b.position = p
		b.rotation.y = s.rotation.y + PI + float(a[2])
		suits.append(b)
	var at := s.transform * Transform3D(Basis(), Vector3(0, 2.92, 0))
	world.transform = at.affine_inverse()
	s.visible = false

func _process(_dt: float) -> void:
	pass
