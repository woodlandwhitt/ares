extends "res://scripts/world/saucer_parts.gd"
## Cabin gravity stays local even in a bank. The universe moves around the pilot.
const Harness := preload("res://scripts/world/flight_harness.gd")
const CHAIRS := {"ares":[-1.08,-3.56,.52,1.03],"gary":[1.08,-3.56,.54,.84],
	"kepler":[-1.72,-1.29,.56,1.1],"nibs":[1.72,-1.29,.51,.7],
	"buttons":[-1.72,1.05,.5,.84],"zebra":[1.72,1.05,.56,1.04],"reg":[-1.77,3.27,.52,.95]}
const STATIONS := [Vector3(-3.41,1.33,5.94),Vector3(3.41,1.33,5.94),Vector3(3.41,1.33,2.85)]
const FLIGHT := Vector3(-1.08,1.13,-3.49)
const COLLAR := Vector3(0,1.34,8.48)
const BLACK_BOX := Vector3(-2.69,1.105,-4.68)
var belts := {}
var crew := {}
var pilot := Camera3D.new()
var arms: Array[Node3D] = []
var readouts: Array[Label3D] = []
var panels: Array[MeshInstance3D] = []
var systems: Array[Label3D] = []
var ceiling: Array[OmniLight3D] = []
var mirror := Node3D.new()
var glass := Node3D.new()
var recorder: Node3D
var door_light: MeshInstance3D
var wheel := Node3D.new()
var _ours := true
var _lights := -1

func build() -> void:
	materials()
	add_child(glass)
	add_child(mirror)
	_shell()
	_console()
	_service()
	_evidence()
	for k: String in CHAIRS: _seat(k)
	batch(self,70.)
	for k: String in CHAIRS:
		var b := CrewBody.make(k)
		add_child(b)
		var belt := Harness.new()
		add_child(belt)
		var row: Array = CHAIRS[k]
		belt.mount(b,Vector3(row[0],row[2],row[1]),0.,row[3])
		b.treads = false
		crew[k] = b
		belts[k] = belt
	pilot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pilot.near = .035
	pilot.far = 410000.
	pilot.fov = 76.
	belts.ares.first_person(pilot)
	pilot.position = belts.ares.eye_position()+Vector3(0,.04,-.057)
	add_child(pilot)
	change(false,false)
	set_power(0)
	instruments(0,100,0,"IDLE")

