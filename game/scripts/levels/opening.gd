extends Level
## The cold open, "Next Question". You're Buttons. You're standing up, you're asleep, and you're on television.
## Hold to open your eyes. They won't stay open. Whatever happens while they're shut is over by the time you look.

const ME := Vector3(-0.75, 0.4, 0.65)
const SPOTS := {"gary": [-3.15, 0.75, 0.0], "reg": [-2.35, 0.9, -0.15], "nibs": [-1.55, 0.6, 0.0], "ares": [1.5, 0.6, 0.0], "zebra": [2.35, 0.75, 0.1], "kepler": [3.25, 1.15, 0.12]}

var studio: Baked
var crew := {}
var spokes: CrewBody
var twin: CrewBody                        # Buttons, as the cameras see him
var tv: Camera3D
var glass: ColorRect
var tv_text: Control
var key: SpotLight3D
var env: Environment
var on_air: OmniLight3D
var screen: SubViewport
var lens: Camera3D
var flashes: Array = []                   # [sprite, place]
var flash: OmniLight3D
var stage := 0                            # 0 broadcast, 1 yours, 2 being asked something, 3 over
var lids := 1.0
var energy := 1.0
var spent := false
var shut_for := 0.0
var wakes := 0
var gag := 0
var air_t := 9.0                          # until the red light comes on
var caught_out := 0
var awake_on_air := 0
var _air := 0.0
var _closed_on_air := 0.0
var _flash_t := 0.6
var _frame := 0
var _pic := 0
var _spoken := false
var _cutaway := false
var _taking_questions := false
var _pending_aside := ""
var _answer_id := ""
var _watch_blink := false
var _first_blink := false
var _caught_live := false
var _subject: CrewBody
var _frame_offset := Vector3.ZERO
var _frame_height := 0.0
# The press feed gets the whole actor, including the MultiMesh fur shells.
# The player's camera never sees any part of its own double.
const STUDIO := 1
const TV_ONLY := 2
var bot := false                          # a test is holding the button
var bone: Node3D

func _ready() -> void:
	chapter = "opening"
	base("buttons")
	player.global_position = ME
	player.seated = true
	player.free = false
	player.limit = Vector2(1.25, 0.75)
	player.face(0.0, -0.02)
	hud.helmet = false
	hud.display = 0.0
	hud.touch.stick = false
	hud.touch.buttons.jump[3] = false
	hud.touch.buttons.radio[3] = false
	hud.touch.buttons.ability[3] = false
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
	if not Game.testing:
		Sfx.loop("murmur", self, -17.0, "Room")
	Game.reach("opening", 0)
	_broadcast()

func _exit_tree() -> void:
	Voice.doze(0.0)

func _mouths(l: Dictionary, id: String, _at: Variant) -> void:
	if l.who == "spokes":
		spokes.say(id)
	elif l.who == "buttons":
		twin.say(id)
	elif crew.has(l.who):
		crew[l.who].say(id)

# ---- the room ---------------------------------------------------------------------------------------------------------

