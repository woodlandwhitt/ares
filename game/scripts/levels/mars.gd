extends Level
## Chapter 2, "That's a Win". You are Ares. You've crashed on Mars, your visor says NOMINAL, and there are boot prints.

const HATCH := Vector3(0.0, 0.0, -2.6)

var look: MarsLook
var crew := {}
var stage := 0                           # 0 in the capsule, 1 cylinders, 2 the mast, 3 the prints, 4 the ridge
var got := 0
var cylinders: Array = []
var arms: Arms
var dusk := 0.10
var tuning := false
var said := {}
var things := {}
var smoke: GPUParticles3D
var fire: OmniLight3D
var _breath: Node
var _hiss: Node
var small_talk := 40.0
var falling := false
var thumb_t := 0.0

func _ready() -> void:
	chapter = "mars"
	base("ares")
	look = MarsLook.new()
	add_child(look)
	look.setup()
	arms = Arms.new()
	arms.player = player
	player.cam.add_child(arms)
	player.surface = "dust"
	_cast()
	_props()
	_dust()
	Voice.started.connect(_mouths)
	Voice.thin_air(true)
	if not Game.testing:
		_breath = Sfx.loop("breath", self, -20.0, "Suit")
		air_of("air_mars")
	var cp := Game.checkpoint
	look.lamp.light_energy = 0.7 if cp <= 0 else 0.5
	Game.returning = false
	if cp <= 0:
		_wake()
	else:
		_skip_to(cp)

func _mouths(_l: Dictionary, id: String, _at: Variant) -> void:
	var w: String = _l.who
	if crew.has(w):
		crew[w].say(id)

func _exit_tree() -> void:
	Voice.thin_air(false)

# ---- who and what is here ---------------------------------------------------------------------------------------------

func _stand(id: String, x: float, z: float, yaw: float, a := "Idle", sp := 1.0, up := 0.0) -> CrewBody:
	var b: CrewBody = crew.get(id)
	if b == null:
		b = CrewBody.make(id)
		add_child(b)
		crew[id] = b
		places[id] = b
	if a == "Sitting_Idle":
		look.sit_down(b, x, z, yaw)
		b.speed = sp
	else:
		b.position = look.on_ground(x, z, up)
		b.rotation.y = yaw
		b.play(a, sp)
	return b

func _cast() -> void:
	_stand("zebra", -6.6, -6.2, 2.4, "Idle_Lantern")
	_stand("nibs", 4.6, -6.4, 2.6, "Idle_Talking", 1.5)
	_stand("kepler", -4.2, -11.4, 0.4, "Sitting_Idle", 0.8, 0.12)
	_stand("reg", 7.6, -9.2, 2.0, "Fixing_Kneeling", 0.7)
	_stand("buttons", 2.7, -3.3, 2.9, "Sitting_Idle", 0.5, 0.30)
	_stand("gary", 0.4, -3.6, 0.35, "Walk", 0.22)
	crew.buttons.droop = 0.38
	crew.zebra.gaze = player
	crew.nibs.gaze = null
	var b := BoneAttachment3D.new()
	b.bone_name = "hand_l"
	crew.zebra.skel.add_child(b)
	var clip := Props.put(b, "clipboard", Vector3(0.0, 0.12, 0.05), 0.0, 1.15)
	clip.rotation = Vector3(-0.3, 1.5, 1.5)