func _shell() -> void:
	wall(Vector3(0,-.14,1.42),Vector3(8.75,.28,14.9),INK)
	wall(Vector3(0,4.19,1.42),Vector3(8.77,.34,14.89),SLATE)
	solid(Vector3(0,2,-5.9),Vector3(8.78,4,.16))
	wall(Vector3(0,1.94,8.91),Vector3(8.78,4.6,.34),PANEL)
	for x in [-1.,1.]:
		solid(Vector3(4.32*x,2,1.45),Vector3(.2,4,15))
		piece(Vector3(4.28*x,2,3.57),Vector3(.25,4,10.47),SLATE)
		piece(Vector3(4.28*x,.36,-3.9),Vector3(.26,.72,4.79),PANEL)
		piece(Vector3(4.18*x,3.41,-3.77),Vector3(.4,1.53,4.55),SLATE)
		piece(Vector3(x*3.53,3.42,1.42),Vector3(1.92,.42,14.7),PANEL,0,Vector3(0,0,-x*.75))
		piece(Vector3(x*2.57,3.98,1.45),Vector3(.19,.19,14.9),FOIL)
		piece(Vector3(x*4.07,.31,2.88),Vector3(.42,.62,11.77),HULL)
		for j in 5:
			var p := Vector3(x*(2.88+.19*j),3.68-.178*j,8.62)
			beam(p,Vector3(p.x,p.y,-5.81),.16,STEEL if j!=2 else BRONZE)
		for i in 11:
			var z := 8.27-1.37*i
			var a := Vector3(x*4.11,.17,z)
			var b := Vector3(x*4.11,2.73,z)
			var c := Vector3(x*2.78,3.91,z)
			beam(a,b,.146,PANEL,0)
			beam(b,c,.192,PANEL,0)
			beam(c,Vector3(0,3.91,z),.12,STEEL,0)
			if i%2==1: beam(b,b.lerp(c,.61),.197,FOIL)
			if i>=8: continue
			for j in 4:
				piece(Vector3(x*3.97,2.72+j*.08,z),Vector3(.22,.05,.96),INK)
			piece(Vector3(x*3.94,2.55,z),Vector3(.24,.06,1.12),AMBER if i%3 else ICE)
			if i>=5:
				wall(Vector3(x*3.99,1.34,z),Vector3(.37,2.13,1.26),PANEL)
				for j in 5:
					piece(Vector3(x*3.765,.71+.31*j,z),Vector3(.064,.24,1.07),RUBBER)
					piece(Vector3(x*3.71,.71+.31*j,z-.26),Vector3(.045,.05,.38),STEEL)
		for i in 21:
			var z := 8.39-i*.698
			piece(Vector3(x*1.84,.001,z),Vector3(3.63,.018,.672),SLATE)
			piece(Vector3(x*.79,.012,z),Vector3(.06,.012,.646),FOIL)
			piece(Vector3(x*.93,.014,z),Vector3(.048,.014,.34),ICE if i%4==2 else STEEL)
			for j in 3:
				piece(Vector3(x*(1.12+1.3*j),.016,z+.28),Vector3(.063,.009,.063),INK,1)
		for z in [-4.25,-.29,3.67,7.55]:
			piece(Vector3(x*1.34,3.81,z),Vector3(.48,.19,1.88),BLACK)
			piece(Vector3(x*1.34,3.698,z),Vector3(.36,.055,1.62),ICE)
			for j in 5:
				piece(Vector3(x*1.34,3.659,z+j*.32-.64),Vector3(.51,.028,.058),RUBBER)
	piece(Vector3(0,.34,-5.91),Vector3(8.86,.72,.27),PANEL)
	piece(Vector3(0,3.47,-5.89),Vector3(8.86,1.43,.29),PANEL)
	for x in [-4.16,0.,4.16]:
		beam(Vector3(x,.65,-5.94),Vector3(x*.935,2.91,-5.77),.145,STEEL,0)
		beam(Vector3(x,.65,-5.83),Vector3(x*.935,2.91,-5.66),.071,INK,0)
	for y in [.71,2.74]:
		piece(Vector3(0,y,-5.76),Vector3(8.54,.14,.18),RUBBER)
		piece(Vector3(0,y,-5.65),Vector3(8.54,.049,.058),FOIL)
	for x in [-1.,1.]:
		beam(Vector3(4.09*x,.67,-5.86),Vector3(3.46*x,1.55,-5.86),.21,SLATE)
		beam(Vector3(4.09*x,2.79,-5.86),Vector3(3.37*x,2.09,-5.86),.19,SLATE)
	for z in [-4.3,.53,5.67]:
		ceiling.append(light(Vector3(0,3.35,z),Color("d6e6ff"),1.85,6.5))
	ceiling.append(light(Vector3(-2.79,2.91,4.1),Color("ffaf6c"),1.01,5.1))
	ceiling.append(light(Vector3(1.,1.87,-4.83),Color("85cdea"),.76,3.41))
	dynamic(glass,Vector3(0,1.71,-6.18),Vector3(8.95,2.57,.16),SLATE)
	for x in [-1.,1.]:
		dynamic(glass,Vector3(x*4.52,1.72,-3.85),Vector3(.15,2.62,4.91),INK)
	for j in 13:
		dynamic(glass,Vector3(0,.78+.16*j,-6.05),Vector3(8.55,.062,.11),STEEL)
	wall(Vector3(0,1.42,8.65),Vector3(2.9,2.98,.24),SLATE)
	hoop(Vector3(0,1.54,8.47),1.4,.21,STEEL,true,24)
	hoop(Vector3(0,1.54,8.43),1.22,.067,FOIL,true,24)
	piece(Vector3(0,1.54,8.4),Vector3(.12,2.42,.11),RUBBER)
	piece(Vector3(0,1.38,8.29),Vector3(1.78,.38,.16),INK)
	stencil(Vector3(0,1.38,8.19),"P R E S S U R E    /    07",1.56,.169,PI)
	door_light = dynamic(self,Vector3(0,2.37,8.36),Vector3(.44,.085,.13),AMBER)
	for x in [-1.,1.]:
		for i in 3:
			var p := Vector3(x*(1.95+.66*i),1.26,8.43)
			piece(p,Vector3(.61,2.51,.55),SLATE)
			beam(p+Vector3(0,.44,-.32),p+Vector3(0,-.54,-.32),.063,FOIL)
		solid(Vector3(x*2.85,1.26,8.39),Vector3(2.51,2.59,.6))