func _air_and_light() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.004, 0.006)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.56, 0.55)
	env.ambient_light_energy = 0.22
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.09, 0.085, 0.08)
	env.fog_density = 0.012
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.06
	we.environment = env
	add_child(we)
	key = SpotLight3D.new()
	add_child(key)
	key.look_at_from_position(Vector3(1.2, 4.6, -6.0), Vector3(0.0, 1.0, 0.6))
	key.light_color = Color(1.0, 0.93, 0.82)
	key.light_energy = 7.5
	key.spot_range = 14.0
	key.spot_angle = 42.0
	key.spot_attenuation = 0.7
	key.shadow_enabled = true
	key.shadow_bias = 0.04
	for a: Array in [[Vector3(-4.6, 4.2, 2.0), Color(1.0, 0.72, 0.42), 2.2, 7.0], [Vector3(4.6, 4.2, 2.0), Color(0.55, 0.72, 1.0), 2.2, 7.0], [Vector3(0.56, 2.45, -3.12), Color(1.0, 0.84, 0.69), 1.12, 4.2], [Vector3(-3.5, 4.0, -9.5), Color(0.55, 0.70, 1.0), 1.5, 8.0], [Vector3(4.0, 4.0, -9.5), Color(1.0, 0.72, 0.45), 1.3, 8.0], [Vector3(-0.9, 1.9, -0.6), Color(1.0, 0.86, 0.7), 0.5, 3.0]]:
		var o := OmniLight3D.new()
		o.position = a[0]
		o.light_color = a[1]
		o.light_energy = a[2]
		o.omni_range = a[3]
		o.light_specular = 0.15
		add_child(o)
	# the lamps themselves, which are most of what you can see
	var d: Dictionary = Game.read_json("res://data/studio.json")
	var q := CylinderMesh.new()
	q.top_radius = 0.17
	q.bottom_radius = 0.17
	q.height = 0.006
	q.radial_segments = 20
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.94, 0.84) * 7.0
	var a: Array[Transform3D] = []
	for i in d.lamps.size():
		var l: Array = d.lamps[i]
		var n := Vector3(l[3], l[4], l[5]).normalized()
		var b := Basis(Quaternion(Vector3.UP, n)).scaled(Vector3.ONE * (1.0 if i < 5 else 0.8))
		a.append(Transform3D(b, Vector3(l[0], l[1], l[2]) + n * 0.012))
	Props.many(self, q, m, a, 60.0, false)
	# haze in the beams
	for i in 5:
		var l: Array = d.lamps[i]
		_shaft(Vector3(l[0], l[1], l[2]), Vector3(l[0] * 0.25, 0.4, 0.6), 0.2, 1.5, Color(1.0, 0.93, 0.8), 0.045)
	on_air = OmniLight3D.new()
	on_air.light_color = Color(1, 0.08, 0.03)
	on_air.omni_range = 2.5
	on_air.light_energy = 0.0
	on_air.position = Vector3(-1.9, 2.32, -7.6)
	add_child(on_air)
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	bulb.mesh = sm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = Color(0.12, 0.01, 0.01)
	bulb.material_override = bm
	bulb.name = "Bulb"
	on_air.add_child(bulb)
	_print("banner", Vector3(0.0, 3.55, 2.02), Vector2(7.4, 1.0), 0.0)
	_print("seal", Vector3(0.55, 1.02, -2.012), Vector2(0.56, 0.56), PI)

func _shaft(from: Vector3, to: Vector3, r0: float, r1: float, c: Color, k: float) -> void:
	var m := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r0
	cy.bottom_radius = r1
	cy.height = from.distance_to(to)
	cy.radial_segments = 20
	cy.rings = 1
	cy.cap_top = false
	cy.cap_bottom = false
	m.mesh = cy
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/shaft.gdshader")
	s.set_shader_parameter("color", c)
	s.set_shader_parameter("strength", k)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = (from + to) * 0.5
	m.quaternion = Quaternion(Vector3.UP, (from - to).normalized())

## Something printed, hung up. Facing -z unless turned.
func _print(n: String, at: Vector3, size: Vector2, yaw: float) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://textures/print_%s.png" % n)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.roughness = 0.85
	p.material_override = m
	p.rotation.y = PI + yaw if n == "banner" else yaw
	add_child(p)
	p.position = at
	return p

func _people() -> void:
	for k: String in SPOTS:
		var s: Array = SPOTS[k]
		var b := CrewBody.make(k, true)
		add_child(b)
		b.position = Vector3(s[0], 0.4, s[1])
		b.rotation.y = s[2]
		b.play({"nibs": "Idle_No", "reg": "Idle_FoldArms", "zebra": "Idle_Lantern"}.get(k, "Idle"), 0.7 if k != "nibs" else 0.4)
		crew[k] = b
		places[k] = b
	crew.gary.rotation.y = PI * 0.82                # nobody's told him which way
	crew.gary.play("Idle", 0.25)
	crew.nibs.shiver = 0.012
	crew.ares.gaze = Vector3(-1.9, 1.9, -8.2)
	spokes = CrewBody.make("spokes")
	add_child(spokes)
	spokes.position = Vector3(0.55, 0.4, -1.12)
	spokes.play("Idle_Talking", 0.8)
	places.spokes = spokes.position + Vector3(0, 1.7, 0)
	places.reporter = Vector3(1.4, 1.2, -4.4)
	twin = CrewBody.make("buttons", true)
	add_child(twin)
	twin.position = ME
	twin.play("Idle", 0.35)
	twin.droop = 0.6
	for part: VisualInstance3D in twin.find_children("*","VisualInstance3D",true,false):
		part.layers = TV_ONLY
	player.cam.cull_mask = STUDIO
	key.light_cull_mask = STUDIO | TV_ONLY
	var h := BoneAttachment3D.new()
	h.bone_name = "hand_l"
	crew.zebra.skel.add_child(h)
	Props.put(h, "clipboard", Vector3(0.0, 0.12, 0.05), 0.0, 1.15).rotation = Vector3(-0.3, 1.5, 1.5)

