class_name Level
extends Node3D
## What every level has: a player, a visor, voices with places to come from, a pause, and being caught.

var player: Player
var hud: Hud
var places := {}                         # who -> Node3D or Vector3: where a crewmate is transmitting from
var over := false
var chapter := ""
var _pause: Control
var _choosing := false
var idle := 0.0
var _talk := 0
var _said := {}
var _q: Array = []
var _qrun := false

func base(id := "ares") -> void:
	add_to_group("level")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF       # what the story moves, it moves every frame
	player = Player.new()
	add_child(player)
	player.setup(id)
	hud = Hud.new()
	add_child(hud)
	hud.player = player
	hud.picked.connect(_picked)
	if not Controls.on_phone() and not Game.testing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout

## Say a line from the script, wherever it belongs, and wait for it to finish.
func say(id: String, opts := {}) -> void:
	var l: Dictionary = Voice.lines[id]
	if l.ch == "suit":
		Game.last_said = id
		await Voice.speak(id)
		return
	var at: Variant = opts.get("at", null)
	if at == null:
		if l.who == String(player.who.id):
			at = player
			opts["mine"] = true
		else:
			at = places.get(l.who, player.global_position + Vector3(0, 0, -30))
	await Radio.say(id, at, opts)

func talk(ids: Array, gap := 0.35) -> void:
	var mine := _talk
	for id in ids:
		if mine != _talk or over:
			return
		await say(id)
		await wait(gap)

## True the first time it's asked.
func once(k: String) -> bool:
	if _said.has(k):
		return false
	_said[k] = true
	return true

## Lines that wait their turn.
func chat(ids: Array) -> void:
	_q.append_array(ids)
	if not _qrun:
		_talkers()

func _talkers() -> void:
	_qrun = true
	while not _q.is_empty() and not over:
		await say(_q.pop_front())
		await wait(0.3)
	_qrun = false

func quiet() -> bool:
	return not _qrun and _q.is_empty()

func settled() -> void:
	while not quiet() and not over:
		await get_tree().process_frame

## Everyone stops, including whoever was about to answer.
func silence() -> void:
	_talk += 1
	Radio.cut()
	Voice.stop_all()

func _process(dt: float) -> void:
	idle += dt
	if player and is_instance_valid(player) and int(idle * 4.0) != int((idle - dt) * 4.0):
		var near: Array[Node3D] = []
		for c: CrewBody in get_tree().get_nodes_in_group("crew"):
			if c.is_visible_in_tree() and not c.perched and c.scale.x > 0.5 and c.global_position.distance_to(player.global_position) < 4.0:
				near.append(c)
		player.crowd = near
	if over:
		return
	if Controls.tapped("pause"):
		pause_now()
	if hud.playing:
		if Controls.tapped("radio"):
			if hud.choices.is_empty() and not _choosing:
				var c := radio_choices()
				if not c.is_empty():
					hud.choose(c.map(func(x): return x[0]))
			else:
				hud.choices = []
				hud.choice_rects = []
		if Controls.tapped("ability"):
			ability()
		if Controls.tapped("hint"):
			hint()

## [[label, function], ...] for whatever makes sense to say right now.
func radio_choices() -> Array:
	return []

func _picked(i: int) -> void:
	# what you can say may have changed while the list was up. What counts is the words under your thumb
	var c := radio_choices()
	var said := hud.picked_text
	hud.picked_text = ""
	if said != "":
		i = c.find_custom(func(x): return str(x[0]) == said)
		if i < 0:
			hud.tell("Too late for that one.", 2.5)
	if i >= 0 and i < c.size():
		_choosing = true
		await c[i][1].call()
		_choosing = false

func ability() -> void:
	pass

func hint() -> void:
	pass

func stepped(_at: Vector3, _face: float, _foot: int) -> void:
	pass

## Dust knocked up by something that isn't a boot.
func puffed(at: Vector3, k: float) -> void:
	var l: Variant = get("look")
	if l is MarsLook and (l as MarsLook).is_visible_in_tree() and absf(at.y - (l as MarsLook).height(at.x, at.z)) < 0.5:
		(l as MarsLook).puff(at, k)

func pause_now() -> void:
	if get_tree().paused or over:
		return
	_pause = load("res://scripts/ui/pause.gd").new()
	_pause.level = self
	hud.add_child(_pause)

## No violence is shown. It goes dark, and it says the last thing you said, in your voice.
func caught(_by: Node) -> void:
	if over or Game.has_meta("safe"):
		return
	over = true
	hud.playing = false
	player.free = false
	Radio.clear()
	Voice.stop_all()
	Sfx.ui("caught", 0.0)
	Controls.buzz(220, 1.0)
	Game.fade(1.0, 0.05)
	if Game.testing:
		return
	await wait(1.6)
	var id := Game.last_said if Game.last_said != "" else "m33"
	await Voice.speak(id, null, "Ship", -2.0)
	await wait(0.9)
	Game.again()
