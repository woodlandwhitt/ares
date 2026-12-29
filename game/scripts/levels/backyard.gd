extends Level
## Before any of it: "Past Your Bedtime". A backyard, nineteen fifty-something. You're Ares, and you're about so high.
## There's a ball game on the radio, the two people you belong to are talking behind you, and something's going up tonight
## that isn't in the paper.

const HERE := Vector3(0.0, 0.0, -0.2)
const CHAIR := Vector3(-1.55, 0.0, 3.05)
const TABLE := Vector3(-2.35, 0.0, 2.85)

var yard: Yard
var up: GoingUp
var ian: CrewBody
var shelby: CrewBody
var kid: CrewBody                          # him, from outside
var radio: Node3D
var ball: Loose
var lens: Camera3D
var stage := 0                            # 0 being shown, 1 yours, 2 it's going up, 3 the noise, 4 thumbs up, 5 bedtime
var paw: MeshInstance3D
var thumbed := false
var thumb_up := 0.0
var roars := 0
var _paw_y := -0.5
var _dial: OmniLight3D
var _free_t := 0.0
var _loops := {}
var _gravity := 3.71
var _shut := false
var _quiver := 0.0
var _boom_t := -1.0

func _ready() -> void:
	chapter = "backyard"
	base("cub")
	_gravity = float(PhysicsServer3D.area_get_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY))
	PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, 9.8)       # Earth, for once
	player.weight = 9.8
	yard = Yard.new()
	add_child(yard)
	yard.setup()
	yard.cub = player
	up = GoingUp.new()
	add_child(up)
	up.setup(yard)
	player.global_position = HERE
	player.surface = "grass"
	player.free = false
	player.looking = false
	player.face(0.0, 0.10)
	player.cam.cull_mask = 0xFFFFF & ~4                # you can't see your own ears
	hud.helmet = false
	hud.display = 0.0
	hud.claims = {}
	for b in ["radio", "ability", "thumb"]:
		hud.touch.buttons[b][3] = false
	_people()
	_paw()
	lens = Camera3D.new()
	lens.near = 0.03
	lens.far = 9000.0
	add_child(lens)
	player.cam.far = 9000.0
	Voice.started.connect(_mouths)
	Game.returning = false
	Game.reach("backyard", 0)
	if not Game.testing:
		air_of("air_yard")
	_story()

func _exit_tree() -> void:
	PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, _gravity)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	match String(l.who):
		"ian": ian.say(id)
		"shelby": shelby.say(id)

func _people() -> void:
	var c := Props.put(self, "lawn_chair", CHAIR, PI, 1.0, 60.0)
	c.rotation.y = PI + 0.12
	yard.solid(CHAIR + Vector3(0, 0.25, 0.0), Vector3(0.5, 0.5, 0.5))
	Props.put(self, "side_table", TABLE, 0.3, 0.92, 60.0)
	yard.solid(TABLE + Vector3(0, 0.25, 0), Vector3(0.46, 0.5, 0.40))
	radio = Props.put(self, "radio", TABLE + Vector3(0, 0.505, 0), PI - 0.35, 0.72, 60.0)
	_dial = OmniLight3D.new()
	_dial.light_color = Color(1.0, 0.74, 0.36)
	_dial.light_energy = 0.35
	_dial.omni_range = 1.1
	add_child(_dial)
	_dial.position = TABLE + Vector3(0.05, 0.66, -0.36)
	places.ballgame = TABLE + Vector3(0, 0.65, 0)
	ian = CrewBody.make("ian", true)
	add_child(ian)
	ian.fit_seat(CHAIR + Vector3(0, 0.45, -0.02), 0.12, 0.215, 0.45, 1.0, "Sitting_Talking", false)
	ian.gaze = null
	places.ian = ian
	shelby = CrewBody.make("shelby", true)
	add_child(shelby)
	shelby.position = Vector3(-0.35, 0, 3.55)
	shelby.rotation.y = 0.42
	shelby.play("Idle_Talking", 0.75)
	places.shelby = shelby
	kid = CrewBody.make("cub", true)
	add_child(kid)
	kid.position = HERE
	kid.play("Idle", 0.9)
	kid.treads = false
	_only_outside(kid)
	ball = Loose.make(self, "baseball", Transform3D(Basis(), Vector3(1.25, 0.06, -2.1)))
	ball.mass = 0.15
	ball.linear_damp = 0.55
	ball.angular_damp = 1.6
	Props.put(self, "bat", Vector3(1.9, 0.035, -1.7), 0.7, 0.86, 30.0).rotation = Vector3(PI * 0.5, 0.0, 0.7)
	var tm := StandardMaterial3D.new()
	tm.vertex_color_use_as_albedo = true
	tm.roughness = 0.35
	tm.metallic_specular = 0.6
	var toy := Loose.make(self, "cans", Transform3D(Basis(Vector3.UP, 0.4), Vector3(-1.0, 0.01, -2.6)), yard._parts.toy, tm)
	toy.linear_damp = 0.6
	toy.angular_damp = 1.4

