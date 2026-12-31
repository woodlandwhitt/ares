extends "res://scripts/world/saucer_parts.gd"
## Each keeper has a separate skeleton of animated parts.
const NAMES := ["Mica","Sedge","Brass","Pip"]
const ROLES := ["River otter • Grower","Snowy owl • Bell keeper","Fiddler crab • Postmaster","Barn owl • Sedge’s nemesis"]
const FUR := Color("75412d")
const ORANGE := Color("cd632e")
const CREAM := Color("ffe7c9")
const WHITE := Color("edf0f4")
const GOLD := Color("e4a167")
const DARK := Color("170f1a")
const TAN := Color("b88656")
const PUFF := Color("e6e3e2")
var talk: Thing
var index := 0
var skull := Node3D.new()
var eyes := []
var arms := []
var legs := []
var mouth: MeshInstance3D
var engaged := false
var clock := 0.
var home := Vector3.ZERO
var running := false
var id_tag: Label3D
var voice: AudioStreamPlayer3D
var _talks := 0.

## The words are already up on the card, so this is only the sound of them.
func speak(id: String) -> void:
	hush()
	_talks = Voice.length(id)
	var s := Voice.stream(id)
	if s==null or Game.testing: return
	voice = AudioStreamPlayer3D.new()
	voice.stream = s
	voice.bus = "Room"
	voice.unit_size = 5.
	voice.volume_db = 3.
	skull.add_child(voice)
	voice.play()

func hush() -> void:
	_talks = 0.
	if is_instance_valid(voice): voice.queue_free()
	voice = null

func oval(p: Vector3,s: Vector3,c: Color,tilt := 0.,lean := 0.) -> void:
	piece(p,s,c,2,Vector3(lean,0,tilt))

func build(i: int) -> void:
	index = i
	materials()
	_shapes[2].rings = 12
	_shapes[2].radial_segments = 22
	for tone in [FUR,CREAM,WHITE,ORANGE,JADE,PUFF,TAN]:
		var m := coat(tone)
		m.normal_texture = preload("res://textures/g_weave.png") if tone==JADE else preload("res://textures/g_fur.png")
		m.normal_enabled = true
		m.normal_scale = .91
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE*3.3
		m.roughness = .83
	coat(DARK).roughness = .13
	add_child(skull)
	if i==3:
		_pip()
	else:
		_keeper()
	home = skull.position
	id_tag = stencil(Vector3(0,home.y+.76,.04),NAMES[i].to_upper(),1.1,.16,0.,ICE)
	id_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	id_tag.visibility_range_end = 17.
	for child in find_children("*","GeometryInstance3D",true,false): child.layers = 2

func _eye(p: Vector3,size_: float) -> void:
	eyes.append(dynamic(skull,p,Vector3(size_,size_*1.09,size_*.84),DARK,2))
	oval(p+Vector3(-.18,.205,.395)*size_,Vector3.ONE*size_*.158,WHITE)

func _joint(p: Vector3,list: Array) -> Node3D:
	var part := Node3D.new()
	add_child(part)
	part.position = p
	list.append(part)
	return part

