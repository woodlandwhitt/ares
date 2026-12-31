extends "res://tests/return_run.gd"
## Touch the drawn controls after migrating a build 30 descent checkpoint.
func finger(at: Vector2,down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	event.index = 2
	get_viewport().push_input(event,true)

func press_button(key: String,seconds := .06) -> void:
	var p: Vector2 = L.hud.touch._center(key)
	finger(p,true)
	await tick(seconds)
	finger(p,false)
	await tick(.09)

func _ready() -> void:
	Game.testing = true
	Controls.touch_active = true
	Game.progress = {"chapter":"ended","checkpoint":0,"ends":["dead"],"said":[],"heard":[],"back":{},"done":{},"bones":0}
	await load_leg("coast")
	await skip()
	L.run.step = "descent"
	for key in ["site","raised","sites","nav","poles"]: L.run.erase(key)
	await load_leg("coast")
	check(L.mode=="helm" and L.ocean.active and L.hud.action=="MAP","old descent becomes a controllable approach")
	await press_button("use")
	check(L.mode=="atlas" and L.hud.choice_rects.size()==6,"MAP responds to a screen tap")
	if L.hud.choice_rects.size()==6:
		var p: Vector2 = L.hud.choice_rects[1].get_center()
		finger(p,true)
		finger(p,false)
		await tick(.16)
	check(L.ocean.nav==1 and L.mode=="helm" and L.drive.assist,"touch sets the Gale Array course")
	await press_button("thumb")
	check(L.orbit.chase.current,"CAM shows the chase view")
	await press_button("ability")
	await tick(.62)
	check(L.drive.cruise and L.drive.velocity.length()>15.,"CRUISE drives the selected route")
	await press_button("jump")
	await tick(.38)
	var h: float = L.Pilot.height(L.drive.pos)
	await press_button("kit",.85)
	check(L.Pilot.height(L.drive.pos)>h+20. and not L.drive.assist,"hold CLIMB to gain altitude")
	L.run.site = 1
	L.run.step = "pier"
	await load_leg("coast")
	check(L.shore.site==1 and L.player.is_on_floor(),"resume on a different hemisphere")
	await press_button("ability")
	check(L.stage=="roam" and L.tides.walk.swim,"leave the story pier for a swim")
	await load_leg("coast")
	await press_button("ability")
	await tap("pick4")
	await tick(.3)
	check(L.player.target==L.tides.walk.hatch,"return to the starboard ladder")
	await press_button("use")
	await tick(.32)
	check(L.stage=="pier" and L.run.site==1 and L.player.pilot==null,"climb back to unfinished port job")
	await use_at("pier")
	await _wait_mode("sonar")
	for i in 196:
		if L.panel.ok: break
		await get_tree().process_frame
	await press_button("use")
	check(L._locks==1,"touch PING in the return band")
	L.run.step = "depart"
	L.run.light = "dark"
	for key in ["site","raised","sites","nav","poles"]: L.run.erase(key)
	await load_leg("coast")
	check(L.run.sites==[0] and not L.shore.lit,"old departure retains the phone decision")
	get_tree().quit(1 if bad else 0)
