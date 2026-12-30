extends "res://tests/basin_run.gd"
## Exercise real playback with the caption layer disabled. Game.testing normally
## bypasses the audio device, and Voice.length can estimate a missing line.
const ControlRoom := preload("res://scripts/world/intercept.gd")

func _ready() -> void:
	Game.measuring = true
	Game.testing = false
	Game.settings.subtitles = false
	Game.progress = {"heard":[],"said":[],"back":{}}
	var mouths: Dictionary = Game.read_json("res://voice/mouths.json")
	var missing := PackedStringArray()
	for id: String in Voice.lines:
		if not ResourceLoader.exists("res://voice/"+id+".ogg"):
			missing.append(id)
		elif not Voice.lines[id].has("cut_from") and mouths.get(id,"")=="":
			missing.append(id+" (mouth)")
	check(missing.is_empty(),"script has recordings and mouth tracks. Missing "+str(missing))
	var batches := {"cab":13,"perch":10,"tea":16,"far":25,"desk":7,"inn":52,"mc":26,"hot":25,"rig":16,"bell":56,"arc":112}
	for key: String in batches:
		for i in int(batches[key]):
			var id := key+"%02d"%(i+1)
			var clip := Voice.stream(id) as AudioStreamOggVorbis
			check(Voice.lines.has(id) and clip!=null and clip.get_length()>0.22 and not clip.loop and mouths.get(id,"")!="","audio and mouth track "+id)
			if key=="arc" and clip:
				var track: String = mouths.get(id,"")
				var ticks := 0
				for j in range(2,track.length(),2):
					ticks += track.unicode_at(j)-35
				check(ticks>0 and absf(ticks*.01-clip.get_length())<.08,"lip timing "+id)
	# The same warning plays twice, once on the hotel radio and once in person.
	check(mouths.get("arc05","")==mouths.get("arc51","") and Voice.length("arc05")==Voice.length("arc51"),"warning matches the jump")
	for id: String in ["arc05","arc51","arc85"]:
		Voice.speak(id)
		var player := Voice._saying.get(id) as AudioStreamPlayer
		var expected: String = {"arc05":"Radio","arc51":"Suit","arc85":"Ship"}[id]
		check(player!=null and player.playing and player.bus==expected,"playback channel "+id)
		Voice.shush(id)
	# Archive uses its own player. Neither its audio nor its history should
	# carry through into a campaign after a skip.
	var reel := ControlRoom.new()
	reel.preview = true
	add_child(reel)
	for shot in 9:
		if shot>0:
			reel._next()
		check(reel.caption=="" and reel.line!="" and reel.tape.playing and reel.tape.stream==Voice.stream(reel.line),"archive shot "+str(shot))
	reel.finish()
	check(not reel.tape.playing and Game.progress.said.is_empty() and Game.progress.heard.is_empty(),"screening stays private")
	reel.queue_free()
	await get_tree().process_frame
	var stage := Level.new()
	add_child(stage)
	stage.set_process(false)
	stage.chat(["far06","far07"])
	var voice: AudioStreamPlayer = Voice._saying.get("far06")
	check(voice!=null and voice.playing and voice.bus=="Suit" and not Radio.busy(),"a private call plays without moving the suits")
	stage.silence()
	stage.chat(["far17"])
	await tick(maxf(Voice.length("far06"),Voice.length("far17"))+0.7)
	check("far17" in Game.progress.said and "far07" not in Game.progress.said and stage.quiet(),"discard a queued reply after a cut")
	stage.silence()
	# Live speech is centred in Buttons's helmet, but the radio position
	# follows his body. A thrown voice must stay put on the wall instead.
	var sender := Node3D.new()
	stage.add_child(sender)
	for id: String in ["bell31","bell32","bell33"]:
		Radio.say(id,sender,{"mine":true,"bus":"Suit","tape":false})
		sender.position.z += 2.
		var mic = Voice._saying.get(id)
		var tx := Radio.nearest(sender.global_position)
		check(mic is AudioStreamPlayer and mic.playing and mic.bus=="Suit" and tx!=null and tx.where()==sender.global_position,"live mic follows Buttons "+id)
		stage.silence()
	var horn := Vector3(-2.79,3.32,-26.5)
	Radio.say("bell35",horn,{"loud":true,"world":true,"tape":false})
	var speaker = Voice._saying.get("bell35")
	var bait := Radio.nearest(sender.global_position)
	check(speaker is AudioStreamPlayer3D and speaker.playing and speaker.bus=="Ship" and speaker.global_position==horn and bait!=null and bait.where()==horn,"crew and suits hear the same wall horn")
	stage.silence()
	stage.queue_free()
	await get_tree().process_frame
	check(Voice._saying.is_empty() and Voice._busy.is_empty(),"all campaign players released")
	# Fixed FPS can outrun the audio thread. Let it drain the last mix buffers
	# before quitting the engine with real Ogg playback enabled.
	for i in 6:
		OS.delay_msec(20)
		await get_tree().process_frame
	Game.testing = true
	get_tree().quit(1 if bad else 0)
