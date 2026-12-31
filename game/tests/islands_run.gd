extends "res://tests/ocean_run.gd"

func _ready() -> void:
	Game.testing = true
	Controls.touch_active = true
	Game.progress = {"chapter":"ended","checkpoint":0,"ends":["dead"],"said":[],"heard":[],"back":{},"done":{},"bones":0}
	await load_leg("coast")
	await skip()
	var globe: Node = L.orbit.planet
	var n := Vector3(.47,-.19,.77).normalized()
	for k in 160:
		if L.Jobs.G.height(n)<-12. and L.tides.world.clear(n,25.): break
		n = n.rotated(Vector3.UP,.09)
	L.drive.pos = L.Orbit.TIDE+n*(L.Pilot.R+17400.)
	L.drive.attitude = L.Jobs.G.basis_at(n,Vector3.UP)
	await tick(.2)
	await press_button("use")
	await tap("pick6")
	check(L.mode=="worldmap" and L.panel.map_rect.has_area(),"open chart on a phone")
	var uv := Vector2(.31,.648)
	var p: Vector2 = L.panel.get_global_transform_with_canvas()*(L.panel.map_rect.position+L.panel.map_rect.size*uv)
	finger(p,true)
	finger(p,false)
	await tick(.16)
	p = L.panel.get_global_transform_with_canvas()*L.panel.map_ok.get_center()
	finger(p,true)
	finger(p,false)
	await tick(.16)
	check(L.mode=="helm" and L.ocean.nav==8 and L.ocean.pin.distance_to(L.panel._axis(uv))<.001,"pick arbitrary coordinates")
	L.player.air = .2
	L.player.breathing_out = true
	check(L.hud.touch.buttons.land[3] and L.hud.action=="MAP","land and chart available above open water")
	await press_button("land")
	check(L.settling and L.mode=="helm","high landing retains the controls")
	await press_button("jump")
	check(not L.settling and L.mode=="helm","abort with the brake")
	await press_button("land")
	var elapsed := 0.
	var hottest := 0.
	var cloud := false
	for k in 2400:
		if L.mode!="helm": break
		L._fly(.05)
		hottest = maxf(hottest,L.ocean.heat)
		elapsed += .05
		if absf(L.Pilot.height(L.drive.pos)-2580.)<70.: cloud = true
	check(elapsed>60. and cloud and hottest>.26,"sustained atmospheric entry with heating and clouds")
	await _wait_mode("walk")
	if L.stage!="roam":
		check(false,"off-port landing")
		get_tree().quit(1)
		return
	check(L.tides.walk.parked.distance_to(n)*L.Pilot.R<2. and L.tides.walk.pontoon.visible,"splash down at the selected coordinates")
	check(L.orbit.planet==globe and globe.is_visible_in_tree(),"same globe at sea")
	var start: Vector3 = L.tides.walk.here
	Controls.bot_move = Vector2.DOWN
	await tick(3.12)
	Controls.bot_move = Vector2.ZERO
	check(L.tides.walk.here.distance_to(start)*L.Pilot.R>9.,"swim away from the ship")
	check(not L.hud.helmet and not L.player.breathing_out and L.player.air>.99,"breathable atmosphere opens visor and fills reserve")
	await press_button("radio")
	check(is_instance_valid(L.tides._loot_target),"scan for wild loot")
	var find_: Thing = L.tides.goal()
	var id = L.tides.drops.find_key(find_.get_parent())
	await walk_to(find_)
	check(L.tides.data.taken.has(id),"search and bank the indicated item")
	var at: Vector3 = L.tides.walk.here
	await load_leg("coast")
	check(L.stage=="roam" and L.tides.walk.here.distance_to(at)*L.Pilot.R<2. and L.tides.data.taken.has(id) and not L.tides.drops.has(id),"offshore save and no duplicate salvage")
	L.tides.data.bag = [17,9,11,5]
	L.drive.hull = 49
	await tap("ability")
	await tap("pick2")
	await tap("pick1")
	check(L.tides.data.fins and L.tides.data.bag==[16,9,9,5],"craft fins from the pack")
	await tap("pick2")
	check(L.drive.hull==84 and L.run.hull==84 and L.tides.data.bag[0]==14,"consume coils to repair the parked ship")
	await tap("pick4")
	await tap("pick5")
	await construct(0)
	await walk_to(L.tides.homes.handles[0])
	await tap("pick1")
	check(L.tides.homes.sites[0].crop==0,"plant air reeds at a chosen sea coordinate")
	await load_leg("coast")
	var farm = L.tides.homes
	check(farm.sites.size()==1 and farm.sites[0].crop==0,"restore the planted floating garden")
	farm.tick(62.)
	await walk_to(farm.handles[0])
	var reeds: int = L.tides.data.bag[2]
	await tap("pick1")
	check(L.tides.data.bag[2]==reeds+4 and farm.sites[0].crop==-1,"harvest only after growth")
	await launch()
	check(L.tides.walk.parked.distance_to(n)*L.Pilot.R<2. and L.drive.hull==84,"keep landing coordinates and repair on lift-off")
	for i in 4:
		await settlement(i)
		if i==3: await tick(5.51)
		await talk(i)
		if i==2:
			await tap("pick2")
			var before: int = L.tides.data.bag[3]
			await tap("pick1")
			check(L.tides.data.bag[3]==before-1,"barter pearls for parts")
			await tap("pick4")
			await talk(i)
		await tap("pick1")
		check(L.tides.data.jobs[i]==1 and L.tides.data.active==i,"accept job "+str(i))
		if i==1:
			await walk_to(L.tides.world.tasks[1][0])
			check(L.tides.data.notes==0,"wrong bell allows another attempt")
		for j in [2,3,1,2][i]:
			if i==1 and j<2:
				# The rear bell is beyond the saucer. Walk around its port wing.
				for z in ([-7,19,28] if j==0 else [25,5,-12]):
					var waypoint: Vector3 = L.tides.world.villages[1].transform*Vector3(-22,0,z)
					await approach(waypoint.normalized())
			await walk_to(L.tides.goal())
			if i==0 and j==0:
				await load_leg("coast")
				check(L.tides.data.valves==1 and L.tides.goal()==L.tides.world.tasks[0][1],"resume at the remaining valve")
		await talk(i)
		await tap("pick2" if i==2 else "pick1")
		check(L.tides.data.jobs[i]==3,"finish job "+str(i))
		await launch()
	check(L.Pilot.normal(5).dot(L.Pilot.normal(7))<-.9999 and L.tides.data.mimic==2,"nemesis at the antipode")
	check(L.tides.data.lens and L.tides.data.post=="hold","scanner and courier decision persist")
	check(L.run.sites.is_empty() and L.ocean.active and L.mode=="helm","optional jobs preserve story port progress")
	await press_button("use")
	await tap("pick6")
	L.tides.homes.directory(true,0)
	await tap("pick1")
	check(L.ocean.nav==8 and L.ocean.pin.distance_to(n)*L.Pilot.R<100.,"navigate back to the player's own building")
	var wild := Vector3(.2,.1,.8).normalized()
	for k in 200:
		if L.Jobs.G.height(wild)>25. and L.tides.world.clear(wild,40.): break
		wild = wild.rotated(Vector3.RIGHT,.09)
	L.drive.pos = L.Orbit.TIDE+wild*(L.Pilot.R+L.Jobs.G.height(wild)+30.)
	L.drive.velocity = Vector3.ZERO
	L.drive.attitude = L.Jobs.G.basis_at(wild,Vector3.UP)
	L.ocean.enter(L.drive)
	await tick(.15)
	await press_button("land")
	await _wait_mode("walk")
	check(L.tides.walk.parked.distance_to(wild)*L.Pilot.R<1. and not L.tides.walk.swim,"unmarked inland touchdown")
	await construct(1)
	await walk_to(L.tides.homes.handles[1])
	await tap("pick1")
	check(L.tides.homes.sites[1].settler==0,"recruit an otter for the new settlement")
	await construct(2)
	await load_leg("coast")
	check(L.tides.homes.sites.size()==3 and L.tides.homes.beds[1]!=null,"habitat resident and trading post survive reload")
	await load_leg("free_orbit")
	check(L.tides.data.jobs==[0,0,0,0] and Game.progress.coast.tide_log.jobs==[3.,3.,3.,3.],"free flight and campaign are separate")
	get_tree().quit(1 if bad else 0)

