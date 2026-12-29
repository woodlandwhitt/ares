extends "res://tests/basin_run.gd"
## Start from a Build 16 save. Restore each grid, reload, and try each dinner reply.
func load_town() -> void:
	if L:
		L.silence()
		L.queue_free()
		await get_tree().process_frame
		Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
	L = load("res://scenes/street.tscn").instantiate()
	add_child(L)
	await tick(0.4)

func tap(key: String) -> void:
	Controls.press(key)
	await tick(0.08)
	Controls.release(key)
	await tick(0.08)

func use_item(obj: Thing) -> void:
	var p := obj.position
	if obj==L.bell:
		p.z += 1.8
	else:
		p.x -= signf(p.x)*1.8
	p.y = 0.1
	await to(p)
	var d := obj.position-p
	L.player.face(atan2(-d.x,-d.z),0.09)
	await tick(0.26)
	check(L.player.target==obj,"in reach of "+obj.label)
	await tap("use")

func _ready() -> void:
	Game.testing = true
	Game.settings.reduced_flash = true
	Game.settings.difficulty = 1
	Game.progress = {"chapter":"aboard","checkpoint":1,"done":{"ending":"dead"},"ends":["dead"],"walk":{"best":120},"road":{"answer":"ride","best":14,"replies":["ride"]},"said":[],"heard":[],"back":{},"bones":0}
	await load_town()
	await tick(4.0)
	var first := int(L.run.order[0])
	check(L.town._porcelain.get_surface_count()==1 and L.town._porcelain.get_aabb().size.y>1.3,"full seated figure on one surface")
	check(L.player.is_on_floor() and not L.bell.on,"arrive in the dark")
	L._transmit()
	await tick(1.0)
	check(L.hosts[0].walking,"the microphone attracts a suit")
	await tap("ability")
	check(not Radio.busy() and not L.hosts[0].walking,"cut the microphone")
	await tap("ability")
	check(L.goal() in L.checks,"side trip points to a claim check")
	for j in 3:
		var i: int = L._next()
		var old_x: float = L.town._figures[0].get_child(2).position.x
		await use_item(L.checks[i])
		check(L.run.checks.size()==j+1,"collect once")
		await use_item(L.panels[i])
		await tick(4.5)
		if j == 0:
			L.hud._pick(3)
			await tick(3)
			check(L.mode=="enter","repeat the pattern")
			L.hud._pick(int(L.run.codes[0][0])%3)
			await tick(0.2)
			check(Radio.busy() and L.run.faults==1 and L.stage==0,"bad fuse broadcasts your position")
			await tap("ability")
			await use_item(L.panels[i])
			await tick(3)
		check(L.mode=="enter" and L.hud.choices.size()==5,"switches ready")
		for n in L.run.codes[j]:
			L.hud._pick(int(n)-1)
			await tick(0.12)
		if j==2:
			check(L.mode=="link" and L.hud.choices.size()==2,"choose how to tell camp")
			L.hud._pick(0)
		await tick(2.8)
		check(L.stage==j+1 and L.town._lit[i].visible and not L.panels[i].on,"power restored")
		check(L.town._figures[0].get_child(2).position.x<old_x,"the window changed")
		if L.stage!=j+1:
			get_tree().quit(1)
			return
		await tap("ability")
		if j==0:
			await tap("radio")
			check(L.hud.choices.size()==1,"one powered loudspeaker")
			await tap("pick1")
			check(L.run.pages.size()==1 and Radio.busy() and (Radio.live[0].at is Vector3),"route a call to a shop")
			await tap("ability")
			await L.caught(L.hosts[0])
			await load_town()
			check(L.run.pages.size()==1 and L.radio_choices().is_empty(),"no free replay after a checkpoint")
			check(L.run.rescues==1 and L.stage==1 and not L.checks[first].on and L.town._lit[first].visible,"rescue and reload preserve the lit grid and ticket")
	check(L.town.meter.text.ends_with("ONLINE") and L.run.link=="call","the camp has air")
	for item in L.town.counter_items:
		var bounds: AABB = item.transform * Props.box(item)
		check(absf(bounds.position.y-0.91)<0.002,"flush with diner counter")
	check(L.bell.on and L.town.special.visible,"service at the counter")
	var saved: Dictionary = L.run.duplicate(true)
	for i in 3:
		if i>0:
			Game.progress.street.run = saved.duplicate(true)
			await load_town()
		await use_item(L.bell)
		check(L.hud.choices.size()==4,"three choices and a way back")
		L.hud._pick(i)
		await tick(16.0)
		check(L.book.replies.size()==i+1 and not L.book.has("run"),"reply recorded")
	check(Patches.have("regular") and Patches.have("counter") and not Patches.have("fuse"),"regular customer with one blown fuse")
	Game.progress.road.answer = "knock"
	Game.progress.night_desk = {"3":"send"}
	await load_town()
	check(L.checks[0].get_children().any(func(n):return n is OmniLight3D and n.visible),"night desk sends a light to the first booth")
	check(L.run.passenger=="knock","the road answer follows Nibs")
	L.mode = "enter"
	L._prompt()
	check(L.hud.note.contains(L._code_text()), "knocks give the first code")
	L.stage = 2
	L.mode = "link"
	L._prompt()
	L.hud._pick(1)
	await tick(2.8)
	check(L.stage==3 and L.run.link=="silent" and L.echo>15,"a silent restart buys time")
	check(int(L.run.order[0])!=first and Game.progress.road.best==14,"new first street, earlier score intact")
	get_tree().quit(1 if bad else 0)