func _seat(who: String) -> void:
	var r: Array = CHAIRS[who]
	var p := Vector3(r[0],r[2],r[1])
	var w: float = r[3]
	piece(Vector3(p.x,p.y*.45,p.z),Vector3(.44*w,p.y*.9,.46*w),STEEL,1)
	piece(Vector3(p.x,.05,p.z),Vector3(.78*w,.092,.78*w),INK,1)
	piece(p-Vector3.UP*.098,Vector3(.76*w,.168,.56*w),PANEL)
	piece(p-Vector3.UP*.045,Vector3(.68*w,.09,.56*w),HULL)
	piece(p+Vector3(0,.406*w,.27*w),Vector3(.79*w,.92*w,.14*w),SLATE)
	piece(p+Vector3(0,.51*w,.185*w),Vector3(.65*w,.74*w,.085*w),RUBBER)
	piece(p+Vector3(0,.976*w,.235*w),Vector3(.57*w,.24*w,.16*w),HULL)
	piece(p+Vector3(0,.53*w,.354*w),Vector3(.58*w,.41*w,.048*w),INK)
	for i in 5:
		piece(p+Vector3(0,(.39+i*.061)*w,.386*w),Vector3(.47*w,.022,.015),STEEL)
	for side in [-1.,1.]:
		beam(p+Vector3(.36*w*side,-.12,.11),p+Vector3(.36*w*side,.81*w,.29*w),.052,FOIL)
		piece(p+Vector3(.246*w*side,.237*w,.35*w),Vector3(.07,.061,.052),AMBER)
	# Cover the shoulder straps and the space occupied by seated knees and boots.
	solid(Vector3(p.x,.86,p.z),Vector3(.98*w,1.72,.96*w))
	solid(Vector3(p.x,.36,p.z-.61*w),Vector3(.79*w,.72,.35*w))
	stencil(p+Vector3(0,.76*w,.365*w),who.to_upper(),.54*w,.122*w)

func _console() -> void:
	solid(Vector3(0,.57,-5.195),Vector3(7.79,1.14,1.41))
	piece(Vector3(0,.38,-5.37),Vector3(7.85,.72,.84),SLATE)
	piece(Vector3(0,.749,-5.02),Vector3(7.84,.17,1.27),PANEL)
	piece(Vector3(0,.963,-5.26),Vector3(7.84,.49,.52),RUBBER)
	piece(Vector3(0,1.184,-5.09),Vector3(7.79,.06,.27),HULL)
	for i in 8:
		var x := (i-3.5)*.935
		var p := Vector3(x,.992,-4.936)
		piece(p,Vector3(.879,.36,.126),SLATE)
		piece(p+Vector3(0,0,.066),Vector3(.785,.312,.027),BLACK)
		readouts.append(stencil(p+Vector3(0,0,.087),"0000     0000",.714,.104,0,ICE if i%3 else AMBER))
		for j in 12:
			piece(p+Vector3((j-5.5)*.056,-.107,.084),Vector3(.043,.016,.016),ICE if j<(i*5)%11+2 else JADE)
		for col in 6:
			var q := Vector3(x+(col-2.5)*.139,.85,-4.73)
			piece(q,Vector3(.122,.048,.297),INK)
			piece(q+Vector3(0,.041,.054),Vector3(.067,.042,.067),STEEL if col%3 else AMBER)
			piece(q+Vector3(0,.052,-.057),Vector3(.037,.071,.048),FOIL)
	for i in 2:
		var yoke := wheel if i==0 else Node3D.new()
		add_child(yoke)
		yoke.position = Vector3(-1.08 if i==0 else 1.08,.961,-4.317)
		dynamic(yoke,Vector3(0,0,-.226),Vector3(.095,.53,.095),STEEL,1).rotation.x=PI/2
		dynamic(yoke,Vector3.ZERO,Vector3(.44,.09,.083),INK)
		for side in [-1.,1.]:
			dynamic(yoke,Vector3(.198*side,.045,0),Vector3(.067,.23,.073),RUBBER,1)
			dynamic(yoke,Vector3(.198*side,.166,0),Vector3(.069,.018,.079),FOIL if i==0 else ICE,1)
	piece(Vector3(1.49,.37,-4.24),Vector3(.48,.74,.63),SLATE)
	solid(Vector3(1.49,.42,-4.24),Vector3(.48,.85,.63))
	for i in 2:
		var x := 1.36+i*.169
		piece(Vector3(x,.752,-4.17),Vector3(.125,.044,.564),RUBBER)
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = Vector3(x,.759,-4.112)
		pivot.rotation.x = -.136
		arms.append(pivot)
		var h := .269 if i==0 else .345
		dynamic(pivot,Vector3(0,h*.5,0),Vector3(.039,h,.039),STEEL,1)
		dynamic(pivot,Vector3(0,h,0),Vector3(.132,.078,.093),ICE if i==0 else RED,0 if i==0 else 2)
		for j in 7:
			piece(Vector3(x+.073,.759,-4.48+j*.076),Vector3(.021,.014,.012),IVORY)
		stencil(Vector3(x,.636,-3.914),"STOP" if i==0 else "FOLD",.16,.048)
	for side in [-1.,1.]:
		piece(Vector3(2.*side,2.95,-5.52),Vector3(3.65,.42,.48),SLATE)
		for j in 18:
			var q := Vector3(side*(.41+j*.185),2.955,-5.255)
			piece(q,Vector3(.159,.31,.095),INK)
			piece(q+Vector3(0,.043,.056),Vector3(.098,.064,.012),AMBER if j%8==1 else JADE)
			piece(q+Vector3(0,-.063,.085),Vector3(.04,.044,.107),PORCELAIN)
	# Raise the recorder above the switches so its face stays clear of the desk.
	piece(Vector3(-2.69,.937,-4.676),Vector3(.59,.079,.394),FOIL)
	recorder = prop("radio",Vector3(-2.69,.98,-4.68),.489)
	stencil(Vector3(-2.69,.936,-4.475),"FLIGHT RECORDER    /    02",.524,.044,0,ICE)
	light(Vector3(-2.66,1.46,-4.29),Color("ffbb82"),1.42,1.37)

