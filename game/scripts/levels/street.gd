extends Level
## Walkabout, 11. A town all ready for the people who never came.
const Town := preload("res://scripts/world/main_street.gd")
const TICKETS := [
	"Check 01. One coat, child's size. Both pockets full of red dust.",
	"Check 02. A lunch tin for seven. Eight spoons inside.",
	"Check 03. A birdcage. Return to owner if it starts talking."
]
const REPLIES := {
	"soup": "Order the special.",
	"wait": "Leave the table for the next crew.",
	"claim": "Trade three checks for the cage."
}
const OUTCOMES := {
	"soup":"The soup is thirty years old. The spoon is still warm.",
	"wait":"The till prints a reservation for tomorrow. It has yesterday's date.",
	"claim":"The cage comes up empty. Something inside it takes a breath."
}
var town: Town
var book: Dictionary
var run: Dictionary
var panels: Array[Thing] = []
var checks: Array[Thing] = []
var bell: Thing
var hosts: Array[Host] = []
var stage := 0
var mode := "walk"
var entered := 0
var echo := 12.0
var _refresh := 0.0
var _side_trip := false

func _ready() -> void:
	chapter = "street"
	Game.progress.walkabout_current = "street"
	book = Game.progress.get_or_add("street",{})
	if not book.has("run"):
		_new_shift()
	run = book.run
	run.get_or_add("pages",[])
	run.get_or_add("evidence",[])
	run.get_or_add("horn",Game.progress.get("road",{}).get("answered",false))
	run.get_or_add("passenger", Game.progress.get("road",{}).get("answer","lock"))
	run.get_or_add("link", "silent" if int(run.step)==3 else "")
	Game.save()
	stage = int(run.step)
	base("nibs")
	Game.returning = false
	town = Town.new()
	add_child(town)
	town.build(run.sides)
	town.power(run.order,stage)
	player.surface = "grate"
	var torch := SpotLight3D.new()
	player.cam.add_child(torch)
	torch.light_color = Color("ffe1b2")
	torch.light_energy = 4.0
	torch.spot_angle = 36
	torch.spot_range = 19
	hud.claims = {}
	hud.display = 1.0
	hud.playing = true
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[3] = true
	hud.touch.buttons.ability[0] = "CUT MIC"
	air_of("air_hall",-3)
	for i in 3:
		panels.append(Thing.put(self,town.keys[i],"Read the breaker",_inspect.bind(i),2.8))
		checks.append(Thing.put(self,town.slips[i],"Take claim check",_collect.bind(i),2.8))
		checks[i].on = not _found(i)
		if Game.dispatched(3) and checks[i].on:
			var beacon := OmniLight3D.new()
			beacon.light_color = Game.TEAL
			beacon.light_energy = 3.1
			beacon.omni_range = 6.0
			checks[i].add_child(beacon)
			beacon.position.y = 1.3
	bell = Thing.put(self,Town.BELL,"Ring for service",_serve,2.9)
	_sync()
	_spawn()
	_checkpoint()
	for i in mini(stage,2):
		if stage < 3:
			_let_out()
	Game.fade(0,0.8)
	if stage==0 and run.checks.is_empty():
		_intro()
	else:
		hud.tell("The recycler is running. Check the diner." if stage==3 else "The lamps you fixed are still on. The seats have moved.",4)

func _new_shift() -> void:
	var order := [0,1,2]
	order.shuffle()
	if order[0] == int(book.get("last",-1)):
		order.push_back(order.pop_front())
	var sides := []
	var codes := []
	for i in 3:
		sides.append(1 if randi()%2 else -1)
		var seq := []
		for j in i+2:
			var n := randi_range(1,3)
			if j>0 and n==seq.back():
				n = n%3+1
			seq.append(n)
		codes.append(seq)
	book.run = {"order":order,"sides":sides,"codes":codes,"step":0,"checks":[],"faults":0,"rescues":0,"time":0.0}
	Game.save()

