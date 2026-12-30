extends "res://scripts/world/stage_set.gd"
## All dimensions in metres. Static trim is instanced by material and shape.
const SLATE := Color("273544")
const PANEL := Color("445365")
const FOIL := Color("997454")
const PORCELAIN := Color("bbb9a8")
const INK := Color("101823")
const RUBBER := Color("202428")
const BRONZE := Color("af6436")

func materials() -> void:
	_shapes[1].height = 1.
	_shapes[1].radial_segments = 16
	_shapes[2].rings = 10
	_shapes[2].radial_segments = 16
	for spec in [[SLATE,"plate",.38,.64],[PANEL,"panel",.46,.34],[PORCELAIN,"pvc",.2,.31],
			[FOIL,"weave",.47,.58],[RUBBER,"rubber",.14,.14],[INK,"tread",.47,.54],
			[BRONZE,"rib",.37,.65],[HULL,"pad",.48,.15],[STEEL,"grate",.18,.72]]:
		var m := coat(spec[0])
		m.normal_enabled = true
		m.normal_texture = load("res://textures/g_%s.png"%spec[1])
		m.normal_scale = spec[2]
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE*.72
		m.metallic = spec[3]
		m.roughness = .45 if spec[3]>.5 else .65

func beam(a: Vector3,b: Vector3,thick: float,col: Color,kind := 1,depth := .0) -> void:
	var ab := b-a
	var rot := Basis(Quaternion(Vector3.UP,ab.normalized()))
	piece((a+b)*.5,Vector3(thick,ab.length(),depth if depth>0 else thick),col,kind,rot.get_euler())

func hoop(o: Vector3,r: float,width: float,col: Color,vertical := false,sections := 40) -> void:
	for i in sections:
		var a := TAU*(i+.5)/sections
		var v := Vector3(sin(a),cos(a) if vertical else 0,0 if vertical else cos(a))
		var size_ := Vector3(2*r*tan(PI/sections)+.004,width,width)
		piece(o+v*r,size_,col,0,Vector3(0,0,-a) if vertical else Vector3(0,a,0))

func prop(key: String, at: Vector3, span: float, yaw := 0.) -> Node3D:
	var n := Props.put(self,key,Vector3.ZERO,yaw)
	var sz := Props.box(n).size
	n.scale = Vector3.ONE*span/maxf(.001,sz[sz.max_axis_index()])
	Props.place_base(n,at)
	return n

func stencil(at: Vector3, text: String, width: float, height: float, yaw := .0, tint := IVORY) -> Label3D:
	var label := word(at,text,width,yaw,tint)
	label.pixel_size = minf(label.pixel_size,height/label.font_size)
	label.outline_size = 2
	return label
