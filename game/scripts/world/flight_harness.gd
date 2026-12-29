extends MeshInstance3D
## Four webbing runs, shoulder slides and a two-piece release. One surface
## per seat, even while retracting. All dimensions are local to the chair.
const WEB := Color(.024,.035,.054)
const STEEL := Color(.52,.51,.45)
const BLACK := Color(.042,.047,.051)
const RED := Color(.84,.043,.012)
const SIZES := {
	# shoulder height, strap centre, depth at ribs and at collar, band width
	"ares":[.68,.163,.225,.277,.056], "zebra":[.58,.143,.194,.255,.050],
	"nibs":[.28,.064,.092,.103,.027], "buttons":[.38,.102,.172,.175,.042],
	"gary":[.504,.121,.147,.088,.047], "kepler":[.67,.174,.216,.289,.055],
	"reg":[.535,.122,.183,.238,.046]}
const HEAD_LAYER := 20
static var fabric: ShaderMaterial
var wearer: CrewBody
var locked := true
var latch: Vector3
var _h: float
var _step: float
var _tool: SurfaceTool
var _bone: int
var _start: Vector3
var _pov := false
var _resting := false

func mount(b: CrewBody, top: Vector3, yaw: float, size_: float, pod := false) -> void:
	wearer = b
	name = "Restraint_"+b.who
	transform = Transform3D(Basis(Vector3.UP,yaw),top)
	var front := .28*size_ + (.02 if pod else .05)
	b.fit_seat(top,yaw,front,top.y,size_,"Driving" if b.who=="gary" else "Sitting_Idle")
	_bone = b.skel.find_bone("spine_02")
	_start = _joint()
	var hip := to_local(b.skel.global_transform*b.skel.get_bone_global_pose(b.skel.find_bone("pelvis")).origin)
	var shape: Array = SIZES[b.who]
	_h = shape[0]
	_step = shape[4]
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tool.set_custom_format(0,SurfaceTool.CUSTOM_RGB_FLOAT)
	# Four straps part at the same cam lock, below the chest controls.
	var depth: float = shape[2]
	latch = Vector3(0,_h*.425,hip.z-depth-_step*.64)
	for side in [-1.0,1.0]:
		_half(side,hip.z,size_,shape,pod)
	_tool.generate_normals()
	mesh = _tool.commit()
	_tool = null
	if fabric==null:
		fabric = ShaderMaterial.new()
		fabric.shader = preload("res://shaders/harness.gdshader")
	material_override = fabric
	extra_cull_margin = 0.35
	process_priority = 2

func first_person(cam: Camera3D) -> void:
	# Show the seated suit and the buckle when looking down, with the head
	# and its fur visible only from the reverse angles.
	_pov = true
	for part: VisualInstance3D in wearer.find_children("*","VisualInstance3D",true,false):
		if not part.name.begins_with("suit") and part!=wearer.patch:
			part.layers = 1<<(HEAD_LAYER-1)
	cam.set_cull_mask_value(HEAD_LAYER,false)
	if wearer.who=="gary":
		_pilot_sleeve()

# The lever scene has its own articulated view of Gary's long right arm.
# Remove the corresponding sleeve only from this first-person instance.
func _pilot_sleeve() -> void:
	var part: MeshInstance3D = wearer.find_children("suit*","MeshInstance3D",true,false)[0]
	var data := part.mesh.surface_get_arrays(0)
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
	var stride := int(bones.size()/data[Mesh.ARRAY_VERTEX].size())
	var sleeve := PackedByteArray()
	for i in part.skin.get_bind_count():
		var bone := part.skin.get_bind_bone(i)
		var id: StringName = part.skin.get_bind_name(i) if bone<0 else wearer.skel.get_bone_name(bone)
		sleeve.append(1 if id in [&"upperarm_r",&"lowerarm_r",&"hand_r"] else 0)
	var keep := PackedInt32Array()
	for i in range(0,indices.size(),3):
		var weight := 0.
		for j in range(i,i+3):
			var start := indices[j]*stride
			for p in range(start,start+stride):
				weight += weights[p]*sleeve[bones[p]]
		if weight<1.5:
			keep.append_array([indices[i],indices[i+1],indices[i+2]])
	data[Mesh.ARRAY_INDEX] = keep
	var cut := ArrayMesh.new()
	cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	part.mesh = cut

