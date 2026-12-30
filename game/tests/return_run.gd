extends "res://tests/dish_run.gd"
## Actual stick, attitude lock, cruise and brake. Recreate the scene from
## JSON at key checkpoints on both sides of the dimensional jump.
func load_leg(key: String) -> void:
	if is_instance_valid(L):
		L.silence()
		L.queue_free()
		await tick(.09)
		Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
	Controls.release_all()
	L = load("res://scenes/%s.tscn"%key).instantiate()
	add_child(L)
	await tick(.56)
	if not L.practice and not L.run.opened: await tick(3.32)

func use_at(k: Variant,offset := Vector3(0,0,1.87)) -> void:
	var t: Thing = L.targets[k]
	var at := t.global_position
	at.y = L.SITE.y+.064 if L.stage in L.GROUND else .064
	if k in ["pier","depart"]: at.y = L.shore.position.y+.064
	await to(at+offset)
	await tick(.14)
	var d: Vector3 = t.global_position-L.player.cam.global_position
	L.player.face(atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()))
	await tick(.24)
	check(L.player.target==t,"can reach "+t.label)
	await tap("use")

func pressure() -> void:
	for i in 3:
		if L.panel.value<L.panel.pressure():
			Controls.press("jump")
			for j in 148:
				if L.panel.value>=L.panel.pressure()-.03: break
				await get_tree().process_frame
			Controls.release("jump")
		else:
			for j in 156:
				if L.panel.value<=L.panel.pressure()+.03: break
				await get_tree().process_frame
		await tap("use")
		await tick(.52)

func touch_board() -> void:
	var active := Controls.touch_active
	Controls.touch_active = true
	var board: Array = L.panel.tiles.duplicate()
	# Isolate IN while exercising the other tiles, then finish on the inlet.
	L.panel.tiles[0] = 5
	var count := 0
	for i in [11,10,9,8,7,6,5,4,3,2,1,0]:
		var want: int = L.panel.spun(L.panel.tiles[i])
		for down in [true,false]:
			var finger := InputEventScreenTouch.new()
			finger.position = L.panel.get_global_transform_with_canvas()*L.panel.bounds_[i].get_center()
			finger.index = 3
			finger.pressed = down
			get_viewport().push_input(finger,true)
		if L.panel.which==i and L.panel.tiles[i]==want: count += 1
	check(count==12,"each touch turns just its painted tile")
	L.panel.tiles = board
	L.panel._power()
	Controls.touch_active = active

func circuit() -> void:
	for i in 12:
		if L.panel._boot>0. or L.mode!="fix": break
		if i>0:
			Controls.bot_move = Vector2.RIGHT
			await tick(.061)
			Controls.bot_move = Vector2.ZERO
			await tick(.07)
		for spin in 3:
			if L.panel.tiles[i]==L.panel.PIPES[i] or L.panel._boot>0.: break
			await tap("use")
	await tick(.64)

func stars() -> void:
	for i in 3:
		await tick(.13)
		for j in 142:
			var to_star: Vector2 = L.panel.goal-L.panel.sight
			if to_star.length()<.041: break
			Controls.bot_move = to_star.normalized()*Vector2(1,-1)
			await get_tree().process_frame
		Controls.bot_move = Vector2.ZERO
		await tap("use")
		await tick(.58)

func fly(stop := true) -> void:
	var step: String = L.stage
	var index: int = L.run.index
	if not L.drive.assist: await tap("radio")
	if L.drive.velocity.length()<1.: await tick(.78)
	if not L.drive.cruise: await tap("ability")
	for i in 1590:
		if L.mode!="helm" or L.stage!=step or index!=L.run.index: break
		if stop and L.panel.range_m<108.:
			await tap("jump")
			await tick(1.02)
			break
		await get_tree().process_frame
	if stop:
		for i in 231:
			if L.panel.ok and L.hud.action!="": break
			await get_tree().process_frame
		check(L.panel.ok and L.drive.velocity.length()<1.,"hold at "+step+" "+str(index))
		await tap("use")
	else:
		check(L.mode!="helm" or L.stage!=step or L.run.index!=index,"cross "+step+" "+str(index))

