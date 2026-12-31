extends "res://tests/basin_run.gd"
## Drive with the ordinary controls, then check each on-foot interaction.
func tap(button: String) -> void:
	Controls.press(button)
	await tick(0.07)
	Controls.release(button)
	await tick(0.07)

func load_trip() -> void:
	if L:
		L.queue_free()
		await get_tree().process_frame
		Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
	L = load("res://scenes/road.tscn").instantiate()
	add_child(L)
	await tick(0.6)

func board() -> void:
	await to(L.hatch.global_position + Vector3(1.4,-0.65,0))
	L.player.face(PI/2)
	await tick(0.25)
	check(L.player.target == L.hatch,"rover hatch reachable")
	await tap("use")
	await tick(0.6)   # Gary closes the hatch before we cut to the next approach

func _ready() -> void:
	Game.testing = true
	Game.settings.difficulty = 0 if "story" in OS.get_cmdline_user_args() else 1
	Game.settings.warning_arc = true
	Game.progress = {"chapter":"aboard","checkpoint":1,"done":{"ending":"dead"},"ends":["dead"],"walk":{"best":120},"said":[],"heard":[],"back":{},"bones":0}
	await load_trip()
	var route: int = L.run.seed
	for leg in 3:
		check(L.hud.choices.is_empty(),"no passenger prompt during a gear change")
		check(L.player.seated and L.leg == leg,"driving leg %d" % (leg+1))
		await tap("jump")
		check(L.cruise,"cruise")
		await tap("ability")
		check(L.boost > 0,"floor it")
		var up := 0.0
		var hits_was: int = L.run.hits
		var held := false
		for frame in 4800:
			if L.stage == 1:
				break
			up = maxf(up,L.lift)
			held = held or L.grip >= 0.0
			if L.reply_timer>0.85:
				Controls.press("radio")
				Controls.release("radio")
			if L.next_mark < 5:
				var offset: float = L.beacons[L.next_mark].position.x - L.rover.position.x
				Controls.bot_move = Vector2(clampf(offset*0.6,-1,1),0)
			elif L.grip >= 0.0:                      # shake it off
				Controls.bot_move = Vector2(1 if int(frame/20.0)%2 else -1,0)
			else:
				var way: float = L.look.lane(L.metres)
				for v: Array in L.devils:              # and go behind these
					var ahead: float = v[1]-L.metres
					if ahead > -3.0 and ahead < 34.0:
						way = L.look.lane(v[1])+v[2]*v[3]+v[2]*5.5
						break
				var off: float = clampf(way,-14,14)-L.rover.position.x
				Controls.bot_move = Vector2(clampf(off*0.5,-1,1),0)
			await get_tree().physics_frame
		Controls.bot_move = Vector2.ZERO
		check(L.stage == 1 and not L.player.seated,"parked")
		match leg:
			0: check(up > 1.8 and Patches.have("airborne"),"over the ramp, %.1f m up" % up)
			1: check(L.run.hits-hits_was <= 1,"most dust devils can be dodged (%d hit)" % (L.run.hits-hits_was))
			2: check(held and L.clinger == null and Patches.have("passenger_off"),"shook it off the front")
		if L.stage != 1:
			get_tree().quit(1)
			return
		check(L.run.knocks.size()==leg+1 and not L.hud.touch.buttons.radio[3],"one horn reply and no leftover button")
		check(L.run.leg_tags == 5,"steered through all gates")
		check(L.run.get("spare",false),"three consecutive gates bank a decoy")
		check(Props.center(L.machine).distance_to(L.prize.global_position)<0.01,"marker on visible equipment")
		var fit: AABB = L.machine.transform * Props.box(L.machine)
		check(absf(fit.position.y)<0.002, "equipment flush with support")
		if leg == 0:
			await L.caught(L.hosts[0])
			check(L.run.rescues == 1 and L.player.free,"rescue at current stop")
		if leg == 2:
			L._take()
			check(not L.run.loaded,"radio guarded before decoy")
		await tap("ability")
		check(not L.run.spare and L.cooldown<0.7,"spare spent first")
		await tick(3.6)
		if leg == 0:
			L.pause_now()
			L._pause._chosen(5)
			check(L._pause.log_panel.visible and not L.hud.history.is_empty(),"read the radio log")
			var recent: String = L.hud.history[0]
			var before: Array = L.hud.history.duplicate()
			var play: Button = L._pause.log_panel.find_children("*","Button",true,false)[1]
			play.pressed.emit()
			check(play.text=="STOP" and L._pause.playback.playing and L._pause.playback.stream==Voice.stream(recent),"play latest recording while paused")
			check(L.hud.history==before and get_tree().paused,"no duplicate history or gameplay changes from playback")
			play.pressed.emit()
			check(not L._pause.playback.playing and play.text=="PLAY","stop replay")
			play.pressed.emit()
			var playback: AudioStreamPlayer = L._pause.playback
			L._pause._dismiss_log()
			check(not playback.playing and not L._pause.listening,"no sound left on returning to menu")
			L._pause._chosen(6)
			check(L._pause.log_panel.visible and L.run.evidence.size()==1,"road tape in the journal")
			L._pause._dismiss_log()
			L._pause._close()
		check(L.hosts[0].position.distance_to(L.prize.position)>5,"lured the suit away")
		await to(L.prize.global_position+Vector3(0,-0.65,1.45))
		L.player.face(0)
		await tick(0.25)
		check(L.player.target == L.prize,"part reachable")
		if leg == 1:
			for i in 650:
				if L.pressure < 0.24:
					break
				await get_tree().physics_frame
			await tap("use")
			check(not L.run.loaded,"reject low pressure")
			for i in 650:
				if absf(L.pressure-0.5)<0.04:
					break
				await get_tree().physics_frame
		await tap("use")
		check(L.run.loaded and L.hatch.on,"loaded")
		check(L.machine.visible == (leg!=0), "only the battery travels")
		if leg > 0:
			await load_trip()
			check(L.stage==1 and L.hatch.on and L.leg==leg,"resume with part")
		await board()
	check(Patches.have("road_call"),"all three horn replies")
	var before := JSON.stringify(Game.progress)
	check(L.hud.choices.size()==3 and L.rider.visible and L.player.seated,"all signals unlock a third reply")
	L.hud._pick(1)
	await tick(19)
	check(Game.progress.road.get("answer")=="lock" and Patches.have("posts") and L.rider.at_glass,"lock and bank score")
	var record: Dictionary = Game.progress.road.duplicate(true)
	await load_trip()
	check(L.run.seed != route,"new layout on replay")
	record.run = JSON.parse_string(before).road.run
	Game.progress.road = record
	await load_trip()
	await board()
	L.hud._pick(0)
	await tick(19)
	check(Game.progress.road.get("answer")=="ride" and Patches.have("hitch") and not L.rider.visible,"other reply and patch")
	Game.progress.road.run = JSON.parse_string(before).road.run
	Game.progress.road.run.tags = 6
	await load_trip()
	await board()
	check(L.hud.choices.size()==2,"eleven signals leave the ordinary choices")
	Game.progress.road.run = JSON.parse_string(before).road.run
	Game.progress.road.run.tags = 7
	await load_trip()
	await board()
	L.hud._pick(2)
	await tick(19)
	check(Game.progress.road.answer=="knock" and L.logbook.replies.size()==3,"twelve signals let Gary answer")
	get_tree().quit(1 if bad else 0)