## Everybody can see him but him.
func _only_outside(b: CrewBody) -> void:
	for m: VisualInstance3D in b.find_children("*", "VisualInstance3D", true, false):
		m.layers = 4

func _paw() -> void:
	var s := (load("res://models/hand_cub.glb") as PackedScene).instantiate()
	paw = s.find_children("*", "MeshInstance3D", true, false)[0]
	paw.owner = null
	paw.get_parent().remove_child(paw)
	s.free()
	paw.material_override = CrewBody.skin("res://models/hands/hand_cub_", "fur", 3.2, 1.0, 0.55)
	(paw.material_override as ShaderMaterial).set_shader_parameter("fuzz", 0.22)
	paw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.cam.add_child(paw)
	paw.position.y = -0.5

# ---- what happens -----------------------------------------------------------------------------------------------------

func _shot(from: Vector3, to: Vector3, fov: float) -> void:
	lens.look_at_from_position(from, to)
	lens.fov = fov

func _move(a: Array, b: Array, secs: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float): _shot((a[0] as Vector3).lerp(b[0], v), (a[1] as Vector3).lerp(b[1], v), lerpf(a[2], b[2], v)), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _story() -> void:
	lens.current = true
	hud.playing = false
	hud.bars = 1.0
	hud._bars = 1.0
	Game.fade(1.0, 0.0)
	var game := _say("kid01")
	await hud.title("A BACKYARD. NINETEEN FIFTY-SOMETHING", "PAST YOUR BEDTIME", 3.8)
	# him first; and then, behind him, everything he's got
	kid.gaze = Vector3(3.0, 7.0, -30.0)
	Game.fade(0.0, 1.2)
	_move([HERE + Vector3(0.30, 0.42, -0.92), HERE + Vector3(-0.02, 0.44, 0.0), 40.0], [HERE + Vector3(0.62, 0.58, -1.75), Vector3(-0.35, 0.72, 1.4), 44.0], 10.5)
	while not game.done:
		await get_tree().process_frame
	await wait(0.5)
	await say("kid02")
	shelby.gaze = ian
	await wait(0.35)
	ian.gaze = shelby
	await say("kid03")
	await wait(0.5)
	# over his shoulder: what he's looking at
	kid.gaze = Vector3(4.0, 5.0, -40.0)
	_move([HERE + Vector3(0.34, 0.80, 1.55), Vector3(1.0, 0.95, -8.0), 48.0], [HERE + Vector3(0.02, 0.55, 0.30), Vector3(0.6, 1.0, -8.0), 66.0], 6.2)
	await say("kid04")
	await wait(0.25)
	await say("kid05")
	await wait(0.5)
	_yours()
	await say("kid06")
	shelby.gaze = null
	ian.gaze = null
	stage = 1
	hud.tell("Have a look round. It's nearly time.", 4.5)
	# as long as you like, within reason. It won't wait
	while _free_t < 15.0 or quiet_for() < 1.2:
		await get_tree().process_frame
		_free_t += get_process_delta_time()
		if _free_t > 26.0:
			break
	await _light_it()
	await _noise()
	await _all_right()
	await _bedtime()

func _yours() -> void:
	player.cam.current = true
	kid.visible = false
	player.free = true
	player.looking = true
	hud.playing = true
	hud.bars = 0.0
	hud.touch.buttons.ability[3] = true

class Talk:
	var done := false

func _say(id: String) -> Talk:
	var t := Talk.new()
	_said_by(id, t)
	return t

func _said_by(id: String, t: Talk) -> void:
	await say(id)
	t.done = true

var _hush := 0.0
func quiet_for() -> float:
	return _hush