func construct(k: int) -> void:
	var total: int = L.tides.homes.sites.size()
	for j in 16:
		L.player.face(j*PI/8.,-.13)
		await press_button("ability")
		await tap("pick3")
		await tap("pick%d"%(k+1))
		if L.tides.homes.sites.size()>total: break
		await tap("pick5")
		await tap("pick5")
	check(L.tides.homes.sites.size()==total+1,"place "+L.tides.homes.KIND[k])

func launch() -> void:
	await press_button("ability")
	check(L.tides.page=="pack","touch opens the field pack")
	await tap("pick4")
	await tick(.29)
	check(L.player.target==L.tides.walk.hatch,"hatch is accessible")
	await tap("use")
	await tick(2.8)
	check(L.mode=="helm" and L.ocean.active and L.player.pilot==null,"return to the helm above the landing point")

func settlement(i: int) -> void:
	await press_button("use")
	await tap("pick5")
	check(L.mode=="villages","map lists animal settlements")
	await tap("pick%d"%(i+1))
	check(L.ocean.nav==i+4,"set course for "+L.Pilot.NAMES[i+4])
	await tap("ability")
	for j in 5300:
		if L.hud.action=="LAND": break
		L._fly(.05)
	check(L.hud.action=="LAND" and L.Pilot.distance(L.drive.pos,i+4)<18.,"fly to settlement "+str(i))
	await press_button("use")
	await tick(2.9)
	check(L.stage=="roam" and not L.tides.walk.swim,"arrive on dry ground")