func _intro() -> void:
	await hud.chapter_title("street",3.4)
	if mode == "walk" and stage == 0:
		await roll_film(film("doors"))
	if mode != "walk" or stage > 0:
		return
	var greeting: String = {"ride":"The cab is empty. Wet footprints lead to the diner.",
		"lock":"We locked it out. The lift log says three passengers.",
		"knock":"The suit left you the first switch code."}.get(run.passenger,"We're below the surface.")
	if run.horn:
		greeting = "A horn answers Gary from the post office. He unplugs ours. It answers again."
		Sfx.at("horn",Vector3(9.4,1.8,0),-6,0.82)
	hud.tell(greeting+" Find three red breakers to restart camp air.",7)
	if run.passenger=="ride":
		Sfx.at("knock",player.position+Vector3(0,1,2),-3)
		Radio.say("n3",player)
	else:
		Radio.say("u82",player)

func film(which: String) -> Walk:
	var f := Walk.new()
	f.level = self
	f.section = which
	f.guest = town.special
	return f

func _checkpoint() -> void:
	var z: float = 7.4 if stage==0 else Town.Z[int(run.order[stage-1])]
	player.position = Vector3(0,0.06,z)
	player.velocity = Vector3.ZERO
	player.face(0,0.05)
	for i in hosts.size():
		var h := hosts[i]
		var street := (i+stage)%3
		h.position = Vector3(-int(run.sides[street])*7.8,0,Town.Z[street])
		h.reset_physics_interpolation()
	echo = 12.0

func _spawn() -> void:
	var count := 1 if Game.settings.difficulty==0 else (3 if Game.settings.difficulty==2 else 2)
	for i in count:
		var h := Host.new()
		h.id = ["okafor","hale","marsh"][i]
		h.level = self
		h.pace = 0.88
		add_child(h)
		h.body = HostBody.new()
		h.add_child(h.body)
		hosts.append(h)

# Take the middle aisle between side streets, away from the booth seats.
func _junction(p: Vector3) -> float:
	return clampf(snappedf(p.z,16.0),-32,0) if absf(p.x)>4.6 else p.z

func path(a: Vector3,b: Vector3) -> PackedVector3Array:
	var result := PackedVector3Array([a])
	if absf(_junction(a)-_junction(b)) > 0.1:
		if absf(a.x)>1.6:
			result.append(Vector3(0,0,_junction(a)))
		result.append(Vector3(0,0,_junction(b)))
	result.append(b)
	return result

func open_at(p: Vector3) -> bool:
	if p.z < -46.25 or p.z>9.35 or absf(p.x)>11.5:
		return false
	if p.z < -38 and absf(p.x)>1.85 and p.z > -45.3:
		return false
	return absf(p.x)<4.72 or absf(p.z-clampf(snappedf(p.z,16),-32,0))<3.75

func _found(i: int) -> bool:
	return run.checks.any(func(v): return int(v)==i)

func _next() -> int:
	return int(run.order[stage]) if stage<3 else -1

func _sync() -> void:
	for i in 3:
		panels[i].on = not run.order.slice(0,stage).any(func(v):return int(v)==i)
		panels[i].label = "Start the lights" if i==_next() else "Read the street sign"
	bell.on = stage==3
	_refresh = 0.0

func _collect(i: int) -> void:
	if mode!="walk" or _found(i):
		return
	run.checks.append(i)
	checks[i].on = false
	for lamp in checks[i].get_children():
		if lamp is OmniLight3D:
			lamp.visible = false
	run.evidence.append(TICKETS[i])
	Game.save()
	Sfx.ui("paper",-4)
	hud.tell(TICKETS[i]+("   Bring all three to the diner." if run.checks.size()==3 else ""),6)
	_side_trip = false
	_refresh = 0

func _inspect(i: int) -> void:
	if mode!="walk":
		return
	if i!=_next():
		hud.tell("No current. Restore "+Town.STREETS[_next()]+" first.",3.5)
		return
	_side_trip = false
	player.free = false
	player.watch(panels[i].position,0.45)
	_play_code()

func _code_text() -> String:
	var digits := PackedStringArray()
	for digit in run.codes[stage]:
		digits.append(str(int(digit)))
	return "   ".join(digits)

