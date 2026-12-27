extends CanvasLayer
## Loose slips tucked inside the cover. Page 40 and its reveal stay untouched.
signal closed
const Chapters := preload("res://scripts/ui/chapters.gd")
const BEFORE := {"mars":"launch", "wreck":"mars", "arrival":"wreck", "climb":"arrival",
	"hush":"climb", "bones":"hush", "actual":"bones"}
const CARDS := {
	"launch": ["ZEBRA", "The passenger list",
		"Seven crates of animal feed. Seven oxygen masks. The box for passengers says zero. Gary flattens a boarding pass against my knee. His pencil's still tied to the desk.",
		["names","Write all seven names.","Gary signs first. By the time he finishes the G, I've learned to wait."],
		["lamp","Take the emergency flasher.","I write PASSENGERS on it. If we go down, the cylinder lamps will catch the signal."]],
	"mars": ["ARES", "The buddy system",
		"I know what to do when the team loses. Shake every hand on the way out. There's no aisle here. Just these boot prints and a little voice asking whether I'm coming too.",
		["pair","Make a two-person rule.","Nibs takes my paw. I thought I was the one doing the looking after."],
		["trail","Mark a way back.","We tie strips of my pennant to the rocks. Nibs takes the last strip. ‘In case I have to find you.’"]],
	"wreck": ["REG", "A line of silver",
		"The weld has a little wobble at the end. Whoever held the torch was crying or laughing or trying to do it one-handed. I'd know that wobble anywhere. It's on my report.",
		["drawing","Draw the seam for Zebra.","I draw the wobble twice. She asks me which side the person was standing on. I point to our feet."],
		["wire","Salvage the speaker wire.","Nibs winds it around his waist. ‘Long enough to put a voice somewhere else.’ He can prime a decoy faster now."]],
	"arrival": ["ZEBRA", "Next of kin",
		"The probability has one decimal place. The space for next of kin has one line. How do you tell six families that someone did the arithmetic?",
		["letters","Write to the families.","I start six times with ‘Dear’. Buttons sits down beside me. He has a whole pocket full of stamps."],
		["carbon","Keep a copy of the order.","I rub the sheet with a pencil. Under the signature is a shopping list. Milk, bread, batteries. Somebody went home after signing this."]],
	"climb": ["KEPLER", "Last exposure",
		"The camera has a little mirror on the front for taking pictures of yourself. I taped over it this morning. When I looked just now there was tape on my side of the lens too.",
		["print","Print the whole frame.","There's a hand on the edge, holding the picture steady. It has my wristwatch on."],
		["sky","Send the star chart.","An old trail light blinks back. I send the bearing to camp. They'll have a wider target when they fly."]],
	"hush": ["BUTTONS", "Someone else's shift",
		"Nibs has been drawing eyes on his eyelids. He thinks if I see them open I'll stop checking whether he's breathing. The left one's cross-eyed.",
		["relief","Take the next watch.","I write my name on the roster in ink. For the first time since March he gets a whole line crossed out."],
		["spoon","Make a silent alarm.","I tie a spoon to my sleeve. If a friend pulls the string I feel it in my elbow. The other end starts moving before I tie it on."]],
	"bones": ["GARY", "The fare",
		"A suit stood with me while the door opened. Takes quite a while, that door. First time in years I didn't have to tell somebody to go on ahead.",
		["seat","Keep a seat for it.","I leave my lunch tin on the chair. When I go to get it, the sandwiches have all been cut into triangles."],
		["tap","Thank it through the rail.","Two little taps. It puts a glove against the metal. Half a minute later, one long tap comes back. Nice to talk at my speed."]],
	"actual": ["ARES", "After the applause",
		"I used to leave the lion's head on until the last kid went home. Tonight Zebra asks what goes beside my name. She has already crossed out ‘fearless’.",
		["fear","Write ‘I was scared.’","I pin it to the badge. Nobody laughs. Then Gary says he's afraid of moths and we all have to sit down."],
		["crew","Give everyone a turn.","Seven lines for tomorrow's orders. The first one says BREAKFAST. The second one says LET HIM FINISH."]]
}
var key := ""
var card: Array
var menu: Menu
var page: Control
var response := ""
var lock := 0.0
var prior_mouse: Input.MouseMode
var was_paused := false

