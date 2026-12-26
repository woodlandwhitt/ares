class_name Loose
extends RigidBody3D
## Something light enough to be kicked. In a third of a gravity it goes further than you meant, and takes its time coming down.

const WEIGHT := {"drum": 14.0, "bin": 7.0, "toolbox": 9.0, "medkit": 4.0, "jug": 2.5, "cans": 1.2, "pot": 2.0, "thermos": 1.2, "ukulele": 1.5, "duck": 1.0, "kettle": 2.0, "stool": 6.0, "boombox": 5.0, "tank": 18.0, "suitcase": 8.0, "baseball": 0.6, "alarm": 1.0, "pillow": 1.0, "rock": 5.0, "searchlight": 1.5}
const SOUND := {"drum": ["clunk", 0.62], "bin": ["knock", 0.8], "toolbox": ["clunk", 1.0], "medkit": ["knock", 1.2], "jug": ["knock", 1.1], "cans": ["clunk", 1.9], "pot": ["clunk", 1.5], "thermos": ["clunk", 1.7], "ukulele": ["knock", 1.5], "pillow": ["cloth_0", 0.9], "rock": ["step_dust_1", 0.7]}

static var _shapes := {}
var kind := ""
var _quiet := 0.4
var _node: Node3D

## `t` is where the prop itself would go; `mesh` stands in for a prop that isn't one of the scanned ones.
static func make(on: Node, n: String, t: Transform3D, mesh: Mesh = null, mat: Material = null) -> Loose:
	var b := Loose.new()
	b.kind = n
	var k := t.basis.get_scale().x
	if mesh:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = mat
		b.add_child(m)
		b._node = m
	else:
		b._node = Props.put(b, n, Vector3.ZERO)
	b._node.scale = Vector3.ONE * k
	b.mass = float(WEIGHT.get(n, 3.0)) * clampf(k * k * k, 0.3, 3.0)
	b.collision_layer = 8
	b.collision_mask = 1 | 4 | 8
	b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	b.linear_damp = 0.05
	b.angular_damp = 0.5
	var pm := PhysicsMaterial.new()
	pm.friction = 0.85
	pm.bounce = 0.22 if n != "pillow" else 0.0
	b.physics_material_override = pm
	b.contact_monitor = true
	b.max_contacts_reported = 2
	for i: MeshInstance3D in ([b._node] if mesh else b._node.find_children("*", "MeshInstance3D", true, false)):
		var key := [i.mesh, snappedf(k, 0.01)]
		if not _shapes.has(key):
			var s := i.mesh.create_convex_shape(true, true)
			var x := Transform3D.IDENTITY
			var p: Node = i
			while p != b and p is Node3D:
				x = (p as Node3D).transform * x
				p = p.get_parent()
			var pts := s.points
			for q in pts.size():
				pts[q] = x * pts[q]
			s.points = pts
			_shapes[key] = s
		var c := CollisionShape3D.new()
		c.shape = _shapes[key]
		b.add_child(c)
	on.add_child(b)
	b.transform = Transform3D(t.basis.orthonormalized(), t.origin)
	b.sleeping = true
	b.body_entered.connect(b._bump)
	return b

func _bump(_other: Node) -> void:
	var v := linear_velocity.length()
	if _quiet > 0.0 or v < 0.25:
		return
	_quiet = 0.16
	var s: Array = SOUND.get(kind, ["clunk", 1.3])
	Sfx.wordless = true
	Sfx.at(s[0], global_position, clampf(-26.0 + v * 7.0, -26.0, -7.0), float(s[1]) * randf_range(0.93, 1.07))
	Sfx.wordless = false
	if v > 0.7:
		get_tree().call_group("level", "puffed", global_position, clampf(v * 0.4, 0.2, 1.0))

## A boot has just met it.
func kicked(by: float) -> void:
	_quiet = 0.14
	var s: Array = SOUND.get(kind, ["clunk", 1.3])
	Sfx.wordless = true
	Sfx.at(s[0], global_position, clampf(-17.0 + by * 4.0, -17.0, -5.0), float(s[1]) * randf_range(0.86, 0.96))
	Sfx.wordless = false
	if by > 1.4:
		get_tree().call_group("level", "puffed", global_position, clampf(by * 0.35, 0.3, 1.0))

func _physics_process(dt: float) -> void:
	_quiet -= dt
	if global_position.y < -200.0:
		queue_free()