func _play_code() -> void:
	mode = "listen"
	entered = 0
	silence()
	var i := _next()
	hud.tell("Remember the order. Tap the same switches.",2.2)
	await wait(0.7)
	var shown := ""
	for digit in run.codes[stage]:
		var n := int(digit)
		shown += str(n)+"   "
		var light: Label3D = town.digits[i][n-1]
		light.modulate = Game.ORANGE
		light.text = "["+str(n)+"]"
		hud.tell("BREAKER    /    "+shown,1.1)
		Sfx.ui("ping",-6,0.68+n*0.23)
		Controls.buzz(24,0.3)
		await wait(0.64)
		light.modulate = Town.TILE
		light.text = str(n)
		await wait(0.18)
	mode = "enter"
	_prompt()

func _prompt() -> void:
	if mode=="enter":
		var helped: bool = stage==0 and run.passenger=="knock"
		var clue := "   /   "+_code_text() if helped or Game.settings.difficulty==0 or int(run.faults)>=2 and Game.settings.help else ""
		hud.tell("Switch %d of %d" % [entered+1,run.codes[stage].size()]+clue,60)
	hud.choice_at = 0.80 if mode=="enter" else 0.5
	hud.choose(radio_choices().map(func(c): return c[0]))

# Each breaker charges one PA announcement. The nearest voice rule still
# applies, so routing a call across the tunnel can cut off your own exit.
func _page(i: int) -> void:
	if mode!="walk" or str(i) in run.pages:
		return
	var side := -int(run.sides[i])
	var at := Vector3(side*11.38,2.28,Town.Z[i])
	silence()
	run.pages.append(str(i))
	echo = 9.0
	Sfx.at("click_on",at,-4)
	Radio.say("n81",at,{"world":true,"loud":true,"tape":false})
	var store: String = Town.STORES[i][int(side>0)]
	var line: String = "PA   /   "+store+"   •   "+["The postmistress asks me for a stamp. Her mouth is painted on.",
		"The projector starts. It’s a film of me approaching this switch. I’m still outside in the film.",
		"The bowling shoes are in pairs. Seven wet left feet. Seven dry right feet."][i]
	run.evidence.append(line)
	hud.tell(line,6)
	_refresh = 0
	Game.save()

func radio_choices() -> Array:
	if mode=="walk" and not over:
		var routes := []
		for j in stage:
			var i := int(run.order[j])
			if str(i) not in run.pages:
				routes.append(["Divert to "+Town.STREETS[i],_page.bind(i)])
		return routes
	if mode=="link":
		return [["Call camp. Risk the suits.",_connect_grid.bind("call")],["Send a silent pulse.",_connect_grid.bind("silent")]]
	if mode=="enter":
		return [["Switch 1",_push.bind(1)],["Switch 2",_push.bind(2)],["Switch 3",_push.bind(3)],["Show me again",_play_code],["Step back",_back]]
	if mode=="dinner":
		var opts := []
		for id: String in REPLIES:
			if id!="claim" or run.checks.size()==3:
				opts.append([REPLIES[id],_finish.bind(id)])
		opts.append(["Check the other booths",_back])
		return opts
	return []

func _back() -> void:
	_side_trip = mode=="dinner" and run.checks.size()<3
	mode = "walk"
	player.let_go()
	player.free = true
	hud.note_t = 0
	_refresh = 0

func _push(n: int) -> void:
	if n != int(run.codes[stage][entered]):
		run.faults = int(run.faults)+1
		Game.save()
		Sfx.ui("breaker",-5,0.6)
		_back()
		hud.tell("The line is live! Tap CUT MIC to stop the suits, then try again.",5)
		_transmit()
		return
	Sfx.ui("switch",-4)
	entered += 1
	if entered < run.codes[stage].size():
		_prompt()
		return
	if stage==2:
		mode = "link"
		hud.tell("The line is ready. Nibs promised Buttons he'd call. The microphone will wake the suits.",60)
		_prompt()
		return
	_connect_grid("")

