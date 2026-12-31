extends "res://scripts/world/saucer_parts.gd"
const Pilot := preload("res://scripts/levels/ocean_pilot.gd")
const G := Pilot.Globe
const Folk := preload("res://scripts/world/tide_resident.gd")
const FURROW := Color("653e30")
const DYES := [Color("327660"),Color("80abc4"),Color("c06132"),Color("483a5a")]
var field
var folk := []
var tasks := [[],[],[],[]]
var lights := [[],[],[],[]]
var blocks := []
var cache := Node3D.new()
var villages := []
var story := 0.
var heard := false
var near := 0.

func build(f) -> void:
	field = f
	materials()
	position = G.TIDE
	add_child(cache)
	for i in 4: _port(i)
	layers(self)

func layers(root: Node) -> void:
	for item in root.find_children("*","GeometryInstance3D",true,false): item.layers = 2
	for lamp in root.find_children("*","Light3D",true,false): lamp.light_cull_mask = 2

func base_at(n: Vector3,forward := Vector3.UP) -> Node3D:
	var site := Node3D.new()
	add_child(site)
	site.transform = Transform3D(G.basis_at(n,forward),G.point(n))
	return site

func block(site: Node3D,p: Vector3,r: float) -> void:
	blocks.append([site.transform*p,r])

func clear(n: Vector3,r: float) -> bool:
	var x := n*G.R
	for ob in blocks:
		if x.distance_squared_to(ob[0])>pow(r+ob[1]+475.,2.): continue
		if n.distance_to(ob[0].normalized())*G.R<r+ob[1]: return false
	for i in 3:
		if n.distance_to(Pilot.normal(i))*G.R>198.+r: continue
		var v := Pilot.frame(i).transposed()*n*G.R
		var pt := Vector2(v.x,v.z)
		if pt.length()<19.2+r or (absf(v.x)<3.1+r and v.z<0. and v.z> -49.-r): return false
		if i==0:
			if pt.distance_to(Vector2(clampf(pt.x,-36.,36.),-109.))<10.+r or pt.distance_to(Vector2(23,-66))<4.6+r: return false
		elif i==1:
			for j in 3:
				if pt.distance_to(Vector2((j-1)*38.,-89.+absf(j-1)*19.))<10.+r: return false
		else:
			if pt.distance_to(Vector2(clampf(pt.x,-51.,38.),-83.))<15.+r or pt.distance_to(Vector2(clampf(pt.x,-9.,9.),-56.))<2.+r: return false
	return true

func hut(b: Vector3,tint: Color) -> void:
	piece(b,Vector3(6.3,1.03,6.3),SLATE,1)
	piece(b+Vector3.UP*1.81,Vector3(5.7,4.91,5.7),tint,2)
	piece(b+Vector3.UP*2.17,Vector3(5.97,.26,5.97),IVORY,1)
	piece(b+Vector3(0,1.32,2.66),Vector3(1.51,2.53,.59),PANEL)
	for side in [-1.,1.]:
		beam(b+Vector3(side*.76,0.,2.98),b+Vector3(side*.76,2.62,2.98),.083,ICE)
	for j in 9:
		var a := .62+j*.63
		var dir := Vector3(sin(a),0,cos(a))
		piece(b+dir*2.83+Vector3.UP*1.62,Vector3(.91,.51,.18),AMBER,0,Vector3(0,a,0))
	piece(b+Vector3.UP*4.19,Vector3(1.53,.36,1.53),SLATE,1)
	beam(b+Vector3.UP*4.,b+Vector3.UP*5.4,.102,FOIL)
	piece(b+Vector3.UP*5.4,Vector3.ONE*.28,ICE,2)