static func account(id: String, done: Dictionary, notes: Dictionary) -> String:
	match id:
		"mars":
			if notes.get("launch")=="names":
				return "I found a boarding pass in the sand. Somebody's checked off six names. Mine's the one without a tick. I check it myself. My paw leaves a very large hole."
		"wreck":
			if done.has("told_door") and not done.told_door:
				return "I left the weld out of my report. Since then I've drawn it on the back of my hand, on my knee and in the dust. Seems I've got a great deal to say about it."
			if notes.get("mars")=="pair":
				return "Nibs says the two-person rule counts in the ducts. We check the weld together. There's a third shadow on the wall between us."
		"arrival":
			if done.has("told_odds") and not done.told_odds:
				return "I folded the number away before Ares saw it. Now the crease runs right through the names. I don't know which part to show their families."
			if notes.get("wreck")=="drawing":
				return "I told Ares the odds. He sat with Reg's drawing for a long time. ‘Somebody loved the person on the other side,’ he said. I need six envelopes."
		"climb":
			if done.get("lost_kepler",false):
				return "Kepler hasn't returned. His camera sends us a picture every nineteen minutes. The last one was taken from underneath the table. There's one frame of film left."
			if notes.get("arrival")=="carbon":
				return "Zebra wants a photograph of the signature for the record. I'll have to use the last frame. There's somebody standing behind her again."
		"hush":
			if done.get("lost_nibs",false):
				return "His bunk's still empty. I keep finding the little alarms he made for us. He even rigged one under my kettle, in case I got sleepy making tea."
			if notes.get("climb")=="sky":
				return "The trail light is flashing through the seam in the door. I go to cover Nibs's eyes. He's asleep. I stand there with my hand up for ages."
		"bones":
			if done.get("lost_reg",false):
				return "Reg hasn't come through. I go back to the rail. The suit turns round and waits with me. I've never had company for the waiting part before."
			if notes.get("hush")=="spoon":
				return "Buttons put a spoon on my sleeve. I'm supposed to pull if I need help. The suit takes the string between two fingers and waits for me to decide."
		"actual":
			if notes.get("bones")=="tap":
				return "Gary says the best thing about talking through a rail is you can take a while to answer. I take a while. Zebra holds the pencil over the word ‘fearless’."
	return CARDS[id][2]

func open(id: String) -> void:
	key = id
	card = CARDS[key]
	was_paused = get_tree().paused
	prior_mouse = Input.mouse_mode
	get_tree().paused = true
	Controls.release_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	layer = 97
	process_mode = Node.PROCESS_MODE_ALWAYS
	page = Control.new()
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.draw.connect(_paint)
	menu = Menu.new()
	page.add_child(menu)
	menu.at = Vector2(0.115,0.625)
	menu.line = 72
	menu.size_ = 30
	menu.wide = page.size.x*0.78
	menu.items = [[card[3][1],""],[card[4][1],""],["Close the binder",""]]
	menu.chosen.connect(_choose)
	Sfx.ui("paper",-7)
	lock = 0.28
	page.queue_redraw()

func _process(dt: float) -> void:
	lock = maxf(0,lock-dt)

func _choose(i: int) -> void:
	if lock>0 or not visible:
		return
	if response!="" or i==2:
		_close()
		return
	var option: Array = card[i+3]
	response = result(key, option, Game.progress.done)
	Game.progress.get_or_add("field_notes",{})[key] = option[0]
	Game.progress.get_or_add("journal",{})[key] = card[0]+"   /   "+option[1]+"   "+response
	Game.save()
	menu.items = [["Continue",""]]
	menu.focus = 0
	menu.rects.clear()
	lock = 0.32
	Sfx.ui("paper",-7)
	page.queue_redraw()

static func result(id: String, option: Array, done: Dictionary) -> String:
	if id=="climb" and done.get("lost_kepler",false):
		return "We print the whole frame. Kepler has scored an arrow into the rock. He knew we'd look." if option[0]=="print" else "We transmit the chart. A trail light blinks back through the storm. It's a bearing we can use."
	if id=="hush" and done.get("lost_nibs",false) and option[0]=="relief":
		return "I take his watch and leave the kettle on. He'll know which window to come to."
	if id=="actual" and option[0]=="crew" and (done.get("lost_nibs") or done.get("lost_reg") or done.get("lost_kepler")):
		return "I rule seven lines. We leave the others open. Someone has to be here to hear them come in."
	return option[2]

func _close() -> void:
	if not visible:
		return
	hide()
	menu.visible = false
	get_tree().paused = was_paused
	Input.mouse_mode = prior_mouse
	Controls.release_all()
	closed.emit()
	queue_free()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and menu:
		_close()

func _paint() -> void:
	var size := page.size
	var area := Fit.safe(page)
	var mono := Game.font("mono")
	var body := Game.font("text")
	var x := size.x*0.115
	var w := size.x-2*x
	var head := Chapters.card(key)
	var paper := Rect2(x-44,area.position.y+25,w+88,area.size.y*0.54)
	page.draw_rect(Rect2(Vector2.ZERO,size),Color("120f10"))
	page.draw_rect(paper,Game.CREAM)
	for i in 3:
		page.draw_circle(paper.position+Vector2(20,paper.size.y*(0.2+i*0.3)),6,Game.INK)
	var caption: String = head[0]+"    /    "+card[0]+"    /    "+("PRIVATE" if response=="" else "FILED")
	page.draw_string(mono,Vector2(x,paper.position.y+46),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("98431d"))
	page.draw_line(Vector2(x,paper.position.y+62),Vector2(x+w,paper.position.y+62),Color("98431d"),2.0)
	page.draw_string(Game.font("title"),Vector2(x,paper.position.y+123),card[1].to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,44,Game.INK)
	var note := response if response!="" else account(key,Game.progress.done,Game.progress.get("field_notes",{}))
	var fs := roundi(28*clampf(float(Game.settings.text_size),1,1.5))
	var lines := Fit.lines(body,note,fs,w)
	while fs>18 and lines.size()*fs*1.35>paper.size.y-162:
		fs -= 1
		lines = Fit.lines(body,note,fs,w)
	for i in lines.size():
		page.draw_string(body,Vector2(x,paper.position.y+149+fs*(1+i*1.35)),lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color("26304a"))
