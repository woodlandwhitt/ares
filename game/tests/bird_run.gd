extends "res://tests/basin_run.gd"
## Work the controls, reload the actual save data and play all three replies.
const Gallery := preload("res://scripts/world/song_gallery.gd")

func load_case() -> void:
	if is_instance_valid(L):
		L.silence()
		L.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
	L = load("res://scenes/bird.tscn").instantiate()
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

func _ready() -> void:
	Game.testing = true
	Game.settings.difficulty = 1
	Game.settings.reduced_flash = true
	Game.progress = {"chapter":"aboard","checkpoint":1,"done":{"ending":"dead","lost_reg":true},
		"ends":["dead"],"road":{"answer":"knock"},"street":{"answer":"claim","link":"silent","replies":["claim"],"best":90},
		"said":[],"heard":[],"back":{},"bones":0}
	await load_case()
	await tick(4)
	check(L.player.is_on_floor() and L.run.meal=="claim" and L.run.lost and L.run.ride=="knock","inherits the journey")
	var lane := int(L.run.gate)
	var first := int(L.run.route[0])
	await tap("ability")
	check(L._voice.stream!=null and L._voice.stream==Sfx.get_stream("bird_call") and not L._fake and not Radio.busy(),"real call is local")
	check(L._ear()==["Left","Ahead","Right"][lane],"muted direction agrees with sound")
	await tick(4.2)
	check(L._fake and L._voice.stream!=null and L._voice.stream==Sfx.get_stream("bird_copy") and L._direction!=lane,"imitation from another lane")
	await use_item(L.stones[0])
	await use_item(L.stones[1])
	await use_item(L.ports[(lane+1)%3])
	check(L.stage==0 and L.run.errors==1 and L.run.found.size()==2,"wrong vent stays closed")
	await use_item(L.ports[lane])
	await tick(1.2)
	check(L.stage==1 and L.gallery.doors[lane].position.y>5.0,"correct shutter rises")
	L.player.face(0)
	Controls.bot_move = Vector2(0,1)
	var braced := false
	for i in 2100:
		if L.stage!=1:
			break
		if L.blasting and not L.folded:
			Controls.press("ability")
		else:
			Controls.release("ability")
		await get_tree().physics_frame
		braced = braced or L.folded
	Controls.release("ability")
	Controls.bot_move = Vector2.ZERO
	check(braced and not L.folded and L.stage==2,"brace and walk through fan duct")
	if L.stage!=2:
		print(L.player.position)
		get_tree().quit(1)
		return
	await use_item(L.stones[2])
	await use_item(L.cage)
	check(L.stage==3 and L.run.found.size()==3,"read the patient card")
	L._transmit()
	await tick(0.85)
	check(L.hosts[0].walking,"echo wakes the suits")
	await tap("ability")
	check(not Radio.busy() and not L.hosts[0].walking,"cut mic arrests them")
	await L.caught(L.hosts[0])
	check(L.run.rescues==1 and L.player.free and L.stage==3,"rescue to ward")
	for i in 3:
		var pipe: Vector3 = Gallery.PIPES[L._pipe()]
		await to(Vector3(pipe.x-signf(pipe.x)*2.0,0.075,pipe.z))
		await tick(1.7)
		check(L.run.tracks==i+1,"listening stop %d"%(i+1))
		if i==0:
			var next: int = L._pipe()
			await load_case()
			check(L.run.tracks==1 and L._pipe()==next and L.run.found.size()==3,"resume same trail")
	check(L.stage==4,"nest opens")
	if L.stage!=4:
		get_tree().quit(1)
		return
	var pos: Vector3 = L.fourth.position
	var offset := Vector3(-signf(pos.x)*1.95,0,0)
	check(L.fourth.on and not L.run.route.any(func(i):return Gallery.PIPES[int(i)]==pos),"silent outlet is the fourth")
	await use_item(L.fourth,offset)
	await tick(1.05)
	check(L.knocks==1 and L.hosts[0].walking,"first knock brings pursuit")
	await tap("ability")
	check(L.fourth.on and not L.run.get("night",false) and not Radio.busy(),"early cut allows retry")
	await use_item(L.fourth,offset)
	await tick(3.6)
	check(L.fourth.on and not L.run.get("night",false) and not Radio.busy(),"missed call times out")
	await load_case()
	check(not "tp1" in Game.progress.heard and L.fourth.position==pos,"the full tape is still hidden aboard ship")
	Game.progress.heard.append("tp1")
	await use_item(L.fourth,offset)
	check(Radio.busy() and Radio.nearest(pos).id=="tp1","the recovered tape can play at the night desk")
	await tick(2.0)
	check(L.knocks==2 and Radio.busy(),"second knock")
	await tap("ability")
	check(not Radio.busy() and not L.fourth.on and L.run.get("night",false) and Patches.have("night_desk"),"on time cut recovers the log")
	await load_case()
	check(not L.fourth.on and L.run.evidence.back().begins_with("REG"),"both sides of the log survive reload")
	await use_item(L.nest)
	for n in 225:
		if L.mode=="answer":
			break
		await tick(0.2)
	check(L.mode=="answer" and L.hud.choices.size()==3,"two answers or step away")
	L.hud._pick(2)
	await tick(0.2)
	check(L.player.free and L.mode=="walk","step away to question more witnesses")
	await use_item(L.stones[3])
	check(Patches.have("witness") and L.run.found.size()==4,"four testimonies")
	var saved: Dictionary = L.run.duplicate(true)
	for i in 3:
		if i>0:
			Game.progress.bird.run = saved.duplicate(true)
			await load_case()
		await use_item(L.nest)
		check(L.mode=="answer" and L.hud.choices.size()==4,"new option and no repeat story")
		L.hud._pick(i)
		await tick(1.5)
		var reply: String = ["send","keep","free"][i]
		check(L.run.answer==reply and L.stage==5 and L.player.free,"choice "+reply)
		if i==0:
			await load_case()
			check(L.stage==5 and L.run.answer==reply,"resume return trip")
		var opened := 0
		for j in 3:
			if L.gallery.doors[j].position.y>5:
				opened += 1
		check(opened==[2,1,3][i],"return passages for "+reply)
		await to(Vector3(0,0.08,-56))
		await tick(0.9)
		match reply:
			"send":
				for frame in 360:
					if Radio.busy() and L.hosts[0].walking:
						break
					await get_tree().physics_frame
				check(Radio.busy() and L.hosts[0].walking,"an open line brings the suits back")
				await tap("ability")
			"keep":
				await tick(12)
				check(L.echo>9 and not Radio.busy(),"stay still to keep the line quiet")
			"free":
				check(Radio.busy() and Radio.nearest(L.player.position).where()==Gallery.PIPES[0],"side pipe draws pursuit away")
		await to(Vector3(Gallery.MOUTH[L._return_lane()].x,0.08,-34))
		L.player.face(PI)
		Controls.bot_move = Vector2(0,1)
		for frame in 1350:
			if L.player.position.z > -8:
				break
			await get_tree().physics_frame
		Controls.bot_move = Vector2.ZERO
		check(L.player.position.z > -8,"return duct walkable")
		await use_item(L.exit_pad,Vector3(0,0,-1.95))
		await tick(17.5)
		check(L.over and L.book.answer==reply and L.book.replies.size()==i+1 and not L.book.has("run"),"diner remembers "+reply)
	check(Patches.have("pretty") and Patches.have("flock") and not Patches.have("by_ear"),"patch conditions")
	check(Game.progress.done.ending=="dead" and Game.progress.street.best==90 and Game.progress.checkpoint==1,"main story and diner intact")
	await load_case()
	check(L.stage==0 and L.run.gate!=lane and L.run.route[0]!=first and L.run.found.is_empty(),"fresh mystery on replay")
	Game.progress.bird.erase("run")
	Game.progress.done.bird = true
	Game.progress.street.answer = "wait"
	Game.progress.street.link = "call"
	Game.settings.difficulty = 0
	await load_case()
	await tick(4)
	await use_item(L.ports[L.run.gate])
	await tick(1.3)
	await to(Vector3(L._lane(),0.1,-34))
	await tick(0.2)
	await use_item(L.cage)
	check(L.run.found_bird and L.hosts.size()==1 and Radio.busy() and L.run.meal=="wait","alternate history, easy difficulty and live link")
	L.silence()
	get_tree().quit(1 if bad else 0)
