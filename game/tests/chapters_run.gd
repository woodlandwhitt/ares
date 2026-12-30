extends "res://tests/basin_run.gd"

func _ready() -> void:
	Game.testing = true
	Game.settings.dev = false
	Game.progress = {"chapter":"backyard","checkpoint":0,"done":{},"ends":[],"said":[],"heard":[],"back":{},"bones":0}
	L = load("res://scenes/title.tscn").instantiate()
	add_child(L)
	await tick(0.1)
	var menu: Menu = L.menu
	check(menu.home!=null and menu.items.size()==4 and menu.items[0][0]=="Play the pilot","first boot highlights the pilot")
	for bounds in [Rect2(14,6,1252,708),Rect2(72,18,1120,674),Rect2(88,10,1410,688),Rect2(16,12,1248,936)]:
		for count in [4,5]:
			menu.home.layout(bounds,count)
			var prev := Rect2()
			for r in menu.home.slots:
				check(bounds.encloses(r) and r.size.y>=56 and not r.intersects(prev),"home control fits safe area")
				prev = r
	menu._go(2)
	check(L._page=="ARCHIVE" and menu.home==null,"extras live off the title")
	menu._go(menu.items.size()-3)
	check(menu.items.size()==5 and L._page=="NIGHT SHIFT","four desk films in the Archive")
	menu._go(2)
	await tick(0.42)
	var preview := L.get_child(L.get_child_count()-1)
	check(preview.episode==2 and not preview.live,"Archive previews a decision")
	preview.finish()
	await tick(0.12)
	menu._go(4)
	check(L._page=="ARCHIVE" and not Game.progress.has("night_desk"),"back from preview without a save")
	menu._go(menu.items.size()-2)
	await tick(0.56)
	check(L._leaving and not menu.visible and not L.cam.current,"screen an intercept without a save")
	var show := L.get_child(L.get_child_count()-1)
	show.finish()
	await tick(0.12)
	check(menu.visible and L.cam.current and Game.progress.said.is_empty(),"screening returns without affecting campaign")
	menu._go(menu.items.size()-1)
	check(menu.home!=null and menu.rects.is_empty(),"return clears old hitboxes")
	L._chapters()
	check(menu.items.size()==25 and menu.items[23][0]=="Deck C" and menu.items[23][4]==false,"bonus stays after the numbered chapters")
	check(menu.items[22][0]=="Off the Dial" and menu.items[22][4]==false and menu.items[22][3]=="CROSSOVER","the crossover is open from the start, beside Deck C")
	check(menu.items[10][4] and menu.items[11][4] and menu.items[12][4] and menu.items[13][4] and menu.items[14][4],"unlock hints on a new save")
	menu._go(12)
	check(not L._leaving,"no early launch")
	var normal := Rect2(14,6,1252,708)
	menu.chapters.layout(normal, menu.items, 1.0)
	var first := menu.chapters.slots.duplicate()
	Game.progress.ends = ["dead"]
	Game.progress.heard = ["L1","L2","y1","tp5","tp1"]
	Game.progress.scraps = ["aboard","wreck","launch"]
	Game.progress.walk = {"best":210}
	Game.progress.road = {"answer":"ride","best":14,"replies":["ride"]}
	L._items()
	check(menu.items[0][0]=="Start Chapter 11","old road save unlocks Main Street")
	Game.progress.walk.run = {"step":1}
	Game.progress.walkabout_current = "walk"
	L._items()
	check(menu.items[0][0]=="Continue Chapter 9","the live patrol takes priority over a later unlock")
	Game.progress.road.run = {"leg":2}
	Game.progress.walkabout_current = "road"
	L._items()
	check(menu.items[0][0]=="Continue Chapter 10","resume the active drive")
	Game.progress.walk.erase("run")
	Game.progress.road.erase("run")
	L._chapters()
	check("2/3" in menu.items[23][3] and "2/5" in menu.items[9][3] and "SIGNAL" in menu.items[9][3],"tapes and signals follow their own chapter")
	check(not menu.items[12][4] and menu.items[12][2]=="11","street unlocked after the rover")
	menu.chapters.layout(normal,menu.items,1.0)
	check(menu.items[13][4] and menu.items[13][2]=="12","Pretty Bird waits for the diner")
	check(menu.chapters.slots[23].position.x==menu.chapters.slots[15].position.x and menu.chapters.slots[22].position.x==menu.chapters.slots[14].position.x,"Deck C stays bottom right, the crossover beside it")
	Game.progress.street = {"answer":"wait","best":220,"replies":["wait"]}
	L._items()
	check(menu.items[0][0]=="Start Chapter 12","old diner saves unlock Pretty Bird")
	Game.progress.bird = {"run":{"step":2}}
	L._items()
	check(menu.items[0][0]=="Continue Chapter 12","resume the bird trail")
	L._chapters()
	menu.chapters.layout(normal,menu.items,1.0)
	check(not menu.items[13][4],"Pretty Bird unlocked on the grid")
	check(menu.items[14][4] and menu.items[14][2]=="13","dream waits for the nest decision and return")
	Game.progress.bird = {"answer":"send","best":100,"replies":["send"]}
	L._items()
	check(menu.items[0][0]=="Start Chapter 13","existing bird saves unlock the dream")
	Game.progress.dream = {"run":{"step":3}}
	L._items()
	check(menu.items[0][0]=="Continue Chapter 13","resume the dream")
	L._chapters()
	menu.chapters.layout(normal,menu.items,1.0)
	check(not menu.items[14][4],"dream unlocked on grid")
	check(menu.items[15][4],"dish needs the last question")
	Game.progress.dream = {"answer":"stay","best":6,"replies":["stay"]}
	L._items()
	check(menu.items[0][0]=="Start Chapter 14","existing dream saves unlock the far side")
	Game.progress.dish = {"run":{"step":3}}
	L._items()
	check(menu.items[0][0]=="Continue Chapter 14","resume at the dish")
	L._chapters()
	menu.chapters.layout(normal,menu.items,1.0)
	check(not menu.items[15][4] and menu.items[15][2]=="14","dish opens before bonus chapter")
	check(menu.items[16][4],"finish the dish before the hotel")
	Game.progress.dish = {"answer":"wire","best":133,"replies":["wire"]}
	L._items()
	check(menu.items[0][0]=="Start Chapter 15","existing dish saves unlock the hotel")
	Game.progress.lodger = {"run":{"step":3}}
	L._items()
	check(menu.items[0][0]=="Continue Chapter 15","resume the luggage belt")
	L._chapters()
	menu.chapters.layout(normal,menu.items,1.0)
	check(menu.items[16][0]=="The Lodger" and not menu.items[16][4],"hotel stays on the grid")
	check(menu.items[17][4] and menu.items[17][2]=="16","settle the hotel bill before the exchange")
	Game.progress.lodger = {"answer":"key","best":140,"replies":["key"]}
	L._items()
	check(menu.items[0][0]=="Start Chapter 16","completed hotel saves unlock the new chapter")
	Game.progress.wake = {"run":{"step":3}}
	Game.progress.walkabout_current = "wake"
	L._items()
	check(menu.items[0][0]=="Continue Chapter 16","resume the escort")
	L._chapters()
	menu.chapters.layout(normal,menu.items,1.0)
	check(menu.items[17][0]=="Wake-Up Call" and not menu.items[17][4],"Chapter 16 unlocked")
	check(first == menu.chapters.slots,"the grid never moves with progress")
	for safe: Rect2 in [normal,Rect2(72,18,1120,674),Rect2(88,10,1410,688),Rect2(16,12,1248,936)]:
		for zoom: float in [1.0,1.5,2.0]:
			var grid := Menu.Chapters.new()
			grid.layout(safe,menu.items,zoom)
			var ok := grid.note_size >= 15 and grid.title_size >= 24
			for i in grid.slots.size():
				var r := grid.slots[i]
				ok = ok and safe.encloses(r)
				for j in i:
					ok = ok and not r.intersects(grid.slots[j])
				if i == grid.slots.size()-1:
					continue
				var item: Array = menu.items[i]
				var room := r.size.x-grid.gap-16
				ok = ok and Fit.wide(Game.font("bold"),item[0],grid.title_size) <= room
				ok = ok and Fit.wide(Game.font("text"),item[1],grid.note_size)+Fit.wide(Game.font("mono"),item[3],grid.tag_size)+10 <= room
				ok = ok and Menu.Chapters.card(Menu.Chapters.BOOK.keys()[i])[1]==item[0].to_upper()
			check(ok,"safe %s / %.1fx, title %d, note %d" % [safe.size,zoom,grid.title_size,grid.note_size])
	check(menu.chapters.navigate(12,1,0)==13 and menu.chapters.navigate(13,0,1)==15 and menu.chapters.navigate(14,1,0)==15 and menu.chapters.navigate(14,0,1)==16 and menu.chapters.navigate(15,0,1)==17 and menu.chapters.navigate(17,0,1)==19 and menu.chapters.navigate(19,0,1)==21 and menu.chapters.navigate(21,0,1)==23 and menu.chapters.navigate(20,0,1)==22 and menu.chapters.navigate(22,1,0)==23 and menu.chapters.navigate(23,0,1)==24,"directional navigation reaches the crossover, Deck C and Back")
	Game.progress.wake = {"answer":"send","first":2}
	for leg in 4:
		Game.progress.walkabout_current = ""
		L._items()
		check(menu.items[0][0]=="Start Chapter "+str(17+leg),"unlock "+L.RETURN[leg])
		L._chapters()
		check(not menu.items[18+leg][4],"chapter grid "+L.RETURN[leg])
		Game.progress[L.RETURN[leg]] = {"answer":"done"}
	menu._go(10)
	check(menu.chapters == null and L._page=="WHO'S ON WATCH?","chapter 9 opens the watch menu")
	L._chapters()
	menu._go(24)
	check(menu.chapters == null and not L._listing,"back resets the layout")
	get_tree().quit(1 if bad else 0)
