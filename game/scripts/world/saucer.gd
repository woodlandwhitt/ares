extends "res://scripts/world/saucer_parts.gd"
## Shared by the wreck, launch, chase camera and rendezvous.
var gear := Node3D.new()
var flame: Array[MeshInstance3D] = []

func _ready() -> void:
	materials()
	var profile := [Vector2(.08,4.39),Vector2(2.15,4.39),Vector2(4.87,3.88),Vector2(6.8,2.46),
		Vector2(7.12,2.25),Vector2(8.94,2.04),Vector2(11.5,1.41),Vector2(13.73,.75),
		Vector2(13.73,.44),Vector2(13.36,.28),Vector2(13.36,-.18),Vector2(13.7,-.28),
		Vector2(13.46,-.57),Vector2(10.83,-1.21),Vector2(6.26,-1.59),Vector2(4.91,-2.01),
		Vector2(3.6,-2.48),Vector2(1.83,-2.48),Vector2(.08,-1.86)]
	var shades := [SLATE,PANEL,INK,FOIL,PORCELAIN,PANEL,SLATE,STEEL,RUBBER,INK,FOIL,STEEL,SLATE,PANEL,INK,FOIL,RUBBER,ICE]
	var body := ArrayMesh.new()
	for row in profile.size()-1:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var slope: Vector2 = profile[row]-profile[row+1]
		for i in 72:
			for corner in [0,1,2,2,1,3]:
				var v: Vector2 = profile[row+corner%2]
				var a: float = TAU*(i+int(corner/2.))/72.
				var dir := Vector3(sin(a),0,cos(a))
				st.set_normal((dir*slope.y-Vector3.UP*slope.x).normalized())
				st.set_uv(Vector2(4*a,corner%2))
				st.add_vertex(dir*v.x+Vector3.UP*v.y)
		st.index()
		st.generate_tangents()
		st.commit(body)
		var surface := coat(shades[row])
		surface.cull_mode = BaseMaterial3D.CULL_DISABLED
		body.surface_set_material(row,surface)
	var rim := MeshInstance3D.new()
	rim.mesh = body
	add_child(rim)
	piece(Vector3(0,4.38,0),Vector3(1.13,.12,1.13),FOIL,1)
	hoop(Vector3(0,2.32,0),7.1,.108,ICE)
	hoop(Vector3(0,.04,0),13.42,.085,ICE,false,72)
	hoop(Vector3(0,-1.72,0),5.97,.21,STEEL)
	for i in 72:
		var a := i*TAU/72
		var dir := Vector3(sin(a),0,cos(a))
		piece(dir*13.49+Vector3.UP*.04,Vector3(.112,.58,.16),RUBBER,0,Vector3(0,a,0))
		piece(dir*12.52+Vector3.UP*1.136,Vector3(.15,.095,2.42),FOIL if i%6==0 else STEEL,0,Vector3(.287,a,0))
		piece(dir*5.9+Vector3.UP*3.205,Vector3(.085 if i%3 else .155,.21,2.57),SLATE,0,Vector3(.62,a,0))
		if i%3==1:
			piece(dir*6.43+Vector3.UP*2.843,Vector3(.92,.147,.15),AMBER,0,Vector3(0,a,0))
		if i%9==0:
			piece(dir*11.02+Vector3.UP*1.54,Vector3(.83,.23,1.34),INK,0,Vector3(.24,a,0))
			for k in 4:
				piece(dir*(10.6+k*.28)+Vector3.UP*(1.78-k*.067),Vector3(.74,.044,.17),STEEL,0,Vector3(.25,a,0))
	for i in 6:
		var a := (i+.5)*TAU/6
		var d := Vector3(sin(a),0,cos(a))
		var p := d*8.41-Vector3.UP*1.5
		piece(p,Vector3(1.72,.62,1.72),INK,1)
		piece(p-Vector3.UP*.31,Vector3(1.48,.15,1.48),BRONZE,1)
		piece(p-Vector3.UP*.4,Vector3(1.16,.11,1.16),ICE,1)
		flame.append(dynamic(self,p-Vector3.UP*.72,Vector3(.9,.9,.9),ICE,2))
	batch(self,2000.)
	add_child(gear)
	for i in 3:
		var a := (i+.5)*TAU/3
		var d := Vector3(sin(a),0,cos(a))
		var p := d*8.97-Vector3.UP*3.35
		piece(p,Vector3(2.45,.3,1.76),INK,1)
		beam(p,d*7.58-Vector3.UP*1.23,.38,STEEL)
		beam(p,d*9.4-Vector3.UP*1.37,.27,RUBBER)
		beam(p,d*8.43-Vector3.UP*2.53,.46,BRONZE)
	batch(gear,400.)
	power(0.)

func power(throttle: float) -> void:
	for f in flame:
		f.visible = throttle>.01
		if f.visible:
			f.scale.y = .3+throttle*2.66
			f.position.y = -1.87-f.scale.y*.39