func _service() -> void:
	for i in 3:
		var p: Vector3 = STATIONS[i]
		var s := signf(p.x)
		var rot := -s*PI*.5
		wall(p+Vector3(.368*s,-.06,0),Vector3(.732,2.51,2.26),PANEL)
		piece(p+Vector3(0,.12,0),Vector3(.096,1.4,1.98),INK)
		piece(p+Vector3(-s*.06,.673,0),Vector3(.065,.226,1.91),BLACK)
		stencil(p+Vector3(-s*.102,.673,0),["01    /    COOLANT","02    /    BUS TIE","03    /    COLLIMATOR"][i],1.71,.146,rot)
		systems.append(stencil(p+Vector3(-s*.063,.386,0),"STAND BY",1.34,.124,rot,AMBER))
		panels.append(dynamic(self,p+Vector3(-s*.057,.932,0),Vector3(.123,.067,1.22),AMBER))
		for j in 6:
			var q := p+Vector3(.014*s,-.38,-.81+j*.321)
			piece(q,Vector3(.152,.181,.257),RUBBER)
			piece(q+Vector3(-s*.096,0,.02),Vector3(.063,.13,.032),STEEL)
			piece(q+Vector3(-s*.128,.044,0),Vector3(.021,.035,.101),JADE if j%2 else AMBER)
		if i==0:
			for j in [-1.,1.]:
				var b := p+Vector3(.15,-.09,.611*j)
				beam(b-Vector3.UP*.116,b+Vector3.UP*.389,.152,STEEL)
				beam(b,b+Vector3.UP*.159,.16,ICE)
			for ring in [[.44,.12,STEEL],[.39,.13,PORCELAIN],[.06,.149,RED]]:
				piece(p+Vector3(.11,.021,0),Vector3(ring[0],ring[1],ring[0]),ring[2],1,Vector3(0,0,PI*.5))
			beam(p+Vector3(.19,.021,0),p+Vector3(.19,.133,.104),.023,INK)
		elif i==1:
			for j in 5:
				var b := p+Vector3(-.146,0,(j-2)*.337)
				piece(b,Vector3(.17,.413,.25),FOIL)
				for y in [-.16,0.,.16]:
					piece(b+Vector3(.037,y,0),Vector3(.037,.056,.26),SLATE)
		else:
			for ring in [[.63,.12,STEEL],[.52,.137,INK],[.26,.16,ICE],[.175,.18,JADE]]:
				piece(p-Vector3(.09,0,0),Vector3(ring[0],ring[1],ring[0]),ring[2],1,Vector3(0,0,PI*.5))
		for j in 3:
			var k := p+Vector3(.23*s,0,(j-1)*.35)
			beam(k+Vector3.UP*.91,k+Vector3.UP*1.765,.164,FOIL if j==0 else RUBBER)
	wall(Vector3(-3.648,.412,3.19),Vector3(1.04,.82,2.41),PANEL)
	piece(Vector3(-3.66,.852,3.19),Vector3(1.14,.07,2.46),STEEL)
	prop("kettle",Vector3(-3.68,.887,3.91),.48,1.28)
	prop("thermos",Vector3(-3.66,.887,2.37),.392)
	prop("toolbox",Vector3(2.04,.019,4.31),.69)
	solid(Vector3(2.04,.18,4.31),Vector3(.68,.34,.46))
	for x in [-1.,1.]:
		var at := Vector3(x*3.85,1.2,.21)
		beam(at-Vector3.UP*.96,at+Vector3.UP*1.17,.53,STEEL)
		for j in 4:
			piece(at+Vector3.UP*(.58*j-.754),Vector3(.58,.12,.58),RUBBER,1)
		solid(at,Vector3(.67,2.37,.68))

