extends "res://tests/basin_run.gd"
## Work the controls, reload the actual save data and play all three replies.

func load_case() -> void:
	if is_instance_valid(L):
		L.silence()
		L.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
	L = load("res://scenes/dream.tscn").instantiate()
	add_child(L)
	await tick(0.5)

func tap(key: String) -> void:
	Controls.press(key)
	await tick(0.075)
	Controls.release(key)
	await tick(0.075)

func use_item(t: Thing, offset := Vector3(0,0,1.95)) -> void:
	await to(Vector3(t.position.x,0.075,t.position.z)+offset)
	await tick(0.15)
	var d: Vector3 = t.position-L.player.cam.global_position
	L.player.face(atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()))
	await tick(0.23)
	check(L.player.target==t,"can reach "+t.label)
	await tap("use")

func cycle(dest: int) -> void:
	for i in 5:
		if L.phase==dest and not Radio.busy():
			break
		await tap("ability")
		await tick(1.0)
	check(L.phase==dest and L.hud.lids==0 and L.player.free and L.set_.sets[dest].visible,"blink to "+str(dest))

func cross(i: int, home := false) -> void:
	var door: Vector3 = L._door(i,home)
	var sign_z := 1.0 if home else -1.0
	var z: float = L.SetPiece.DIVIDES[i]
	await to(Vector3(door.x,0.06,z-1.65*sign_z))
	await cycle(int(L.run.need[i]))
	var which := i*3 + int(L.run.lanes[i])
	check(not L.set_.shutters[which].visible and L.set_.shutters[which].collision_layer==0,"teal gate releases collision")
	L.player.face(PI if home else 0)
	Controls.bot_move = Vector2(0,1)
	for frame in 225:
		if (L.player.position.z-z)*sign_z>1.36:
			break
		await get_tree().physics_frame
	Controls.bot_move = Vector2.ZERO
	await tick(0.16)
	check((L.player.position.z-z)*sign_z>1.16,"walk through door %d"%i)

func _ready() -> void:
	Game.testing = true
	Game.settings.difficulty = 1
	Game.settings.reduced_flash = true
	Game.settings.volume = 0.0
	Game.progress = {"chapter":"aboard","checkpoint":1,"done":{"lost_nibs":true,"dozed":3,"awake":1},
		"ends":["dead"],"bird":{"answer":"free","replies":["free"],"best":91,"evidence":["DELACROIX   /   03.58"]},
		"said":[],"heard":[],"back":{},"bones":0}
	await load_case()
	await tick(4)
	var first := int(L.run.lanes[0])
	var friend := int(L.run.friend)
	check(L.player.is_on_floor() and L.run.old=="free" and L.run.night and L.run.dozed and L.run.lost,"dream inherits the earlier story")
	check(L.set_.leaves.size()==24 and L.set_.shutters.size()==9,"the press and all three doors")
	await use_item(L.notes[0])
	await use_item(L.rostrum)
	check(L.mode=="press" and L.hud.choices.size()==2,"two opening answers")
	L.hud._pick(0)
	await tick(0.2)
	check(L.stage==1 and L.run.opening=="nibs" and L.run.found.size()==1,"a private admission")
	var gate := int(L.run.lanes[0])
	check(L.set_.shutters[gate].collision_layer!=0,"door starts shut")
	await cycle(1)
	await to(Vector3(L._door(0).x,0.07,-9))
	await tap("ability")
	await tick(1.0)
	check(L.phase==1 and L.run.blinks==1,"never shut a door on the player")
	await cross(0)
	check(L.stage==2 and L.stations[0].on,"arrive at two phones")
	await use_item(L.notes[1],Vector3(-1.85,0,0))
	check("Delacroix" in L.hud.note,"night desk leaves evidence in the dream")
	var wrong := 1-friend
	await use_item(L.stations[wrong],Vector3(2.05 if wrong==0 else -2.05,0,0))
	await tick(5)
	check(L.mode=="line" and "No click" in L.hud.note,"the copy has a muted clue")
	L.hud._pick(0)
	await tick(0.25)
	check(L.run.misses==1 and not L.run.line,"copy cannot clear the gate")
	await use_item(L.stations[friend],Vector3(2.05 if friend==0 else -2.05,0,0))
	await tick(5)
	check(L.mode=="line" and "metallic click" in L.hud.note,"the real switch clicks")
	L.hud._pick(0)
	await tick(0.25)
	await load_case()
	check(L.stage==2 and L.run.line and L.run.found.size()==2 and not L.stations[friend].on,"resume after listening")
	await cross(1)
	check(L.stage==3 and L.phase==2,"arrive at the dish")
	if L.stage!=3:
		get_tree().quit(1)
		return
	await to(Vector3(0,0.07,-26))
	await tap("radio")
	check(L.hud.choices.size()==2,"call either speaker")
	L.hud._pick(1-int(L.run.pad))
	await tick(0.97)
	check(Radio.busy() and L.hosts[0].walking and not L.run.weight,"a decoy moves the suits")
	await tap("ability")
	check(not Radio.busy() and not L.hosts[0].walking and L.phase==2,"cut mic before blinking")
	await L.caught(L.hosts[0])
	check(L.player.free and L.stage==3 and L.run.rescues==1,"rescue to a safe point")
	for call in 5:
		await tap("radio")
		L.hud._pick(int(L.run.pad))
		await tick(3.9)
		if L.run.weight:
			break
	check(L.run.weight and not Radio.busy(),"a suit physically trips the pressure switch")
	if not L.run.weight:
		get_tree().quit(1)
		return
	await cross(2)
	check(L.stage==4 and L.phase==0,"back to the press")
	await use_item(L.other)
	for n in 225:
		if L.mode=="answer":
			break
		await tick(0.2)
	check(L.mode=="answer" and L.hud.choices.size()==3,"two replies and step away")
	L.hud._pick(2)
	await tick(0.2)
	await cycle(2)
	await use_item(L.notes[2],Vector3(1.95,0,0))
	check(L.run.found.size()==3 and Patches.have("off_air"),"find the other question")
	var saved: Dictionary = L.run.duplicate(true)
	for i in 3:
		if i>0:
			Game.progress.dream.run = saved.duplicate(true)
			await load_case()
		await use_item(L.other)
		check(L.hud.choices.size()==4 and L.mode=="answer","the private question is unlocked")
		L.hud._pick(i)
		await tick(0.8)
		var reply: String = ["stay","call","ask"][i]
		check(L.stage==5 and L.run.answer==reply and L.player.free,"answer "+reply)
		for j in [2,1,0]:
			await cross(j,true)
			if i==0 and j==1:
				await load_case()
				check(L.stage==5 and L.run.back==0 and L.run.answer==reply,"return checkpoint")
		await use_item(L.clock,Vector3(0,0,-1.95))
		await tick(17.5)
		check(L.over and not L.book.has("run") and L.book.replies.size()==i+1 and L.book.answer==reply,"wake "+reply)
	check(Patches.have("alarm") and Patches.have("sleep_talk") and not Patches.have("forty_winks"),"patches respect the rescue and missed call")
	check(Game.progress.checkpoint==1 and Game.progress.bird.best==91 and Game.progress.done.lost_nibs,"prior chapters intact")
	await load_case()
	check(L.stage==0 and L.run.lanes[0]!=first and L.run.friend!=friend and L.run.found.is_empty(),"replay changes the room and real line")
	get_tree().quit(1 if bad else 0)