func grip(shot: int,lever: int) -> void:
	await reach_shot(shot)
	await tick(L.film.duration*.47)
	var sk: Skeleton3D = L.cabin.crew.gary.skel
	var hand := sk.global_transform*sk.get_bone_global_pose(sk.find_bone("hand_r"))
	var grip_at: Vector3 = L.cabin.arms[lever].to_global(Vector3.UP*(.269 if lever==0 else .345))
	check((hand*Vector3(-.024,.085,.009)).distance_to(grip_at)<.064,"Gary reaches the moving grip "+str(lever))

func _ready() -> void:
	Game.testing = true
	seed(28017)
	Game.settings.difficulty = 1
	Game.settings.quality = 1
	Game.settings.subtitles = true
	Game.progress = {"chapter":"ended","checkpoint":0,"ends":["dead"],"said":[],"heard":[],"back":{},"done":{},"bones":0,
		"wake":{"answer":"keep","first":1,"call":[1,0,2]}}
	await load_leg("sender")
	check(L.film!=null and L.film.shots[1][5]=="arc03" and L.field.visible,"personal message on the lift")
	var opener: Vector3 = L.film.focus.nibs-L.film.cast.nibs.position
	check(opener.y>.5 and opener.y<.72,"lift close-up at Nibs's eye level")
	await reach_shot(8)
	check(L.field.disc.position.distance_to(L.Field.CENTER)<.1 and L.field.hatch.visible,"crash animation settles on the ground")
	await skip()
	check(L.player.free and L.stage=="field","walk out on Mars")
	await tap("ability")
	await tick(.89)
	check(L.visitors[0].walking,"hotel speakers attract empty suits")
	await tap("radio")
	check(not L.visitors[0].walking,"cut the live carrier")
	await use_at(0)
	await use_at(3)
	await load_leg("sender")
	check(L.run.parts==[0] and L.run.tapes==[3] and not L.field.loads[0].visible,"interrupted recovery persists")
	for i in [2,1,4]: await use_at(i)
	check(L.stage=="board" and L.run.evidence.size()==2,"salvage and both staff logs")
	await use_at("board")
	await skip()
	check(L.stage=="cool" and L.cabin.crew.size()==7 and not L.cabin.crew.ares.visible,"only one Ares in the pressure vessel")
	await use_at("cool",Vector3(1.81,0,0))
	await tap("ability")
	check(L.mode=="walk" and L.stage=="cool","back out of a repair")
	await use_at("cool",Vector3(1.81,0,0))
	await pressure()
	check(L.stage=="bus","pressure held in all three bands")
	await load_leg("sender")
	await use_at("bus",Vector3(-1.81,0,0))
	touch_board()
	await circuit()
	check(L.stage=="lens","rotated a live path from input to output")
	await use_at("lens",Vector3(-1.91,0,0))
	await stars()
	check(L.stage=="seat" and L.cabin._lights==3,"followed all three moving optical targets")
	await use_at("seat",Vector3(1.06,0,.52))
	await reach_shot(5)
	await skip()
	check(L.mode=="helm" and L.cabin.pilot.current and not L.field.visible,"launch into Mars orbit")
	Controls.bot_move = Vector2(.72,.65)
	await tick(.46)
	Controls.bot_move = Vector2.ZERO
	var v: Vector3 = L.drive.velocity
	await tap("thumb")
	check(L.orbit.chase.current and v.length()>21. and L.drive.velocity.distance_to(v)<2.,"camera swap keeps inertia")
	await tap("thumb")
	await tap("jump")
	await tick(.45)
	await fly()
	check(L.stage=="beacon" and L.run.index==1,"first beacon")
	await load_leg("sender")
	check(L.stage=="beacon" and L.run.index==1 and L.drive.pos.length()>500.,"reload between beacons")
	await fly()
	await fly()
	check(L.film!=null and L.film.section=="warp","only cut the signal at the carrier")
	await grip(2,1)
	await reach_shot(3)
	check(L.cabin.arms[1].rotation.x>.64 and L.cabin.arms[0].rotation.x<0.,"Gary threw the red lever")
	await reach_shot(7)
	check(L.orbit.holo.visible and L.orbit.sector.visible,"ninth dimension through the windows")
	await skip()
	check(L.stage=="nine" and L._echo()==2,"Nibs answers the old call in reverse")
	await tap("pick1")
	check(L.run.index==0 and L.panel.bar>0.,"wrong knock keeps the reply open")
	await tap("pick3")
	await load_leg("sender")
	check(L.run.index==1 and L._echo()==0,"resume at second echo")
	await tap("pick1")
	await tap("pick2")
	check(L.stage=="out","reverse reply opens a route")
	await fly(false)
	await skip()
	check(L.stage=="fall" and L.drive.velocity.length()>110.,"incoming at speed")
	await tap("jump")
	await tick(3.21)
	await skip()
	check(L.mode=="chart" and Game.progress.sender.answer=="ocean","three legs home interlude")
	await tap("use")
	check(L.over,"continue")
	await _return_trip()
	get_tree().quit(1 if bad else 0)