func _light_it() -> void:
	stage = 2
	up.go()
	hud.point_at = up.body
	hud.point_t = 5.0
	for b: CrewBody in [ian, shelby]:
		b.gaze = up.body
	ian.play("Sitting_Idle", 0.8)
	shelby.play("Idle", 0.7)
	await wait(1.9)
	# in case you were looking at your ball
	var to := (up.body.global_position - player.eye()).normalized()
	if (-player.cam.global_basis.z).dot(to) < 0.80:
		player.watch(up.body.global_position + Vector3.UP * 40.0, 1.3)
		get_tree().create_timer(2.6, false).timeout.connect(player.let_go)
	await say("kid07")
	await wait(0.5)
	await say("kid08")
	await wait(0.9)
	await say("kid09")
	await wait(0.35)
	await say("kid10")
	await wait(0.45)
	await say("kid11")
	await wait(0.15)
	shelby.gaze = ian
	ian.gaze = shelby
	var t := _say("kid12")
	await wait(minf(1.35, Voice.length("kid12") * 0.72))
	_boom()
	while not t.done:
		await get_tree().process_frame

## And here it is.
func _boom() -> void:
	stage = 3
	_boom_t = 0.0
	Sfx.ui("roar_far", -1.0, 1.0, "World")
	Sfx.at("rattle", Vector3(1.0, 1.6, 6.9), 0.0, 1.0, 5.0)
	Controls.buzz(520, 1.0)
	player.shake = 1.0
	yard.blown = 1.0
	for b: CrewBody in [ian, shelby]:
		b.gaze = up.body
	var tw := create_tween()
	tw.tween_method(func(v: float): yard.wave = v, Yard.FENCE - 3.0, 9.0, 1.15)
	create_tween().tween_property(yard, "gale", 1.0, 0.9)
	get_tree().create_timer(2.2, false).timeout.connect(func(): Sfx.at("dog", Vector3(-24, 1, -14), -2.0, 1.0, 14.0))
	get_tree().create_timer(4.4, false).timeout.connect(func(): Sfx.at("dog", Vector3(23, 1, -10), -4.0, 0.82, 14.0))

func _noise() -> void:
	await wait(1.5)
	shelby.gaze = player.cam
	await say("kid13")
	await wait(0.3)
	ian.gaze = player.cam
	await say("kid14")
	await wait(0.5)
	await say("kid15")
	await wait(0.7)

func _all_right() -> void:
	stage = 4
	ian.play("Sitting_Idle", 0.7)
	create_tween().tween_method(func(v: float): ian.aims.r = [Vector3(0.30, -0.42, -0.85), Vector3(0.05, 0.72, -0.69), v], 0.0, 1.0, 0.6)
	await say("kid16")
	hud.touch.buttons.thumb[3] = true
	hud.tell("Show them you're all right." + ("" if Controls.on_phone() else "  T"), 6.0)
	var t := 0.0
	var told := false
	while not thumbed and t < 16.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 7.0 and not told and Voice._busy.is_empty():
			told = true
			_say("kid17")
	if not thumbed:
		_thumb()
	hud.note_t = minf(hud.note_t, 0.5)
	await wait(0.8)
	await say("kid18")
	create_tween().tween_method(func(v: float): ian.aims.r = [Vector3(0.30, -0.42, -0.85), Vector3(0.05, 0.72, -0.69), v], 1.0, 0.0, 0.8)
	yard.blown = 0.0
	create_tween().tween_property(yard, "gale", 0.0, 5.0)
	if not Game.testing:
		Sfx.ui("music_yard", -7.0, 1.0, "Music")
	await wait(0.6)

func _thumb() -> void:
	thumbed = true
	thumb_up = 9.0
	Controls.buzz(20, 0.4)
	Sfx.ui("cloth_0", -14.0, 1.4)

