extends "res://tests/basin_run.gd"
## P2. The other answer and its callback are played in pilot_run.
func _ready() -> void:
	Game.testing = true
	Game.settings.quality = 2
	Game.settings.fur = true
	Game.settings.difficulty = 1
	await show_time(true)
	await show_time(false)
	print("   FAILED %d" % bad if bad else "   all good")
	get_tree().quit(1 if bad else 0)

func show_time(awake: bool) -> void:
	Game.progress = {"chapter":"opening","checkpoint":0,"done":{},"heard":[],"said":[],"ends":[],"bones":0,"back":{}}
	Radio.clear()
	Radio.log_.clear()
	L = load("res://scenes/opening.tscn").instantiate()
	add_child(L)
	var t := 0.0
	while L.stage==0 and t<46.0:
		await tick(0.1)
		t += 0.1
	check(L.stage==1 and L.player.cam.current,"back in Buttons's eyes")
	check(L.twin._fluff is MultiMeshInstance3D,"fur shells active for first-person test")
	var leaks := PackedStringArray()
	for part: VisualInstance3D in L.twin.find_children("*","VisualInstance3D",true,false):
		if (part.layers & L.player.cam.cull_mask)!=0 or (part.layers & L.tv.cull_mask)==0 or (part.layers & L.lens.cull_mask)==0:
			leaks.append(str(part.get_path()))
	check(leaks.is_empty(),"only broadcast cameras can see Buttons. Leaks "+str(leaks))
	for id: String in CrewBody.DYES:
		var coat := CrewBody.mat(id+"_suit") as ShaderMaterial
		var atlas := coat.get_shader_parameter("livery") as Texture2D
		check(atlas!=null and atlas.resource_path.ends_with("flight_"+id+".png"),id+" wears their own insignia")
	var clicked := false
	var blink := 0.0
	var resting := false
	var volunteered := false
	t = 0.0
	while L.stage!=3 and t<170.0:
		if L.crew.nibs.aims.has("l") and L.crew.nibs.aims.l[2]>0.8 and L.crew.nibs.aims.r[2]>0.8:
			volunteered = true
		if awake and not L._cutaway:
			if L._watch_blink and L.wakes==0 and L.lids<0.3 and blink==0.0:
				blink = 0.7
			if L.energy<0.32: resting = true
			if L.energy>0.95: resting = false
			L.bot = not resting and blink<=0.0
			blink = maxf(0.0,blink-0.1)
			if not clicked and not L.hud.choices.is_empty():
				clicked = true
				L.hud._pick(0)
		await tick(0.1)
		t += 0.1
	check(L.stage==3 and Game.progress.chapter=="launch","passes the baton to chapter 1")
	check(Game.progress.done.get("press_reply","")==("o08" if awake else "o10"),"answer saved even if asleep")
	var lines := Radio.log_
	print("  on air ",lines)
	check(volunteered==awake,"Nibs raises both hands only in the window-seat story")
	check(lines.slice(0,2)==["hot01","hot02"],"unintentional hot mic")
	check(lines.slice(-4)==["hot17","hot18","hot19","o13"],"Nibs asks the last question")
	if awake:
		check(clicked and "hot11" in lines and not "hot16" in lines,"Earth gets the message")
		check("hot25" in lines and "hot05" not in lines,"an early blink changes the interview")
		check("hot22" in lines and "hot08" not in lines,"awake on air")
	else:
		check("hot16" in lines and "hot11" not in lines,"asleep through the question")
		check("hot05" in lines and "hot25" not in lines,"Gary owns up")
		check("hot08" in lines and "hot22" not in lines,"caught napping")
	L.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
