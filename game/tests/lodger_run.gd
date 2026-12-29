extends "res://tests/dish_run.gd"
## Both intercoms, pressure, the three lamps and a race in both directions.
func load_case() -> void:
	if is_instance_valid(L):
		L.silence()
		L.queue_free()
		await tick(0.06)
		Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
	L = load("res://scenes/lodger.tscn").instantiate()
	add_child(L)
	await tick(0.6)

func page(west: bool) -> void:
	await tap("radio")
	check(L.hud.choices.size()==3,"intercom choices")
	await tap("pick1" if west else "pick2")
	check(Radio.busy() and L._speaker==(-1 if west else 1),"house speaker goes live")

func escort() -> void:
	var n: int = L.stage
	var h: Host = L.visitors[0]
	var west: bool = L._pad(n).x<0
	await page(west)
	for i in 540:
		if L.stage!=n:
			break
		if L._speaker==0:
			await page(west)
		await tick(0.1)
	check(L.stage==n+1 and h.position.distance_to(L._pad(n))<1.1 and not Radio.busy(),"human boots on brass "+str(n))
	await tick(1.2)
	check(L.set_.gates[n].position.y>7,"shutter lifts off deck")

func _ready() -> void:
	Game.testing = true
	Game.settings.difficulty = 1
	Game.settings.subtitles = false
	Game.progress = {"chapter":"aboard","checkpoint":1,"done":{},"heard":[],"said":[],"ends":["dead"],"bones":0,"back":{},"field_notes":{"bones":"seat"},"dish":{"answer":"wire"}}
	await load_case()
	await tick(3.6)
	check(L.film!=null and L.film.line=="inn01" and L.film.caption=="" and L.set_.zebra._track!="","Zebra speaks in the cold open")
	await skip()
	check(L.player.free and L.mode=="walk" and "inn11" in Game.progress.said,"private wire carries forward")
	await page(L._side>0)
	await tick(0.75)
	var suit: Host = L.visitors[0]
	await to(suit.position+Vector3(0,0.05,1.95))
	await tick(0.25)
	check(L.player.can_evade(),"live speaker puts a suit in reach")
	await tap("jump")
	check(L.player.slip_time>0.5 and L.player.velocity.z>1,"jump evades the approaching glove")
	await tap("ability")
	await to(Vector3(0,0.06,1))
	await tick(0.26)
	check(L.player.slip_recovery>2 and not L.player.can_evade(),"quiet boots can't trigger another dodge")
	var stopped: Vector3 = L.visitors[0].position
	await tick(0.5)
	check(stopped==L.visitors[0].position and not Radio.busy(),"CUT MIC freezes on the spot")
	await escort()
	await use_item(L.phones[0])
	check(L.run.tapes.size()==1 and not Radio.busy(),"private tape")
	await load_case()
	check(L.stage==1 and L.run.tapes.size()==1 and not L.phones[0].on,"first gate checkpoint")
	await escort()
	await use_item(L.phones[1])
	await load_case()
	check(L.stage==2 and L.set_.gates[1].position.y>7.1,"room checkpoint")
	await tap("ability")
	await tick(3.5)
	var door := int(L.run.door)
	check(L._last==door and L._call<0,"Gary answers last, also visible without sound")
	await use_item(L.rooms[(door+1)%3])
	await tick(0.32)
	check(L.run.wrong==1 and L.stage==2 and L.visitors[1].visible and not L.visitors[1].awake,"empty room reaches out without killing you")
	await tick(2.4)
	check(not L.visitors[1].visible and L._wrong_door<0,"false reply can be retried")
	Game.settings.subtitles = true
	await use_item(L.rooms[door])
	check(L.film!=null and L.film.line=="inn24" and "ZEBRA" in L.film.caption,"voiced reunion")
	await skip()
	check(L.stage==3 and L.set_.pilot.visible and L.player.free,"return to the belt")
	await tick(1.85)
	await to(Vector3(0,0.07,-29))
	await tick(1)
	check(L.run.rescues==1 and L.player.position.z< -40,"steam rescue keeps the checkpoint")
	await load_case()
	check(L.stage==3 and L.set_.emergency,"race survives reload")
	await tap("radio")
	await tap("pick2")
	check(Radio.busy(),"race decoy")
	await tap("ability")
	# From here to the desk, steer with the same movement axis as a thumb.
	var lane: float = signf(L.set_.exits[0].position.x)
	var gates := {}
	Controls.press("run")
	for frame in 900:
		var p: Vector3 = L.player.position
		if p.z> -1.6 or L.mode!="walk":
			break
		if Radio.busy():
			Controls.press("ability")
			Controls.release("ability")
		var crossing := p.z> -28.27 and p.z< -23.1
		var x := lane*(-2.15 if crossing else 2.15)
		var side := clampf((p.x-x)*1.9,-1,1)
		Controls.bot_move = Vector2(side,0.52 if crossing and absf(p.x-x)>0.62 else 1.0)
		for z in [-29,-24,-9]:
			if absf(p.z-z)<0.1:
				gates[z] = true
		await get_tree().physics_frame
	Controls.bot_move = Vector2.ZERO
	Controls.release("run")
	await tick(0.28)
	check(gates.size()==3 and L.run.first and L.run.rescues==1,"steer through all three jets ahead of the belt")
	check(L.stage==3 and not L._pilot_home,"wait for Gary")
	await tick(13.5)
	check(L.stage==4 and L._pilot_home and L.run.first and not Radio.busy(),"both at reception")
	if L.stage!=4:
		print(L.stage," ",L._lap," ",L.player.position," ",L.run)
		get_tree().quit(1)
		return
	var snap: Dictionary = L.run.duplicate(true)
	for i in 3:
		if i>0:
			Game.progress.lodger.run = snap.duplicate(true)
			Game.progress.lodger.run.first = i==2
			await load_case()
		await use_item(L.desk,Vector3(0,0,-2))
		check(L.mode=="bill" and L.hud.choices.size()==3,"guest book")
		await tap("pick%d"%(i+1))
		check(is_instance_valid(L.film) and L.film.line==["inn35","inn36","inn37"][i],"ending plays the chosen line")
		check(L.film.shots[2 if i==2 else 1][5]==("inn39" if i==1 else "inn45"),"the right crew member wins the race")
		if i==2:
			await reach_shot(1)
			check(is_instance_valid(L.film) and L.film.line=="inn38","night desk answers the bill")
		await skip()
		check(L.over and not Game.progress.lodger.has("run") and L.book.replies.size()==i+1,"permanent ending "+str(i))
	check(Patches.have("vacancy") and not Patches.have("bellhop"),"all replies and no false clean run")
	await load_case()
	check(door!=int(L.run.door) and L._side==-int(L.book.side),"next visit changes room and gates")
	get_tree().quit(1 if bad else 0)
