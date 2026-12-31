extends Node
const World := preload("res://scripts/world/tide_country.gd")
const Walk := preload("res://scripts/levels/tidal_walk.gd")
const Homes := preload("res://scripts/levels/homestead.gd")
const Pilot := World.Pilot
const G := World.G
const Folk := World.Folk
const JOBS := ["The last lung","Three for home","Return to sender","The owl that answered"]
const OFFER := [
	["The children think the reeds make bubbles for fun.","They grow our air. Can you open both nursery valves?"],
	["My chick is lost in the whiteout. She knows our bells.","Ring III, I, II. Ignore the fourth. That’s Pip, down south."],
	["My courier fell out of the sky with one letter left.","Bring two coils and a lens to the wreck. I’ll pay double."],
	["I borrowed Sedge’s voice. It kept talking after I stopped.","Shut off ECHO, then REPLY. Do not tell it your name."]]
const REMIND := [
	["One valve at each end of the nursery.","Follow the amber lamps."],
	["Ring bell III first, then I, then II. Once each.","Get it wrong and the gulls come instead."],
	["Search the striped cases. I also trade parts for pearls.","The courier is by the west lamp."],
	["The west mirror first. East second.","If you hear your mother, she’s lying. Mine hates phones."]]
const THANKS := [
	["That smell? Rain. We haven’t had it for eleven years.","Take these cuttings. You can grow a garden anywhere."],
	["There. That whistle after the second bell. She heard you.","Keep the echo lens. If Pip asks, I’m still taller."],
	["The letter’s for somebody on Mars. Signed in your hand.","It says ‘Don’t send the ship.’ Still want me to post it?"],
	["I sent Sedge an apology. Something sent it back.","It had my baby teeth inside. Owls don’t have teeth."]]
const AFTER := [
	["We named a reed after Gary.","It falls over whenever someone mentions the lever."],
	["My chick’s home. Pip sent a fruit basket.","Every apple has the same little bite out of it."],
	["I’ve been staring at this new envelope for an hour.","It says ‘Open yesterday.’"],
	["Sedge thinks I took up running to get fit.","You’ve heard what’s behind me."]]
const FINDS := ["Coil","Lens","Reed","Pearl","Survey case","Postal lockbox"]
const PRIZES := ["Brass sextant","Tin whale","Marsh’s key","Blue postmark","Salt compass","Wind-up seal"]
const BELLS := [2,0,1]
const GRID := 24.
var world := World.new()
var walk := Walk.new()
var homes := Homes.new()
var level
var data: Dictionary
var page := ""
var title := ""
var line1 := ""
var line2 := ""
var options := []
var speaker := -1
var drops := {}
var _last := Vector3.INF
var _refresh := 0.
var _scan := 0.
var _cycle := 0
var _loot_target: Thing
var _face := Vector2.ZERO
var _vegetation := {}

func build(l) -> void:
	level = l
	data = Game.progress.get_or_add("tide_free",{}) if l.practice else l.book.get_or_add("tide_log",{})
	for key in ["valves","notes","mimic","active","found","home"]:
		data[key] = int(data.get(key,-1 if key in ["active","home"] else 0))
	data.bag = data.get("bag",[4,1,3,0]).map(func(x): return int(x))
	data.jobs = data.get("jobs",[0,0,0,0]).map(func(x): return int(x))
	data.relics = data.get("relics",[]).map(func(x): return int(x))
	data.get_or_add("taken",{})
	data.get_or_add("fins",false)
	data.get_or_add("lens",false)
	data.get_or_add("post","")
	l.orbit.ports.add_child(world)
	world.build(self)
	add_child(walk)
	walk.setup(l,world)
	add_child(homes)
	homes.setup(self)
	refresh()

func save() -> void:
	walk.record()
	Game.save()

func on_foot() -> bool:
	return level.stage=="roam" and level.player.pilot==walk

func refresh() -> void:
	homes.toggle(on_foot())
	for i in 4:
		world.folk[i].talk.on = on_foot()
		for j in world.tasks[i].size():
			var lit: bool = int(data.jobs[i])>=2
			if i==0: lit = (int(data.valves)&(1<<j))!=0
			if i==1: lit = BELLS.find(j)<int(data.notes)
			if i==3: lit = j<int(data.mimic)
			world.tasks[i][j].on = on_foot() and data.jobs[i]==1 and (not lit or i==1)
			world.lights[i][j].material_override = world.coat(world.ICE if lit else world.AMBER)