func _pip() -> void:
	# A pear-shaped ball of down on two disproportionately long, woolly legs.
	oval(Vector3(0,.88,0),Vector3(1.05,.94,.85),PUFF,-.08,.23)
	oval(Vector3(0,.93,.206),Vector3(.97,.83,.61),WHITE)
	var r := RandomNumberGenerator.new()
	r.seed = 8735
	for j in 78:
		var a := r.randf_range(-1.44,1.44)
		var y := r.randf_range(-.32,.29)
		var ring := sqrt(1.-pow(y/.435,2.))
		oval(Vector3(.443*sin(a)*ring,.93+y,.19+.298*cos(a)*ring),Vector3(.078,.159,.052),WHITE if j%3!=1 else PUFF,-.23*sin(a),-.32)
	batch(self,180.)
	for s in [-1.,1.]:
		var wing := _joint(Vector3(s*.411,1.21,.005),arms)
		oval(Vector3(.07*s,-.133,0),Vector3(.335,.441,.416),PUFF,s*.28)
		for j in 6:
			oval(Vector3(s*(.113-j*.015),-.277-j*.017,.14-.057*j),Vector3(.129,.305,.097),[TAN,FUR,CREAM][j%3],-.14*s,.54)
			oval(Vector3(s*(.119-j*.016),-.234,.139-.057*j),Vector3(.134,.237,.115),WHITE,s*.28,.4)
		batch(wing,190.)
		var leg := _joint(Vector3(.252*s,.62,.057),legs)
		oval(Vector3(.073*s,-.169,0),Vector3(.396,.664,.393),PUFF,.21*s)
		for j in 13:
			oval(Vector3(s*(.11+.112*cos(j*2.4)),-.334,.099*sin(j*2.4)),Vector3(.162,.288,.162),WHITE,.18*s)
		beam(Vector3(.115*s,-.44,0),Vector3(.118*s,-.542,.025),.069,TAN)
		for toe in [-1.,0.,1.]:
			var tip := Vector3(.118*s+toe*.063,-.56,.16-.025*absf(toe))
			beam(Vector3(.118*s,-.535,.025),tip,.038,Color("c99585"))
			beam(tip,tip+Vector3(0,-.016,.044),.019,DARK)
		batch(leg,176.)
	skull.position = Vector3(0,1.319,.221)
	skull.scale = Vector3(.88,.94,.94)
	oval(Vector3.ZERO,Vector3(1.016,.88,.84),WHITE)
	# Heart-shaped cinnamon rim with white facial discs and inset dark eyes.
	for s in [-1.,1.]:
		oval(Vector3(s*.143,.022,.299),Vector3(.558,.673,.253),TAN,-.39*s)
		oval(Vector3(s*.139,.003,.332),Vector3(.493,.67,.246),CREAM,-.41*s)
		oval(Vector3(s*.125,-.023,.359),Vector3(.462,.633,.221),WHITE,-.43*s)
		oval(Vector3(s*.141,.014,.444),Vector3(.192,.197,.046),Color("d0c0b4"))
		_eye(Vector3(s*.148,.018,.473),.113)
		for j in 26:
			var a := PI*j/25.
			oval(Vector3(s*(.127+.34*sin(a)-.068*a),.342*cos(a),.34),Vector3(.067,.115,.085),CREAM if j%5==1 else WHITE,s*a)
		for j in 9:
			oval(Vector3(s*(.035+.032*j),.277+.04*sin(j*.48),.344),Vector3(.056,.081,.036),GOLD if j%3==0 else TAN,s*.68)
	oval(Vector3(0,-.034,.454),Vector3(.104,.276,.115),WHITE)
	oval(Vector3(0,-.138,.494),Vector3(.071,.157,.079),Color("caa99b"),0.,-.12)
	mouth = dynamic(skull,Vector3(0,-.20,.508),Vector3(.041,.036,.039),TAN,2)
	batch(skull,186.)

