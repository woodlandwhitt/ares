extends Level
## Walkabout, 10. Gary drives. When the lights go out, Nibs has to walk.
const Land := preload("res://scripts/levels/road_look.gd")
const Truck := preload("res://scripts/world/rover.gd")
const JOBS := ["THE LAST CELL", "BREATHE IN", "THE CALL BOX"]
const SKY := ["First light", "Dust front", "After dark"]
const LEG := Land.LEG
var look: Land
var rover: Truck
var hosts: Array[Host] = []
var snags: Array = []
var logbook: Dictionary
var run: Dictionary
var stage := 0
var leg := 0
var miles := 0.0
var speed := 0.0
var side_speed := 0.0
var boost := 0.0
var cruise := false
var stop: Node3D
var rider: HostBody
var beacons: Array[Node3D] = []
var obstacles: Array[Node3D] = []
var prize: Thing
var hatch: Thing
var source: Node3D
var lamp: SpotLight3D
var cooldown := 0.0
var echo := 0.0
var clock := 0.0
var pressure := 0.0
var next_mark := 0
var _update := 0.0
var engine: Node
var storm: Node
var _rescue := false
var _decision := false
var _turn := 0.0

func _ready() -> void:
	chapter = "road"
	logbook = Game.progress.get_or_add("road", {})
	if not logbook.has("run"):
		var variant := (int(logbook.get("last",randi_range(0,5)))+randi_range(1,5)) % 6
		logbook.run = {"leg":0,"parked":false,"loaded":false,"seed":variant,
			"hits":0,"tags":0,"rescues":0,"leg_tags":0}
		Game.save()
	run = logbook.run
	leg = int(run.leg)
	base("gary")
	Game.returning = false
	look = Land.new()
	add_child(look)
	look.build(int(run.seed))
	rover = Truck.new()
	add_child(rover)
	lamp = SpotLight3D.new()
	player.cam.add_child(lamp)
	lamp.spot_angle = 32
	lamp.spot_range = 21
	lamp.light_energy = 4.5
	lamp.light_color = Color("ffe5bc")
	hud.playing = true
	hud.claims = {}
	hud.display = 1.0
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[3] = true
	if not Game.testing:
		engine = Sfx.loop("hum",self,-22.0,"World")
		storm = Sfx.loop("storm",self,-80.0,"World")
	_leg()
	if run.parked:
		_park()
	elif leg == 0:
		_intro()
	Game.fade(0.0,1.0)

func _intro() -> void:
	await hud.title("WALKABOUT     /     10","ARE WE THERE YET",3.1)
	if stage == 0 and leg == 0:
		hud.tell("Gary, floor it.     /     I am. This is four.",5)
		chat(["g50","ba45"])

