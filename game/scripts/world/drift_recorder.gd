extends "res://scripts/world/saucer_parts.gd"
## A scorched Providence memory can, far enough from the route that
## a pilot has to leave the rings to find one.
var lamp: MeshInstance3D
var system := -1
var serial := 0
var anchor := Vector3.ZERO
var drift := Vector3.ZERO
var previous := Vector3.ZERO
var code := ""
var label: Label3D
var _t := 0.

func build(bucket: int, i: int, at: Vector3, id: String) -> void:
	materials()
	system = bucket
	serial = i
	anchor = at
	code = id
	_t = i*1.868
	piece(Vector3.ZERO,Vector3(3.21,4.71,3.21),INK,1)
	for s in [-1.,1.]:
		piece(Vector3(0,2.29*s,0),Vector3(3.44,.51,3.44),FOIL,1)
		piece(Vector3(0,2.58*s,0),Vector3(3.13,.078,3.13),PANEL,1)
		hoop(Vector3(0,1.81*s,0),1.63,.107,AMBER)
		beam(Vector3(0,2.59*s,0),Vector3(0,4.01*s,0),.19,STEEL)
		piece(Vector3(0,4.03*s,0),Vector3(.5,.5,.5),ICE,2)
		for j in 3:
			var v := Vector3(2.9*s,j*.973-.961,0)
			piece(v,Vector3(3.86,.98,.17),STEEL)
			for z in [-1.,1.]:
				piece(v+Vector3(0,0,.095*z),Vector3(3.62,.86,.048),Color("193065"))
			for k in 11:
				piece(v+Vector3(.31*k-1.55,0,0),Vector3(.025,.92,.25),SLATE)
	piece(Vector3(0,0,1.58),Vector3(2.19,2.49,.34),BRONZE)
	piece(Vector3(0,.38,1.78),Vector3(1.91,.56,.094),INK)
	label = stencil(Vector3(0,.38,1.84),"PRV   /   %02d"%(i+1),1.7,.33,0,AMBER)
	label.visibility_range_end = 120.
	lamp = dynamic(self,Vector3(0,-.32,1.81),Vector3(1.62,.166,.16),ICE)
	batch(self,6000.)
	for g: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false): g.layers = 2
	position = _place()

func _place() -> Vector3:
	return anchor+Vector3(sin(_t*.27)*14.,cos(_t*.14)*16.,sin(_t*.19)*19.)

func move(dt: float) -> void:
	_t += dt
	previous = position
	position = _place()
	drift = (position-previous)/maxf(dt,.001)
	rotation = Vector3(sin(_t*.58)*.13,_t*.27,cos(_t*.41)*.32)
	lamp.visible = fposmod(_t,1.53)<1.2