func begin() -> void:
	walk.start()
	_last = Vector3.INF
	_scan = 0.
	refresh()
	_supplies()
	resume("Breathable air   •   Visor open   •   Scan for supplies")

func end() -> void:
	walk.stop()
	_loot_target = null
	for k in drops: drops[k].queue_free()
	drops.clear()
	for k in _vegetation: _vegetation[k].queue_free()
	_vegetation.clear()
	refresh()
	level.hud.list = []
	level.hud.point_at = null

func resume(message := "") -> void:
	if speaker>=0:
		world.folk[speaker].engaged = false
		world.folk[speaker].hush()
		level.player.face(_face.x,_face.y)
	speaker = -1
	page = ""
	level.hud.choices.clear()
	level.hud.choice_rects.clear()
	level.mode = "walk"
	level.panel.mode = "hike"
	level.player.seated = false
	level.player.free = true
	level.player.looking = true
	level._sync()
	Controls.release_all()
	_refresh = 0.
	if message!="": level.hud.tell(message,4.)

func menu(kind: String,head: String,a: String,b: String,buttons: Array) -> void:
	page = kind
	title = head
	line1 = a
	line2 = b
	options = buttons
	level._hold("journal")
	level.panel.mode = "journal"
	level.hud.choose(buttons.map(func(entry): return entry[0]))

func meet(i: int) -> void:
	if not on_foot() or level.mode!="walk": return
	speaker = i
	var npc = world.folk[i]
	npc.engaged = true
	_face = Vector2(level.player.yaw,level.player.pitch)
	var d: Vector3 = npc.skull.global_position-level.player.eye()
	level.player.face(atan2(-d.x,-d.z)-.73,atan2(d.y,Vector2(d.x,d.z).length())-.04)
	var head: String = Folk.NAMES[i].to_upper()+"     /     "+Folk.ROLES[i]
	var words: Array = [OFFER,REMIND,THANKS,AFTER][data.jobs[i]][i].duplicate()
	var buttons := []
	match int(data.jobs[i]):
		0: buttons.append(["Accept   /   "+JOBS[i],accept_job.bind(i)])
		1: buttons.append(["Track this job",track.bind(i)])
		2:
			if i==2:
				buttons.append(["Post it to Mars",finish.bind(i,"send")])
				buttons.append(["Keep the letter here",finish.bind(i,"hold")])
			else: buttons.append(["Collect payment",finish.bind(i,"")])
		3:
			if i==2: words[0] = "Our warning came back marked DELIVERED." if data.post=="send" else "The letter’s still sealed. It gets heavier every night."
	buttons.append(["Barter with "+Folk.NAMES[i],barter])
	buttons.append(["Leave",resume])
	menu("talk",head,words[0],words[1],buttons)
	var said := "own%d%d"%[i,int(data.jobs[i])]
	if i==2 and data.jobs[2]==3 and data.post!="send": said = "own24"
	npc.speak(said)

func accept_job(i: int) -> void:
	if data.jobs[i]!=0: return
	data.jobs[i] = 1
	refresh()
	track(i)

func track(i: int) -> void:
	data.active = i
	_scan = 0.
	save()
	resume(objective(i))

func finish(i: int,post: String) -> void:
	if data.jobs[i]!=2: return
	data.jobs[i] = 3
	data.bag[3] += 3 if i==2 else 2
	var note: String
	match i:
		0:
			data.bag[2] += 3
			note = "Reedbank is breathing again. +3 reeds and 2 pearls."
		1:
			data.lens = true
			note = "Sedge heard her chick answer. Echo scanner fitted. +2 pearls."
		2:
			data.post = post
			data.bag[0] += 2
			note = ("Brass sent our warning." if post=="send" else "Brass locked our warning away.")+" +2 coils and 3 pearls."
		3:
			data.bag[1] += 3
			note = "Pip went quiet. The footsteps didn’t. +3 lenses and 2 pearls."
	level.run.evidence.append(note)
	data.active = -1
	for j in 4:
		if data.jobs[j] in [1,2]:
			data.active = j
			break
	refresh()
	save()
	Sfx.ui("power_up",-8)
	resume(note)

func objective(i: int) -> String:
	if data.jobs[i]==0: return "Meet "+Folk.NAMES[i]+" at "+Pilot.NAMES[i+4]
	if data.jobs[i]==2: return "Report back to "+Folk.NAMES[i]
	if data.jobs[i]==3: return JOBS[i]+"   /   Complete"
	if i==0: return "Open both valves   /   %d of 2"%(0 if data.valves==0 else 1)
	if i==1: return "Ring III, I, II   /   Next bell %d"%(BELLS[data.notes]+1)
	if i==3: return "Silence the west mirror" if data.mimic==0 else "Silence the east mirror"
	return "Fix courier   /   2 coils and 1 lens"

