extends Level
## Walkabout, 10. Gary drives. When the lights go out, Nibs has to walk.
const Land := preload("res://scripts/levels/road_look.gd")
const Truck := preload("res://scripts/world/rover.gd")
# We play the final approaches in time lapse. The dash shows road speed.
const JOBS := ["BATTERY BAY", "PUMP HOUSE", "FREIGHT LIFT"]
const MILE := [320, 680, 1000]
const DAY := [4, 8, 11]
const TASK := ["The battery is cooked. Grab the spare cell. DECOY sends the suits to the speaker.",
	"Coolant's low. Use the compressor to fill a flask at 40–65% pressure. Then bring it back.",
	"The road ends here. Lure the suits away with DECOY and call the lift to town."]
const RETURN := ["Fit the spare cell", "Refill the coolant loop", "Board the freight lift"]
const TAKEN := ["A photo under the cell. Lindqvist’s daughter shows off a missing tooth. Her brother points at the gap.",
	"Gary offers to take the next walk. Nibs shakes his head. ‘Just stay where I can see you.’",
	"The lift asks for a head count. Gary holds up two claws. A third taps the glass."]
const RECEPTION := {
	"erase":"We wiped the tape. A voice in the glovebox is winding it back.",
	"invite":"There's a spare cup in the cab. It slides towards the empty seat.",
	"return":"Five scraps. Five clicks from the dashboard. Then a seat belt fastens."
}
const SIGNAL := {
	4:"Road tape 1   /   Lindqvist taught her kids to knock through the air pipes.",
	8:"Road tape 2   /   Two quick taps meant ‘Are you there?’ One long one meant ‘Still here.’",
	12:"Road tape 3   /   The suit isn't thumbing a ride. It's tapping twice. You can answer now."
}
const LEG := Land.LEG
var look: Land
var rover: Truck
var hosts: Array[Host] = []
var snags: Array = []
var logbook: Dictionary
var run: Dictionary
var stage := 0
var leg := 0
var metres := 0.0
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
var machine: Node3D
var status: MeshInstance3D
var station: Vector3
var lamp: SpotLight3D
var cooldown := 0.0
var echo := 0.0
var clock := 0.0
var pressure := 0.0
var next_mark := 0
var _streak := 0
var _update := 0.0
var engine: Node
var storm: Node
var _rescue := false
var _decision := false
var _turn := 0.0
var reply_timer := -1.0
# after the gates, each stretch has something of its own: a ramp, a field of dust devils, and company
const WILD := 292.0
const RAMP := 338.0
const RAMP_LONG := 7.0
const RAMP_UP := 0.2126                    # twelve degrees
const DEVILS := [306.0, 340.0, 372.0, 404.0]
const COPIES := ["n97", "u75", "ba67", "j15"]
var lift := 0.0                           # how far off the ground
var rise := 0.0
var flying := false
var devils: Array = []                    # [what you see, how far along, which side it comes from, how far across it is, has it had you]
var spin := 0.0
var clinger: HostBody                     # the one on the bonnet
var grip := -1.0                          # how much of a hold it's got. Under nothing: there isn't one
var _hold_t := 0.0
var _swerve := 0.0
var _call_t := 0.0
var _waves := 0
const CALLS := [["cab03","cab04"],["cab05","cab06"],["cab07","cab08"]]

func _ready() -> void:
	chapter = "road"
	Game.progress.walkabout_current = "road"
	logbook = Game.progress.get_or_add("road", {})
	if not logbook.has("run"):
		var variant := (int(logbook.get("last",randi_range(0,5)))+randi_range(1,5)) % 6
		logbook.run = {"leg":0,"parked":false,"loaded":false,"seed":variant,
			"hits":0,"tags":0,"rescues":0,"leg_tags":0}
		Game.save()
	run = logbook.run
	run.get_or_add("knocks",[])
	var walk: Dictionary = Game.progress.get("walk", {})
	var replies: Array = walk.get("replies", [])
	run.get_or_add("reply", walk.get("answer", replies.back() if not replies.is_empty() else ""))
	run.get_or_add("notes", Game.progress.get("field_notes", {}).duplicate())
	Game.save()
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
	await hud.chapter_title("road", 3.1)
	if stage == 0 and leg == 0 and not run.get("opened", false):
		await roll_film(film("mirrors"))
		run.opened = true
		Game.save()
	if stage == 0 and leg == 0:
		hud.tell("Twelve days of air. A thousand miles to restart the grid. At four miles an hour, we'll need eleven days.",7)
		chat(["g50","ba45"])
		await wait(7)
		if stage == 0 and leg == 0 and _score() < 4:
			if RECEPTION.has(run.reply):
				hud.tell(RECEPTION[run.reply],5)
			chat(["cab01","cab02"])