func _return_trip() -> void:
	await load_leg("coast")
	await skip()
	check(L.orbit.planet.visible and not L.orbit.space.mars.visible,"orbit the ringed ocean world")
	await fly()
	check(L.mode=="descent" and L.shore.cam.current,"cross the cloud deck")
	Controls.bot_move = Vector2.LEFT
	await tick(.7)
	check(L._drift<11.,"steer during descent")
	Controls.bot_move = Vector2.ZERO
	await tap("radio")
	await tick(8.6)
	check(L.panel.ok and absf(L._drift)<.1,"landing assist holds the pad")
	await tap("use")
	await tick(2.8)
	check(L.stage=="pier" and L.player.is_on_floor(),"touchdown on a solid deck")
	await load_leg("coast")
	check(L.stage=="pier" and L.player.cam.current and L.shore.visible,"reload on the pier")
	Controls.bot_move = Vector2.DOWN
	await tick(1.2)
	Controls.bot_move = Vector2.ZERO
	check(L.player.position.z< -18. and L.player.is_on_floor(),"walk from the pad onto the pier")
	await use_at("pier")
	for i in 1200:
		if L.mode=="light": break
		await get_tree().process_frame
	check(L.mode=="light","listen to the previous chapter's message")
	await tap("pick1")
	for i in 860:
		if L.stage=="depart": break
		await get_tree().process_frame
	check(L.run.get("light")=="lamp","leave a light for Okafor")
	await load_leg("coast")
	check(L.stage=="depart" and L.shore.lit,"the lamp stays on after reload")
	await use_at("depart",Vector3(0,0,-1.88))
	await tick(3.36)
	await settle()
	await tick(.26)
	check(L.film!=null and L.film.section=="rise","a second ship leaves the sea")
	await skip()
	await load_leg("coast")
	check(L.stage=="dock" and L.orbit.twin.visible,"reload before docking")
	await fly()
	await skip()
	check(Game.progress.coast.answer=="cable","hard seal")
	await load_leg("double")
	await skip()
	check(not L.cabin.crew.gary.visible and L.cabin.mirror.visible,"set for seven, nobody home")
	await use_at("book",Vector3(-1.6,0,.36))
	await use_at("box",Vector3(.1,0,1.53))
	await reach_shot(2)
	check(L.cabin.crew.gary.is_visible_in_tree() and L.film.cam.current,"see Gary on the live shot")
	await reach_shot(3)
	check(L.cabin.mirror.visible and not L.cabin.crew.gary.visible,"recorded voice returns to the empty ship")
	await skip()
	check(not L.cabin.crew.gary.visible and L.cabin.mirror.visible,"skip restores the empty cabin")
	check(L.mode=="answer" and L.hud.choices.size()==2,"give the recorder a sound")
	await tap("pick1")
	await tick(.28)
	check(L._channel==(0 if L._late==0 else 1),"first audio gap matches the trace")
	await tick(1.35)
	check(L._channel==(2 if L._late==1 else 3),"second audio gap matches the trace")
	await tick(1.37)
	check(L.mode=="sample" and L.panel.bar==1.,"compare the two recordings")
	await tap("pick%d"%(2-L._late))
	check(L._mistakes==1 and L._received==0,"instant copy moves the suit closer")
	for j in 2:
		await tick(3.)
		await tap("pick%d"%(1+L._late))
	check(L.stage=="escape","send two delayed answers")
	await load_leg("double")
	check(L.stage=="escape" and L.run.sound=="snore" and not L.cabin.recorder.visible,"escape checkpoint retains the chosen reply")
	await tap("ability")
	await tick(.74)
	check(L.visitors[0].walking,"the false recording moves the listener")
	await tap("radio")
	await use_at("escape",Vector3(-.8,0,-1.47))
	await tick(4.64)
	check(Game.progress.double.answer=="snore","get back across")
	await load_leg("homeward")
	await grip(3,0)
	await reach_shot(4)
	check(L.cabin.arms[0].rotation.x>.67 and L.cabin.arms[1].rotation.x<0.,"Gary waits and pulls the blue handle")
	await skip()
	await tap("jump")
	await tick(3.06)
	check(L.run.index==1 and L.orbit.twin.visible,"the pursuer mimics our stop")
	await load_leg("homeward")
	await tap("ability")
	await tick(3.36)
	check(L.film!=null and L.film.shots[2][5]=="arc101","Buttons provides the reply")
	await skip()
	await tap("radio")
	await tap("radio")
	check(L._point()==L.HOME,"track the echo instead of Earth")
	await fly()
	await tick(1.82)
	check(L.stage=="mars" and L.orbit.space.mars.visible,"back to Mars")
	await fly()
	await skip()
	check(L.film!=null and L.film.screens.size()==7,"Mission Control got two receipts")
	await skip()
	check(Game.progress.homeward.answer=="mars" and not Game.progress.homeward.has("run"),"seven home")
	await load_leg("free_orbit")
	await tap("use")
	check(L.orbit.system=="tide" and Game.progress.walkabout_current=="homeward" and not Game.progress.sender.has("run"),"free flight leaves campaign progress alone")
	await fly_to_recorder()
	check(Game.progress.flight_log.size()==1 and L._can.serial==3,"recovered a drifting flight recorder")
	var parked: Vector3 = L.drive.pos
	L.drive.hull = 62
	await tap("kit")
	check(L.player.free and L.cabin.visible and not L.cabin.crew.ares.visible,"unbuckle in orbit")
	await use_at("patch",Vector3(1.6,0,.17))
	await pressure()
	check(L.drive.hull==100 and L.player.free,"pressure repair restores the hull")
	await use_at("helm",Vector3(1.06,0,.52))
	check(L.mode=="helm" and L.drive.pos==parked and L.cabin.pilot.current,"same ship position on return to helm")
	L.drive.pos = Vector3(0,0,-1030)
	await tick(.2)
	check(L.hud.action=="DROP","a low pass in free flight offers landing")
	await tap("use")
	await tap("radio")
	await tick(8.74)
	await tap("use")
	await tick(2.8)
	await use_at("pier")
	for i in 1200:
		if L.mode=="light": break
		await get_tree().process_frame
	await tap("pick2")
	for i in 860:
		if L.stage=="depart": break
		await get_tree().process_frame
	check(not L.shore.lit and Game.progress.coast.light=="lamp","free flight can cut the line without rewriting the campaign")
	await use_at("depart",Vector3(0,0,-1.88))
	await tick(3.38)
	check(L.stage=="free" and L.orbit.system=="tide" and L.drive.pos.distance_to(Vector3(0,0,-1030))<.2,"return to the same orbit")
	var drive = L.Drive.new()
	drive.start(Vector3.ZERO,Vector3.FORWARD)
	drive.velocity = Vector3.FORWARD*160.
	drive.invulnerable = 0.
	drive.rocks.append(Vector4(0,0,-18,3))
	drive.step(.064,Vector2.ZERO,Vector2.ZERO,Vector3.FORWARD)
	check(drive.hits==1 and drive.hull<100 and drive.velocity.z>0.,"no tunnelling through debris")

func fly_to_recorder() -> void:
	await tap("radio")
	await tap("ability")
	for i in 980:
		if L.panel.range_m<116.: break
		await get_tree().process_frame
	await tap("jump")
	await tick(3.48)