func _press() -> void:
	var s := (load("res://models/press.glb") as PackedScene).instantiate()
	var kinds := {}
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		kinds[String(m.name)] = m.mesh
	s.free()
	var mt := CrewBody.skin("res://models/press_", "weave", 3.0, 0.89, 0.58)
	mt.shader = load("res://shaders/press.gdshader")
	mt.set_shader_parameter("textile", CrewBody.CLOTH)
	mt.set_shader_parameter("fuzz", 0.28)
	var d: Dictionary = Game.read_json("res://data/studio.json")
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var sit: Array[Transform3D] = []
	for i in d.chairs.size():
		if i % 5 != 3:
			var c: Array = d.chairs[i]
			sit.append(Transform3D(Basis(Vector3.UP, atan2(-float(c[0]) * 0.3, -2.0) + PI + r.randf_range(-0.15, 0.15)).scaled(Vector3.ONE * r.randf_range(0.94, 1.05)), Vector3(c[0], 0, float(c[1]) - 0.02)))
	var coats := mt.duplicate() as ShaderMaterial
	coats.set_shader_parameter("seated", true)
	Props.many(self, kinds.sit, coats, sit, 60.0, false)
	var stand: Array[Transform3D] = []
	for a: Array in [[-3.4, -3.55], [-1.75, -3.3], [2.5, -3.35], [3.9, -3.9], [-4.9, -4.6], [4.9, -5.0], [0.2, -7.4]]:
		var y := atan2(0.2 - float(a[0]), 0.4 - float(a[1]))
		stand.append(Transform3D(Basis(Vector3.UP, y).scaled(Vector3.ONE * r.randf_range(0.95, 1.05)), Vector3(a[0], 0, a[1])))
		var f := Sprite3D.new()
		f.texture = _spark()
		f.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		f.pixel_size = 0.012
		f.shaded = false
		f.modulate = Color(1, 1, 1, 0)
		f.position = stand[-1] * Vector3(-0.1, 1.82, 0.28)
		add_child(f)
		flashes.append(f)
	Props.many(self, kinds.snap, mt, stand, 60.0, false)
	var ask: Array[Transform3D] = [Transform3D(Basis(Vector3.UP, atan2(-1.0, 4.8)), Vector3(1.4, 0, -4.75)), Transform3D(Basis(Vector3.UP, 0.3), Vector3(-2.6, 0, -5.9))]
	Props.many(self, kinds.ask, mt, ask, 60.0, false)
	flash = OmniLight3D.new()
	flash.omni_range = 9.0
	flash.light_energy = 0.0
	flash.light_color = Color(0.92, 0.96, 1.0)
	add_child(flash)

func _spark() -> Texture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(0.8, 0.9, 1, 0))
	g.add_point(0.18, Color(1, 1, 1, 0.8))
	g.add_point(0.4, Color(0.9, 0.95, 1, 0.18))
	t.gradient = g
	t.width = 128
	t.height = 128
	return t

func _monitor() -> void:
	screen = SubViewport.new()
	screen.size = Vector2i(320, 240)
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	screen.msaa_3d = Viewport.MSAA_DISABLED
	screen.positional_shadow_atlas_size = 0
	add_child(screen)
	lens = Camera3D.new()
	lens.cull_mask = STUDIO | TV_ONLY
	screen.add_child(lens)
	lens.current = true
	_cut(0)
	var d: Dictionary = Game.read_json("res://data/studio.json")
	var t := Node3D.new()
	add_child(t)
	t.position = Vector3(d.tv[0], d.tv[1], d.tv[2])
	t.rotation.y = deg_to_rad(d.tv[3])
	var q := QuadMesh.new()
	q.size = Vector2(0.372, 0.300)
	var m := MeshInstance3D.new()
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/monitor.gdshader")
	s.set_shader_parameter("picture", screen.get_texture())
	m.material_override = s
	m.position = Vector3(-0.073, 0.262, 0.222)
	t.add_child(m)

