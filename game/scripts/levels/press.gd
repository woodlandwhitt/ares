extends "res://scripts/levels/opening.gd"
## The same room, some time later. Either there's a statue, or there's a crew.

var ending := ""
var them: Array[CrewBody] = []
var _violet := 0.0

func _ready() -> void:
	chapter = "press"
	ending = String(Game.progress.done.get("ending", "goodwill"))
	base("ares" if ending != "dead" else "buttons")
	player.global_position = ME + (Vector3(0.05, 0, 0) if ending != "dead" else Vector3.ZERO)
	player.seated = true
	player.free = false
	player.limit = Vector2(1.25, 0.75)
	player.face(0.0, -0.02)
	hud.helmet = ending != "dead"
	hud.display = 0.0
	hud.claims = {}
	hud.touch.stick = false
	for b in ["jump", "radio", "ability", "use", "hint"]:
		hud.touch.buttons[b][3] = false
	studio = Baked.new()
	add_child(studio)
	studio.setup("studio", 0.0, Color(1, 0.9, 0.78), 1.35)
	_air_and_light()
	_people()
	_press()
	_monitor()
	_tube()
	Voice.started.connect(_mouths)
	Voice.doze(0.0)
	Game.returning = false
	air_t = 9999.0
	if not Game.testing:
		Sfx.loop("murmur", self, -17.0, "Room")
	if ending == "dead":
		_statue()
	else:
		_seven_more()

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if l.who == "spokes":
		spokes.say(id)

func _people() -> void:
	spokes = CrewBody.make("spokes")
	add_child(spokes)
	spokes.position = Vector3(0.55, 0.4, -1.12)
	spokes.play("Idle_Talking", 0.8)
	places.spokes = spokes.position + Vector3(0, 1.7, 0)
	places.reporter = Vector3(1.4, 1.2, -4.4)
	player.cam.cull_mask = 1
	key.light_cull_mask = 3
	if ending == "dead":
		_bronzes()
	else:
		_new_ones()

## All seven of them, half as big again, and none of them quite right.
func _bronzes() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("8a5f30")
	m.metallic = 0.85
	m.roughness = 0.38
	m.rim_enabled = true
	m.rim = 0.25
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("4a4540")
	stone.roughness = 0.75
	var i := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(5.6, 0.36, 1.1)
	i.mesh = b
	i.material_override = stone
	add_child(i)
	i.position = Vector3(-0.35, 0.58, 1.25)
	var n := 0
	for a: Array in [["nibs", -2.75, "Idle"], ["buttons", -1.95, "Idle"], ["zebra", -1.15, "Idle_Lantern"], ["ares", -0.25, "Idle"], ["kepler", 0.65, "Idle"], ["reg", 1.40, "Idle_FoldArms"], ["gary", 2.10, "Idle"]]:
		var c := CrewBody.make(a[0])
		c.treads = false
		add_child(c)
		c.position = Vector3(a[1], 0.76, 1.22)
		c.scale = Vector3.ONE * (1.12 if a[0] != "kepler" else 0.98)
		c.rotation.y = -0.12 * float(a[1]) * 0.4
		c.play(a[2], 1.0, 0.0)
		c.anim.advance(0.3 + n * 0.4)
		c.gaze = Vector3(0.5, 5.2, -9.0)                    # the horizon, wherever that is in here
		if a[0] == "ares":
			c.aims.r = [Vector3(0.45, 0.72, -0.50), Vector3(0.10, 0.95, -0.25), 1.0]
		them.append(c)
		n += 1
	for k in 20:
		await get_tree().process_frame
	for c in them:
		c.set_process(false)
		if c._fluff:
			c._fluff.hide()   # no stray fur on a bronze casting
		for q: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
			q.material_override = m
			if q.name.begins_with("eye") or q == c.patch:
				q.visible = q != c.patch

## Seven of them, in a row, in helmets, with the light on the glass.
func _new_ones() -> void:
	var glass_ := load("res://shaders/void_glass.gdshader")
	var at := {"gary": -3.15, "reg": -2.35, "nibs": -1.55, "ares": 1.5, "zebra": 2.35, "kepler": 3.25}
	for k: String in at:
		var c := CrewBody.make(k)
		add_child(c)
		c.position = Vector3(at[k], 0.4, 0.75)
		c.rotation.y = 0.0
		c.play("Idle", 0.5)
		c.gaze = Vector3(-1.9, 1.9, -8.2)
		if c.glass:
			var m := ShaderMaterial.new()
			m.shader = glass_
			m.set_shader_parameter("glow", 0.0)
			c.glass.material_override = m
		them.append(c)