func _connect_grid(link: String) -> void:
	if mode not in ["enter","link"]:
		return
	mode = "blink"
	run.link = link
	stage += 1
	run.step = stage
	Game.save()
	_sync()
	hud.note_t = 0
	hud.point_t = 0
	player.watch(Vector3(signf(player.position.x)*12,1.66,Town.Z[int(run.order[stage-1])]),0.5)
	await wait(0.4)
	await _dark()
	_back()
	if stage < 3:
		_let_out()
	echo = 8.0
	if stage==3:
		if run.link=="call":
			hud.tell("The fans start. Your microphone is live. CUT MIC!",7)
			_phone_home()
		else:
			Sfx.ui("knock",-4)
			hud.tell("Air online. Nibs taps their old code on the pipe. One sleepy tap comes back. He can finally sit down.",7)
			echo = 20.0
	else:
		var story := "Auxiliary power. A child's height marks inside the shop window. The last one is dated tomorrow."
		if stage==2:
			story = "The fans twitch. The mannequins squeeze together to make room for a meerkat."
		hud.tell(story,6)
		Radio.say(["n67","n3"][stage-1],player,{"tape":false})

func _dark() -> void:
	Sfx.ui("power_down",-6)
	var slow: bool = Game.settings.reduced_flash
	await Game.fade(1,0.55 if slow else 0.19)
	town.power(run.order,stage)
	Sfx.at("creak",player.position+Vector3(0,1,1.8),-3,0.77)
	await wait(0.46)
	Sfx.ui("power_up",-7)
	await Game.fade(0,0.75 if slow else 0.37)

func _serve() -> void:
	if mode!="walk" or stage!=3:
		return
	mode = "dinner"
	silence()
	player.free = false
	player.watch(Town.BELL+Vector3(0,0.55,-1.1),0.65)
	Sfx.ui("clock_ring",-9,1.32)
	var receipts := {"ride":"An extra bowl. It's wearing Gary's seat belt.",
		"lock":"The coat check has the keys to the locked rover.",
		"knock":"Two taps from the till. Nibs taps back once."}
	hud.tell(receipts.get(run.passenger,"The soup is warm.")+" Three checks buy the cage.",10)
	hud.point_t = 0
	_prompt()

func _finish(answer: String) -> void:
	over = true
	mode = "done"
	hud.playing = false
	hud.list = []
	hud.note_t = 0
	book.answer = answer
	book.evidence = run.evidence.duplicate()
	book.link = run.link
	book.best = minf(float(run.time),float(book.get("best",INF)))
	book.last = run.order[0]
	var replies: Array = book.get_or_add("replies",[])
	if not answer in replies:
		replies.append(answer)
	book.erase("run")
	Game.save()
	Patches.give("street")
	if int(run.faults)==0 and int(run.rescues)==0:
		Patches.give("fuse")
	if answer=="claim":
		Patches.give("counter")
	if replies.size()==3:
		Patches.give("regular")
	Sfx.at("spoons",Town.BELL,-3)
	await Game.fade(1,0.6)
	town.special.position = Vector3(0,0.915,-46.95)
	Sfx.ui("knock",-4,0.65)
	await Game.fade(0,0.8)
	hud.tell(OUTCOMES[answer],5)
	await wait(5)
	await roll_film(film("whistle"))
	Game.carry_on("bird","MAIN STREET, MARS    /    %d OF 3 CHECKS" % run.checks.size(),"OPEN ALL NIGHT",
		"Reg hears the bird whistle from the empty cage. The tunnel whistles back." if answer=="claim" else "A whistle comes from the service tunnel. Reg goes to find out who answered.")

func _phone_home() -> void:
	silence()
	var epoch := _talk
	await Radio.say("cab11",player,{"tape":false})
	if epoch==_talk and not over:
		# His reply comes from the town's speakers, right over your shoulder.
		Radio.say("cab12",player.position+player.cam.global_basis.z*2.0,{"bus":"Ship","tape":false})

func _transmit() -> void:
	silence()
	Radio.say(["n82","n97","n83","n86"][stage],player,{"copy":true,"tape":false})
	echo = 10.0 if Game.settings.difficulty==0 else 7.5

# ---- shop dummies ----------------------------------------------------------------------------------------------------------
# They only move when nobody's looking, and they never get up to do it. What they want is for the suits to hear you.
class Stray:
	var body: Node3D
	var home := Vector3.ZERO
	var near := 0.0
	var rest := 6.0
	var scrape := 0.0
