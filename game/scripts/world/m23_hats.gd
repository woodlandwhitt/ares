class_name M23Hats
extends RefCounted
## Off the Dial: what Meridian wears on its head in June 1923, sized to go on over a space helmet. A fedora, a bowler, a
## cloche, a boater, and the newsboy's cap Nibs won't give back.

const KINDS := ["fedora", "bowler", "cloche", "boater", "cap"]
const FELT := [Color(0.16, 0.13, 0.1), Color(0.24, 0.2, 0.15), Color(0.09, 0.09, 0.1), Color(0.33, 0.27, 0.2), Color(0.18, 0.2, 0.24)]
static var _mats := {}

static func _mat(c: Color, rough := 0.92) -> StandardMaterial3D:
	var k := c.to_html()
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		_mats[k] = m
	return _mats[k]

static func _part(n: Node3D, mesh: Mesh, c: Color, at: Vector3, sc := Vector3.ONE, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	n.add_child(mi)
	mi.position = at
	mi.scale = sc
	mi.rotation = rot

static func _cyl(top: float, bottom: float, h: float, seg := 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

## A hat, its brim at y = 0, its front toward -Z, for a head `size` across.
static func make(kind: String, seed := 0, size := 0.42) -> Node3D:
	var n := Node3D.new()
	n.name = "Hat"
	var felt: Color = FELT[seed % FELT.size()]
	var band: Color = [Color(0.05, 0.04, 0.03), Color(0.35, 0.1, 0.08), Color(0.08, 0.1, 0.18)][seed % 3]
	var r := size * 0.5
	match kind:
		"fedora":
			_part(n, _cyl(r * 1.85, r * 1.85, 0.012), felt, Vector3(0, 0, 0), Vector3(1, 1, 1.08))
			_part(n, _cyl(r * 0.82, r * 1.0, r * 0.95), felt, Vector3(0, r * 0.47, 0), Vector3(1, 1, 1.12))
			_part(n, _cyl(r * 1.02, r * 1.02, r * 0.2), band, Vector3(0, r * 0.12, 0), Vector3(1, 1, 1.12))
			_part(n, _cyl(r * 0.5, r * 0.5, 0.03), felt.darkened(0.25), Vector3(0, r * 0.95, 0), Vector3(0.6, 1, 1.5))
		"bowler":
			var s := SphereMesh.new()
			s.radius = r * 1.0
			s.height = r * 1.0
			s.is_hemisphere = true
			s.radial_segments = 20
			s.rings = 6
			_part(n, s, felt, Vector3(0, 0.0, 0), Vector3(1, 1.5, 1.1))
			_part(n, _cyl(r * 1.45, r * 1.5, 0.02), felt, Vector3(0, 0, 0), Vector3(1, 1, 1.15), Vector3(0.0, 0, 0))
			_part(n, _cyl(r * 1.01, r * 1.01, r * 0.16), band, Vector3(0, r * 0.1, 0), Vector3(1, 1, 1.1))
		"cloche":
			var s := SphereMesh.new()
			s.radius = r * 1.12
			s.height = r * 1.3
			s.is_hemisphere = true
			s.radial_segments = 20
			s.rings = 6
			var c: Color = [Color(0.45, 0.16, 0.14), Color(0.2, 0.28, 0.3), Color(0.5, 0.42, 0.3), Color(0.26, 0.18, 0.28)][seed % 4]
			_part(n, s, c, Vector3(0, -r * 0.25, 0), Vector3(1, 1.15, 1.05))
			_part(n, _cyl(r * 1.13, r * 1.42, r * 0.28), c, Vector3(0, -r * 0.32, 0))
			_part(n, _cyl(r * 1.14, r * 1.14, r * 0.14), c.darkened(0.4), Vector3(0, r * 0.02, 0))
			var flower := SphereMesh.new()
			flower.radius = r * 0.16
			flower.height = r * 0.3
			_part(n, flower, Color(0.85, 0.8, 0.7), Vector3(r * 0.9, r * 0.1, -r * 0.5))
		"boater":
			var straw := Color(0.78, 0.66, 0.42)
			_part(n, _cyl(r * 1.7, r * 1.7, 0.016), straw, Vector3.ZERO)
			_part(n, _cyl(r * 0.95, r * 0.95, r * 0.6), straw, Vector3(0, r * 0.3, 0))
			_part(n, _cyl(r * 0.96, r * 0.96, r * 0.22), band, Vector3(0, r * 0.14, 0))
		"police":                          # Zebra's. It came with the box
			var navy := Color(0.05, 0.07, 0.13)
			_part(n, _cyl(r * 1.0, r * 0.98, r * 0.42), navy, Vector3(0, r * 0.12, 0), Vector3(1, 1, 1.1))
			_part(n, _cyl(r * 1.42, r * 1.02, r * 0.3), navy, Vector3(0, r * 0.46, 0), Vector3(1, 1, 1.1), Vector3(-0.07, 0, 0))
			_part(n, _cyl(r * 1.36, r * 1.42, r * 0.08), navy, Vector3(0, r * 0.64, 0), Vector3(1, 1, 1.1), Vector3(-0.07, 0, 0))
			_part(n, _cyl(r * 1.02, r * 1.02, r * 0.16), Color(0.02, 0.02, 0.025), Vector3(0, r * 0.06, 0), Vector3(1, 1, 1.1))
			_part(n, _cyl(r * 0.78, r * 0.86, r * 0.05), Color(0.02, 0.02, 0.025), Vector3(0, r * 0.0, -r * 0.92), Vector3(1.05, 1, 0.72), Vector3(-0.3, 0, 0))
			_part(n, _cyl(r * 0.24, r * 0.24, r * 0.05, 6), Color(0.85, 0.66, 0.28), Vector3(0, r * 0.44, -r * 1.3), Vector3.ONE, Vector3(PI * 0.5 - 0.3, 0, 0))
		"cap":
			var s := SphereMesh.new()
			s.radius = r * 1.15
			s.height = r * 0.9
			s.is_hemisphere = true
			s.radial_segments = 16
			s.rings = 5
			var tweed := Color(0.32, 0.28, 0.22)
			_part(n, s, tweed, Vector3(0, -r * 0.05, r * 0.08), Vector3(1.05, 1.0, 1.18))
			_part(n, _cyl(r * 0.6, r * 0.6, 0.02), tweed.darkened(0.2), Vector3(0, -r * 0.02, -r * 1.05), Vector3(1.2, 1, 0.7))
			var button := SphereMesh.new()
			button.radius = r * 0.08
			button.height = r * 0.1
			_part(n, button, tweed.darkened(0.3), Vector3(0, r * 0.42, r * 0.08))
	return n

## Ashfall's own hats (M23People.hat), on somebody's helmet: the same ones the townspeople wear, a size or two up.
static func top(b: CrewBody, kind: String, dial: M23Dial = null, tilt := 0.1) -> Node3D:
	var sk := b.skel
	var i := sk.find_bone("Head")
	var hat := M23People.hat(kind, M23Kit.ALL, null, 0.15)
	if i < 0:
		return hat
	# the glass is a ball round the head's own bone, and the shell's a finger thicker
	var info: Array = CrewBody.INFO.get(b.who, [0.2, 1.0])
	var r := float(info[0]) * float(info[1]) * (1.12 if b.who == "human" else 1.05)
	var rest := sk.get_bone_global_rest(i)
	hat.scale = Vector3.ONE * r * (9.0 if kind == "cloche" else 8.7)
	var want := Transform3D(Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, -0.06), rest.origin + Vector3(0, r * (0.2 if kind == "cloche" else 0.5), 0.0))
	b.give(hat, "Head", rest.affine_inverse() * want * Transform3D(Basis.from_scale(hat.scale), Vector3.ZERO))
	return hat

## Put one on somebody, down over the top of their helmet, a little to one side. The helmet's a ball, INFO's radius round the head.
static func wear(b: CrewBody, kind: String, seed := 0, tilt := 0.12) -> Node3D:
	var sk := b.skel
	var i := sk.find_bone("Head")
	var info: Array = CrewBody.INFO.get(b.who, [0.2, 1.0])
	var r := float(info[0]) * float(info[1]) * 1.05
	var hat := make(kind, seed, r * (1.5 if kind == "police" else 1.72))
	if i < 0:
		return hat
	var rest := sk.get_bone_global_rest(i)
	var want := Transform3D(Basis(Vector3.BACK, tilt * (1.0 if seed % 2 else -1.0)), rest.origin + Vector3(0, r * (0.66 if kind == "police" else 0.56), 0.0))
	b.give(hat, "Head", rest.affine_inverse() * want)
	return hat