func _props() -> void:
	# what fell out of the ship
	look.set_down("crate", 3.0, -2.2, 0.3, 0.72, 0.05)
	look.rock("slab", look.on_ground(-6.1, -13.2, -0.12), 0.5, Vector3(1.0, 0.75, 1.0))
	look.set_loose("toolbox", -6.1, -3.4, 1.2)
	look.set_down("crate", 4.4, 6.6, 2.2, 0.8, 0.06)
	look.set_loose("drum", -5.0, 9.2, 0.4)
	look.set_loose("bin", 5.8, -2.4, 1.9)
	look.set_loose("medkit", 8.3, -9.9, 0.8, 1.1)
	look.set_loose("searchlight", -7.0, -5.2, 2.9, 1.3)
	# what didn't
	for a: Array in [["instrument", Vector3(-1.02, 1.30, -1.02), 0.82, 1.15, 0.0], ["radio", Vector3(0.98, 0.36, -0.92), -0.7, 1.05, 0.0], ["medkit", Vector3(-0.72, 0.37, -1.12), 0.5, 0.8, 0.0], ["toolbox", Vector3(0.42, 0.37, -1.32), 2.7, 0.8, 0.0], ["clipboard", Vector3(0.12, 0.38, -0.62), 1.1, 1.0, 0.0]]:
		Props.put(look.capsule, a[0], a[1], a[2], a[3], 14.0)
	_leaves()
	# a climb: three rocks, each taller than the last
	look.rock("slab", look.on_ground(-16.4, -13.6, -0.1), 0.3, Vector3(1.7, 1.9, 2.4))
	look.rock("boulder_d", look.on_ground(-19.6, -16.6, -0.3), 1.2, Vector3(2.0, 2.9, 1.9))
	look.rock("boulder_a", look.on_ground(-24.0, -19.0, -0.5), 2.0, Vector3(2.7, 3.2, 2.7))
	look.rock("rock_b", look.on_ground(-14.2, -17.5, -0.1), 2.6, Vector3(1.2, 1.2, 1.2))
	var top := look.on_ground(-24.0, -19.0, 4.6)
	for i in 3:
		var at: Vector3 = [look.on_ground(5.9, 25.5, 0.10), top + Vector3.UP * 0.02, look.on_ground(34.0, -27.0, 0.0)][i]
		var c := (load("res://models/cylinder.glb") as PackedScene).instantiate() as Node3D
		look.add_child(c)
		c.position = at
		c.scale = Vector3.ONE * 1.25
		c.rotation = [Vector3(1.35, 0.6, 0.2), Vector3(0, 0.3, 0), Vector3(0, 0, 0.06)][i]
		(c.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override = MarsLook.hull_material(1.2, 0.2)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.45, 0.2)
		l.omni_range = 2.6
		l.light_energy = 0.0
		l.position = Vector3(0, 0.9, 0)
		c.add_child(l)
		var t := Thing.put(self, at + Vector3.UP * 0.5, "Take the cylinder", _cylinder.bind(i), 2.6)
		t.on = false
		cylinders.append({"node": c, "thing": t, "light": l})
	things.hatch = Thing.put(self, look.capsule.to_global(Vector3(0, 1.5, -1.9)), "Pull the handle", _open_hatch, 2.8)
	things.air = Thing.put(self, look.capsule.to_global(Vector3(1.25, 1.0, -2.25)), "Top up your air", _top_up, 2.8)
	things.air.on = false
	things.mast = Thing.put(self, look.mast.global_position + Vector3(0, 1.2, 0.1), "Raise Mission Control", _tune, 2.8)
	things.mast.on = false
	_settle()

## Once the rocks are solid, the one on top is set down on the one it's on.
func _settle() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var from := look.on_ground(-23.6, -18.8, 12.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 14.0, 1))
	if hit:
		cylinders[1].node.position = hit.position - Vector3.UP * 0.03
		cylinders[1].node.rotation = Vector3(0.12, 0.3, 0.05)
		cylinders[1].thing.global_position = hit.position + Vector3.UP * 0.5

func _leaves() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(0, 0, -0.075), Vector3(0.013, 0.006, -0.02), Vector3(-0.013, 0.006, -0.02), Vector3(0.010, 0.008, 0.035), Vector3(-0.010, 0.008, 0.035), Vector3(0.012, 0.0, 0.085)]
	for f in [[0, 1, 2], [2, 1, 3], [2, 3, 4], [4, 3, 5]]:
		for k in f:
			st.set_normal(Vector3(pts[k].x * 20.0, 1, 0).normalized())
			st.add_vertex(pts[k])
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.30, 0.42, 0.30)
	m.roughness = 0.55
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var a: Array[Transform3D] = []
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 260:
		var d := absf(r.randfn(0, 3.4)) + 0.4
		var an := r.randfn(0.0, 0.75)
		var p := Vector3(sin(an) * d, 0, -2.2 - cos(an) * d)
		p.y = look.height(p.x, p.z) + 0.015
		a.append(Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.5, 0.5), r.randf() * TAU, r.randf_range(-0.6, 0.6))).scaled(Vector3.ONE * r.randf_range(0.9, 1.6)), p))
	for i in 90:
		var p := look.capsule.to_global(Vector3(r.randf_range(-1.3, 1.3), 0.38 + r.randf() * 0.03, r.randf_range(-1.5, 1.2)))
		a.append(Transform3D(look.capsule.global_basis * Basis.from_euler(Vector3(r.randf_range(-0.4, 0.4), r.randf() * TAU, 0)).scaled(Vector3.ONE * 1.3), p))
	Props.many(look, st.commit(), m, a, 40.0, false)