func operate(i: int,j: int) -> void:
	if not on_foot() or level.mode!="walk" or data.jobs[i]!=1: return
	data.active = i
	_scan = 0.
	var msg := ""
	match i:
		0:
			data.valves = int(data.valves)|(1<<j)
			if data.valves==3: data.jobs[0] = 2
			Sfx.ui("breaker",-7)
		1:
			Sfx.ui("ping",-5,[.71,.96,1.31][j])
			if j==BELLS[data.notes]: data.notes += 1
			else:
				data.notes = 1 if j==2 else 0
				msg = "Only the gulls answered. Try III, I, II."
			if data.notes==3: data.jobs[1] = 2
		2:
			if not spend([2,1,0,0]):
				level.hud.tell("Need 2 coils and a lens. Search cases or trade with Brass.",4.)
				return
			data.jobs[2] = 2
			Sfx.ui("ignition",-7)
		3:
			if j!=data.mimic:
				level.hud.tell("It knows your name. Shut off ECHO first.",3.)
				return
			data.mimic += 1
			if data.mimic==2: data.jobs[3] = 2
			else: msg = "Your own voice whispers from the east mirror. ‘I got here first.’"
			Sfx.ui("breaker",-7,.57)
			Controls.buzz(99,.65)
	refresh()
	save()
	level.hud.tell(msg if msg!="" else objective(i),4.)

func pack() -> void:
	var gear := "Swim fins" if data.fins else "Standard kit"
	if data.lens: gear += " + Echo scanner"
	menu("pack","FIELD PACK     /     %d%% HULL"%level.drive.hull,manifest(),gear+"     /     %d of 6 keepsakes"%data.relics.size(),[
		["Jobs and bearings",jobs],["Make gear or patch hull",bench],["Build a settlement",homes.plans],
		["Return to the ship",recover],["Close",resume]])

func recover() -> void:
	walk.spawn()
	_last = Vector3.INF
	_scan = 0.
	level.player.face(PI,-.095)
	save()
	resume("Use the ladder to return to the pier." if level.run.get("mooring",false) else "At the hatch. Use it to launch.")

func manifest() -> String:
	return "Coils %d     •     Lenses %d     •     Reeds %d     •     Pearls %d"%data.bag

func collection() -> void:
	var row := []
	for i in 6: row.append(PRIZES[i] if i in data.relics else "—")
	menu("relics","KEEPSAKES     /     %d LOCKERS SEARCHED"%data.found,
		"   •   ".join(row.slice(0,3)),"   •   ".join(row.slice(3)),[["Back to pack",pack],["Close",resume]])

func jobs() -> void:
	var choices := []
	for i in 4: choices.append([Folk.NAMES[i]+"   /   "+objective(i),track.bind(i)])
	choices.append(["Back to pack",pack])
	menu("jobs","ISLAND JOBS     /     %d OF 4"%data.jobs.count(3),"Choose a bearing to follow on foot.",
		"For longer trips, fly there using MAP and Settlements.",choices)

func spend(cost: Array) -> bool:
	for i in 4:
		if data.bag[i]<cost[i]: return false
	for i in 4: data.bag[i] -= cost[i]
	return true

func bench(message := "Materials are spent only when the work is done.") -> void:
	var choices := []
	if not data.fins: choices.append(["Swim fins   /   2 reeds + 1 coil",make_gear.bind(0)])
	if not data.lens: choices.append(["Echo scanner   /   2 lenses + 1 coil",make_gear.bind(1)])
	choices.append(["Hull patch +35   /   2 coils",make_gear.bind(2)])
	choices.append(["Open keepsake case",collection])
	choices.append(["Back to pack",pack])
	menu("bench","WORKBENCH     /     %d%% HULL"%level.drive.hull,manifest(),message,choices)

func make_gear(i: int) -> void:
	if i==2 and level.drive.hull>=100:
		bench("Hull already sealed. Your coils are safe.")
		return
	if not spend([[1,0,2,0],[1,2,0,0],[2,0,0,0]][i]):
		bench("Missing parts. Scan the coast or barter with a resident.")
		return
	if i==0: data.fins = true
	if i==1: data.lens = true
	if i==2:
		level.drive.hull = mini(100,level.drive.hull+35)
		level.run.hull = level.drive.hull
	Sfx.ui("latch",-6)
	save()
	bench(["Fins fitted. You swim faster.","Echo scanner fitted. Wider search and six bearings.","Hull patched."][i])

