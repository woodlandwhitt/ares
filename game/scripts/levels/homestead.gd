extends Node
## Buildings belong to planet coordinates, never to the current landing.
const Walk := preload("res://scripts/levels/tidal_walk.gd")
const G := Walk.G
const KIND := ["Oxygen garden","Habitat","Trading post"]
const COST := [[1,0,2,0],[3,1,1,0],[2,2,0,1]]
const CROPS := ["Air reeds","Frost peas","Lantern fruit"]
const LABEL := ["Plant air reeds","Plant frost peas","Plant lantern fruit"]
const GROW := [57.,85.,116.]
var jobs
var world
var sites := []
var roots := []
var handles := []
var beds := []
var _timer := 0.

func setup(j) -> void:
	jobs = j
	world = j.world
	j.data.get_or_add("clock",0.)
	sites = j.data.get_or_add("sites",[])
	for i in sites.size(): _build(i)

func toggle(enabled: bool) -> void:
	for t in handles: t.on = enabled

func _build(i: int) -> void:
	var f: Dictionary = sites[i]
	var n := Walk.read(f.n)
	var root: Node3D = world.base_at(n,Walk.read(f.dir))
	roots.append(root)
	var k := int(f.kind)
	var offset := Vector3.UP*.32
	var width := 4.44 if k==0 else 7.69
	world.piece(Vector3.DOWN*.36,Vector3(width,1.13,width),world.FOIL,1)
	world.piece(Vector3.UP*.22,Vector3(width,.22,width),world.PORCELAIN,1)
	for s in [-1.,1.]:
		for q in [-1.,1.]:
			var b := Vector3(s*width*.31,0,q*width*.31)
			world.beam(b,b-Vector3.UP*3.,.24,world.STEEL)
	if k==0:
		world.piece(offset,Vector3(3.19,.41,2.46),world.FURROW)
		for z in [-1.24,1.24]:
			world.piece(offset+Vector3.BACK*z,Vector3(3.36,.56,.15),world.BRONZE)
		for x in [-1.63,1.63]:
			world.piece(offset+Vector3.RIGHT*x,Vector3(.16,.61,2.5),world.BRONZE)
		world.block(root,Vector3.ZERO,1.91)
	else:
		world.hut(offset,world.DYES[0 if k==1 else 2])
		world.block(root,Vector3.ZERO,3.46)
		if k==2:
			world.beam(Vector3(2.5,.3,1.),Vector3(2.5,7.,1.),.14,world.FOIL)
			for z in 3: world.hoop(Vector3(2.5,6.+z*.47,1.),.78-z*.18,.081,world.ICE)
	world.batch(root,2900.)
	var z := 1.56 if k==0 else 3.14
	var tag: Label3D = world.stencil(Vector3(0,1.98 if k==0 else 3.14,z),KIND[k].to_upper(),2.7,.246,0.,world.ICE)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var handle := Thing.put(root,root.to_global(Vector3(0,1.13,z)),KIND[k],inspect.bind(i),4.35)
	handle.on = jobs.on_foot()
	handles.append(handle)
	beds.append(null)
	_update(i)
	world.layers(root)

func _stage(f: Dictionary) -> int:
	if int(f.crop)<0: return -1
	var duration: float = GROW[int(f.crop)]*(.65 if f.tended else 1.)
	return clampi(floori(3.*(jobs.data.clock-f.planted)/duration),0,3)

func _update(i: int) -> void:
	var f: Dictionary = sites[i]
	if int(f.kind)!=0:
		if int(f.settler)>=0 and beds[i]==null:
			var friend = world.Folk.new()
			roots[i].add_child(friend)
			beds[i] = friend
			friend.position = Vector3(1.43,.35,2.97)
			friend.build(int(f.settler))
			friend.id_tag.text = ["FERN","FLAKE","RIVET","PIP JR."][int(f.settler)]
			friend.scale = Vector3.ONE*.81
			world.block(roots[i],friend.position,.61)
		return
	var stage := _stage(f)
	if roots[i].get_meta("stage",-4)==stage: return
	roots[i].set_meta("stage",stage)
	if beds[i]: beds[i].queue_free()
	beds[i] = Node3D.new()
	roots[i].add_child(beds[i])
	handles[i].label = "Plant garden" if stage<0 else (("Harvest " if stage==3 else "Tend ")+CROPS[int(f.crop)])
	if stage<0: return
	for x in 5:
		for z in 3:
			var p := Vector3((x-2)*.58,.51,(z-1)*.65)
			var tall := .16+.29*stage+.057*sin(x*6.2+z*1.3)
			for s in [-1.,1.]:
				world.beam(p,p+Vector3(.16*s,tall,.064*x-.12),.134,Color("579c56"),2)
			if stage>=2:
				var color_: Color = [world.JADE,world.ICE,world.AMBER][int(f.crop)]
				world.piece(p+Vector3.UP*tall,Vector3.ONE*(.22 if stage==3 else .106),color_,2)
	world.batch(beds[i],580.)
	world.layers(beds[i])

func tick(dt: float) -> void:
	jobs.data.clock += dt
	_timer += dt
	if _timer<1.: return
	_timer = 0.
	for i in sites.size():
		if int(sites[i].kind)==0: _update(i)

func plans(msg := "Faces you, 7 m ahead. On water, builds a floating base.") -> void:
	jobs.menu("plans","BUILD     /     "+G.coords(jobs.walk.here),jobs.manifest(),msg,[
		["Garden   /   1 coil + 2 reeds",place.bind(0)],["Habitat   /   3 coils + lens + reed",place.bind(1)],
		["Trading post   /   2 coils + 2 lenses + pearl",place.bind(2)],["Find my settlement",directory.bind(false,0)],["Back to pack",jobs.pack]])