func _dust() -> void:
	var grain := load("res://textures/soft.png")
	var make := func(n: int, life: float, size: float, col: Color) -> GPUParticles3D:
		var p := GPUParticles3D.new()
		p.amount = n
		p.lifetime = life
		var q := QuadMesh.new()
		q.size = Vector2.ONE * size
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = grain
		m.albedo_color = col
		m.proximity_fade_enabled = false
		q.material = m
		p.draw_pass_1 = q
		p.process_material = ParticleProcessMaterial.new()
		return p
	# motes in the light
	var motes: GPUParticles3D = make.call(90, 7.0, 0.012, Color(1.0, 0.82, 0.62, 0.55))
	var pm := motes.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(7, 3, 7)
	pm.direction = Vector3(1, 0.1, 0.4)
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.4
	motes.local_coords = false
	player.add_child(motes)
	motes.position.y = 1.5
	# the fire that's only in the parts we can see
	smoke = make.call(26, 2.4, 0.5, Color(0.12, 0.10, 0.09, 0.30))
	var s := smoke.process_material as ParticleProcessMaterial
	s.direction = Vector3(0, 1, 0)
	s.spread = 14.0
	s.initial_velocity_min = 0.4
	s.initial_velocity_max = 0.8
	s.gravity = Vector3(0, 0.3, 0)
	s.scale_max = 1.8
	look.capsule.add_child(smoke)
	smoke.position = Vector3(0.75, 0.9, 0.3)
	fire = OmniLight3D.new()
	fire.light_color = Color(1.0, 0.42, 0.12)
	fire.omni_range = 3.4
	fire.light_energy = 2.2
	fire.position = Vector3(0.75, 0.9, 0.3)
	look.capsule.add_child(fire)

func stepped(p: Vector3, face_: float, foot: int) -> void:
	if stage == 0:
		return
	look.track(p, face_, foot, clampf(Vector2(player.velocity.x, player.velocity.z).length() * 0.13, 0.12, 0.6))

# ---- waking up --------------------------------------------------------------------------------------------------------

func _wake() -> void:
	player.global_position = look.capsule.to_global(Vector3(0, 0.42, 0.45))
	player.duck = 0.62                         # sitting where he landed
	player.face(0.06, -0.13)
	player.free = false
	hud.playing = false
	hud.lids = 1.0
	Game.fade(0.0, 0.0)
	if not Game.testing:
		await hud.chapter_title("mars", 3.4)
	var pod: Vector3 = look.capsule.global_position
	await crane(look.on_ground(pod.x + 34.0, pod.z + 41.0, 15.0), pod + Vector3.UP * 1.4, 8.0, look.on_ground(pod.x + 7.0, pod.z + 9.0, 3.2), false, 30.0, 0.80)
	var t := create_tween()
	t.tween_property(hud, "lids", 0.86, 0.5).set_delay(0.6)
	t.tween_property(hud, "lids", 1.0, 0.25)
	t.tween_property(hud, "lids", 0.6, 0.7).set_delay(0.5)
	t.tween_property(hud, "lids", 0.95, 0.2)
	t.tween_property(hud, "lids", 0.0, 1.1).set_delay(0.3)
	player.strain = 0.8
	await say("m01")
	await t.finished if t.is_running() else null
	hud.playing = true
	player.free = true
	player.speed_scale = 0.35
	await wait(0.4)
	await talk(["m02", "m03", "m04", "m05", "m06", "m07", "m08", "m09", "m10"], 0.3)
	await talk(["m11", "m12", "m13"], 0.25)
	await wait(0.4)
	if stage == 0:
		await say("m14")