func _evidence() -> void:
	var plate := Vector3(-3.526,.907,3.046)
	dynamic(mirror,plate,Vector3(.431,.034,.431),PORCELAIN,1)
	dynamic(mirror,plate+Vector3.UP*.024,Vector3(.262,.034,.22),Color("f9efe2"),2)
	dynamic(mirror,plate+Vector3.UP*.044,Vector3(.1,.071,.103),Color("f0a419"),2)
	prop("binder",Vector3(1.656,.58,.905),.507).reparent(mirror)
	stencil(Vector3(1.728,1.292,1.434),"040     /     188",.535,.074,0,AMBER).reparent(mirror)
	for z in [5.99,3.18,1.4,-1.42,-3.75]:
		dynamic(mirror,Vector3(.04,.03,z),Vector3(.42,.012,.054),RED)
	mirror.hide()

func change(other: bool, in_flight: bool) -> void:
	_ours = not other
	mirror.visible = other
	glass.visible = not in_flight
	for k in crew:
		crew[k].visible = not other and (k!="ares" or in_flight)
		belts[k].visible = crew[k].visible
	for i in ceiling.size():
		ceiling[i].light_color = Color("fc6049") if other else (Color("9fe7ff") if i==4 else (Color("ffa962") if i==3 else Color("e5f0ff")))
		ceiling[i].light_energy = .46 if other else (1.44 if i<3 else .91)
	door_light.material_override = coat(ICE if other else AMBER)
	recorder.show()
	for i in readouts.size():
		readouts[i].modulate = RED if other else (ICE if i%3 else AMBER)
		if other: readouts[i].text = "04   /   10"

func set_power(n: int) -> void:
	for i in 3:
		panels[i].material_override = coat(ICE if i<n else (AMBER if i==n else JADE))
		systems[i].text = "ONLINE" if i<n else ("MANUAL" if i==n else "NO POWER")
		systems[i].modulate = ICE if i<n else AMBER
	for i in 2:
		if _ours: ceiling[i].light_energy = .82 if n<2 else 1.66
	_lights = n

func instruments(speed: int,hull: int,distance: int,nav: String) -> void:
	var text := ["O2   21.0","CAB   101","%04d  M/S"%speed,"HULL  %03d"%hull,
		"%05d M"%mini(99999,distance),nav,"PWR    07","LINK   19"]
	for i in 8:
		if readouts[i].text!=text[i]: readouts[i].text = text[i]

func lever(i: int, fraction: float, reach := 1.) -> void:
	arms[i].rotation.x = lerpf(-.136,.72,fraction)
	var target := arms[i].position+arms[i].basis*Vector3.UP*(.269 if i==0 else .345)
	var g: CrewBody = crew.gary
	# Solve the elbow in the plane of the grip and outside of the sleeve.
	var shoulder: Vector3 = g.skel.global_transform*g.skel.get_bone_global_pose(g.skel.find_bone("upperarm_r")).origin
	# The wrist sits behind the palm. Let the fingers close over the
	# handle instead of centring the glowing grip on the suit cuff.
	var delta := target+Vector3(.051 if i==0 else .024,-.05,.062)-shoulder
	var dir := delta.normalized()
	var d := clampf(delta.length(),.13,.546)
	var elbow := Vector3(.6,-1.,.27).slide(dir).normalized()
	var upper := dir*(d*.5)+elbow*sqrt(.274*.274-.25*d*d)
	g.aims.r = [upper,dir*d-upper,reach]
	g.gaze = target