func place(k: int) -> void:
	var w = jobs.walk
	var forward: Vector3 = -w.pose.z.rotated(w.here,jobs.level.player.yaw)
	var n: Vector3 = (w.here*G.R+forward*7.).normalized()
	if not world.clear(n,4.1) or w.parked.distance_to(n)*G.R<18.6:
		plans("Blocked. Turn away from the ship or leave more room.")
		return
	for drop in jobs.drops.values():
		if n.distance_to(drop.position.normalized())*G.R<4.3:
			plans("A supply cache is in the way. Search it or move over.")
			return
	if not jobs.spend(COST[k]):
		plans("Short on materials. Scan nearby or trade for supplies.")
		return
	sites.append({"n":Walk.write(n),"dir":Walk.write(forward),"kind":k,"crop":-1,"tended":false,"planted":0.,"settler":-1,"paid":jobs.data.clock})
	var i := sites.size()-1
	_build(i)
	jobs.data.home = i
	jobs.save()
	Sfx.ui("power_up",-7)
	jobs.resume(KIND[k]+" built. Walk up to the front and use it.")

func inspect(i: int) -> void:
	if not jobs.on_foot(): return
	var f: Dictionary = sites[i]
	jobs.data.home = i
	var buttons := []
	var head: String = KIND[int(f.kind)].to_upper()
	var msg := ""
	if int(f.kind)==0:
		var stage := _stage(f)
		if stage<0:
			msg = "Starter seeds included. Grow reeds, pearls or lens fruit."
			for j in 3: buttons.append([LABEL[j],plant.bind(i,j)])
		elif stage==3:
			msg = CROPS[int(f.crop)]+" ready to harvest."
			buttons.append(["Bring in the crop",harvest.bind(i)])
		else:
			msg = "%s   /   Growth %d of 3"%[CROPS[int(f.crop)],stage+1]
			if not f.tended: buttons.append(["Water the bed   /   Grow faster",tend.bind(i)])
	elif int(f.kind)==1:
		if int(f.settler)<0:
			msg = "Help a keeper to welcome a member of their family."
			for j in 4:
				if jobs.data.jobs[j]==3: buttons.append(["Invite "+["Fern the otter","Flake the owl","Rivet the crab","Pip Jr."][j],invite.bind(i,j)])
		else:
			msg = "Your resident tends nearby gardens and salvages coils."
			if jobs.data.clock-f.paid>=90.: buttons.append(["Collect 2 coils",collect.bind(i)])
	else:
		msg = "The island traders are on the line."
		buttons.append(["Trade a pearl for 2 coils",trade.bind(i,0)])
		buttons.append(["Trade a pearl for a lens",trade.bind(i,1)])
		buttons.append(["Trade 2 reeds for a pearl",trade.bind(i,2)])
	buttons.append(["Leave",jobs.resume])
	jobs.menu("settle",head,jobs.manifest(),msg,buttons)

func plant(i: int,c: int) -> void:
	var f: Dictionary = sites[i]
	f.crop = c
	f.planted = jobs.data.clock
	f.tended = false
	for owner in sites:
		if int(owner.settler)>=0 and Walk.read(f.n).distance_to(Walk.read(owner.n))*G.R<95.: f.tended = true
	_done(i,"Seeds planted. Come back in a minute or two.")

func harvest(i: int) -> void:
	var f: Dictionary = sites[i]
	if _stage(f)<3: return
	var crop := int(f.crop)
	var k: int = [2,3,1][crop]
	jobs.data.bag[k] += 4 if k==2 else 2
	f.crop = -1
	_done(i,["Gathered four reeds.","Shelled two pearls.","Polished two lenses."][crop])

func tend(i: int) -> void:
	sites[i].tended = true
	_done(i,"Watered. Growth time cut by a third.")

func invite(i: int,j: int) -> void:
	sites[i].settler = j
	sites[i].paid = jobs.data.clock
	for f in sites:
		if int(f.kind)==0 and Walk.read(f.n).distance_to(Walk.read(sites[i].n))*G.R<95.: f.tended = true
	_done(i,"Someone moved in. The gardens within 95 m are watered.")

func collect(i: int) -> void:
	sites[i].paid = jobs.data.clock
	jobs.data.bag[0] += 2
	_done(i,"Two coils from the neighbourhood salvage run.")

func trade(i: int,k: int) -> void:
	if jobs.exchange(k): _done(i,"Deal. "+jobs.manifest())
	else: jobs.resume("No trade. Check the pack for materials.")

func _done(i: int,msg: String) -> void:
	_update(i)
	jobs.save()
	Sfx.ui("latch",-6)
	jobs.resume(msg)

func directory(flying: bool,start: int) -> void:
	var buttons := []
	for i in range(start,mini(start+3,sites.size())):
		var f: Dictionary = sites[i]
		buttons.append(["%02d   %s   %s"%[i+1,KIND[int(f.kind)],G.coords(Walk.read(f.n))],track.bind(i,flying)])
	if sites.size()>3: buttons.append(["More sites",directory.bind(flying,(start+3 if start+3<sites.size() else 0))])
	if flying: buttons.append(["Back to chart",jobs.level._open_chart.bind(false)])
	else: buttons.append(["Back to pack",jobs.pack])
	jobs.menu("homes","MY SETTLEMENTS","Select a site to track." if sites.size() else "No buildings yet. Land, then open PACK and Build.", "Structures stay where you built them.",buttons)

func track(i: int,flying: bool) -> void:
	jobs.data.home = i
	jobs.data.active = -2
	jobs.save()
	if flying: jobs.level._pin(Walk.read(sites[i].n))
	else: jobs.resume("Tracking "+KIND[int(sites[i].kind)]+". Launch to fly there.")