func talk(i: int) -> void:
	await walk_to(L.tides.world.folk[i].talk)
	check(L.tides.speaker==i and L.mode=="journal","talk to "+L.Jobs.Folk.NAMES[i])

func walk_to(t: Thing) -> void:
	var w = L.tides.walk
	var dir: Vector3 = L.tides.world.to_local(t.global_position).normalized()
	await approach(dir)
	var offset: Vector3 = t.global_position-L.player.cam.global_position
	L.player.face(atan2(-offset.x,-offset.z),atan2(offset.y,Vector2(offset.x,offset.z).length()))
	await tick(.14)
	check(L.player.target==t,"walk to "+t.label+" at %.1f m"%offset.length())
	if L.player.target!=t:
		print("blocked at ",w.here," goal ",dir," current ",L.mode," ",L.player.target)
		get_tree().quit(1)
		return
	await press_button("use")

func approach(dir: Vector3) -> void:
	var w = L.tides.walk
	for k in 1380:
		var d: Vector3 = w.pose.transposed()*dir
		var dist: float = w.here.angle_to(dir)*L.Pilot.R
		if dist<2.42: break
		if k%14==0:
			L.player.yaw = atan2(-d.x,-d.z)
			var heading := dir.slide(w.here).normalized()
			var ahead: Vector3 = (w.here*L.Pilot.R+heading*1.28).normalized()
			if dist>3.3 and (ahead.distance_to(w.parked)*L.Pilot.R<14.1 or not w.world.clear(ahead,.4)):
				L.player.yaw += 1.28
		Controls.bot_move = Vector2.DOWN*minf(1.,dist*.23)
		await get_tree().process_frame
	Controls.bot_move = Vector2.ZERO
	await tick(.25)