func _caption() -> void:
	super()
	var s := tv_text.size
	var w := s.y * 1.3333
	var x := (s.x - w) * 0.5
	var k := s.y / 576.0
	if ending == "dead":
		tv_text.draw_rect(Rect2(x + 40 * k, 470 * k, w - 80 * k, 46 * k), Color(0.05, 0.05, 0.10, 0.82))
		tv_text.draw_string(Game.font("bold"), Vector2(x + 56 * k, 502 * k), "THE ARES SEVEN: WITH US ALWAYS", HORIZONTAL_ALIGNMENT_LEFT, w - 110 * k, int(25 * k), Color(0.98, 0.95, 0.88))

func _roll() -> void:
	tv.current = true
	hud.playing = false
	hud.lids = 0.0
	Game.fade(1.0, 0.0)
	Game.fade(0.0, 0.2)
	Sfx.ui("music_news", -9.0, 1.0, "TV")
	(glass.material as ShaderMaterial).set_shader_parameter("roll", 0.4)
	var t := create_tween()
	t.tween_method(func(v: float): (glass.material as ShaderMaterial).set_shader_parameter("roll", v), 0.4, 0.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _statue() -> void:
	_roll()
	var z := create_tween()
	z.tween_method(func(v: float): _shot(Vector3(lerpf(-3.2, -0.6, v), lerpf(1.5, 2.2, v), lerpf(-3.4, -9.3, v)), Vector3(lerpf(-2.2, -0.3, v), lerpf(1.7, 1.75, v), 1.0), lerpf(30.0, 33.0, v)), 0.0, 1.0, 8.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await wait(5.6)
	_flurry = 1.5
	await z.finished
	_shot(Vector3(0.05, 1.86, -4.9), Vector3(0.55, 1.70, -1.2), 13.0)
	await wait(0.6)
	await say("f43")
	await wait(1.2)
	_shot(Vector3(-0.25, 1.35, -2.0), Vector3(-0.25, 2.12, 1.2), 25.0)
	await wait(3.2)
	_done()

func _seven_more() -> void:
	_roll()
	_shot(Vector3(-1.2, 2.3, -9.4), Vector3(0.0, 2.2, 0.0), 40)
	var z := create_tween()
	z.tween_property(tv, "fov", 33.0, 3.4)
	await wait(3.1)
	z.kill()
	_shot(Vector3(0.05, 1.86, -4.9), Vector3(0.55, 1.70, -1.2), 13.0)
	await say("f54")
	await wait(0.3)
	var p := create_tween()
	p.tween_method(func(v: float): _shot(Vector3(lerpf(2.6, 1.1, v), 1.75, -3.6), Vector3(lerpf(3.0, 1.4, v), lerpf(2.6, 1.62, v), 0.7), lerpf(34.0, 24.0, v)), 0.0, 1.0, 3.2).set_trans(Tween.TRANS_SINE)
	await p.finished
	# and you're in it
	hud.lids = 1.0
	Sfx.ui("blink", -10.0)
	glass.visible = false
	tv_text.visible = false
	player.cam.current = true
	hud.playing = true
	loop_breath()
	var o := create_tween()
	o.tween_property(hud, "lids", 0.0, 1.5).set_trans(Tween.TRANS_SINE)
	await o.finished
	await wait(1.6)
	await say("f55")
	_flurry = 1.6
	await wait(1.0)
	await say("f07")
	await wait(1.4)
	# the light on the camera's the wrong color
	_violet = 1.0
	Sfx.ui("listen", -10.0)
	player.watch(on_air.global_position, 1.4)
	await wait(1.6)
	await Radio.say("c11", Vector3(-2.75, 1.4, -1.55), {"world": true, "copy": true, "tape": false})
	for c in them:
		(c.glass.material_override as ShaderMaterial).set_shader_parameter("glow", 0.55)
	await wait(1.8)
	_done()

func loop_breath() -> void:
	if not Game.testing:
		Sfx.loop("breath", self, -24.0, "Suit")

func _done() -> void:
	over = true
	if Game.testing:
		return
	await Game.fade(1.0, 0.08)
	Game.go("res://scenes/after.tscn", 0, 0.0)

func _process(dt: float) -> void:
	idle += dt
	tv_text.queue_redraw()
	(glass.material as ShaderMaterial).set_shader_parameter("aspect", glass.size.x / maxf(1.0, glass.size.y))
	_frame += 1
	screen.render_target_update_mode = SubViewport.UPDATE_ONCE if _frame % 5 == 0 and not glass.visible and not Game.testing else SubViewport.UPDATE_DISABLED
	_bulbs(dt)
	if _violet > 0.0:
		var bulb := on_air.get_node("Bulb") as MeshInstance3D
		on_air.light_color = Game.LISTENING
		on_air.light_energy = 2.4
		(bulb.material_override as StandardMaterial3D).albedo_color = Game.LISTENING * 3.0
	if not over and Controls.tapped("pause"):
		pause_now()

func hint() -> void:
	pass