func barter(message := "Trade a pearl for parts, or exchange two reeds.") -> void:
	if page!="trade": world.folk[speaker].speak("own%d5"%speaker)
	menu("trade",Folk.NAMES[speaker].to_upper()+"     /     BARTER",manifest(),message,[
		["Buy 2 coils   /   1 pearl",swap.bind(0)],["Buy a lens   /   1 pearl",swap.bind(1)],
		["Trade 2 reeds for a pearl",swap.bind(2)],["Leave",resume]])

func exchange(i: int) -> bool:
	if not spend([[0,0,0,1],[0,0,0,1],[0,0,2,0]][i]): return false
	var k: int = [0,1,3][i]
	data.bag[k] += 2 if i==0 else 1
	return true

func swap(i: int) -> void:
	if not exchange(i):
		barter("Nothing traded. You need more "+("reeds." if i==2 else "pearls."))
		return
	Sfx.ui("click_on",-8)
	save()
	barter(["Two copper coils. Keep them dry.","One polished lens.","One tide pearl."][i])

func _spawn(id: String,n: Vector3,seed_: int) -> void:
	var item := Node3D.new()
	var kind := seed_%6
	if kind==0 and G.height(n)<0.: kind = 4
	world.cache.add_child(item)
	item.transform = Transform3D(G.basis_at(n,Vector3.UP),G.point(n))
	var tint: Color = [world.BRONZE,world.ICE,world.JADE,world.IVORY,world.FOIL,world.SLATE][kind]
	if kind>=4:
		world.dynamic(item,Vector3.UP*.39,Vector3(1.06,.73,.69),tint)
		for s in [-1.,1.]: world.dynamic(item,Vector3(.34*s,.42,0),Vector3(.087,.77,.72),world.AMBER)
		world.dynamic(item,Vector3.UP*.77,Vector3(1.09,.15,.76),world.PANEL)
	elif kind==2:
		for j in 5:
			var axis := Vector3(sin(j*1.26),0.,cos(j*1.26))
			var leaf := world.dynamic(item,axis*.19+Vector3.UP*.43,Vector3(.19,1.37,.22),tint,2)
			leaf.rotation = axis.cross(Vector3.UP)*-.48
	else:
		world.dynamic(item,Vector3.UP*.21,Vector3(.92,.42,.92),world.SLATE,1)
		world.dynamic(item,Vector3.UP*.54,Vector3.ONE*.61,tint,2 if kind==3 else 1)
	world.dynamic(item,Vector3.UP*.99,Vector3(.18,.18,.18),world.ICE,2)
	world.layers(item)
	var node := Thing.put(item,item.to_global(Vector3.UP*.75),"Search "+FINDS[kind].to_lower(),pickup.bind(id,kind,seed_),3.26)
	drops[id] = item
	item.set_meta("thing",node)

func _grove(id: String,n: Vector3,salt: int) -> void:
	if G.height(n)<1. or not world.clear(n,3.): return
	var site := world.base_at(n)
	_vegetation[id] = site
	var kind := G.climate(n,G.height(n))
	var r := RandomNumberGenerator.new()
	r.seed = salt
	var tint: Color = [Color("4c883f"),Color("afddee"),Color("844996"),Color("a89576")][kind]
	for j in 12:
		var base := Vector3(r.randf_range(-5.,5.),0.,r.randf_range(-5.,5.))
		var u := (site.transform*base).normalized()
		base.y = G.height(u)-G.height(n)-.16
		for k in 3:
			var size_ := r.randf_range(.49,1.54)
			var end := base+Vector3(sin(j+k*2.2)*.43,size_,cos(j+k*2.2)*.43)
			world.beam(base,end,.44 if kind==1 else .131,tint,0 if kind==1 else 2)
			if kind==2: world.piece(end,Vector3.ONE*.119,world.ICE,2)
	world.batch(site,108.)
	world.layers(site)