func _leg() -> void:
	if not run.parked:
		run.leg_tags = 0
	cooldown = 0
	stage = 0
	speed = 0
	boost = 0
	cruise = false
	side_speed = 0
	_turn = 0
	miles = leg*LEG
	next_mark = 0
	player.turn_into("gary")
	player.seated = true
	player.velocity = Vector3.ZERO
	player.duck = 0
	player.free = true
	player.limit = Vector2(1.14,0.68)
	player.limit_at = 0
	player.face(0,-0.09)
	lamp.visible = false
	rover.body.collision_layer = 0
	_pose(0)
	rover.reset_physics_interpolation()
	player.reset_physics_interpolation()
	hud.touch.buttons.jump[0] = "CRUISE"
	hud.touch.buttons.ability[0] = "FLOOR IT"
	hud.ring = -1.0
	hud.point_t = 0
	if leg == 2:
		look.set_night()
		air_of("air_night")
	else:
		look.set_morning(0.15,0.94 if leg == 1 else 0.12)
		air_of("air_mars")
	if storm:
		storm.volume_db = -21 if leg == 1 else -80
	if engine:
		engine.volume_db = -19
	for beam in rover.lamps:
		beam.visible = leg != 0
	if stop:
		stop.queue_free()
	stop = Node3D.new()
	add_child(stop)
	beacons.clear()
	obstacles.clear()
	for i in 5:
		var d := miles+58.0+i*53
		var side := -1 if (i+int(run.seed)+leg)%3 == 0 else 1
		var x := look.lane(d)
		var beacon := Node3D.new()
		stop.add_child(beacon)
		beacon.position = look.on_ground(x+side*2.65,-d)
		for edge in [-1,1]:
			_bar(beacon,Vector3(edge*2.15,1.15,0),Vector3(0.13,2.3,0.14),Game.TEAL)
			_bar(beacon,Vector3(edge*1.83,2.30,0),Vector3(0.78,0.12,0.13),Game.TEAL)
		beacons.append(beacon)
		var rubble := Props.put(stop,"boulder_b",look.on_ground(x-side*2.65,-d,-0.16),0.4*i,1.3,128)
		_bar(rubble,Vector3(0,1.2,0),Vector3(0.96,0.12,0.14),Game.RED)
		obstacles.append(rubble)
	rider = HostBody.new()
	stop.add_child(rider)
	var post := miles+145
	rider.position = look.on_ground(look.lane(post)+6.9,-post)
	rider.rotation.y = -PI*0.82
	rider.suit.aims["r"] = [Vector3(1,0.18,0),Vector3(0.24,0.96,-0.1),1.0]
	rider.suit.set_process(true)
	rider.glow = 0.4
	if leg > 0:
		hud.tell(["","The dust is moving against the wind.","One more stop. There are fingerprints inside the windscreen."][leg],5)
	_update = 0