func _bedtime() -> void:
	stage = 5
	ian.gaze = up.body
	shelby.gaze = up.body
	await wait(0.8)
	await say("kid19")
	shelby.gaze = ian
	ian.gaze = shelby
	await wait(0.4)
	await say("kid20")
	await wait(1.4)
	# from the porch: the three of them, and a line going up the sky
	kid.position = Vector3(clampf(player.global_position.x, -1.3, 0.5), 0.0, clampf(player.global_position.z, -1.8, -0.3))
	player.free = false
	player.looking = false
	hud.playing = false
	hud.bars = 1.0
	hud.touch.buttons.ability[3] = false
	hud.touch.buttons.thumb[3] = false
	var to := up.at(up.t + 4.0)
	kid.rotation.y = atan2(-(to.x - kid.position.x), -(to.z - kid.position.z))
	kid.visible = true
	kid.gaze = up._halo
	kid.play("Idle", 0.5, 0.0)
	kid.aims.r = [Vector3(0.45, -0.10, -0.90), Vector3(-0.05, 0.80, -0.60), 1.0]
	shelby.position = Vector3(0.62, 0, 2.55)
	shelby.rotation.y = 0.22
	shelby.play("Idle", 0.6)
	shelby.gaze = kid
	ian.gaze = up._halo
	lens.current = true
	var mid := kid.position
	var eye := Vector3(-0.45, 0.80, 4.25)
	var star := up.at(up.t + 8.0) - eye
	var high := rad_to_deg(atan2(star.y, Vector2(star.x, star.z).length()))
	var fov := clampf(high + 24.0, 56.0, 79.0)
	var tilt := deg_to_rad(high + 7.0 - fov * 0.5)               # the star near the top, the lawn along the bottom
	var on := eye + Vector3(star.x * 0.4 / absf(star.z), tan(tilt), -1.0) * 5.0
	_move([mid + Vector3(0.45, 0.34, 1.25), mid + Vector3(0.0, 0.95, -1.2), 60.0], [eye, on, fov], 7.0)
	await wait(1.0)
	await say("kid21")
	await wait(1.6)
	_finish()

func _finish() -> void:
	over = true
	hud.playing = false
	Game.progress.done.backyard = true
	Game.place("opening", 0)
	Game.save()
	if Game.testing:
		return
	# the last of it is a dot, and the dot's a television
	air_of("")
	Game.passage.prepare("opening")
	var dot := Dot.new()
	get_tree().root.add_child(dot)
	dot.begin(lens.unproject_position(up._halo.global_position) / get_viewport().get_visible_rect().size)
	await wait(2.1)
	var t := 0.0
	while not Game.passage.ready_() and t < 25.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	Game.checkpoint = 0
	Game.swap("res://scenes/opening.tscn")

# ---- being small ------------------------------------------------------------------------------------------------------

## A very big voice, for the size of him.
func ability() -> void:
	if _shut or not hud.playing:
		return
	_shut = true
	roars += 1
	Sfx.ui("mew_%d" % (roars % 3), -4.0, randf_range(0.96, 1.05), "World")
	Controls.buzz(26, 0.35)
	player.shake = maxf(player.shake, 0.18)
	for b: CrewBody in [ian, shelby]:
		if stage == 1:
			b.gaze = player.cam
	await wait(0.75)
	if stage == 1 and _hush > 0.4 and not over:
		if once("big voice"):
			await say("kid22")
		elif once("the whole street"):
			await say("kid23")
	_shut = false

func radio_choices() -> Array:
	return []

func hint() -> void:
	hud.tell({1: "Your yard. You've got till it's dark.", 2: "Up. Over the fence.", 3: "It's only loud.", 4: "Thumbs up."}.get(stage, "Look up."), 4.0)

func goal() -> Variant:
	return up.body if stage in [1, 2, 3] else null

func floor_at(p: Vector3) -> String:
	return "wood" if p.y > 0.1 else "grass"

func pause_now() -> void:
	super()