var strays: Array[Stray] = []
var _caught_out := 0

func _let_out() -> void:
	var most := 1 if Game.settings.difficulty==0 else 2
	if strays.size() >= mini(stage,most) or town._porcelain == null:
		return
	var i := int(run.order[strays.size()])
	var s := Stray.new()
	s.body = Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = town._porcelain
	s.body.add_child(m)
	add_child(s.body)
	s.home = Vector3(-int(run.sides[i])*10.6,0.0,Town.Z[i]+1.2)
	s.body.position = s.home
	if strays.size() == 1:                     # the second one's been to some trouble
		var tag := Label3D.new()
		tag.text = "NIBS"
		tag.font = Game.font("bold")
		tag.font_size = 40
		tag.pixel_size = 0.0021
		tag.modulate = Game.INK
		tag.outline_size = 10
		tag.outline_modulate = Game.CREAM
		s.body.add_child(tag)
		tag.position = Vector3(0.09,0.92,0.15)
	strays.append(s)

func _seen(at: Vector3) -> bool:
	if not player.cam.is_position_in_frustum(at) and not player.cam.is_position_in_frustum(at+Vector3.UP*0.7):
		return false
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(player.eye(),at+Vector3.UP*0.5,1,[player.get_rid()]))
	return hit.is_empty()

func _creep(dt: float) -> void:
	for s in strays:
		s.rest -= dt
		var at := s.body.position+Vector3.UP*0.6
		var gap := Vector2(player.position.x-s.body.position.x,player.position.z-s.body.position.z)
		if _seen(at):
			s.near = 0.0
			if gap.length() < 5.5 and s.body.position.distance_to(s.home) > 2.0 and once("stray%d"%_caught_out):
				_caught_out += 1
				Sfx.at("creak",at,-4,0.6)
				Patches.give("window_shop")
				if quiet() and _caught_out <= 4:
					chat([["st01","st02","st03","st04"][_caught_out-1]])
			continue
		if s.rest > 0.0 or player.position.z < -36.0:
			continue
		if gap.length() > 1.55:
			var way := path(s.body.position,player.position)
			var to_ := way[mini(1,way.size()-1)]
			var d := Vector3(to_.x-s.body.position.x,0,to_.z-s.body.position.z)
			var pace := (1.25 if Game.settings.difficulty==0 else 1.75)*(1.0 if gap.length() > 4.0 else 0.6)
			s.body.position += d.limit_length(pace*dt)
			s.body.rotation.y = atan2(gap.x,gap.y)
			s.scrape -= dt
			if s.scrape <= 0.0:
				s.scrape = randf_range(0.8,1.5)
				Sfx.at("creak",s.body.position,-9,randf_range(1.2,1.5),4.0)
		else:
			s.near += dt
			if s.near > 1.1:                    # a tap on the shoulder
				s.near = 0.0
				s.rest = 15.0
				s.body.position = s.home
				Sfx.at("palm",player.position+player.cam.global_basis.z*0.7+Vector3.UP*0.5,-2,1.15)
				Controls.buzz(70,0.8)
				player.shake = 0.35 if not Game.settings.reduced_flash else 0.0
				if not Radio.busy():
					hud.tell("Something taps your shoulder. The nearest seat is empty, and your microphone's on.",4.5)
					_transmit()

func ability() -> void:
	if mode!="walk" or over:
		return
	if Radio.busy():
		silence()
		Sfx.ui("cutoff",-5)
		echo = 8.0
	else:
		_side_trip = not _side_trip and run.checks.size()<3
		_refresh = 0

func caught(_by: Node) -> void:
	if mode!="walk" or over or Game.has_meta("safe"):
		return
	mode = "rescue"
	run.rescues = int(run.rescues)+1
	Game.save()
	silence()
	player.free = false
	Sfx.ui("caught",-4)
	await Game.fade(1,0.38)
	_checkpoint()
	await wait(0.5)
	_back()
	Game.fade(0,0.7)
	hud.tell("The lights stayed on. Cut the microphone when you hear your own voice.",5)