func film(which: String) -> Walk:
	var f := Walk.new()
	f.level = self
	f.section = which
	f.truck = rover
	f.ground = func(x: float, z: float) -> Vector3: return look.on_ground(x, z)
	return f

func _leg() -> void:
	reply_timer = -1.0
	lift = 0.0
	rise = 0.0
	flying = false
	spin = 0.0
	grip = -1.0
	clinger = null
	_waves = 0
	devils.clear()
	hud.touch.buttons.radio[3] = false
	if not run.parked:
		run.leg_tags = 0
		# Discard unbanked signals if a drive was interrupted before parking.
		run.evidence = []
		for threshold in SIGNAL:
			if int(run.tags) >= threshold:
				run.evidence.append(SIGNAL[threshold])
	cooldown = 0
	stage = 0
	speed = 0
	boost = 0
	cruise = false
	side_speed = 0
	_turn = 0
	metres = leg*LEG
	next_mark = 0
	_streak = 0
	if not run.parked:
		run.spare = false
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
		var d := metres+58.0+i*53
		var side := -1 if (i+int(run.seed)+leg)%3 == 0 else 1
		var x := look.lane(d)
		var beacon := Node3D.new()
		stop.add_child(beacon)
		beacon.position = look.on_ground(x+side*2.65,-d)
		for edge in [-1,1]:
			_bar(beacon,Vector3(edge*2.15,1.15,0),Vector3(0.13,2.3,0.14),Game.TEAL)
			_bar(beacon,Vector3(edge*1.83,2.30,0),Vector3(0.78,0.12,0.13),Game.TEAL)
		beacons.append(beacon)
		var rubble := look.rest(Props.put(stop,"boulder_b",Vector3(x-side*2.65,0,-d),0.4*i,1.3,128),0.05)
		# The warning board has its own stake, facing approaching traffic.
		var foot := look.on_ground(x-side*2.65,-d+1.35,-0.1)
		_bar(stop,foot+Vector3.UP*0.81,Vector3(0.085,1.68,0.085),Truck.STEEL,false)
		_bar(stop,foot+Vector3.UP*1.59,Vector3(0.96,0.15,0.14),Game.RED)
		obstacles.append(rubble)
	_build_station(Vector3(0,0,-(leg+1)*LEG))
	if leg == 0:
		_ramp(metres+RAMP)
	elif leg == 1:
		_devils()
	rider = HostBody.new()
	stop.add_child(rider)
	var post := metres+145
	rider.position = look.on_ground(look.lane(post)+6.9,-post)
	rider.rotation.y = -PI*0.82
	rider.suit.aims["r"] = [Vector3(1,0.18,0),Vector3(0.24,0.96,-0.1),1.0]
	rider.suit.set_process(true)
	rider.glow = 0.4
	if leg > 0:
		hud.tell(["","Four days since the battery bay. Gary has counted four sunsets. Nibs has counted five.",
			"Day eleven. The lift leads to the town grid. The same suit has beaten us here again."][leg],6)
	_update = 0