func _port(i: int) -> void:
	var site := base_at(G.axis(i+4))
	villages.append(site)
	for k in 3:
		var at := Vector3((k-1)*7.,0.,-34.+absf(k-1)*2.)
		hut(at,DYES[i])
		block(site,at,3.22)
	var npc := Folk.new()
	site.add_child(npc)
	npc.position = Vector3(0,0,-24.)
	npc.build(i)
	folk.append(npc)
	block(site,npc.position,1.03)
	npc.talk = Thing.put(npc,npc.to_global(Vector3.UP*1.21),"Talk to "+Folk.NAMES[i],field.meet.bind(i),3.48)
	npc.talk.on = false
	for side in [-1.,1.]:
		var p := Vector3(side*10.6,0,-27.)
		block(site,p,.21)
		beam(p,p+Vector3.UP*2.36,.108,STEEL)
		piece(p+Vector3.UP*2.48,Vector3(.45,.5,.45),ICE,2)
		var lamp := OmniLight3D.new()
		site.add_child(lamp)
		lamp.position = p+Vector3(0,2.3,1.63)
		lamp.light_color = Color("ffdfa8")
		lamp.light_energy = 4.
		lamp.omni_range = 10.
	for j in [2,3,1,2][i]:
		var p: Vector3 = [Vector3(-18,0,-19),Vector3(18,0,-19),Vector3(0,0,29)][j]
		var stand := Node3D.new()
		site.add_child(stand)
		stand.position = p
		block(site,p,1.01)
		piece(p+Vector3.UP*.55,Vector3(1.36,1.36,1.36),SLATE,1)
		piece(p+Vector3.UP*1.23,Vector3(1.47,.16,1.47),DYES[i],1)
		if i==0:
			for k in 6: beam(p+Vector3.UP,p+Vector3(sin(k*1.05),2.01,cos(k*1.05)),.24,JADE)
			hoop(p+Vector3(0,1.41,.64),.37,.086,RED,true,16)
		elif i==1:
			for k in j+1: piece(p+Vector3.UP*(2.33+.32*k),Vector3(1.,.12,1.),ICE,1)
		elif i==2:
			piece(p+Vector3.UP*1.82,Vector3(2.39,.26,.6),PORCELAIN)
			for x in [-1.,1.]: piece(p+Vector3(x,2.,0),Vector3(.8,.17,.8),STEEL,1)
		else:
			for k in 4: hoop(p+Vector3.UP*(1.7+k*.23),.62-k*.083,.057,IVORY,true,15)
		lights[i].append(dynamic(stand,Vector3.UP*1.63,Vector3(.77,.84,.77),AMBER,2))
		var title: String = ["Open nursery valve","Strike chime "+str(j+1),"Fix the courier","Silence the mimic"][i]
		var task := Thing.put(stand,stand.to_global(Vector3.UP*1.4),title,field.operate.bind(i,j),3.15)
		task.on = false
		tasks[i].append(task)
		var tag := stencil(p+Vector3.UP*3.33,[["WEST","EAST"],["I","II","III"],["POST"],["ECHO","REPLY"]][i][j],1.9,.31,0.)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	batch(site,2900.)

func haunt(dt: float,n: Vector3) -> void:
	if n.distance_to(G.axis(7))*G.R>92.: return
	var pip = folk[3]
	if field.data.jobs[3]==3: return
	if not heard:
		heard = true
		field.level.hud.tell("Sedge  /  Help me. I can hear myself calling for help.",5.)
		Sfx.ui("ping",-9,.43)
		# Pip runs up from behind the houses to greet the new arrival.
		pip.position = Vector3(-10.8,0,-40.)
		pip.running = true
	if pip.running:
		story += dt
		var dest := Vector3(-10.8,0,-24.) if pip.position.z< -24.01 else Vector3(0,0,-24.)
		pip.position = pip.position.move_toward(dest,dt*5.34)
		pip.position.y = .062*absf(sin(story*14.))
		if floori(story*4.5)>floori((story-dt)*4.5): Sfx.ui("latch",-20.,1.46)
		if pip.position.x==0.:
			pip.running = false
			pip.position.y = 0.
			field.level.hud.tell("Pip  /  Stop screaming. I’m the one with the microphone.",4.)
	if field.data.mimic==1 and field.data.jobs[3]==1:
		near += dt
		if near>2.4:
			near = 0.
			Sfx.ui("ping",-12,.48)
			Controls.buzz(35,.39)