func _supplies() -> void:
	var n := walk.here
	if _last.distance_to(n)*G.R<8.: return
	_last = n
	var radius := 91. if data.lens else 62.
	for id in drops.keys():
		if drops[id].position.normalized().distance_to(n)*G.R>radius+13.: _remove(id)
	for id in _vegetation.keys():
		if _vegetation[id].position.normalized().distance_to(n)*G.R>101.:
			_vegetation[id].queue_free()
			_vegetation.erase(id)
	# A fixed three-dimensional grid has no longitude seam or polar singularity.
	var cell := Vector3i((n*G.R/GRID).round())
	var span := 5 if data.lens else 3
	for x in range(-span,span+1):
		for y in range(-span,span+1):
			for z in range(-span,span+1):
				var c := cell+Vector3i(x,y,z)
				var p := Vector3(c)*GRID
				if absf(p.length()-G.R)>GRID*.44: continue
				var id := "%d.%d.%d"%[c.x,c.y,c.z]
				var seed_ := absi(hash(id))
				p += Vector3(seed_%13-6,(seed_>>6)%13-6,(seed_>>11)%13-6)
				var u := p.normalized()
				if u.distance_to(n)*G.R>radius or u.distance_to(walk.parked)*G.R<17.: continue
				if not _vegetation.has(id): _grove(id,(p+Vector3(9,6,8)).normalized(),seed_)
				if drops.has(id) or data.taken.has(id): continue
				if world.clear(u,1.35): _spawn(id,u,seed_)

func _remove(id: String) -> void:
	var t: Thing = drops[id].get_meta("thing")
	if t==_loot_target:
		_loot_target = null
		_scan = 0.
	t.on = false
	drops[id].queue_free()
	drops.erase(id)

func pickup(id: String,kind: int,seed_: int) -> void:
	if not on_foot() or level.mode!="walk" or not drops.has(id) or data.taken.has(id): return
	var goods := [0,0,0,0]
	if kind<4: goods[kind] = 1+(seed_>>7)%2
	else:
		goods = [1+(seed_>>4)%2,1,0,0]
		goods[2+(seed_>>8)%2] = 1
	data.taken[id] = true
	var reward := []
	for i in 4:
		data.bag[i] += goods[i]
		if goods[i]>0: reward.append("+%d %s"%[goods[i],FINDS[i].to_lower()])
	if kind>=4:
		data.found += 1
		var relic := (seed_>>12)%6
		if relic not in data.relics:
			data.relics.append(relic)
			reward.append(PRIZES[relic])
	_remove(id)
	level.player.target = null
	level.hud.tell("   •   ".join(reward),3.6)
	Sfx.ui("latch" if kind>=4 else "click_on",-7)
	Controls.buzz(29,.47)
	save()

func scan() -> void:
	var nearby := drops.values()
	if nearby.is_empty():
		level.hud.tell("No returns here. Swim or hike a little farther.",3.)
		return
	nearby.sort_custom(func(a,b): return a.position.normalized().distance_squared_to(walk.here)<b.position.normalized().distance_squared_to(walk.here))
	_cycle = (_cycle+1)%mini(nearby.size(),6 if data.lens else 3) if _scan>0. else 0
	_loot_target = nearby[_cycle].get_meta("thing")
	_scan = 45.
	_refresh = 0.
	Sfx.ui("ping",-8)
	level.hud.tell(_loot_target.label+"   /   Scan again to switch",2.6)

func _job_target(i: int) -> Thing:
	if data.jobs[i]==1:
		if i==0: return world.tasks[0][1 if int(data.valves)&1 else 0]
		if i==1: return world.tasks[1][BELLS[data.notes]]
		if i==3: return world.tasks[3][data.mimic]
		return world.tasks[2][0]
	return world.folk[i].talk

func goal() -> Thing:
	if _scan>0. and is_instance_valid(_loot_target): return _loot_target
	if data.active==-2 and data.home>=0: return homes.handles[data.home]
	if data.active>=0: return _job_target(data.active)
	for i in 4:
		if walk.here.distance_to(G.axis(i+4))*G.R<110.: return _job_target(i)
	return walk.hatch

func tick(dt: float) -> void:
	world.haunt(dt,walk.here)
	_refresh -= dt
	_scan = maxf(0.,_scan-dt)
	if _refresh>0.: return
	_refresh = .17
	_supplies()
	var tracked := goal()
	level.hud.point_at = tracked
	level.hud.point_t = 0. if level.player.target==tracked else 1.18
	level.panel.caption = tracked.label
	level.panel.range_m = walk.here.angle_to(world.to_local(tracked.global_position).normalized())*G.R
	level.panel.status = "SWIM" if walk.swim else G.BIOME[G.climate(walk.here,G.height(walk.here))].to_upper()