func _keeper() -> void:
	var otter := index==0
	var owl := index==1
	var fur: Color = [FUR,WHITE,ORANGE][index]
	oval(Vector3(0,.674,0),Vector3(1.41,.773,1.) if index==2 else Vector3(.86,1.095,.721),fur)
	oval(Vector3(0,.592,.114),Vector3(.757,.816,.62),CREAM)
	if otter:
		oval(Vector3(0,.444,.109),Vector3(.818,.533,.729),ORANGE)
		oval(Vector3(.12,.328,-.57),Vector3(.327,.215,1.04),FUR,0.,.22)
	if owl:
		oval(Vector3(0,1.,.029),Vector3(.965,.217,.836),ORANGE)
		oval(Vector3(.265,.809,.385),Vector3(.168,.594,.095),ORANGE,.21)
	for s in [-1.,1.]:
		if index==2:
			for j in 3:
				var p := Vector3(s*(.87+.11*j),.47,.41-.37*j)
				beam(Vector3(.34*s,.43,0),p,.102,ORANGE)
				beam(p,p+Vector3(.27*s,-.46,.04),.083,FOIL)
		else:
			oval(Vector3(s*.218,.131,.074),Vector3(.267,.26,.45),GOLD if owl else FUR)
			if owl:
				for j in 3:
					oval(Vector3(s*(.102+.027*j),.387+.164*j,.41),Vector3(.119,.092,.046),SLATE,s*.31)
			else:
				beam(Vector3(.248*s,.495,.411),Vector3(.314*s,1.03,.194),.089,JADE,0,.052)
				oval(Vector3(.26*s,.51,.442),Vector3.ONE*.071,GOLD)
	batch(self,175.)
	for s in [-1.,1.]:
		var arm := _joint(Vector3(s*.403,.975,0),arms)
		if index==2:
			beam(Vector3.ZERO,Vector3(s*.404,.033,.26),.147,FOIL)
			oval(Vector3(s*.478,.083,.343),Vector3(.456,.483,.328),ORANGE)
			for q in [-1.,1.]:
				oval(Vector3(s*(.478+q*.131),.296,.34),Vector3(.179,.465,.217),GOLD if q<0 else ORANGE,-q*s*.4)
			if s>0.: arm.scale = Vector3.ONE*.69
		else:
			oval(Vector3(s*.067,-.224,.045),Vector3(.232,.586,.31),SLATE if owl else FUR,s*.217)
			oval(Vector3(s*.08,-.457,.158),Vector3(.188,.206,.215),fur if owl else CREAM)
		batch(arm,165.)
	skull.position = Vector3(0,1.349 if index!=2 else .937,.13)
	if index!=2: oval(Vector3.ZERO,Vector3(.994,.845,.836),fur)
	for s in [-1.,1.]:
		if otter:
			oval(Vector3(s*.414,.193,.04),Vector3.ONE*.235,FUR)
			oval(Vector3(s*.124,-.13,.371),Vector3(.364,.267,.226),CREAM)
			_eye(Vector3(s*.204,.042,.379),.125)
			oval(Vector3(s*.202,.312,.239),Vector3(.393,.292,.227),GOLD)
			oval(Vector3(s*.202,.316,.272),Vector3(.345,.272,.231),JADE)
			for j in 3: beam(Vector3(s*.181,-.13,.434),Vector3(s*.596,-.13+.059*(j-1),.46),.011,CREAM)
		elif owl:
			oval(Vector3(s*.204,0,.281),Vector3(.517,.591,.273),CREAM)
			oval(Vector3(s*.21,.194,.396),Vector3(.591,.108,.139),WHITE,s*.51)
			_eye(Vector3(s*.209,.014,.403),.251)
		else:
			beam(Vector3(.219*s,-.197,.055),Vector3(.305*s,.28,.071),.092,ORANGE)
			oval(Vector3(.305*s,.28,.068),Vector3.ONE*.231,CREAM)
			_eye(Vector3(.305*s,.28,.147),.177)
	if index!=2: oval(Vector3(0,-.079,.466),Vector3(.194,.134,.147) if otter else Vector3(.136,.204,.155),DARK if otter else GOLD)
	mouth = dynamic(skull,Vector3(0,-.206,.425 if index!=2 else .346),Vector3(.15,.03,.069),DARK,2)
	batch(skull,166.)

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	var cam := get_viewport().get_camera_3d()
	if not cam or cam.global_position.distance_squared_to(global_position)>4900.: return
	clock += dt
	var at := to_local(cam.global_position)
	var pace := 14. if running else 2.54
	var sway := sin(clock*pace)
	if at.length()<14. or running: rotation.y += atan2(at.x,at.z)*(1.-exp(-dt*5.))
	else: rotation.y = lerp_angle(rotation.y,.26*sin(clock*.55),1.-exp(-dt))
	skull.position.y = home.y+sway*.022
	skull.rotation.z = sin(clock*1.36)*(.14 if engaged else .051)
	skull.rotation.x = -.078 if engaged else -.05+.05*cos(clock*1.36)
	for eye in eyes: eye.visible = fmod(clock,4.68)>.109
	for side in 2:
		var sign_ := 1. if side else -1.
		arms[side].rotation.z = sign_*(.06+.09*sway+(.43 if engaged or running else 0.))
		if legs.size(): legs[side].rotation.x = sign_*sway*(.92 if running else .074)
	_talks = maxf(0.,_talks-dt)
	mouth.scale.y = .028+(.08*absf(sin(clock*11.)*sin(clock*4.3+index)) if _talks>0. else 0.)