func _bar(parent: Node3D, p: Vector3, size_: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size_
	m.mesh = box
	m.material_override = Truck.paint(col,true)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 123
	parent.add_child(m)
	m.position = p

func _pose(dt: float) -> void:
	var at := look.on_ground(rover.position.x if dt > 0 else 0.0,-miles)
	rover.position = at
	var grade := (look.height(at.x,at.z-1.5)-look.height(at.x,at.z+1.5))/3
	var yaw := -atan2(side_speed,maxf(speed,4.0))*0.52
	rover.rotation = Vector3(atan(grade),yaw,-0.035*_turn)
	player.limit_at = yaw
	player.yaw = lerp_angle(player.yaw,yaw,1-exp(-dt*3.8))
	player.position = rover.to_global(Vector3(-0.29,1.96,-0.52))-Vector3.UP*float(player.who.eye)
	rover.drive(speed,_turn,dt)
	if engine:
		engine.pitch_scale = 0.58+speed*0.07

func _physics_process(dt: float) -> void:
	if over or not hud.playing or _rescue or _decision:
		return
	if stage != 0:
		var base_z := -(leg+1)*LEG
		player.position.x = clampf(player.position.x,-18,18)
		player.position.z = clampf(player.position.z,base_z-29,base_z+29)
		return
	var stick := Controls.move()
	if stick.y < -0.12:
		cruise = false
	var edge := absf(rover.position.x-look.lane(miles))
	var gas := 1.0 if cruise else clampf(stick.y*1.25,0,1)
	boost = maxf(0,boost-dt)
	var top := (15.0 if boost > 0 else 10.0)*(0.45 if edge > 7 else 1.0)
	speed = move_toward(speed,gas*top,dt*(18 if stick.y < 0 else 5))
	_turn = lerpf(_turn,stick.x,1-exp(-dt*6.5))
	side_speed = _turn*minf(speed*0.86,7.6)
	rover.position.x = clampf(rover.position.x+side_speed*dt,-17,17)
	miles = minf((leg+1)*LEG,miles+speed*dt)
	var d := miles-leg*LEG
	if d > LEG-27:
		rover.position.x = move_toward(rover.position.x,0,speed*dt*0.84)
		side_speed = 0
	_pose(dt)
	if d > 121 and once("pass%d"%leg):
		chat([["ba68"],["u23"],["n3"]][leg])
	if d > 153 and once("gone%d"%leg):
		rider.hide()
		Sfx.ui("knock",-6,0.72)
		Controls.buzz(62,0.55)
	if next_mark < 5 and miles >= -beacons[next_mark].position.z:
		if absf(rover.position.x-beacons[next_mark].position.x) <= 2.16:
			run.leg_tags = int(run.leg_tags)+1
			Sfx.ui("ping",-7,1+0.1*int(run.leg_tags))
			boost = maxf(boost,1.3)
		elif absf(rover.position.x-obstacles[next_mark].position.x) < 2.15:
			run.hits = int(run.hits)+1
			speed *= 0.20
			Controls.buzz(80,0.8)
			Sfx.ui("rattle",-3)
			player.shake = 0.6 if not Game.settings.reduced_flash else 0.0
			hud.tell("Loose rock. Aim between the green posts.",3)
		next_mark += 1
	if d >= LEG:
		run.parked = true
		Game.save()
		_park()

func _park() -> void:
	stage = 1
	boost = 0
	cruise = false
	speed = 0
	miles = (leg+1)*LEG
	var p := Vector3(0,0,-miles)
	rover.position = p
	rover.rotation = Vector3.ZERO
	rover.drive(0,0,0)
	rover.reset_physics_interpolation()
	rover.body.collision_layer = 1
	if engine:
		engine.volume_db = -48
	rider.hide()
	player.turn_into("nibs")
	player.seated = false
	player.limit = Vector2.ZERO
	player.surface = "dust"
	player.position = p+Vector3(2.45,0.12,0)
	player.face(-0.4,0)
	lamp.visible = true
	hud.touch.buttons.jump[0] = "JUMP"
	hud.touch.buttons.ability[0] = "DECOY"
	Sfx.ui("power_down",-4)
	source = Props.put(stop,"boombox",p+Vector3(-11,0,5))
	_bar(source,Vector3(0,0.75,0),Vector3(0.12,1.2,0.12),Game.ORANGE)
	var depot := p+Vector3(10,0,-16)
	Props.put(stop,"crate",depot,0.0,1.2)
	Props.put(stop,["can","compressor","radio"][leg],depot+Vector3.UP*0.64,0,1.15)
	_bar(stop,depot+Vector3.UP*1.9,Vector3(0.12,1.5,0.12),Game.TEAL)
	for i in 4:
		Props.put(stop,"drum",depot+Vector3(-2-i*1.4,0,-2),i*0.6)
	prize = Thing.put(stop,depot+Vector3.UP*0.77,["Take the cell","Close at 40–65%","Use DECOY to clear the box"][leg],_take,2.8)
	hatch = Thing.put(stop,p+Vector3(1.44,0.78,1.5),"Fit the part and climb in",_leave,3.2)
	hatch.on = run.loaded
	prize.on = not hatch.on
	snags = [Vector3(0,p.z,2.2)]
	for i in (2 if leg == 2 and Game.settings.difficulty > 0 else 1):
		var h := Host.new()
		h.level = self
		h.id = "okafor" if i == 0 else "hale"
		h.pace = 0.94
		add_child(h)
		h.position = _start_pos(i)
		h.body = HostBody.new()
		h.add_child(h.body)
		hosts.append(h)
	cooldown = 0
	echo = 4
	_update = 0
	hud.tell("NIBS   /   "+JOBS[leg]+".  Radio copies wake the suits. DECOY calls them away.",6.5)

func _start_pos(i: int) -> Vector3:
	return Vector3(7,0,-miles-14) if i == 0 else Vector3(-4,0,-miles-6)

func path(a: Vector3,b: Vector3) -> PackedVector3Array:
	return PackedVector3Array([a,b])

func open_at(p: Vector3) -> bool:
	return absf(p.x)>1.5 or absf(p.z+miles)>2.52

func _guarded() -> bool:
	return hosts.any(func(h): return h.position.distance_to(prize.position)<5.0)

func _take() -> void:
	if not prize.on or _rescue:
		return
	if leg == 1 and (pressure < 0.40 or pressure > 0.65):
		hud.tell("Wait for the pressure to reach 40–65%. Try again.",3)
		Sfx.ui("air_out",-6)
		echo = 0
		return
	if leg == 2 and _guarded():
		hud.tell("Get them five metres away. Tap DECOY.",4)
		return
	prize.on = false
	hatch.on = true
	run.loaded = true
	Game.save()
	Sfx.ui("pick",-3)
	hud.tell(["One cell left. It's warm.","A good seal. Something exhales behind you.","The last call came from the back seat."][leg]+"   Get back to Gary.",5)
	echo = 1.2
	_update = 0

func _leave() -> void:
	if not hatch.on or _rescue or _decision:
		return
	if leg == 2:
		_decision = true
		silence()
		player.free = false
		player.seated = true
		player.turn_into("gary")
		player.position = rover.position+Vector3(-0.29,1.96-float(player.who.eye),-0.52)
		player.face(0,-0.06)
		lamp.visible = false
		hud.point_t = 0
		hud.list = []
		rider.position = rover.position+Vector3(0.9,0,-6)
		rider.look_at(player.position,Vector3.UP)
		rider.rotation.x = 0
		rider.listen(player.eye(),0.72)
		rider.show()
		player.watch(rider.position+Vector3.UP*1.64)
		Sfx.ui("palm",-6)
		hud.choose(radio_choices().map(func(x):return x[0]))
		return
	_clear_stop()
	leg += 1
	run.leg = leg
	run.tags = int(run.tags)+int(run.leg_tags)
	run.leg_tags = 0
	run.parked = false
	run.loaded = false
	Game.save()
	_leg()

func _clear_stop() -> void:
	hatch.on = false
	silence()
	_q.clear()
	for h in hosts:
		h.queue_free()
	hosts.clear()
	hud.point_t = 0
	hud.ring = -1

func radio_choices() -> Array:
	if not _decision:
		return []
	return [["Pull over. Let it in.",_finish.bind("ride")],["Keep the door locked.",_finish.bind("lock")]]

func _finish(answer: String) -> void:
	if over:
		return
	over = true
	_clear_stop()
	hud.playing = false
	player.free = false
	var score := int(run.tags)+int(run.leg_tags)
	logbook.best = maxi(score,int(logbook.get("best",0)))
	logbook.last = run.seed
	logbook.answer = answer
	var replies: Array = logbook.get_or_add("replies",[])
	if not answer in replies:
		replies.append(answer)
	logbook.erase("run")
	Game.save()
	Patches.give("road")
	if score >= 12:
		Patches.give("posts")
	if int(run.rescues)==0 and int(run.hits)==0:
		Patches.give("bodywork")
	if replies.size() == 2:
		Patches.give("hitch")
	Sfx.ui("door" if answer=="ride" else "slam",-3)
	if answer == "ride":
		rider.walk(1.0)
		var approach := create_tween()
		approach.tween_property(rider,"position",rover.position+Vector3(0.6,0,-2.8),2.2)
		await approach.finished
		rider.freeze()
		await Game.fade(1,0.45)
		rider.hide()
		Game.fade(0,0.65)
	else:
		await wait(0.85)
		rider.hide()
	hud.tell("You make room. The seat sinks before the door opens." if answer=="ride" else "Three taps on the glass. From inside.",5)
	if answer == "lock":
		for i in 3:
			if i == 2:
				rider.position = rover.position+Vector3(1.65,0,-1.1)
				rider.rotation.y = PI/2
				rider.at_glass = true
				rider.show()
				rider.reach_out()
				player.watch(rider.position+Vector3.UP*1.7,1.25 if Game.settings.reduced_flash else 0.45)
			Sfx.at("knock",rider.position,-5,0.8)
			await wait(0.64)
	else:
		Radio.say("ba83",rover)
	await wait(4)
	await hud.title("1,000 MILES    /    %d OF 15 GATES"%score,"ARE WE THERE YET",3)
	hud.tell("Below the last hill a diner sign flickers on.   OPEN.   Gary says yes.",6)
	await wait(6)
	if not Game.testing:
		Game.go("res://scenes/title.tscn")

func caught(_by: Node) -> void:
	if _rescue or over or _decision or Game.has_meta("safe"):
		return
	_rescue = true
	run.rescues = int(run.rescues)+1
	Game.save()
	silence()
	player.free = false
	Sfx.ui("caught",-3)
	Controls.buzz(140,0.7)
	await Game.fade(1,0.26)
	await wait(0.65)
	for i in hosts.size():
		hosts[i].position = _start_pos(i)
	player.position = Vector3(2.45,0.10,-miles)
	player.velocity = Vector3.ZERO
	player.face(-0.4)
	player.free = true
	_rescue = false
	cooldown = 0
	echo = 5
	Game.fade(0,0.7)
	hud.tell("Gary pulled you clear. Tap DECOY before the next voice.",5)

func ability() -> void:
	if cooldown > 0 or _decision or _rescue or over:
		return
	if stage == 0:
		cruise = true
		boost = 3.0
		cooldown = 8.0
		Sfx.ui("rumble",-10,1.35)
	else:
		silence()
		cooldown = 6.0
		echo = 7.0
		Radio.say("n82",source,{"loud":true,"world":true,"tape":false})
		hud.tell("Follow the orange arrow while they follow the voice.",3.5)

func _process(dt: float) -> void:
	super(dt)
	if _decision and not over and hud.choices.is_empty():
		hud.choose(radio_choices().map(func(x):return x[0]))
	if over or _rescue or _decision:
		return
	clock += dt
	cooldown = maxf(0,cooldown-dt)
	if stage == 0:
		if Controls.tapped("jump"):
			cruise = not cruise
	else:
		pressure = 0.5+0.5*sin(clock*1.34)
		echo -= dt
		if echo <= 0 and not Radio.busy():
			Radio.say(["n105","n97","ba67"][leg],player,{"copy":true,"tape":false})
			echo = 6.8
	_update -= dt
	if _update <= 0:
		_update = 0.1
		_display()

func _display() -> void:
	var button := "FLOOR IT" if stage == 0 else "DECOY"
	if stage == 1 and leg == 2 and prize.on:
		prize.label = "Use DECOY to clear the box" if _guarded() else "Take the radio"
	hud.touch.buttons.ability[0] = "%ds"%ceili(cooldown) if cooldown > 0 else button
	if stage == 0:
		hud.touch.buttons.jump[0] = "COAST" if cruise else "CRUISE"
		hud.list = [["GARY",SKY[leg],false],["MILES","%d / 1000"%int(miles/LEG*1000/3),false],["GATES","%d / 15"%(int(run.tags)+int(run.leg_tags)),false]]
		hud.list.append(["STEER","Green posts" if speed>0.5 else ("Tap CRUISE" if Controls.on_phone() else "SPACE to cruise"),false])
	else:
		hud.point_at = goal()
		hud.point_t = 1.0
		hud.list = [["NIBS",JOBS[leg],false],["RETURN" if hatch.on else "FIND","Rover" if hatch.on else ["Power cell","Air valve","Radio"][leg],false]]
		if leg == 1 and prize.on:
			hud.list.append(["VALVE","%d%%   /   40–65"%roundi(pressure*100),false,pressure<0.4 or pressure>0.65])
		hud.list.append(["VOICE","LIVE" if Radio.busy() else "In %ds"%ceili(maxf(echo,0)),false,Radio.busy()])

func goal() -> Variant:
	if stage == 0:
		return null
	return hatch if hatch.on else prize

func hint() -> void:
	hud.tell("CRUISE drives. Steer through the green posts. Pull back to brake." if stage==0 else "Use DECOY to lure the suits away. Follow the arrow to the part and back.",6)
