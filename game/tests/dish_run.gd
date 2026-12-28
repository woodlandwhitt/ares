extends "res://tests/dream_run.gd"
## Play the reticle with the same movement axis a player gets. Save at each lock.

func load_case() -> void:
	if is_instance_valid(L):
		L.silence()
		L.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
	L = load("res://scenes/dish.tscn").instantiate()
	add_child(L)
	await tick(0.55)

func skip() -> void:
	await tick(0.4)
	if is_instance_valid(L.film):
		L.film.finish()
		await tick(0.16)

func reach_shot(index: int) -> void:
	# A performance can change the length of a shot.
	for n in 600:
		if L.film==null or L.film.shot>=index:
			break
		await tick(0.1)
	check(L.film!=null and L.film.shot==index,"reach shot "+str(index))

func steer() -> void:
	var before: int = L.stage
	for i in 390:
		if L.mode!="aim" or before!=L.stage:
			break
		var offset: Vector2 = L.scope.target-L.scope.aim
		Controls.bot_move = (offset*10).limit_length()
		await get_tree().process_frame
	Controls.bot_move = Vector2.ZERO
	check(L.stage==before+1 and L.mode=="film","stick locks bearing "+str(before))
	await tick(0.3)

func _ready() -> void:
	Game.testing = true
	Game.settings.difficulty = 1
	Game.settings.subtitles = true
	Game.progress = {"chapter":"aboard","checkpoint":0,"done":{},"heard":[],"said":[],"ends":["dead"],"bones":0,"back":{},"dream":{"answer":"ask"}}
	await load_case()
	await tick(4)
	check(L.film!=null and L.set_.kepler.visible and "chair" in L.film.caption,"last answer survives the cut")
	await skip()
	check(L.set_.nibs._track=="","skip stops the mouth as well as the voice")
	check(L.mode=="walk" and L.player.cam.current and L.player.free and L.player.is_on_floor(),"returns to Kepler")
	L.run.phase = -L.run.time*0.83
	await to(Vector3(0,0.06,-13))
	await tick(1.6)
	check(L.run.rescues==1 and L.mode=="walk" and L.player.position.z> -4,"collision resets to safe side")
	await tap("ability")
	await tick(1.4)
	L.run.phase = -L.run.time*0.83
	await to(Vector3(0,0.06,-13))
	await tick(0.25)
	check(L.player.neck_want==L.player.NECK.x,"tap can fully lower the neck")
	check(L.run.rescues==1 and L.player.neck< -1.4,"full neck tuck clears the moving load")
	Controls.bot_move = Vector2(0,1)
	await tick(1.15)
	Controls.bot_move = Vector2.ZERO
	check(L.player.position.z< -14.1,"walk clear under the moving carriage")
	await tap("ability")
	await tap("radio")
	await tap("pick1")
	await tick(1.3)
	check(Radio.busy() and L.hosts[0].walking,"speaker leads the suits")
	await tap("radio")
	await tap("pick1")
	check(not Radio.busy() and not L.hosts[0].walking,"cut signal freezes them")
	await use_item(L.slips[0],Vector3(2,0,0))
	await to(Vector3(0,0.06,-38))
	await tick(0.2)
	await load_case()
	check(L.stage==L.SPAN and not L.slips[0].on and L.slips[1].on,"midpoint and splice persist")
	await use_item(L.panel)
	check(L.eye.current and L.mode=="aim" and L.scope.visible,"console takes the stick")
	await tap("ability")
	check(L.player.cam.current and not L.scope.visible and L.player.free,"back out to the bridge")
	await use_item(L.panel)
	await steer()
	check(L.film!=null and L.film.screens.size()==7 and not L.set_.visible,"seven receivers in Mission Control")
	L.pause_now()
	check(get_tree().paused and not L.film.card.visible,"pause covers the cinematic")
	L._pause._close()
	await tick(0.2)
	check(L.film.card.visible and not get_tree().paused,"intercept resumes")
	await reach_shot(6)
	check("NO CREW" in L.film.counter.text and "04:10" in L.film.order.text and L.film.line=="desk05","the record is altered on screen")
	await skip()
	check(L.mode=="aim" and L.scope.moving and L.eye.current,"second target moves")
	await load_case()
	check(L.stage==L.DRIFT and L.player.position.z< -70,"first lock checkpoint")
	await use_item(L.panel)
	await steer()
	await reach_shot(3)
	check(L.film!=null and L.film.line=="kid17" and "UNKNOWN" in L.film.caption and "kid17" not in L.hud.history,"unidentified voice never leaks a speaker name")
	await skip()
	check("far12" in Game.progress.said and L.mode=="reply" and L.hud.choices.size()==3,"a voice needs an answer")
	await tap("pick3")
	check(L.mode=="walk" and L.stage==L.REPLY and L.goal()==L.slips[1],"exploration before committing")
	await use_item(L.slips[1],Vector3(-2,0,0))
	await load_case()
	check(L.stage==L.REPLY and L.run.slips.size()==2 and Patches.have("home_line"),"private wire survived reload")
	var snapshot: Dictionary = L.run.duplicate(true)
	var replies := ["wire","open","dark"]
	for i in 3:
		if i>0:
			Game.progress.dish.run = snapshot.duplicate(true)
			await load_case()
		await use_item(L.panel)
		await tap(["pick3","pick2","pick1"][i])
		check(L.stage==L.RUN and L.run.answer==replies[i],"answer "+replies[i])
		await to(Vector3(0,0.05,-55))
		L.echo = 0.05
		await tick(0.3)
		if Radio.busy():
			check((Radio.live[0].at is Vector3)==(i==0),"wire diverts the signal")
		else:
			check(false,"missing radio cue")
		L.silence()
		await to(Vector3(0,0.07,-36))
		await tick(0.25)
		await load_case()
		check(L.stage==L.LAST and L.hatch.on and L.run.answer==replies[i],"last checkpoint keeps route")
		Game.settings.subtitles = i==0
		await use_item(L.hatch,Vector3(0,0,-2.42))
		check(L.over and not L.book.has("run") and L.book.replies.size()==i+1,"airlock records the reply once")
		await reach_shot(2)
		check(L.film.line==["far22","far21","far20"][i] and (L.film.caption!="")==Game.settings.subtitles,"recorded answer with optional subtitles")
		check(L.set_.nibs._track!="" and L.film.duration>Voice.length(L.film.line),"mouth timing and room to finish")
		if i==0:
			await reach_shot(3)
			check(L.film!=null and L.film.shot==3 and L.film.visitor.visible,"a visitor at the outer pane")
			await tick(1.2)
			check(L.film.knocks==2 and not Radio.busy() and not L.film.visitor.suit.is_processing(),"two knocks, then the hand freezes in silence")
		await skip()
	check(Patches.have("switchboard") and Patches.have("far_side") and not Patches.have("clearance"),"replay patches and no false perfect run")
	var last: int = L.book.last
	await load_case()
	check(L.run.side!=last,"the next bearing changes sides")
	get_tree().quit(1 if bad else 0)