func _open_hatch() -> void:
	if stage > 0:
		return
	stage = 1
	things.hatch.on = false
	player.free = false
	Sfx.ui("hatch", 0.0)
	Controls.buzz(120, 0.9)
	player.watch(look.capsule.to_global(Vector3(0, 1.5, -6)), 1.0)
	hud.bars = 1.0
	hud.display = 0.0
	await wait(0.7)
	silence()
	Sfx.ui("air_out", -2.0)
	var t := create_tween()
	t.tween_property(look.hatch, "rotation:y", 1.95, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await wait(1.7)
	# out through the hatch, ducking: too small a door for a commander
	player.set_physics_process(false)
	player.let_go()
	var from := player.global_position
	var path := Curve3D.new()
	path.add_point(from)
	path.add_point(look.capsule.to_global(Vector3(0, 0.30, -0.7)))
	path.add_point(look.capsule.to_global(Vector3(0, 0.02, -1.9)))
	path.add_point(look.on_ground(0.05, -3.0, 0.42))
	path.add_point(look.on_ground(0.1, -3.7, 0.02))
	var out := create_tween()
	out.tween_method(func(v: float):
		var q := path.sample_baked(v * path.get_baked_length())
		player.duck = 0.62 * smoothstep(1.0, 0.72, v)
		player.global_position = q
		player.reset_physics_interpolation(), 0.0, 1.0, 5.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await out.finished
	player.set_physics_process(true)
	player.velocity = Vector3.ZERO
	player.speed_scale = 0.55
	player.free = true
	Sfx.ui("first_step", -4.0)
	Controls.buzz(70, 0.8)
	Sfx.ui("music_awe", -7.0, 1.0, "Music")
	await wait(6.5)
	await say("m15")
	await wait(2.2)
	hud.bars = 0.0
	hud.display = 1.0
	create_tween().tween_property(player, "speed_scale", 1.0, 1.0)
	await say("m16")
	_outside()
	await wait(0.6)
	await talk(["m17", "m18", "m19", "m20"], 0.4)
	arms.show_gauge = 1.0
	await wait(2.6)
	arms.show_gauge = 0.0

func _outside() -> void:
	stage = maxi(stage, 1)
	Game.reach("mars", 1)
	player.breathing_out = true
	things.air.on = true
	for i in 3:
		if not (i in Game.progress.done.get("cyl", [])):
			cylinders[i].thing.on = true
			var signal_: bool = Game.progress.get("field_notes", {}).get("launch", "") == "lamp"
			if signal_:
				cylinders[i].light.omni_range *= 1.6
			if Game.dispatched(0):
				cylinders[i].light.light_color = Game.GREEN
				cylinders[i].light.omni_range *= 1.4
			create_tween().tween_property(cylinders[i].light, "light_energy", (2.1 if signal_ else 1.1)+(2.0 if Game.dispatched(0) else 0.0), 1.5)

func _skip_to(cp: int) -> void:
	Game.fade(1.0, 0.0)
	look.hatch.rotation.y = 1.95
	things.hatch.on = false
	stage = cp
	hud.playing = true
	player.global_position = look.on_ground(0.5, -5.5, 0.05)
	player.face(0.4)
	_outside()
	stage = cp
	for i: int in Game.progress.done.get("cyl", []):
		cylinders[i].node.visible = false
		cylinders[i].thing.on = false
		got += 1
	if cp >= 2 or got >= 3:
		got = 3
		stage = maxi(cp, 2)
		things.mast.on = stage == 2
		for c in cylinders:
			c.node.visible = false
			c.thing.on = false
	if cp >= 3:
		dusk = 0.34
		_trail()
	look.set_dusk(dusk)
	Game.fade(0.0, 1.2)

func _cylinder(i: int) -> void:
	var c: Dictionary = cylinders[i]
	c.thing.on = false
	c.node.visible = false
	got += 1
	var d: Array = Game.progress.done.get("cyl", [])
	d.append(i)
	Game.progress.done.cyl = d
	Game.reach("mars", 1)
	player.air = minf(1.0, player.air + 0.4)
	Sfx.ui("pick", -2.0)
	Sfx.ui("air_in", -6.0)
	Controls.buzz(40, 0.7)
	arms.show_gauge = 1.0
	await wait(1.4)
	arms.show_gauge = 0.0
	match got:
		1:
			await talk(["m21", "m22"])
			await wait(0.8)
			if not 1 in d:
				await say("m23")
		2:
			await say("m25")
			await wait(0.8)
			if not 2 in d:
				await talk(["m26", "m27", "m28"], 0.3)
			elif not 1 in d:
				await say("m23")
		3:
			await say("m29")
			await wait(0.5)
			await talk(["m31", "m32"])
			stage = 2
			Game.reach("mars", 2)
			things.mast.on = true

func _top_up() -> void:
	Sfx.ui("air_in", -4.0)
	create_tween().tween_property(player, "air", 1.0, 1.2)
	arms.show_gauge = 1.0
	await wait(1.6)
	arms.show_gauge = 0.0

# ---- the mast ---------------------------------------------------------------------------------------------------------

func _tune() -> void:
	if tuning:
		return
	tuning = true
	things.mast.on = false
	player.free = false
	player.looking = false
	hud.bars = 0.55
	player.watch(look.mast.global_position + Vector3(0, 1.3, 0), 0.8)
	hud.dial = 0.12
	_hiss = Sfx.loop("static", self, -14.0, "Suit")
	var spot := 0.71
	var lock := 0.0
	var turned := 0.0
	while lock < 1.0 and not over:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		var l := Controls.look(dt).x * 0.32 + Controls.move().x * dt * 0.22
		if Game.testing:
			l = signf(spot - hud.dial) * minf(absf(spot - hud.dial), dt * 0.3)
		hud.dial = clampf(hud.dial + l, 0.0, 1.0)
		turned += absf(l)
		if turned > 0.035:
			turned = 0.0
			Sfx.ui("tick", -18.0, 1.3)
			Controls.buzz(6, 0.2)
		var off := absf(hud.dial - spot)
		lock = clampf(lock + (dt / 1.3 if off < 0.022 else -dt * 1.5), 0.0, 1.0)
		hud.dial_lock = lock
		if _hiss:
			_hiss.volume_db = -12.0 - 26.0 * smoothstep(0.14, 0.0, off)
			_hiss.pitch_scale = 0.8 + off * 1.4
	hud.dial = -1.0
	if _hiss:
		_hiss.queue_free()
	Sfx.ui("click_on", -6.0)
	arms.talking = 1.0
	await wait(1.0)
	await say("m33")
	# nothing answers. Something hears.
	await wait(3.4)
	Sfx.ui("listen", -9.0)
	Controls.buzz(30, 0.3)
	await wait(1.6)
	arms.talking = 0.0
	crew.buttons.droop = -0.4
	await talk(["m34", "m35", "m36"], 0.7)
	hud.bars = 0.0
	player.looking = true
	player.let_go()
	player.free = true
	stage = 3
	Game.reach("mars", 3)
	_stand("zebra", -10.4, -19.4, 2.9, "Idle_Lantern")
	_trail()
	await wait(2.0)
	await talk(["m37", "m38", "m39", "m40"], 0.6)

func _trail() -> void:
	stage = 3
	_stand("zebra", -10.4, -19.4, 2.9, "Idle_Lantern")

# ---- the ridge --------------------------------------------------------------------------------------------------------

func _ridge_cast() -> void:
	_stand("zebra", -15.6, -144.6, 0.25, "Idle")
	_stand("nibs", -10.6, -146.2, 0.1, "Idle", 1.6)
	_stand("buttons", -17.6, -145.4, 0.1, "Idle", 0.6)
	_stand("reg", -7.6, -143.6, 0.3, "Idle_FoldArms", 0.7)
	_stand("kepler", -21.2, -142.4, 0.0, "Idle", 0.7)
	for k in ["zebra", "nibs", "buttons", "reg", "kepler"]:
		crew[k].gaze = look.providence.global_position + Vector3(0, 4, 0)

func _ridge() -> void:
	stage = 4
	player.free = false
	hud.bars = 1.0
	hud.display = 0.0
	hud.playing = false
	silence()
	player.watch(look.providence.global_position + Vector3(4, 3, 0), 2.4)
	var t := create_tween()
	t.tween_property(player.cam, "fov", 46.0, 9.0).set_trans(Tween.TRANS_SINE)
	Sfx.ui("music_ridge", -5.0, 1.0, "Music")
	await wait(4.2)
	await say("m46")
	await wait(1.4)
	await say("m47")
	await wait(1.8)
	await say("m48")
	await wait(2.0)
	player.watch(crew.nibs.global_position + Vector3(0, 0.5, 0), 1.0)
	crew.nibs.gaze = player
	await say("m49")
	crew.nibs.gaze = look.providence.global_position
	player.watch(look.providence.global_position + Vector3(4, 3, 0), 1.6)
	await wait(2.6)
	Sfx.ui("creak", -1.0)
	Controls.buzz(160, 0.4)
	await wait(1.7)
	over = true
	await Game.fade(1.0, 0.0)
	Game.progress.done.mars = true
	Game.progress.done.erase("cyl")
	Game.place("wreck", 0)
	Game.save()
	if Game.testing:
		return
	await wait(3.0)
	Game.on_to("wreck")

# ---- every frame ------------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	super(dt)
	if over:
		return
	var p := player.global_position
	fire.light_energy = (1.3 + (0.0 if bool(Game.settings.reduced_flash) else sin(Time.get_ticks_msec() * 0.013) * 0.32 + sin(Time.get_ticks_msec() * 0.031) * 0.06)) if stage == 0 else 0.0
	smoke.emitting = stage == 0
	hud.touch.buttons.thumb[3] = stage >= 1 and hud.playing
	if hud.playing and Controls.tapped("thumb"):
		thumb_t = 1.5
	thumb_t = maxf(0.0, thumb_t - dt)
	arms.show_thumb = 1.0 if thumb_t > 0.0 else 0.0
	if thumb_t <= 0.0 and not tuning:
		if player.air < 0.3 or (player.pitch < -0.75 and player.free):
			arms.show_gauge = 1.0
		elif not Radio.live.any(func(t): return t.id == "m20"):
			arms.show_gauge = move_toward(arms.show_gauge, 0.0, dt)
	if not tuning:
		arms.talking = 1.0 if Radio.live.any(func(t): return t.who == "ares") else move_toward(arms.talking, 0.0, dt * 2.0)
	# the sun goes down as you go up
	var want := dusk
	if stage <= 2:
		want = 0.10 + 0.05 * got
	else:
		want = maxf(dusk, lerpf(0.34, 0.95, smoothstep(-20.0, -138.0, p.z)))
	if absf(want - dusk) > 0.0005:
		dusk = move_toward(dusk, want, dt * 0.05)
		if Engine.get_process_frames() % 3 == 0:
			look.set_dusk(dusk)
	if stage == 1 and Game.dispatched(0) and not tuning and player.free and hud.point_t<0.45:
		var best := INF
		for c in cylinders:
			if c.thing.on:
				var distance := player.position.distance_to(c.thing.global_position)
				if distance<best:
					best = distance
					hud.point_at = c.thing
		if best<INF:
			hud.point_t = 1.1
	if stage == 0:
		return
	# Ares's visor has a word for everything
	var a := player.air
	hud.claims["AIR"] = "NOMINAL" if a > 0.55 else ("PLENTY" if a > 0.32 else ("MOSTLY AIR" if a > 0.15 else "OPTIMISTIC"))
	hud.claims["SUIT"] = "NOMINAL" if player.is_on_floor() else ("SOARING" if player.velocity.y > -1.5 else "LANDING SOON")
	hud.claims["MORALE"] = "HIGH" if stage < 3 else "HIGH (STEADY)"
	if a < 0.22 and not said.has("low"):
		said.low = true
		talk(["w1", "w2"])
	if a > 0.5:
		said.erase("low")
	if a <= 0.0 and not falling:
		_fell(look.on_ground(0.5, -5.0, 0.1), "m30")
		player.air = 1.0
	if p.y < -4.2 and absf(p.x - 27.0) < 6.0 and p.z > -70.0 and not falling:
		_fell(look.on_ground(21.0, -27.0, 0.1), "m30")
	# the edges of the world
	var off := Vector2(p.x, p.z)
	if (off.y > 100.0 or absf(off.x) > 74.0) and not falling:
		hud.tell("There's nothing that way. There's a lot of it, too.", 3.0)
		_fell(look.on_ground(0.5, 8.0, 0.1) if off.y > 100.0 else look.on_ground(-10.0, p.z, 0.2), "")
	if player.is_on_floor():
		var near_ship := p.distance_to(look.capsule.global_position) < 5.0
		if near_ship and a < 0.98:
			player.air = minf(1.0, a + dt * 0.08)
	if stage == 3:
		_on_trail(p)
	elif stage in [1, 2] and not Radio.busy():
		small_talk -= dt
		if small_talk <= 0.0 and hud.playing and player.free:
			small_talk = randf_range(26.0, 40.0)
			_small_talk()
	_near_crew(p)

func _on_trail(p: Vector3) -> void:
	if p.z < -30.0 and not said.has("t1"):
		said.t1 = true
		talk(["m41", "m42", "m43"], 0.6)
	if p.z < -72.0 and not said.has("t2"):
		said.t2 = true
		_ridge_cast()
		say("m44")
	if p.z < -104.0 and not said.has("t3"):
		said.t3 = true
		say("m45")
	if p.z < -141.5:
		_ridge()

func _near_crew(p: Vector3) -> void:
	if stage in [1, 2] and not tuning:
		moments(get_process_delta_time(), {"zebra": ["v03", "v04", "v05"], "kepler": ["v06", "v07"], "buttons": ["v10", "v11", "v12"], "gary": ["v15", "v16", "v17"]})
	# Gary is on his way
	var g: CrewBody = crew.gary
	if stage < 3 and g.position.z > -14.0:
		var d := Vector3(-0.42, 0, -0.9) * get_process_delta_time() * 0.055
		g.position += d
		g.position.y = look.height(g.position.x, g.position.z)
	for k in crew:
		var b: CrewBody = crew[k]
		if stage < 4 and k != "nibs" and not said.has("t2"):
			b.gaze = player.cam if b.global_position.distance_to(p) < 7.0 else null

func _small_talk() -> void:
	var left: Array = ["t1", "t2", "t3", "t4", "t5", "t6"].filter(func(k): return not said.has(k + "_"))
	if left.is_empty():
		return
	var k: String = left[randi() % left.size()]
	said[k + "_"] = true
	say(k)

func _fell(to: Vector3, line: String) -> void:
	falling = true
	Sfx.ui("land_dust", 2.0, 0.7)
	Controls.buzz(120, 1.0)
	await Game.fade(1.0, 0.25)
	await wait(0.6)
	player.global_position = to
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	if line != "":
		await say(line)
	await Game.fade(0.0, 0.8)
	falling = false

# ---- talking ----------------------------------------------------------------------------------------------------------

func radio_choices() -> Array:
	if stage == 0 or tuning:
		return []
	return [["Ask what's next", func(): await say("q1"); await wait(0.3); await say(_hint_line())], ["Check on everybody", func(): await say("q2"); await wait(0.3); _small_talk()],
		["Say it's under control", func(): await say("q3"); await wait(0.4); await say(["r1", "r2", "r5"][randi() % 3])]]

func _hint_line() -> String:
	var d: Array = Game.progress.done.get("cyl", [])
	if stage == 1:
		return "h1" if not 0 in d else ("h2" if not 1 in d else "h3")
	return "h4" if stage == 2 else "h5"

func ability() -> void:
	if stage == 0 or tuning:
		return
	await say(["b1", "b2", "b3"][randi() % 3], {"loud": true})
	for k in crew:
		crew[k].gaze = player.cam
	await wait(0.4)
	await say(["r1", "r2", "r3", "r4", "r5"][randi() % 5])

func goal() -> Variant:
	match stage:
		0: return things.hatch
		1:
			var best: Variant = null
			for c: Dictionary in cylinders:
				if c.thing.on and (best == null or c.node.global_position.distance_to(player.global_position) < best.distance_to(player.global_position)):
					best = c.node.global_position + Vector3.UP * 0.5
			return best
		2: return things.mast
	# the prints, a bit further along
	var z := maxf(player.global_position.z - 14.0, -143.0)
	var best: Array = look.data.prints[0]
	for q: Array in look.data.prints:
		if absf(q[1] - z) < absf(best[1] - z):
			best = q
	return look.on_ground(best[0], best[1], 0.4)

func advice() -> Array:
	return ["Air runs down faster when you run. There's more at the capsule, any time.", "Do the nearest cylinder first, then top up."]

func hint() -> void:
	var d: Array = Game.progress.done.get("cyl", [])
	hud.tell("I know exactly where I'm going. The handle. Obviously." if stage == 0 else ("Cylinders. One by the trench, one on the big rocks, one across the crack. %d to go." % (3 - d.size()) if stage == 1 else ("The mast. Tall thing. Not Kepler." if stage == 2 else "Follow the boots. North, up the ridge.")), 5.0)
