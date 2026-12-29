extends "res://tests/dish_run.gd"
## Use real controls in the exchange. Round-trip the save through JSON at
## the glass, the midpoint and the desk, including the positions of the suits.

func load_case() -> void:
	if is_instance_valid(L):
		L.silence()
		L.queue_free()
		await tick(.06)
		Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
	L = load("res://scenes/wake.tscn").instantiate()
	add_child(L)
	await tick(.55)

func _cross() -> void:
	# Keep level with Nibs, listen to the relay and use a horn to draw
	# suits out of the lane. Never turn AI or contact damage off.
	var stage: int = L.stage
	var rescues: int = L.run.rescues
	var n: int = L._wire
	var rail: float = L.Exchange.WIRES[n]
	var lane := 2.57
	Controls.press("run")
	for frame in 1560:
		if L.mode!="walk" or stage!=L.stage:
			break
		var p: Vector3 = L.player.position
		var z: float = L.hall.nibs.position.z
		var stop: bool = L._wire==n and rail-z<2.5 and rail-z>.46 and L._state(n)>0
		# On Page 40 don't let Buttons draw three hands back across
		# the aisle while the speaker recharges. Cut the mic between throws.
		if Game.settings.difficulty==2 and not L._bait and L._cool>0:
			stop = true
		if stop and L._speaking:
			Controls.press("radio")
		elif not stop:
			if L._cool<=0.:
				Controls.press("ability")
			elif not L._speaking:
				Controls.press("radio")
		if L.player.can_evade():
			Controls.press("jump")
		Controls.bot_move = Vector2(clampf((p.x-lane)*2,-1,1),clampf((z+.64-p.z)*2,-1,1))
		await get_tree().process_frame
		Controls.release("jump")
		Controls.release("ability")
		Controls.release("radio")
	Controls.bot_move = Vector2.ZERO
	Controls.release("run")
	check(L.mode=="film" and int(L.run.rescues)==rescues,"both reach the next door using TALK and THROW")
	await skip()
	check(L.stage==stage+1 and L.mode=="walk" and not Radio.busy(),"mic closes at the door")

func _clean_trip() -> void:
	await tick(3.6)
	await skip()
	L.run.offset = 2.
	L._phase = 2.
	Controls.press("run")
	Controls.bot_move = Vector2(0,1)
	var jumps := 0
	for frame in 1450:
		if L.stage==2 or L.mode!="walk":
			break
		if L._near<2.32 and L.player.is_on_floor():
			Controls.press("jump")
			jumps += 1
		await get_tree().process_frame
		Controls.release("jump")
	Controls.bot_move = Vector2.ZERO
	Controls.release("run")
	check(L.stage==2 and jumps>=3 and L.run.rescues==0,"Page 40 sprint over the full sweep")
	if L.stage!=2:
		return
	await use_item(L.keys,Vector3(-1.44,0,0))
	await skip()
	await tick(3.65)
	var keys: Array = L.run.call.duplicate()
	keys.reverse()
	for k in keys:
		await tap("pick%d"%(int(k)+1))
	await skip()
	check(L.stage==3 and L.run.wrong==0,"reverse all four taps")
	if L.stage!=3: return
	await _cross()
	if L.stage!=4: return
	await _cross()
	if L.stage!=5: return
	await use_item(L.desk,Vector3(0,0,-1.66))
	await tap("pick2")
	await skip()
	check(Patches.have("softly") and L.run.shorts==0 and L.run.rescues==0,"clean trip and a private copy")