func goal() -> Variant:
	if _side_trip:
		var nearest: Thing
		for item in checks:
			if item.on and (not nearest or player.position.distance_to(item.position)<player.position.distance_to(nearest.position)):
				nearest = item
		if nearest:
			return nearest
	return panels[_next()] if stage<3 else bell

# Guide around the corner instead of pointing straight through a storefront.
func waypoint() -> Vector3:
	var p := player.position
	var dest: Vector3 = goal().position
	var crossing := clampf(snappedf(dest.z,16),-32,0)
	if dest.z < -38:
		crossing = -43.0
	if absf(p.z-crossing)<2.6:
		return dest
	if absf(p.x)>3.0:
		return Vector3(0,0.72,_junction(p))
	return Vector3(0,0.72,crossing)

func hint() -> void:
	if mode=="enter":
		hud.tell("Switches    /    "+_code_text(),6)
	elif mode=="walk":
		hud.tell("Follow the orange arrow. CHECKS points to blue booths. CUT MIC stops the suits.",6)

func _process(dt: float) -> void:
	super(dt)
	if over:
		return
	run.time = float(run.time)+dt
	if mode in ["enter","link","dinner"] and hud.choices.is_empty():
		_prompt()
	hud.touch.buttons.radio[0] = "PA"
	hud.touch.buttons.radio[3] = mode=="walk" and stage>run.pages.size()
	hud.touch.buttons.jump[3] = mode=="walk"
	hud.touch.buttons.ability[3] = mode=="walk" and (Radio.busy() or run.checks.size()<3)
	if mode!="walk":
		hud.point_t = 0
		return
	echo -= dt
	if echo<=0 and not Radio.busy():
		_transmit()
	_creep(dt)
	hud.touch.buttons.ability[0] = "CUT MIC" if Radio.busy() else ("STREET" if _side_trip else "CHECKS")
	_refresh -= dt
	if _refresh > 0:
		return
	_refresh = 0.12
	# When you turn your back the lit windows turn to watch you.
	for j in stage:
		var i := int(run.order[j])
		for side in 2:
			var window := town._figures[i*2+side]
			var watcher := window.get_child(1) as Node3D
			var at := watcher.global_position+Vector3.UP
			if player.cam.is_position_in_frustum(at) or player.position.distance_to(at)>19:
				continue
			var local := window.to_local(player.global_position)
			watcher.rotation.y = clampf(atan2(local.x,maxf(local.z,0.1)),-0.98,0.98)
			if absf(watcher.rotation.y)>0.67 and once("window%d"%i):
				Sfx.at("palm",at,-5,0.74)
	hud.point_at = waypoint()
	hud.point_t = 1.0
	var target: String = "Claim check" if _side_trip else (Town.STREETS[_next()] if stage<3 else "Diner bell")
	hud.list = [["POWER","%d / 3"%stage,false],["FIND",target,false],["CHECKS","%d / 3"%run.checks.size(),false],
		["VOICE","CUT MIC" if Radio.busy() else "In %ds"%ceili(maxf(echo,0)),false,Radio.busy()]]
	if Game.dispatched(3) and run.checks.size()<3:
		var closest := INF
		var name_ := ""
		for i in checks.size():
			if not checks[i].on:
				continue
			var distance := player.position.distance_to(checks[i].position)
			if distance<closest:
				closest = distance
				name_ = Town.STREETS[i]
		if name_!="":
			hud.list.append(["MAP",name_+"   %d m"%ceili(closest),false])
			if mode=="walk" and not _side_trip and once("mapped"):
				hud.tell("A map came down the wire. CHECKS routes you to the blue booths.",5.3)
	if stage>run.pages.size():
		hud.list.append(["PA" if Controls.on_phone() else "PA  [R]","Divert ×%d"%(stage-run.pages.size()),false])

## It comes out of the ceiling, and it's louder in the streets you've lit.
func music_now() -> Array:
	return ["music_street", [-24.0, -19.0, -16.0, -14.0][mini(stage, 3)]]

## For the developer menu.
func showpieces() -> Array:
	return [["Opening film", func(): roll_film(film("doors"))], ["Closing film", func(): roll_film(film("whistle"))], ["Wake the dummies", func():
		stage = maxi(stage, 1)
		_let_out()
		for s in strays:
			s.rest = 0.0]]