## The three pictures the country gets: his hands and his smile, all of them, and you.
func _cut(i: int) -> void:
	_pic = i
	match i:
		0:
			lens.look_at_from_position(Vector3(0.25, 1.85, -4.6), Vector3(0.55, 1.735, -1.12))
			lens.fov = 12.5
		1:
			lens.look_at_from_position(Vector3(0.0, 1.9, -7.6), Vector3(0.0, 1.45, 0.6))
			lens.fov = 26.0
		2:
			lens.look_at_from_position(Vector3(-1.3, 1.45, -2.4), ME + Vector3(0, 0.86, 0))
			lens.fov = 17.0

func _tube() -> void:
	tv = Camera3D.new()
	tv.cull_mask = STUDIO | TV_ONLY
	tv.near = 0.05
	add_child(tv)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	glass = ColorRect.new()
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/tv.gdshader")
	glass.material = m
	layer.add_child(glass)
	tv_text = Control.new()
	tv_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	tv_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv_text.draw.connect(_caption)
	var over_ := CanvasLayer.new()
	over_.layer = 4
	add_child(over_)
	over_.add_child(tv_text)

func _caption() -> void:
	var s := tv_text.size
	var w := s.y * 1.3333
	var x := (s.x - w) * 0.5
	var f := Game.font("bold")
	var k := s.y / 576.0
	tv_text.draw_rect(Rect2(x + 40 * k, 38 * k, 74 * k, 30 * k), Color("b5241a"))
	tv_text.draw_string(f, Vector2(x + 52 * k, 60 * k), "LIVE", HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * k), Color.WHITE)

# ---- the broadcast ----------------------------------------------------------------------------------------------------

func _shot(from: Vector3, at: Vector3, fov: float) -> void:
	_subject = null
	tv.look_at_from_position(from, at)
	tv.fov = fov

# Centre the lens on the speaker after a blink has rearranged the line.
# Dolly on the studio side of the desk, never through the speaker's head.
func _portrait(actor: CrewBody, offset: Vector3, fov: float, lower := 0.04) -> void:
	_subject = actor
	_frame_offset = offset
	_frame_height = lower
	tv.fov = fov
	var at := _focus()
	tv.look_at_from_position(at+offset,at)

