extends "res://tests/basin_run.gd"
## Make both choices at each desk. Keep the Archive out of the save.
const Film := preload("res://scripts/world/night_shift.gd")
const Type := preload("res://scripts/ui/subtitle.gd")

func fits(tag: Label3D,w: float,h: float) -> bool:
	var size_ := tag.font.get_multiline_string_size(tag.text,HORIZONTAL_ALIGNMENT_CENTER,-1,tag.font_size)
	size_.y += tag.text.count("\n")*tag.line_spacing
	return size_.x*tag.pixel_size<=w and size_.y*tag.pixel_size<=h

func station(i: int, choice: int, live: bool) -> void:
	var before: Dictionary = Game.progress.duplicate(true)
	var f := Film.new()
	f.episode = i
	f.live = live
	add_child(f)
	check(f.shot==0 and f.line=="mc%02d"%(6*i+1) and f.preview,"desk "+str(i))
	check((f.caption!="")==bool(Game.settings.subtitles),"honours caption preference")
	for j in 3:
		f._next()
	f._process(12)
	check(fits(f.counter,7.,.48) and fits(f.order,.91,.44),"desk sign and order fit the printed area")
	check(f.waiting and f.shot==2 and f.caption=="","the film waits for you")
	if choice<0:
		f.finish()
	else:
		var e := InputEventAction.new()
		e.action = "pick1" if choice==0 else "pick2"
		e.pressed = true
		f._input(e)
		check(fits(f.order,.91,.44),"receipt fits after the decision")
		check(f.shot==3 and not f.waiting and f.line=="mc%02d"%(6*i+4+choice),"the lever changes the next performance")
		if live:
			check(Game.dispatched(i)==(choice==1),"dispatch available to the next level")
		f._next()
		f._next()
		if live and Game.four_originals():
			check(not f.done and f.line=="mc25","four originals open the last tape")
			f._next()
			f._process(1.1)
			check(f.line=="mc26" and Game.progress.get("desk_coda",false),"listen through the last reply")
			f._next()
		check(f.done,"end of transmission")
	if not live or choice<0:
		check(before==Game.progress,"skipping and previewing leave the decision alone")
	f.queue_free()
	await get_tree().process_frame

func typography() -> void:
	var longest := ""
	for id: String in Voice.lines:
		if longest=="" or Voice.lines[id].text.length()>Voice.lines[longest].text.length():
			longest = id
	var line: Dictionary = Voice.lines[longest]
	var row := {"name":line.name,"text":line.text}
	for safe: Rect2 in [Rect2(72,18,1120,674),Rect2(16,12,1248,936),Rect2(30,16,1490,688)]:
		for zoom in [1.0,1.25,1.5,2.0]:
			Game.settings.text_size = zoom
			var box := Type.wrap(row,safe,430)
			var text := " ".join(box.lines)
			check(box.n==roundi(25*zoom) and box.size.x<=430 and box.size.y<=190 and box.lines.size()>2 and text.replace(" ","")==line.text.replace(" ",""),"full text survives paging at "+str(zoom))
			var full := Type.wrap(row,safe,safe.size.x)
			check(full.size.x<=safe.size.x*0.64 and full.n==box.n and full.ns==box.ns,"same type in a wider frame")

func transition() -> void:
	# Use the real intermission wrapper. A finished level should be silent
	# until the camera is given back and the passage can take over.
	var level := Level.new()
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	level.base("zebra")
	level.over = true
	var before := level.process_mode
	Game.night_shift(0)
	await tick(0.53)
	var active: Film
	for node in Game.get_children():
		if node is Film:
			active = node
	check(active!=null and not level.visible and not level.hud.visible and not level.can_process(),"intermission suspends the old level")
	if active:
		active.finish()
	await tick(0.12)
	check(level.visible and level.hud.visible and level.process_mode==before,"passage can resume after the film")
	get_tree().current_scene = self
	level.queue_free()
	await get_tree().process_frame

func _ready() -> void:
	Game.testing = true
	Game.progress = {"chapter":"launch","checkpoint":0,"done":{},"heard":[],"said":[],"ends":[],"bones":0,"back":{}}
	typography()
	Game.settings.subtitles = false
	await station(0,-1,true)
	await station(0,1,false)
	Game.settings.subtitles = true
	for i in 4:
		await station(i,1,true)
		Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
		check(Game.dispatched(i) and not Game.four_originals(),"aid survives reload")
		await station(i,0,true)
	check(Patches.have("originals"),"chain of custody")
	await station(0,1,false)
	await transition()
	get_tree().quit(1 if bad else 0)
