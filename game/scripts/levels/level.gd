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
var lost_t := 0.0                        # how long since anything got done
var _mark := ""
var _did := 0
var _heart := 0.0
var _dread: AudioStreamPlayer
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
	player.used.connect(func(_t): _did += 1)
	if Game.returning and bool(Game.settings.help) and not Game.testing:
		_after_that.call_deferred()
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

# ---- a hand, for anyone who needs one ---------------------------------------------------------------------------------

## Where to go next, if it's a place. Whatever's nearest that can be used, unless the level knows better.
func goal() -> Variant:
	var best: Thing = null
	var bd := 90.0
	for t: Thing in get_tree().get_nodes_in_group("things"):
		if t.on and t.is_visible_in_tree():
			var d := t.global_position.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = t
	return best

## Stages where there's nothing to be stuck on.
func unhurried() -> bool:
	return false

## What might have gone wrong. One of these after the second time, and the next after the third.
func advice() -> Array:
	return []

func help_out() -> void:
	hint()
	hud.point_at = goal()
	hud.point_t = 8.0 if hud.point_at != null else 0.0

func _after_that() -> void:
	var n := Game.failed()
	if n < 2:
		return
	var t := 0.0
	while t < 4.0:
		await get_tree().process_frame
		if hud.playing and player.free:
			t += get_process_delta_time()
	var a := advice()
	if not a.is_empty() and not over:
		hud.tell(a[(n - 2) % a.size()], 7.0)
		hud.point_at = goal()
		hud.point_t = 7.0

func _helping(dt: float) -> void:
	var m := "%s %s %d %d" % [get("stage"), Game.checkpoint, _did, _said.size()]
	if m != _mark:
		_mark = m
		lost_t = 0.0
	if not hud.playing or not player.free or not hud.choices.is_empty() or Radio.busy() or _choosing or unhurried():
		hud.touch.buttons.hint[3] = false
		return
	lost_t += dt
	hud.touch.buttons.hint[3] = lost_t > 35.0
	if lost_t > 80.0 and bool(Game.settings.help) and not Game.testing:
		lost_t = 20.0
		help_out()

## Something's walking, and it isn't far. You hear it in your own chest before you hear it.
func _near_things(dt: float) -> void:
	var near := 99.0
	for h: Host in get_tree().get_nodes_in_group("hosts"):
		if h.is_visible_in_tree() and h.awake:
			var d := h.global_position.distance_to(player.global_position)
			near = minf(near, d if h.walking else d * 1.8 + 1.0)
	var want := smoothstep(11.0, 1.5, near) if hud.playing else 0.0
	hud.dread = lerpf(hud.dread, want, 1.0 - exp(-dt * (3.0 if want > hud.dread else 0.9)))
	if Game.testing:
		return
	if hud.dread > 0.03 and _dread == null:
		_dread = Sfx.loop("dread", self, -60.0, "Suit") as AudioStreamPlayer
	if _dread:
		_dread.volume_db = lerpf(-46.0, -13.0, sqrt(hud.dread)) if hud.dread > 0.02 else -80.0
		_dread.pitch_scale = 0.9 + 0.25 * hud.dread
	if hud.dread > 0.12:
		_heart -= dt * lerpf(0.85, 2.1, hud.dread)
		if _heart <= 0.0:
			_heart = 1.0
			Sfx.ui("heart", lerpf(-22.0, -7.0, hud.dread), lerpf(0.92, 1.08, hud.dread))
			Controls.buzz(int(10 + 22 * hud.dread), 0.15 + 0.45 * hud.dread)

func _process(dt: float) -> void:
	idle += dt
	if player and is_instance_valid(player) and hud and not over:
		_helping(dt)
		_near_things(dt)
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
			lost_t = 0.0
			help_out()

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
	var where := "%s:%d" % [chapter, Game.checkpoint]
	Game.fails[where] = int(Game.fails.get(where, 0)) + 1
	hud.playing = false
	hud.dread = 0.0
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