func eye_position() -> Vector3:
	var p := wearer.skel.global_transform*wearer.skel.get_bone_global_pose(wearer.skel.find_bone("Head")).origin
	# The seated camera stays level as the animated head looks about.
	return p + global_basis*Vector3(0,.026,-.047)

func _joint() -> Vector3:
	return to_local(wearer.skel.global_transform*wearer.skel.get_bone_global_pose(_bone).origin)

func _process(_dt: float) -> void:
	if not locked or not is_instance_valid(wearer):
		return
	# Movement at the sternum dies away towards the fixed shoulder anchors.
	set_instance_shader_parameter("motion",(_joint()-_start).limit_length(.048))

func release(instant := false) -> void:
	if not locked:
		return
	locked = false
	set_process(false)
	if instant:
		_park()
		return
	var t := create_tween()
	t.tween_method(_push,0.0,1.0,.068)
	t.tween_method(_open,0.0,1.0,.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(_park)

func _push(v: float) -> void:
	set_instance_shader_parameter("press",v)

func _open(v: float) -> void:
	set_instance_shader_parameter("release",v)

func _park() -> void:
	_open(1.0)
	_resting = true
	if _pov and is_instance_valid(wearer):
		wearer.hide()
		wearer.queue_free()

func _half(s: float, z: float, size_: float, shape: Array, pod: bool) -> void:
	var x: float = shape[1]*s
	var shoulder: float = shape[3]
	var rib: float = shape[2]
	var back := (.30 if pod else .272)*size_
	var guide := Vector3(.161*s*size_,.56*size_,back-.084)
	var lower := Vector3(.215*s*size_,.01,.055)
	var hip := Vector3(s*minf(.24,absf(x)*1.52),_h*.315,z-.064)
	var yoke := Vector3(x,_h*1.19,z-minf(.06,shoulder*.42))
	var clasp := latch+Vector3(s*_step*.32,0,.012)
	# Paired rails run over each shoulder, never through the helmet ring.
	var path: Array[Vector3] = [guide,Vector3(x,_h*1.15,z+.095),yoke,
		Vector3(x,_h*1.145,z-shoulder+_step*.45),Vector3(x,_h*1.123,z-shoulder),
		Vector3(x,_h*1.089,z-shoulder-.011),Vector3(x,_h*.94,z-shoulder-.015),
		Vector3(x*.97,_h*.71,z-rib-_step*.57),Vector3(x*.82,_h*.56,z-rib-_step*.60),clasp]
	var parked := Vector3(.15*s*size_,.13*size_,back-.134)
	_strip(path,guide,parked,Vector3(s,0,0))
	var lap: Array[Vector3] = [lower,hip,Vector3(x*1.19,_h*.396,z-rib*.85-.028),clasp]
	_strip(lap,lower,parked,Vector3.UP)
	var slide := path[6].lerp(path[7],.38)
	var stowed := guide.lerp(parked,6.38/9.0)
	for h in [-1.0,1.0]:
		var off := Vector3(0,_step*h*.31,-.009)
		_box(slide+off,stowed+off,Vector3(_step*1.22,.008,.015),STEEL,1,1)
		var edge := Vector3(_step*h*.55,0,-.009)
		_box(slide+edge,stowed+edge,Vector3(.008,_step*.65,.014),STEEL,1,1)
	for mount_at in [guide,lower]:
		_box(mount_at,mount_at,Vector3(_step*1.44,.038,.072),STEEL,1,0)
	# A black socket with a silver tongue and an inset red release.
	var d := _step
	if s>0:
		_box(latch+Vector3(.67*d,0,.003),parked,Vector3(1.05*d,.66*d,.018),STEEL,1,.12)
	else:
		_box(latch,parked,Vector3(1.74*d,1.34*d,.032),BLACK,2,.12)
		_dial(parked,d*.625,.015,.023,STEEL,1)
		_dial(parked,d*.53,.023,.025,BLACK,2)
		_dial(parked,d*.445,.022,.034,RED,3)

# Each face has a bevel and a recessed rim. Only the cap carries the marking.
func _dial(park: Vector3, radius: float, base: float, face: float, col: Color, kind: int) -> void:
	const SEGMENTS := 20
	var rim := minf(radius*.12,(face-base)*.45)
	var profile: Array[Vector2] = [Vector2(radius,base),Vector2(radius,face-rim),Vector2(radius-rim,face)]
	for i in SEGMENTS:
		var a := Vector2.from_angle(TAU*i/SEGMENTS)
		var b := Vector2.from_angle(TAU*(i+1)/SEGMENTS)
		for j in 2:
			for index in [0,1,3,0,3,2]:
				var v := profile[j+(index>>1)]
				var dir := a if (index&1)==0 else b
				var offset := Vector3(dir.x*v.x,dir.y*v.x,-v.y)
				_vertex(latch+offset,park+offset,col,kind,.12,Vector2.ZERO)
		for dir: Vector2 in [Vector2.ZERO,a,b]:
			var offset := Vector3(dir.x*profile[2].x,dir.y*profile[2].x,-face)
			_vertex(latch+offset,park+offset,col,kind,.12,Vector2(.5,.5)+dir*.5)

func _strip(path: Array[Vector3], start: Vector3, park: Vector3, axis: Vector3) -> void:
	var before := Vector3.ZERO
	var left := Vector3.ZERO
	var right := Vector3.ZERO
	var distance := 0.0
	var weight := 0.0
	for i in path.size():
		var t := float(i)/(path.size()-1)
		var p := path[i]
		var spread := axis*_step*.5
		var rest := start.lerp(park,t)
		var parked_spread := Vector3.RIGHT*spread.length() if axis==Vector3.UP else spread
		var w := smoothstep(.0,.30,t)*(1.-smoothstep(.76,1.02,t)) if path.size()>4 else .12*t
		if i>0:
			var next := distance+p.distance_to(path[i-1])/.018
			_vertex(left,before-parked_spread,WEB,0,weight,Vector2(0,distance))
			_vertex(right,before+parked_spread,WEB,0,weight,Vector2(1,distance))
			_vertex(p+spread,rest+parked_spread,WEB,0,w,Vector2(1,next))
			_vertex(left,before-parked_spread,WEB,0,weight,Vector2(0,distance))
			_vertex(p+spread,rest+parked_spread,WEB,0,w,Vector2(1,next))
			_vertex(p-spread,rest-parked_spread,WEB,0,w,Vector2(0,next))
			distance = next
		before = rest
		left = p-spread
		right = p+spread
		weight = w

func _box(p: Vector3, park: Vector3, size_: Vector3, col: Color, kind: float, w: float) -> void:
	var half := size_*.5
	for normal in [Vector3.LEFT,Vector3.RIGHT,Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK]:
		var right: Vector3 = Vector3.RIGHT if normal.x==0 else Vector3.BACK
		var up: Vector3 = normal.cross(right)
		for corner: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
			var offset: Vector3 = (normal+right*(corner.x*2.-1.)+up*(corner.y*2.-1.))*half
			_vertex(p+offset,park+offset,col,kind,w,corner)

func _vertex(p: Vector3, park: Vector3, col: Color, kind: float, w: float, uv: Vector2) -> void:
	_tool.set_color(col)
	_tool.set_uv(uv)
	_tool.set_uv2(Vector2(kind,w))
	_tool.set_custom(0,Color(park.x,park.y,park.z))
	_tool.add_vertex(p)