func _bar(parent: Node3D, p: Vector3, size_: Vector3, col: Color, bright := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size_
	m.mesh = box
	m.material_override = Truck.paint(col,bright)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 123
	parent.add_child(m)
	m.position = p
	return m

func _score() -> int:
	return int(run.tags)+int(run.leg_tags)

func _block(at: Vector3, dims: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dims
	shape.shape = box
	body.add_child(shape)
	stop.add_child(body)
	body.position = at

func _build_station(at: Vector3) -> void:
	# Visible on approach, before Gary hands over to Nibs.
	station = at + [Vector3(10,0,-16),Vector3(6,0,-19),Vector3(11,0,-14)][leg]
	var rear := station + Vector3(0,0,-0.87)
	for side in [-1,1]:
		_bar(stop,rear+Vector3(side*1.22,1.25,0),Vector3(0.13,2.5,0.13),Truck.STEEL,false)
	_bar(stop,rear+Vector3.UP*2.21,Vector3(3.5,0.62,0.16),Truck.BLACK,false)
	status = _bar(stop,rear+Vector3.UP*1.88,Vector3(3.5,0.06,0.17),Game.ORANGE)
	var sign := Label3D.new()
	sign.text = "%03d   /   %s" % [MILE[leg],JOBS[leg]]
	sign.font = Game.font("bold")
	sign.pixel_size = 0.008
	sign.font_size = 40
	sign.modulate = Game.CREAM
	stop.add_child(sign)
	sign.position = rear+Vector3(0,2.21,0.083)
	Fit.label(sign,3.25)
	if leg==1:
		machine = Props.place_base(Props.put(stop,"compressor",station,PI/2,1.15),station)
		_block(station+Vector3.UP*0.65,Vector3(2.0,1.3,0.72))
		for side in [-1,1]:
			var pipe := rear+Vector3(side*1.9,0,-0.2)
			_bar(stop,pipe+Vector3.UP*0.66,Vector3(0.29,1.32,0.29),Truck.RUST,false)
			_bar(stop,pipe+Vector3(-side*0.95,0.29,0),Vector3(1.92,0.26,0.27),Truck.RUST,false)
			_bar(stop,rear+Vector3(side*0.56,0.29,0.25),Vector3(0.20,0.20,0.93),Truck.RUST,false)
			Props.place_base(Props.put(stop,"drum",pipe),pipe+Vector3(0,0,-0.6))
	else:
		var base_ := Props.place_base(Props.put(stop,"crate",station,0,1.2),station)
		var lid := Props.lid(base_)
		_block(station+Vector3.UP*0.19,Vector3(2.18,0.38,1.18))
		if leg==0:
			# A cell with terminals and a charge indicator, instead of a drinks can.
			machine = Node3D.new()
			lid.add_child(machine)
			_bar(machine,Vector3.UP*0.23,Vector3(0.66,0.46,0.42),Truck.IVORY,false)
			_bar(machine,Vector3.UP*0.44,Vector3(0.68,0.08,0.44),Truck.BLACK,false)
			_bar(machine,Vector3(0,0.26,0.212),Vector3(0.36,0.085,0.01),Game.TEAL)
			for side in [-1,1]:
				_bar(machine,Vector3(0.23*side,0.51,0),Vector3(0.08,0.06,0.08),Game.RED if side>0 else Truck.STEEL)
		else:
			machine = Props.place_base(Props.put(lid,"radio",Vector3.ZERO,0,1.25),Vector3.ZERO)
			# The arrival point is a freight elevator, with rails, striped edges and a gate.
			_bar(stop,at-Vector3.UP*0.025,Vector3(7,0.055,7.4),Truck.STEEL,false)
			for side in [-1,1]:
				_bar(stop,at+Vector3(3.42*side,0.01,0),Vector3(0.13,0.02,7.4),Game.ORANGE)
				_bar(stop,at+Vector3(3.42*side,2.2,-3.65),Vector3(0.23,4.4,0.23),Truck.RUST,false)
			_bar(stop,at+Vector3(0,4.35,-3.65),Vector3(7.12,0.24,0.24),Truck.STEEL,false)
	source = Props.place_base(Props.put(stop,"boombox",at),at+Vector3(-11,0,5))
	_bar(stop,at+Vector3(-11.47,0.66,5),Vector3(0.12,1.32,0.12),Game.ORANGE)
	_service_state()

func _service_state() -> void:
	machine.visible = not (leg==0 and run.loaded)
	status.material_override = Truck.paint(Game.TEAL if run.loaded else Game.ORANGE,true)

func _pose(dt: float) -> void:
	var at := look.on_ground(rover.position.x if dt > 0 else 0.0,-metres,lift)
	rover.position = at
	var grade := (look.height(at.x,at.z-1.5)-look.height(at.x,at.z+1.5))/3
	var yaw := -atan2(side_speed,maxf(speed,4.0))*0.52
	var nose := clampf(rise*0.075,-0.17,0.21) if flying else (0.21 if lift > 0.02 else 0.0)
	rover.rotation = Vector3(lerp_angle(rover.rotation.x,atan(grade)+nose,1.0 if dt<=0 else 1-exp(-dt*9.0)),yaw,-0.035*_turn+sin(spin*9.0)*spin*0.09)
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
	var edge := absf(rover.position.x-look.lane(metres))
	var gas := 1.0 if cruise else clampf(stick.y*1.25,0,1)
	boost = maxf(0,boost-dt)
	var top := (15.0 if boost > 0 else 10.0)*(0.45 if edge > 7 else 1.0)
	speed = move_toward(speed,gas*top,dt*(18 if stick.y < 0 else 5))
	_turn = lerpf(_turn,stick.x,1-exp(-dt*6.5))
	side_speed = _turn*minf(speed*0.86,7.6)
	metres = minf((leg+1)*LEG,metres+speed*dt)
	var d := metres-leg*LEG
	if d > LEG-9:
		speed = minf(speed, maxf(2.5, sqrt(24*(LEG-d))))
	if d > LEG-27:
		# Hand over to the docking rail, even if the steering thumb is still down.
		rover.position.x = move_toward(rover.position.x,0,speed*dt*0.84)
		_turn = 0
		side_speed = 0
	else:
		rover.position.x = clampf(rover.position.x+side_speed*dt,-17,17)
	_wild(d,dt)
	_pose(dt)
	if d > 121 and once("pass%d"%leg):
		chat([["ba68","u22"],["e46","e48"],["e55","e56","e57"]][leg])
	if d > 153 and once("gone%d"%leg):
		rider.hide()
		Sfx.ui("knock",-6,0.72)
		Controls.buzz(62,0.55)
		if str(leg) not in run.knocks:
			reply_timer = 0.0
			_update = 0
	if next_mark < 5 and metres >= -beacons[next_mark].position.z:
		var hit := absf(rover.position.x-beacons[next_mark].position.x) <= 2.16
		_streak = _streak+1 if hit else 0
		if hit:
			if _streak==3:
				run.spare = true
				cooldown = 0
				Sfx.ui("switch",-4,1.16)
				Controls.buzz(48,0.55)
				hud.tell("Three clean gates. Boost ready. Spare decoy charged for the next stop.",4)
			run.leg_tags = int(run.leg_tags)+1
			Sfx.ui("ping",-7,1+0.1*int(run.leg_tags))
			boost = maxf(boost,1.3)
			if SIGNAL.has(_score()):
				hud.tell(SIGNAL[_score()],6)
				run.get_or_add("evidence", []).append(SIGNAL[_score()])
		elif absf(rover.position.x-obstacles[next_mark].position.x) < 2.15:
			run.hits = int(run.hits)+1
			speed *= 0.20
			Controls.buzz(80,0.8)
			Sfx.ui("rattle",-3)
			player.shake = 0.6 if not Game.settings.reduced_flash else 0.0
			hud.tell("Loose rock. Aim between the teal posts.",3)
		next_mark += 1
	if d >= LEG:
		run.parked = true
		Game.save()
		_park()

func _ramp(d: float) -> void:
	var x := look.lane(d)
	var t := look.on_ground(x,-d)
	var deck := Node3D.new()
	stop.add_child(deck)
	deck.position = t+Vector3.UP*0.05
	var plate := _bar(deck,Vector3(0,RAMP_LONG*RAMP_UP*0.5,-RAMP_LONG*0.5),Vector3(5.6,0.16,RAMP_LONG*1.03),Truck.STEEL,false)
	plate.rotation.x = atan(RAMP_UP)
	for i in 5:
		var z := 0.7+i*1.4
		var stripe := _bar(deck,Vector3(0,z*RAMP_UP+0.095,-z),Vector3(4.4-0.5*i,0.03,0.24),Game.ORANGE)
		stripe.rotation.x = atan(RAMP_UP)
	for side: int in [-1,1]:
		for i in 3:
			var z := 2.3+i*2.2
			_bar(deck,Vector3(side*2.6,z*RAMP_UP*0.5-0.2,-z),Vector3(0.16,z*RAMP_UP+0.4,0.16),Truck.RUST,false)
	# the old crew's idea of a road sign
	var p := look.on_ground(x+4.4,-d+24)
	_bar(stop,p+Vector3.UP*1.0,Vector3(0.1,2.0,0.1),Truck.STEEL,false)
	_bar(stop,p+Vector3.UP*2.0,Vector3(2.3,0.84,0.09),Truck.BLACK,false)
	var sign := Label3D.new()
	sign.text = "BRIDGE OUT"
	sign.font = Game.font("bold")
	sign.pixel_size = 0.008
	sign.font_size = 44
	sign.modulate = Game.CREAM
	stop.add_child(sign)
	sign.position = p+Vector3(0,2.0,0.06)
	Fit.label(sign,2.1)

static var _devil_mat: ShaderMaterial

func _devils() -> void:
	if not _devil_mat:
		_devil_mat = ShaderMaterial.new()
		_devil_mat.shader = load("res://shaders/dust_devil.gdshader")
		_devil_mat.set_shader_parameter("macro",load("res://textures/macro.png"))
	for i in DEVILS.size():
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(34,40)
		m.mesh = q
		m.material_override = _devil_mat
		m.custom_aabb = AABB(Vector3(-18,-1,-18),Vector3(36,43,36))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stop.add_child(m)
		var d := metres+float(DEVILS[i])
		var side := 1.0 if (i+int(run.seed))%2 else -1.0
		m.position = look.on_ground(look.lane(d)+side*19.0,-d)
		devils.append([m,d,side,19.0,false])

## Everything that isn't gates.
func _wild(d: float, dt: float) -> void:
	spin = maxf(0.0,spin-dt*0.8)
	match leg:
		0: _jump(d,dt)
		1: _dodge(d,dt)
		2: _company(d,dt)

func _jump(d: float, dt: float) -> void:
	if d > RAMP-46 and once("hill"):
		chat(["jp01","jp02"])
	var along := d-RAMP
	if not flying and along >= 0.0 and along < RAMP_LONG and absf(rover.position.x-look.lane(metres)) < 2.9:
		lift = along*RAMP_UP
		if along+speed*dt >= RAMP_LONG:
			flying = true
			rise = speed*RAMP_UP
			Sfx.ui("air_out",-8,0.8)
	elif flying:
		rise -= 3.71*dt                          # it's Mars. Things take their time
		lift += rise*dt
		if lift <= 0.0:
			lift = 0.0
			flying = false
			Sfx.ui("rattle",-2,0.8)
			Controls.buzz(150,1.0)
			player.shake = 0.9 if not Game.settings.reduced_flash else 0.0
			for side: int in [-1,1]:
				look.puff(rover.to_global(Vector3(side*1.2,0,-1.2)),1.0)
			chat(["jp03"])
			Patches.give("airborne")
	elif lift > 0.0:
		lift = maxf(0.0,lift-dt*4.0)

func _dodge(d: float, dt: float) -> void:
	if d > WILD-36 and once("devils"):
		chat(["rd01","rd02","rd03","rd04"])
		hud.tell("Dust devils. Watch which way each one is walking, and go behind it.",5)
	for v: Array in devils:
		var ahead: float = v[1]-metres
		if ahead < 74.0 and ahead > -14.0:
			v[3] = maxf(-19.0,v[3]-dt*(4.2 if Game.settings.difficulty==0 else 5.6))
			var x: float = look.lane(v[1])+v[2]*v[3]
			(v[0] as Node3D).position = look.on_ground(x,-v[1])
			if not v[4] and absf(ahead) < 2.6 and absf(x-rover.position.x) < 2.9:
				v[4] = true
				run.hits = int(run.hits)+1
				spin = 1.0
				speed *= 0.35
				boost = 0.0
				rover.position.x = clampf(rover.position.x-v[2]*2.2,-15,15)
				player.shake = 0.8 if not Game.settings.reduced_flash else 0.0
				Controls.buzz(180,0.9)
				Sfx.ui("air_out",-2,0.5)
				hud.tell("Behind it, not in front. It doesn't look where it's going.",3)

## The dashboard radio comes on, and they can hear it. So they run.
func _company(d: float, dt: float) -> void:
	if _waves < 2 and d > [WILD-40,WILD+52][_waves] and d < LEG-60 and clinger == null and reply_timer < 0:
		_waves += 1
		if _waves == 1:
			Sfx.ui("click_on",-3)
			hud.tell("The dashboard radio has switched itself on. They can hear it.",4)
			chat(["rd05","rd06","rd07"])
		else:
			Sfx.ui("click_on",-3,0.8)
			hud.tell("The radio's back on. So is he.",3)
		_call_t = 2.0
		var side := 1.0 if _waves == 1 else -1.0
		clinger = HostBody.new()
		rover.add_child(clinger)
		clinger.glow = 0.75
		clinger.position = Vector3(8.5*side,-0.4,-17.0)
		clinger.rotation.y = PI*(1.0-0.12*side)
		clinger.walk(2.3)
		var t := create_tween()
		t.tween_property(clinger,"position",Vector3(1.9*side,-0.1,-5.2),1.9)
		t.tween_property(clinger,"position",Vector3(0.62*side,0.42,-2.86),0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_callback(_caught_on)
	if leg==2 and clinger:
		_call_t -= dt
		if _call_t <= 0.0 and not Radio.busy() and quiet():
			_call_t = 5.5
			Radio.say(COPIES[randi()%COPIES.size()],rover,{"copy":true,"tape":false})
	if grip < 0.0 or not clinger:
		return
	_hold_t += dt
	var pull := absf(_turn-_swerve)
	_swerve = lerpf(_swerve,_turn,1-exp(-dt*5.0))
	grip = clampf(grip-pull*dt*(1.2 if Game.settings.difficulty==0 else 0.85)*(1.0 if _waves == 1 else 0.7),0.0,1.0)
	hud.ring = 1.0-grip
	speed = minf(speed,8.0)
	clinger.position.x = (0.62 if _waves == 1 else -0.62)-_turn*0.34+sin(_hold_t*7.0)*0.02
	clinger.rotation.z = _turn*0.30*(1.0-grip)
	if once("roof_line") :
		chat(["rd08","rd09"])
	if int(_hold_t*1.1) != int((_hold_t-dt)*1.1):
		Sfx.ui("palm",-7,randf_range(0.8,1.0))
		Controls.buzz(34,0.4)
	if grip <= 0.0 or _hold_t > 10.5:
		_let_go(grip <= 0.0)

func _caught_on() -> void:
	if stage != 0 or leg != 2 or not is_instance_valid(clinger):
		return
	clinger.at_glass = true
	clinger.reach_out()
	for k: String in ["l","r"]:
		clinger.suit.aims[k] = [Vector3(-0.42 if k=="l" else 0.42,0.30,-0.86),Vector3(-0.10 if k=="l" else 0.10,0.42,-0.90),1.0]
	clinger.suit.gaze = player.cam
	grip = 1.0
	_hold_t = 0.0
	_swerve = _turn
	Sfx.ui("slam",-4,0.8)
	Controls.buzz(160,1.0)
	player.shake = 0.7 if not Game.settings.reduced_flash else 0.0
	hud.tell("It's on the front! Swerve left and right to shake it off.",5)

func _let_go(won: bool) -> void:
	var off := clinger
	clinger = null
	grip = -1.0
	hud.ring = -1.0
	silence()
	Sfx.ui("suit_move",-3,0.9)
	var t := create_tween()
	t.tween_property(off,"position",off.position+Vector3(5.2*(1.0 if _turn<=0 else -1.0),-0.9,3.5),0.75)
	t.parallel().tween_property(off,"rotation:z",1.3*(-1.0 if _turn<=0 else 1.0),0.6)
	t.tween_callback(off.queue_free)
	if won:
		boost = 3.0
		chat(["rd10","rd11","rd12"] if _waves == 1 else ["rd13"])
		Patches.give("passenger_off")
	else:
		run.hits = int(run.hits)+1
		hud.tell("It lets go on its own. There's a handprint on the windscreen, on the inside.",5)

func _park() -> void:
	reply_timer = -1
	if is_instance_valid(clinger):
		clinger.queue_free()
	clinger = null
	grip = -1.0
	hud.ring = -1.0
	lift = 0.0
	flying = false
	hud.touch.buttons.radio[3] = false
	stage = 1
	boost = 0
	cruise = false
	speed = 0
	metres = (leg+1)*LEG
	var p := Vector3(0,0,-metres)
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
	prize = Thing.put(stop,Props.center(machine),["Take the spare cell","Seal at 40–65%","Use DECOY to clear the lift"][leg],_take,2.8)
	hatch = Thing.put(stop,p+Vector3(1.44,0.78,1.5),RETURN[leg],_leave,3.2)
	hatch.on = run.loaded
	prize.on = not hatch.on
	snags = [Vector3(0,p.z,2.2),Vector3(station.x,station.z,1.3)]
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
	hud.tell("Back to the rover. "+RETURN[leg]+"." if run.loaded else TASK[leg],7.5)

func _start_pos(i: int) -> Vector3:
	return station+Vector3(-3,0,2) if i == 0 else Vector3(-4,0,-metres-6)

func path(a: Vector3,b: Vector3) -> PackedVector3Array:
	return PackedVector3Array([a,b])

func open_at(p: Vector3) -> bool:
	return absf(p.x)>1.5 or absf(p.z+metres)>2.52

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
	_service_state()
	Sfx.ui("pick",-3)
	if leg==1:
		chat(["cab09","cab10"])
	else:
		hud.tell(TAKEN[leg],6)
	run.get_or_add("reports", []).append(TAKEN[leg])
	Game.save()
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
		hud.tell("Two taps. It waits at the edge of the lift. Who goes down with us?",9)
		hud.choose(radio_choices().map(func(x):return x[0]))
		return
	_decision = true
	player.free = false
	_clear_stop()
	Sfx.ui("power_up",-4)
	await Game.fade(1,0.35)
	leg += 1
	run.leg = leg
	run.tags = int(run.tags)+int(run.leg_tags)
	run.leg_tags = 0
	run.parked = false
	run.loaded = false
	Game.save()
	_leg()
	_decision = false
	Game.fade(0,0.7)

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
	if not _decision or leg != 2 or over:
		return []
	var options := [["Make room in the cab.",_finish.bind("ride")],["Lock the cab. Go alone.",_finish.bind("lock")]]
	if _score() >= 12:
		options.append(["Knock once. Still here.",_finish.bind("knock")])
	return options

func _finish(answer: String) -> void:
	if over:
		return
	over = true
	_clear_stop()
	hud.playing = false
	player.free = false
	var score := _score()
	logbook.best = maxi(score,int(logbook.get("best",0)))
	logbook.last = run.seed
	logbook.answer = answer
	logbook.evidence = run.get("evidence", [])
	logbook.reports = run.get("reports", [])
	logbook.answered = run.knocks.size()==3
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
	if "lock" in replies and "ride" in replies:
		Patches.give("hitch")
	hud.note_t = 0
	if answer == "knock":
		Sfx.ui("knock",-3,0.65)
		rider.reach_out()
		await wait(1.1)
		Sfx.at("knock",rider.position,-3,0.65)
		hud.tell("The suit steps aside. On the glass, a finger traces the first breaker code.",5)
	elif answer == "ride":
		Sfx.ui("door",-3)
		rider.walk(1.0)
		var approach := create_tween()
		approach.tween_property(rider,"position",rover.position+Vector3(0.6,0,-2.8),2.2)
		await approach.finished
		rider.freeze()
		await Game.fade(1,0.45)
		rider.hide()
		Game.fade(0,0.65)
		hud.tell("You make room. The seat sinks before the door opens.",5)
		Radio.say("ba83",rover)
	else:
		Sfx.ui("slam",-3)
		await wait(0.85)
		rider.hide()
		hud.tell("Three taps on the glass. From inside.",5)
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
	await wait(4)
	Sfx.ui("rumble",-7,0.75)
	rider.hide()
	await roll_film(film("lunch"))
	Game.carry_on("street","DAY 11    /    1,000 MILES    /    %d OF 15 SIGNALS"%score,"WE'RE THERE",
		"The lift drops under Mars. Three dark streets and a diner. Nibs takes the torch.")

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
	player.position = Vector3(2.45,0.10,-metres)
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
		cooldown = 4.5 if run.notes.get("wreck")=="wire" else 6.0
		if str(leg) in run.knocks:
			cooldown -= 1.5
		if run.get("spare",false):
			run.spare = false
			cooldown = 0.65
			Game.save()
		echo = 7.0
		Radio.say("n82",source,{"loud":true,"world":true,"tape":false})
		hud.tell("The roadside speaker is playing your voice. Follow the orange arrow.",3.5)

# A knock from the roof, then a second. Answer on the horn without losing
# the road. This is a local sound, not a microphone or a radio transmission.
func _roof(dt: float) -> void:
	if reply_timer<0:
		return
	reply_timer += dt
	if reply_timer>=0.74 and reply_timer-dt<0.74:
		Sfx.ui("knock",-3,0.8)
		Controls.buzz(46,0.62)
		_update = 0
	if reply_timer>5.0:
		reply_timer = -1.0
		Sfx.ui("suit_move",-6)
		_update = 0
	elif reply_timer>=0.74 and Controls.tapped("radio"):
		reply_timer = -1.0
		Sfx.ui("horn",-5)
		Controls.buzz(65,0.4)
		run.knocks.append(str(leg))
		var pair: Array = CALLS[leg]
		run.get_or_add("reports",[]).append(transcript(pair[0])+"     "+transcript(pair[1]))
		chat(pair)
		_update = 0
		if run.knocks.size()==3:
			Patches.give("road_call")
		Game.save()
	hud.touch.buttons.radio[3] = reply_timer>=0.74
	hud.touch.buttons.radio[0] = "HORN"

func _process(dt: float) -> void:
	if stage==0 and not over and not _decision:
		_roof(dt)
	super(dt)
	if _decision and leg==2 and not over and hud.choices.is_empty():
		hud.choose(radio_choices().map(func(x):return x[0]))
	if over or _rescue or _decision:
		return
	clock += dt
	cooldown = maxf(0,cooldown-dt)
	if stage == 0:
		if Controls.tapped("jump"):
			cruise = not cruise
	else:
		# A smooth gauge with a usable touch window. Match the rounded HUD at both limits.
		var rate := 0.61 if int(Game.settings.difficulty)==0 else 0.84
		pressure = roundf(50+50*sin(clock*rate))/100.0
		echo -= dt
		if echo <= 0 and quiet() and not Radio.busy():
			Radio.say(["n105","n97","ba67"][leg],player,{"copy":true,"tape":false})
			echo = 6.8
	_update -= dt
	if _update <= 0:
		_update = 0.1
		_display()

func _display() -> void:
	var button := "FLOOR IT" if stage == 0 else "DECOY"
	if stage==1 and str(leg) in run.knocks and cooldown<=0:
		button = "DECOY+"
	if stage == 1 and leg == 2 and prize.on:
		prize.label = "Use DECOY to clear the lift" if _guarded() else "Call the freight lift"
	hud.touch.buttons.ability[0] = "%ds"%ceili(cooldown) if cooldown > 0 else button
	if stage == 0:
		hud.touch.buttons.jump[0] = "COAST" if cruise else "CRUISE"
		var left := ceili((leg+1)*LEG-metres)
		hud.list = [["DAY %d"%DAY[leg],"Mile %d"%MILE[leg],false],["APPROACH","%d m"%left,false],["SIGNAL","%d / 15"%_score(),false]]
		if reply_timer>=0:
			var cue := "Wait…" if reply_timer<0.74 else ("Tap HORN" if Controls.on_phone() else "R   /   Horn")
			hud.list.append(["KNOCK" if reply_timer<0.74 else "KNOCK  ×2",cue,false,true])
			return
		if run.get("spare",false):
			hud.list.append(["DECOY","Spare charged",true])
		elif speed>0.5:
			hud.list.append(["TEAL STREAK","%d / 3"%_streak,false])
		else:
			hud.list.append(["TIME LAPSE","Tap CRUISE" if Controls.on_phone() else "SPACE to cruise",false])
	else:
		hud.point_at = goal()
		hud.point_t = 1.0
		hud.list = [["NIBS",JOBS[leg],false],["RETURN" if hatch.on else "FIND","Rover" if hatch.on else ["Spare cell","Compressor","Lift radio"][leg],false]]
		if run.get("spare",false):
			hud.list.append(["DECOYS","2 ready",false])
		if leg == 1 and prize.on:
			hud.list.append(["VALVE","%d%%   /   40–65"%roundi(pressure*100),false,pressure<0.4 or pressure>0.65])
		hud.list.append(["VOICE","LIVE" if Radio.busy() else "In %ds"%ceili(maxf(echo,0)),false,Radio.busy()])

func goal() -> Variant:
	if stage == 0:
		return null
	return hatch if hatch.on else prize

func hint() -> void:
	if stage==0:
		hud.tell("Time lapse. CRUISE drives, pull back to brake. Collect 12 signals between teal posts to decode the knocks.",7)
	else:
		hud.tell("Follow the arrow back to Gary. "+RETURN[leg]+"." if hatch.on else TASK[leg],7)

func music_now() -> Array:
	if clinger and leg == 2:
		return ["music_chase", -10.0]
	if is_instance_valid(reel) or _decision:
		return ["music_dish", -19.0]
	return (["music_road", -13.0] if leg < 2 else ["music_road", -16.0, 0.84]) if stage == 0 else []

## For the developer menu.
func showpieces() -> Array:
	return [["Opening film", func(): roll_film(film("mirrors"))], ["Closing film", func(): roll_film(film("lunch"))], ["The ramp", _go_to.bind(0, RAMP - 45.0)],
		["Dust devils", _go_to.bind(1, WILD - 30.0)], ["Company", _go_to.bind(2, WILD - 45.0)]]

func _go_to(which: int, d: float) -> void:
	_clear_stop() if hatch else silence()
	leg = which
	run.leg = leg
	run.parked = false
	run.loaded = false
	_leg()
	metres = leg * LEG + d
	next_mark = 5
	reply_timer = -1.0
	once("pass%d" % leg)
	once("gone%d" % leg)
	rider.hide()