func _focus() -> Vector3:
	var rig := _subject.skel
	return (rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Head"))).origin-Vector3.UP*_frame_height

func _feed(on: bool) -> void:
	_cutaway = on
	_subject = null
	if on:
		tv.current = true
		Voice.doze(0.0)
	else:
		player.cam.current = true
		Voice.doze(smoothstep(0.35,1.0,lids))
	glass.visible = on
	tv_text.visible = on
	hud.playing = not on
	hud.lids = 0.0 if on else lids
	hud.action = "" if on else "EYES"
	hud.note_t = 0
	if _purr:
		_purr.stream_paused = on

# Nibs volunteers twice. When he asks the serious question later, he
# remembers and raises just one hand. Ease the pose out on the reverse shot.
func _hands(weight: float, actor: CrewBody, both: bool) -> void:
	actor.aims.r = [Vector3(0.64,0.62,-0.38),Vector3(-0.06,0.97,-0.18),weight]
	if both:
		actor.aims.l = [Vector3(-0.57,0.7,-0.39),Vector3(-0.08,0.96,-0.21),weight]

func _reaction(id: String) -> void:
	# Short reverse angles. A speaker's line length controls the cut.
	var who: String = Voice.lines[id].who
	var gesture := id in ["hot25","hot17","hot09"]
	var motion := _hands.bind(twin if who=="buttons" else crew.nibs,id=="hot25")
	if gesture:
		create_tween().set_trans(Tween.TRANS_SINE).tween_method(motion,0.0,1.0,0.26 if id=="hot25" else 0.48)
	match who:
		"spokes":
			# This man is only ever a smile. Keep his eyes above the TV frame.
			if id=="o13":
				_portrait(spokes,Vector3(-0.11,0.025,-1.83),6.4,0.091)
			else:
				_portrait(spokes,Vector3(-0.23,0.03,-2.45),7.4,0.15)
		"reporter": _shot(Vector3(0.13,2.02,-2.46),Vector3(1.38,1.45,-4.75),35)
		"buttons":
			twin.gaze = Vector3(-1.2,2.6,-6.0) if id=="hot11" else null
			twin.droop = 0.49 if id in ["o10","hot07"] else (-0.55 if id=="hot11" else -0.23)
			# Keep the camera on Buttons's right, clear of Kepler's dipping head.
			if gag in [2,3] and _answer_id=="":
				_portrait(twin,Vector3(-0.015,0.17,-0.87),39,0.035)
			else:
				_portrait(twin,Vector3(0.09,0.06,-1.34),29,0.044)
		"gary":
			crew.gary.rotation.y = PI if id=="hot14" else -0.26
			crew.gary.gaze = null if id=="hot14" else twin
			_portrait(crew.gary,Vector3(0.28,0.15,-1.64),28,0.11)
		"reg":
			var reg_angle := Vector3(0.22,0.15,1.23) if gag>=4 else Vector3(0.26,0.02,-1.31)
			_portrait(crew.reg,reg_angle,27)
		"kepler":
			var tall_angle := Vector3(-1.55,0.14,-0.43) if gag>=2 else Vector3(0.48,0.04,-1.76)
			if gag in [2,3]:
				tall_angle = Vector3(-0.9,0.62,0.74)
			_portrait(crew.kepler,tall_angle,29)
		"zebra":
			var angle := Vector3(0.14,0.26,-1.41) if gag>=6 else Vector3(-0.34,0.04,-1.58)
			_portrait(crew.zebra,angle,28)
		"nibs":
			var asking := id in ["hot17","hot19"]
			crew.nibs.gaze = spokes.global_position+Vector3.UP*1.7 if asking else crew.kepler
			var angle := Vector3(0.19,0.075,-1.05) if asking or gag==0 else Vector3(-0.05,0.11,0.92)
			_portrait(crew.nibs,angle,32 if gesture else 25,0.025)
	await say(id,{"bus":"TV"})
	if gesture:
		create_tween().set_trans(Tween.TRANS_SINE).tween_method(motion,1.0,0.0,0.37)
	await wait(0.14)

func _insert(lines: Array) -> void:
	_feed(true)
	for id: String in lines:
		await _reaction(id)
	await wait(0.26)
	_feed(false)

func _broadcast() -> void:
	tv.current = true
	hud.playing = false
	hud.lids = 0.0
	Game.fade(0.0, 0.0)
	Sfx.ui("music_news", -9.0, 1.0, "TV")
	(glass.material as ShaderMaterial).set_shader_parameter("roll", 0.4)
	var t := create_tween()
	t.tween_method(func(v: float): (glass.material as ShaderMaterial).set_shader_parameter("roll", v), 0.4, 0.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_lamp(true)
	# the whole room, then what he'd like you to look at
	_shot(Vector3(-1.2, 2.3, -9.4), Vector3(0.0, 2.2, 0.0), 40)
	var z := create_tween()
	z.tween_property(tv, "fov", 33.0, 3.4)
	await wait(0.84)
	await say("hot01",{"bus":"TV"})
	z.kill()
	await _reaction("hot02")
	await wait(0.42)
	_shot(Vector3(0.05, 1.86, -4.9), Vector3(0.55, 1.66, -1.2), 12.4)
	await say("o01")
	await wait(0.2)
	_shot(Vector3(0.75, 1.96, -4.2), Vector3(0.55, 1.96, -1.0), 4.5)
	_say_and_pan()
	await wait(2.7)
	# along the line: a commander, a safety officer, a neck
	_shot(Vector3(1.9, 1.75, -3.6), Vector3(1.6, 1.62, 0.6), 25)
	crew.ares.play("Dance" if Game.has_meta("silly") else "Idle", 1.0)
	var p := create_tween()
	p.tween_method(func(v: float): _shot(Vector3(lerpf(2.6, 1.1, v), 1.75, -3.6), Vector3(lerpf(3.0, 1.4, v), lerpf(2.6, 1.62, v), 0.7), lerpf(34.0, 24.0, v)), 0.0, 1.0, 2.8).set_trans(Tween.TRANS_SINE)
	await p.finished
	p = create_tween()
	p.tween_method(func(v: float): _shot(Vector3(lerpf(-0.7, -1.0, v), 1.42, lerpf(-3.7, -3.4, v)), Vector3(lerpf(-3.1, -0.78, v), lerpf(1.38, 1.2, v), 0.65), lerpf(19.0, 17.0, v)), 0.0, 1.0, 3.4).set_trans(Tween.TRANS_SINE)
	await p.finished
	# Punch in optically, still outside Buttons’s ears at the end of the move.
	var head := ME + Vector3(0.0, 0.89, -0.05)
	p = create_tween()
	p.tween_method(func(v: float): _shot(Vector3(-1.0, 1.4, -3.4).lerp(head + Vector3(-0.09, 0.03, -1.10), v), head, lerpf(17.0, 23.0, v)), 0.0, 1.0, 3.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await p.finished
	hud.lids = 1.0
	Sfx.ui("blink", -10.0)
	glass.visible = false
	tv_text.visible = false
	_yours()

func _say_and_pan() -> void:
	await say("o02")
	_spoken = true

# ---- your eyes --------------------------------------------------------------------------------------------------------

func _yours() -> void:
	_lamp(false)
	player.cam.current = true
	stage = 1
	lids = 1.0
	hud.playing = true
	hud.action = "EYES"
	if not Game.testing:
		_purr = Sfx.loop("purr", self, -15.0, "Suit")
	hud.tell("Hold EYES to open your eyes" if Controls.on_phone() else "Hold E to open your eyes", 9.0)
	while not _spoken:
		await get_tree().process_frame
	await until_open(9.0)
	_watch_blink = true
	await say("o03")
	_watch_blink = false
	await _aside()
	await say("o04")
	# A deliberate early blink gets the window-seat story. Keep your
	# eyes open through the welcome to hear Gary's training record.
	await _insert(["hot23","hot24","hot25"] if _first_blink else ["hot03","hot04","hot05"])
	await say("o05")
	await _aside()
	await say("o06")
	await _aside()
	_pending_aside = ""
	_caught_live = caught_out>0 or (_air>0 and _closed_on_air>1.6)
	await _insert(["hot06","hot07","hot08"] if _caught_live else ["hot20","hot21","hot22"])
	stage = 2
	_look_at_me()
	await say("o07")
	await until_open(14.0)
	if lids<0.5:
		_taking_questions = true
		hud.choose(_answers().map(func(x): return x[0]))
		var t := 0.0
		while not hud.choices.is_empty() and t<14.0:
			await get_tree().process_frame
			if not get_tree().paused:
				t += get_process_delta_time()
		_taking_questions = false
		while _choosing:
			await get_tree().process_frame
	if _answer_id=="":
		hud.choices.clear()
		hud.choice_rects.clear()
		await _answer("o10")
	_flurry = 1.2
	for k in crew:
		crew[k].gaze = null
	await _reaction("o11")
	await _reaction("o12")
	_flurry = 0
	# The last question is a sincere one. Let the silence land.
	await _reaction("hot17")
	await _reaction("hot18")
	await _reaction("hot19")
	for k in crew:
		crew[k].gaze = spokes.global_position+Vector3.UP*1.7
	await wait(0.91)
	await _reaction("o13")
	stage = 3
	over = true
	hud.playing = false
	hud.action = ""
	Voice.stop_all()
	Game.progress.done.opening = true
	Game.progress.done.press_reply = _answer_id
	Game.progress.done.awake = awake_on_air
	Game.progress.done.dozed = caught_out
	Game.place("launch", 0)
	Game.save()
	if Game.testing:
		return
	Sfx.ui("slam", -6.0)
	Game.on_to("launch", "", "ARES")

func until_open(secs: float) -> void:
	var t := 0.0
	while lids > 0.45 and t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()

func _answer(id: String) -> void:
	if _answer_id!="":
		return
	_answer_id = id
	_taking_questions = false
	_feed(true)
	# While the director holds on Buttons, the crew scurry back onto their
	# marks. Nibs turns towards the man at the lectern for his question.
	for k: String in SPOTS:
		var spot: Array = SPOTS[k]
		crew[k].position = Vector3(spot[0],0.4,spot[1])
		crew[k].rotation.y = spot[2]
		crew[k].gaze = twin
	crew.kepler.neck = 0.0
	crew.nibs.rotation.y = -0.48
	if id=="o09":
		crew.gary.rotation.y = PI
		crew.gary.gaze = null
	await _reaction(id)
	var replies: Array = {"o08":["hot09","hot10","hot11"],"o09":["hot12","hot13","hot14"],"o10":["hot15","hot16"]}[id]
	for reply: String in replies:
		await _reaction(reply)
	await wait(0.4)

func _answers() -> Array:
	return [["Say hello to Earth",_answer.bind("o08")],["Ask if this is the bathroom",_answer.bind("o09")],["Go back to sleep",_answer.bind("o10")]]

func radio_choices() -> Array:
	return _answers() if _taking_questions else []

var _purr: Node
var _flurry := 0.0

func _look_at_me() -> void:
	for k in crew:
		crew[k].gaze = player.cam
	_air = 0.0
	air_t = 0.0

## Something's different every time.
func _shuffle() -> void:
	gag += 1
	match gag:
		1:
			var c := Props.put(self, "crate", Vector3.ZERO, 0.0, 0.46)
			var bb := (c.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_aabb()
			c.position = Vector3(-1.20, 0.4, -0.14) - (bb.position + bb.size * 0.5) * 0.46 * Vector3(1, 0, 1)
			crew.nibs.position = Vector3(-1.20, 0.4 + (bb.position.y + bb.size.y) * 0.46, -0.14)
			crew.nibs.rotation.y = -2.55
			crew.nibs.gaze = player.cam
			_whisper("o15")
		2:
			var k: CrewBody = crew.kepler
			k.position = Vector3(0.62, 0.4, -0.12)
			k.rotation.y = PI * 0.5 - 0.25
			k.neck = 2.12
			k.gaze = player.cam
			crew.nibs.gaze = Vector3(-0.6, 1.4, -0.6)
			_whisper("o17")
		3:
			crew.gary.position = Vector3(-1.95, 0.4, -0.62)
			crew.gary.rotation.y = -2.35
			crew.gary.gaze = player.cam
			crew.kepler.gaze = Vector3(0, 4.4, -5.5)
			_whisper("o20")
		4:
			crew.reg.position = Vector3(-1.45, 0.4, -0.22)
			crew.reg.rotation.y = -2.5
			crew.reg.gaze = player.cam
			_bone()
			crew.nibs.position = Vector3(-1.75, 0.4, 0.62)
			crew.kepler.position = Vector3(1.9, 0.4, 1.6)
			crew.kepler.neck = 0.0
			_whisper("o18")
		5:
			crew.ares.rotation.y = 0.9
			crew.ares.gaze = player.cam
			crew.ares.position = Vector3(0.35, 0.4, 0.35)
			_whisper("o16")
		6:
			crew.zebra.position = Vector3(0.95, 0.4, 0.85)
			crew.zebra.rotation.y = 0.8
			crew.zebra.gaze = player.cam
			_whisper("o19")

func _whisper(id: String) -> void:
	_pending_aside = id

func _aside() -> void:
	# One microphone. Never run a setup or a punchline under a whisper.
	await wait(0.32)
	if _pending_aside!="":
		var id := _pending_aside
		_pending_aside = ""
		var l: Dictionary = Voice.lines[id]
		await Voice.speak(id,places[l.who])
		await wait(0.18)
	else:
		await wait(0.52)

func _bone() -> void:
	bone = BoneAttachment3D.new()
	(bone as BoneAttachment3D).bone_name = "hand_r"
	crew.reg.skel.add_child(bone)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("e9dfc6")
	m.roughness = 0.6
	for a: Array in [[0.012, 0.16, Vector3.ZERO], [0.022, 0.0, Vector3(-0.012, 0.09, 0)], [0.022, 0.0, Vector3(0.014, 0.088, 0)], [0.020, 0.0, Vector3(-0.012, -0.09, 0)], [0.020, 0.0, Vector3(0.014, -0.088, 0)]]:
		var i := MeshInstance3D.new()
		if a[1] > 0.0:
			var c := CapsuleMesh.new()
			c.radius = a[0]
			c.height = a[1] + 0.03
			i.mesh = c
		else:
			var b := SphereMesh.new()
			b.radius = a[0]
			b.height = a[0] * 2.0
			i.mesh = b
		i.material_override = m
		i.position = a[2] + Vector3(0, 0.13, 0.05)
		bone.add_child(i)

func _process(dt: float) -> void:
	super(dt)
	tv_text.queue_redraw()
	(glass.material as ShaderMaterial).set_shader_parameter("aspect", glass.size.x / maxf(1.0, glass.size.y))
	_frame += 1
	screen.render_target_update_mode = SubViewport.UPDATE_ONCE if _frame % 5 == 0 and lids < 0.7 and stage > 0 and not _cutaway and not Game.testing else SubViewport.UPDATE_DISABLED
	_bulbs(dt)
	if _subject and tv.current:
		var at := (tv.global_position-_frame_offset).lerp(_focus(),1.0-exp(-dt*4.5))
		tv.look_at_from_position(at+_frame_offset,at)
	if over or stage==0 or _cutaway:
		return
	_eyes(dt)
	_red_light(dt)

func _eyes(dt: float) -> void:
	var hold := Controls.held("use") or bot
	var stamina: float = [8.0, 4.8, 3.4][int(Game.settings.difficulty)] * (1.0 if stage == 1 else 2.0)
	var up := maxf(0.0, player.pitch - 0.10)                # the lamps are up there, and so is his face
	if hold and not spent and hud.choices.is_empty():
		energy -= dt / stamina * (1.0 + up * 9.0)
		if energy <= 0.0:
			spent = true
	elif hud.choices.is_empty():
		energy = minf(1.0, energy + dt / 1.1)
		if not hold:
			spent = false
	var want := 1.0
	if (hold and not spent) or not hud.choices.is_empty():
		want = 0.05 + 0.75 * pow(1.0 - clampf(energy, 0.0, 1.0), 3.0) + minf(0.85, up * 2.0)
		want += maxf(0.0, sin(Time.get_ticks_msec() * 0.011)) * 0.25 * smoothstep(0.35, 0.0, energy)
	if not hud.choices.is_empty():
		want = 0.05
	hud.action = "RELEASE" if spent else "EYES"
	var was := lids
	lids = move_toward(lids, clampf(want, 0.0, 1.0), dt * (2.6 if want < lids else 4.5))
	if was < 0.97 and lids >= 0.97:
		Sfx.ui("blink", -16.0, 0.8)
		wakes += 1
		if _watch_blink and not hold and energy>0.28:
			_first_blink = true
	shut_for = shut_for + dt if lids > 0.97 else 0.0
	if shut_for > 0.35 and shut_for - dt <= 0.35 and stage == 1 and wakes > 0:
		_shuffle()
	hud.lids = lids
	twin.droop = lerpf(-0.45, 0.6, lids)
	Voice.doze(smoothstep(0.35, 1.0, lids))
	if hud.note_t > 0.0 and wakes > 0 and _air<=0.0:
		hud.note_t = minf(hud.note_t, 0.5)

## When the light on the camera's red, that's you on the monitor.
func _lamp(live: bool) -> void:
	var bulb := on_air.get_node("Bulb") as MeshInstance3D
	on_air.light_energy = 2.0 if live else 0.0
	(bulb.material_override as StandardMaterial3D).albedo_color = Color(5.0,0.4,0.2) if live else Color(0.12,0.01,0.01)

func _red_light(dt: float) -> void:
	air_t -= dt
	if _air > 0.0:
		_air -= dt
		if lids > 0.85:
			_closed_on_air += dt
		if _air <= 0.0:
			_lamp(false)
			if _closed_on_air > 1.6:
				caught_out += 1
				_flurry = 1.2
			else:
				awake_on_air += 1
			_cut(0)
			air_t = randf_range(5.0, 8.0) if stage == 1 else 99.0
	elif air_t <= 0.0:
		_air = 4.5 if stage == 1 else 12.0
		_closed_on_air = 0.0
		_lamp(true)
		_cut(2)
		if stage==1 and caught_out+awake_on_air==0:
			hud.tell("You’re live. Keep your eyes open.",2.4)

## Flashbulbs: never more than three in a second, and only a glint if that's been asked for.
func _bulbs(dt: float) -> void:
	flash.light_energy = move_toward(flash.light_energy, 0.0, dt * 30.0)
	for f: Sprite3D in flashes:
		f.modulate.a = move_toward(f.modulate.a, 0.0, dt * 6.0)
	_flurry = maxf(0.0, _flurry - dt)
	_flash_t -= dt
	if _flash_t > 0.0 or over:
		return
	_flash_t = randf_range(0.36, 0.55) if _flurry > 0.0 else randf_range(0.9, 2.6)
	var f: Sprite3D = flashes[randi() % flashes.size()]
	var soft := bool(Game.settings.reduced_flash)
	f.modulate.a = 0.25 if soft else 1.0
	f.pixel_size = 0.004 if soft else 0.013
	if not soft:
		flash.position = f.position + Vector3(0, 0, 0.2)
		flash.light_energy = 3.2
	if not Game.testing:
		var s := Sfx.at("flash_%d" % (randi() % 3), f.position, -8.0 - 10.0 * smoothstep(0.5, 1.0, lids), randf_range(0.94, 1.06), 4.0)
		if s:
			s.bus = "Room"

func hint() -> void:
	hud.tell("Hold it. When they close on their own, let go, and hold again.", 4.0)