func _ready() -> void:
	Game.testing = true
	Game.settings.difficulty = 1
	Game.settings.quality = 1
	Game.settings.subtitles = false
	Game.progress = {"chapter":"aboard","checkpoint":1,"done":{},"heard":[],"said":[],"ends":["dead"],"bones":0,"back":{},"lodger":{"answer":"stay"}}
	await load_case()
	await tick(3.5)
	check(L.film!=null and L.film.line=="bell01" and L.film.caption=="","a call with subtitles off")
	check(L.film.shots[4][5]=="bell06","the previous hotel decision carries forward")
	L.pause_now()
	check(get_tree().paused and not L.film.card.visible,"the menu hides the reel")
	L._pause._close()
	await tick(.08)
	check(not get_tree().paused and L.film.card.visible,"resume the same shot")
	await skip()
	check(L.player.free and L.run.opened and L.player.is_on_floor(),"on the exchange floor")
	L._grace = 0
	await to(Vector3(0,.02,-8))
	L._phase = 40.
	await tap("jump")
	await tick(.48)
	check(L.player.position.y>.24 and L.run.rescues==0,"jump the red bar")
	await tick(1.8)
	await tap("ability")
	L._phase = 41.2
	await tick(.55)
	check(L._snooze>0 and L.hall.sweepers[0].visible and L.run.rescues==0,"blue return path is harmless")
	await use_item(L.phones[0],Vector3(1.36,0,0))
	await tick(.15)
	check(L.run.tapes.size()==1 and not Radio.busy(),"staff recording stays private")
	await to(Vector3(-4.26,.07,-23.1))
	await tick(3.5)
	L._phase = 26.05
	await tick(.2)
	check(L.stage==1 and L.run.rescues==0,"safe behind the stripe")
	await to(Vector3(.25,.03,-27.))
	L._phase = 22.
	await tick(1.24)
	check(L.run.rescues==1 and L.player.position.x<-3.5,"caught by the sweep, return to the middle booth")
	await to(Vector3(0,.07,-50.5))
	await tick(.25)
	var pattern: Array = L.run.call.duplicate()
	var shelf: int = L.run.archives[0]
	await load_case()
	check(L.stage==2 and L.run.call==pattern and L.run.tapes.size()==1 and not L.phones[0].on,"same lamps and evidence after reload")
	await use_item(L.keys,Vector3(-1.44,0,0))
	check(L.film!=null and L.hall.copy.visible,"the other caller")
	await skip()
	await tap("ability")
	await tick(3.)
	check(L.hud.choices.size()==4 and L.mode=="code","knocks can be replayed without sound")
	await tap("pick%d"%(int(pattern[0])+1))
	check(L.run.wrong==1 and L.hall.copy.visible,"copying the code lets the mimic in")
	await tick(5.55)
	check(L.hud.choices.size()==4 and not L.hall.copy.visible,"the code can be retried")
	Game.settings.subtitles = true
	var reply := pattern.duplicate()
	reply.reverse()
	var left := -INF
	for i in 3:
		var r: Rect2 = L.hud.choice_rects[i]
		check(r.position.x>left and r.end.y<L.hud.choice_rects[3].position.y,"separate key "+str(i+1))
		left = r.end.x
	for k in reply:
		var point: Vector2 = L.player.cam.unproject_position(L.hall.lamps[int(k)].global_position)
		check(L.hud.touch_choice(point),"tap the actual lamp "+str(int(k)+1))
		await tick(.13)
	check(L.film!=null and L.film.line=="bell21" and "NIBS" in L.film.caption,"the real Nibs answers")
	await skip()
	check(L.stage==3 and L.player.free and not L.hall.buttons.visible,"escort begins in first person")
	var h: Host = L.visitors[0]
	var start: Vector3 = h.position
	await tap("radio")
	await tick(1.42)
	check(Radio.busy() and h.position!=start and L.hall.nibs.position.z>-50,"both hear the open mic")
	L.pause_now()
	var paused_at: float = L.run.time
	await get_tree().process_frame
	await get_tree().process_frame
	check(paused_at==L.run.time and get_tree().paused,"wire timer stops while paused")
	L._pause._close()
	await tick(.14)
	check(L.run.time>paused_at and L._speaking,"resume the open mic")
	await tap("radio")
	start = h.position
	var last: Vector3 = L.hall.nibs.position
	await tick(.6)
	check(h.position==start and last==L.hall.nibs.position and not Radio.busy(),"cutting the mic stops both")
	await to(Vector3(0,.06,-38.))
	L.hall.nibs.position.z = -37.56
	L.run.time = 11.86-float(L.run.offset)
	await tap("radio")
	await tick(.35)
	check(not L._speaking and L.run.shorts==1 and L.hall.nibs.position.z < -38,"live wire trips only the line")
	await load_case()
	check(L.stage==3 and L.run.shorts==1,"resuming keeps the fault")
	# Enter the crossing as CLEAR begins to allow a stable first scan.
	L.run.time = 12.7-float(L.run.offset)
	await _cross()
	if L.stage!=4:
		get_tree().quit(1)
		return
	start = L.visitors[0].position
	await load_case()
	check(L.stage==4 and L._wire==1 and start.is_equal_approx(L.visitors[0].position),"no suit teleport through a save")
	await _cross()
	if L.stage!=5:
		get_tree().quit(1)
		return
	await use_item(L.desk,Vector3(0,0,-1.66))
	await tap("pick3")
	check(L.mode=="walk" and L.phones[1].on and L.goal()==L.phones[1],"a second chance to collect the originals")
	await use_item(L.phones[1],Vector3(1.36,0,0))
	check(L.run.evidence.size()==2 and not L.phones[1].on and L.goal()==L.desk,"both sides of the call")
	var save: Dictionary = L.run.duplicate(true)
	for i in 3:
		Game.progress.wake.run = save.duplicate(true)
		await load_case()
		await use_item(L.desk,Vector3(0,0,-1.66))
		await tap("pick%d"%(i+1))
		check(L.film!=null and L.film.line==["bell45","bell46","bell48"][i],"the chosen sign-off")
		await skip()
		if i==2:
			check(L.film!=null and L.film.line=="bell53","unlocked the Earth cutaway")
			await reach_shot(2)
			check(L.film.order.text=="RESIDENCE\nDIRECTOR","destination of the collect call")
			await skip()
		check(L.over and not L.book.has("run") and L.book.replies.size()==i+1,"permanent reply "+str(i))
	check(Patches.have("wake") and Patches.have("collect") and Patches.have("operator") and not Patches.have("softly"),"all replies and no false clean finish")
	Game.settings.difficulty = 2
	await load_case()
	check(L.run.call.size()==4 and int(L.run.call[0])!=int(pattern[0]) and int(L.run.archives[0])!=shelf,"changed booths and a longer new call")
	await _clean_trip()
	get_tree().quit(1 if bad else 0)
