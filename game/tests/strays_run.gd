extends "res://tests/basin_run.gd"
## The shop dummies: they come when you're not looking, they stop when you are, and they're after your microphone.
func _ready() -> void:
	Game.testing = true
	Game.settings.difficulty = 1
	Game.progress = {"chapter":"aboard","checkpoint":1,"done":{"ending":"dead"},"ends":["dead"],"road":{"answer":"lock","replies":["lock"]},
		"said":[],"heard":[],"back":{},"bones":0,
		"street":{"run":{"order":[0,1,2],"sides":[1,-1,1],"codes":[[1,2],[2,3,1],[1,3,2,1]],"step":2,"checks":[],"faults":0,"rescues":0,"time":0.0}}}
	L = load("res://scenes/street.tscn").instantiate()
	add_child(L)
	await tick(0.5)
	check(L.strays.size() == 2,"two of them are out")
	for h in L.hosts:
		h.awake = false
		h.position = Vector3(0,0,-60)
	L.player.position = Vector3(0,0.06,-22)
	L.player.face(0.0)
	L.echo = 900.0
	var s = L.strays[0]
	s.rest = 0.0
	L.strays[1].rest = 900.0
	await tick(5.0)
	var gap: float = s.body.position.distance_to(L.player.position)
	check(s.body.position.distance_to(s.home) > 6.0,"it sets off behind your back")
	for i in 900:
		if s.body.position.distance_to(L.player.position) < 4.2: break
		await get_tree().physics_frame
	L.player.face(PI)
	await tick(0.2)
	var at: Vector3 = s.body.position
	await tick(3.0)
	check(s.body.position == at,"and stops when it's looked at, %.1f m away" % at.distance_to(L.player.position))
	check(Patches.have("window_shop"),"caught out")
	L.player.face(0.0)
	var live := false
	for i in 900:
		live = live or Radio.busy()
		if live: break
		await get_tree().physics_frame
	check(live and s.body.position == s.home,"a tap on the shoulder, and the microphone's on")
	get_tree().quit(1 if bad else 0)