func _process(dt: float) -> void:
	super(dt)
	_hush = _hush + dt if Voice._busy.is_empty() and not Radio.busy() else 0.0
	if _dial:
		_dial.light_energy = 0.35 * yard._dim * (1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.004))
	if _boom_t >= 0.0:
		_boom_t += dt
		var k := exp(-_boom_t * 0.20)
		player.shake = maxf(player.shake, 0.34 * k + 0.10 * k * sin(_boom_t * 5.0))
		player.strain = maxf(player.strain, 0.55 * k * (0.35 if thumbed else 1.0))
	if hud.playing and hud.touch.buttons.thumb[3] and Controls.tapped("thumb"):
		_thumb()
	thumb_up = maxf(0.0, thumb_up - dt)
	_paw_y = lerpf(_paw_y, 0.0 if thumb_up > 0.0 else -0.42, 1.0 - exp(-dt * 6.0))
	_quiver = 0.004 * (1.0 if _boom_t >= 0.0 else 0.0) * exp(-maxf(0.0, _boom_t) * 0.08)
	var t := Time.get_ticks_msec() * 0.001
	paw.position = Vector3(sin(t * 31.0) * _quiver - player.cam.position.x * 0.5, _paw_y + sin(t * 1.7) * 0.004 + cos(t * 27.0) * _quiver - player.cam.position.y * 0.4, 0)
	paw.visible = _paw_y > -0.40
	if is_instance_valid(ball) and hud.playing and player.free:
		# you bat it. You're a cat
		var d := ball.global_position - player.global_position
		d.y = 0.0
		var v := Vector3(player.velocity.x, 0, player.velocity.z)
		if d.length() < 0.36 and v.length() > 0.5 and v.normalized().dot(d.normalized()) > 0.25 and ball.linear_velocity.length() < 1.2:
			ball.sleeping = false
			ball.linear_velocity = (d.normalized() * 0.6 + v.normalized() * 0.4).normalized() * (2.0 + v.length() * 0.8) + Vector3.UP * 1.3
			ball.angular_velocity = d.normalized().cross(Vector3.UP) * -9.0
			Sfx.at("knock", ball.global_position, -14.0, 1.7)
			Controls.buzz(12, 0.3)
	if stage == 1 and is_instance_valid(ball) and ball.linear_velocity.length() > 1.1 and _hush > 0.5 and once("the ballpark"):
		say("kid24")

## What's left on the glass when you turn an old set off, and what's there just before the picture when you turn it on.
class Dot extends CanvasLayer:
	var face: Control
	var from := Vector2(0.5, 0.3)
	var t := 0.0
	var on := -1.0

	func begin(at: Vector2) -> void:
		layer = 99
		process_mode = Node.PROCESS_MODE_ALWAYS
		from = at.clamp(Vector2(0.1, 0.1), Vector2(0.9, 0.9))
		face = Control.new()
		face.set_anchors_preset(Control.PRESET_FULL_RECT)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.draw.connect(_paint)
		add_child(face)

	func _process(dt: float) -> void:
		t += dt
		var s := get_tree().current_scene
		if on < 0.0 and s and s.name == "Opening":
			on = 0.0
			Sfx.ui("tick", -8.0, 0.6)
		if on >= 0.0:
			on += minf(dt, 0.05)
			if on > 0.62:
				queue_free()
				return
		face.queue_redraw()

	func _paint() -> void:
		var s := face.size
		var dark := smoothstep(0.0, 1.5, t)
		var k := smoothstep(0.7, 1.9, t)
		var p := (from.lerp(Vector2(0.5, 0.5), k * k * (3.0 - 2.0 * k))) * s
		if on < 0.0:
			face.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, dark))
			for i in 4:
				face.draw_circle(p, [13.0, 7.0, 3.6, 2.0][i], Color(1.0, 0.95, 0.86, [0.10, 0.25, 0.7, 1.0][i] * smoothstep(0.1, 0.8, t)), true, -1.0, true)
			return
		# a line, and then all of it
		var w := smoothstep(0.0, 0.20, on)
		var h := smoothstep(0.20, 0.42, on)
		var tall := lerpf(3.0, s.y + 8.0, h * h)
		var wide := lerpf(6.0, minf(s.x, s.y * 1.36), w)          # it's an old set. It isn't as wide as your phone
		var r := Rect2(s * 0.5 - Vector2(wide, tall) * 0.5, Vector2(wide, tall))
		var c := Color(0, 0, 0, 1)
		face.draw_rect(Rect2(0, 0, s.x, maxf(0.0, r.position.y)), c)
		face.draw_rect(Rect2(0, r.end.y, s.x, maxf(0.0, s.y - r.end.y)), c)
		face.draw_rect(Rect2(0, r.position.y - 1.0, maxf(0.0, r.position.x), tall + 2.0), c)
		face.draw_rect(Rect2(r.end.x, r.position.y - 1.0, maxf(0.0, s.x - r.end.x), tall + 2.0), c)
		var soft := 0.45 if bool(Game.settings.reduced_flash) else 0.85
		face.draw_rect(r, Color(0.86, 0.93, 1.0, soft * (1.0 - smoothstep(0.24, 0.60, on))))
