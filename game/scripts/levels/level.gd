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
	preload("res://scripts/ui/stray_signal.gd").listen(self)
	hud.picked.connect(_picked)
	player.used.connect(func(_t): _did += 1)
	if Game.returning and bool(Game.settings.help) and not Game.testing:
		_after_that.call_deferred()
	if not Controls.on_phone() and not Game.testing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not chapter in ["bones", "actual"]:                 # those two get built later on
		get_tree().create_timer(0.8).timeout.connect(func():
			if is_inside_tree():
				Gnome.hide_in(self))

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

## Keep the field log readable, even with subtitles off.
func transcript(id: String) -> String:
	var l: Dictionary = Voice.lines[id]
	return l.name+"   /   "+l.text

## Lines that wait their turn.
func chat(ids: Array) -> void:
	_q.append_array(ids)
	if not _qrun:
		_talkers()

func _talkers() -> void:
	var epoch := _talk
	_qrun = true
	while epoch==_talk and not _q.is_empty() and not over:
		var id: String = _q.pop_front()
		if Voice.lines[id].ch=="tape":
			await Voice.speak(id)
		else:
			await say(id)
		await wait(0.3)
	if epoch==_talk:
		_qrun = false

func quiet() -> bool:
	return not _qrun and _q.is_empty()

func settled() -> void:
	while not quiet() and not over:
		await get_tree().process_frame

## Everyone stops, including whoever was about to answer.
func silence() -> void:
	_talk += 1
	_q.clear()
	_qrun = false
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
var _urged := false

func _near_things(dt: float) -> void:
	var near := 99.0
	var coming := 99.0
	var nearest_step := 14.0
	hud.bearing = Vector2.ZERO
	for h: Host in get_tree().get_nodes_in_group("hosts"):
		if h.is_visible_in_tree() and h.awake:
			var d := h.global_position.distance_to(player.global_position)
			near = minf(near, d if h.walking else d * 1.8 + 1.0)
			coming = minf(coming, d if h.walking else 99.0)
			if Game.settings.warning_arc and h.walking and d < nearest_step:
				nearest_step = d
				var rel := (h.global_position-player.global_position).rotated(Vector3.UP,-player.rotation.y)
				hud.bearing = Vector2(rel.x,rel.z).normalized() * (1.0-d/16.0)
	# the button that'd stop it, lit up, for as long as it's any use
	var stop := ""
	if coming < 5.5 and hud.playing and player.free and bool(Game.settings.help) and int(Game.settings.difficulty) < 2:
		for b: String in ["radio", "ability"]:
			var row: Array = hud.touch.buttons[b]
			if stop == "" and row[3] and (String(row[0]).begins_with("CUT") or row[0] in ["RADIO", "RADIO ON"]):
				stop = b
	if stop != "" or _urged:
		hud.touch.urgent = stop
		_urged = stop != ""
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

# ---- small moments ----------------------------------------------------------------------------------------------------

var _breather := 6.0

## Walk up to somebody when nothing else is going on, and they've got something to say to you. Once.
func moments(dt: float, all: Dictionary) -> void:
	_breather -= dt
	if _breather > 0.0 or not hud.playing or not player.free or not quiet() or Radio.busy() or _choosing or not hud.choices.is_empty():
		return
	for k: String in all:
		var b: Variant = get("crew").get(k)
		if b == null or not is_instance_valid(b) or not b.visible or _said.has("near_" + k):
			continue
		var d: Vector3 = b.global_position - player.global_position
		if Vector2(d.x, d.z).length() < 3.0 and (-player.cam.global_basis.z).dot((d + Vector3.UP * 0.4).normalized()) > 0.72:
			_said["near_" + k] = true
			_breather = 9.0
			b.gaze = player.cam
			chat(all[k])
			return

# ---- music --------------------------------------------------------------------------------------------------------------

var _band: Node
var _tuned := ""
var _tune_t := 0.0

## What ought to be playing right now: [name, how loud, how fast]. Nothing at all, for the levels that see to it themselves.
func music_now() -> Array:
	return []

## Asked twice a second. One piece goes out as the next comes in.
func _play_on(dt: float) -> void:
	_tune_t -= dt
	if _tune_t > 0.0:
		return
	_tune_t = 0.5
	var m := music_now()
	var n: String = "" if m.is_empty() else m[0]
	if n == _tuned or Game.testing:
		return
	_tuned = n
	var quick := n == "music_chase"
	if is_instance_valid(_band):
		var was := _band
		var t := create_tween()
		t.tween_property(was, "volume_db", -60.0, 0.6 if quick else 2.6)
		t.tween_callback(was.queue_free)
	_band = null
	if n == "":
		return
	var loud: float = m[1] if m.size() > 1 else -14.0
	_band = Sfx.loop(n, self, loud if quick else -46.0, "Music")
	if _band:
		_band.pitch_scale = m[2] if m.size() > 2 else 1.0
		if not quick:
			create_tween().tween_property(_band, "volume_db", loud, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

# ---- what it's like here ----------------------------------------------------------------------------------------------

## The sound of a place. One at a time: the last one fades out as this one comes in.
const AIR := {"air_yard": -11.0, "air_mars": -17.0, "air_high": -16.0, "air_night": -17.0, "air_camp": -8.0, "air_deck": -15.0, "air_hall": -11.0, "air_tube": -14.0, "air_ship": -13.0, "air_capsule": -21.0, "air_den": -17.0, "air_duct": -16.0}
var _airs := {}

func air_of(n: String, by := 0.0, secs := 1.6) -> void:
	if Game.testing:
		return
	for k: String in _airs:
		if k != n and is_instance_valid(_airs[k]):
			create_tween().tween_property(_airs[k], "volume_db", -60.0, secs)
	if n == "":
		return
	if not _airs.has(n) or not is_instance_valid(_airs[n]):
		_airs[n] = Sfx.loop(n, self, -50.0, "Air")
	if _airs[n]:
		create_tween().tween_property(_airs[n], "volume_db", float(AIR[n]) + by, secs).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

## What's underfoot here, for anyone who walks on it. "" means whatever the player's on.
func floor_at(p: Vector3) -> String:
	var l: Variant = get("look")
	if l == null and get("night") is MarsLook:
		l = get("night")
	if l is Node3D and (l as Node3D).has_method("normal") and (l as Node3D).is_visible_in_tree() and player and player.surface == "dust":
		if absf(p.y - l.height(p.x, p.z)) > 0.16:
			return "grate"                                 # up on something somebody brought
		return "rock" if l.normal(p.x, p.z).y < 0.93 else "dust"
	return ""

func _process(dt: float) -> void:
	idle += dt
	_play_on(dt)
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
	if is_instance_valid(reel):
		reel.card.visible = false
		_pause.tree_exited.connect(func():
			if is_instance_valid(reel):
				reel.card.visible = true)

const Walk := preload("res://scripts/world/walk_reel.gd")
var reel: Node3D                          # the film that's on, if there is one

## Step outside for a minute and watch. Everything's put back how it was found.
## A finger, anywhere.
class Tap:
	extends Node
	var hit := false
	func _input(e: InputEvent) -> void:
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
			hit = true

## Down out of the sky, over everybody's heads, and in through the back of your own helmet.
## from: where it starts. at: what it's looking at. double: somebody standing where you are, until you're them.
## stop: how much of the way in it gets before it cuts. Gives back whether there was one.
func crane(from: Vector3, at: Vector3, secs := 6.5, over_ := Vector3.INF, double := true, fov := 34.0, stop := 1.0) -> bool:
	if Game.testing and not Game.has_meta("films"):
		return false
	var eye := Camera3D.new()
	eye.near = 0.05
	eye.far = player.cam.far
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(eye)
	var you: CrewBody
	if double:
		you = CrewBody.make(String(player.who.id))
		add_child(you)
		you.global_position = player.global_position
		you.rotation.y = player.yaw
		you.play("Idle")
	var end := player.cam.global_transform
	var mid := over_ if over_ != Vector3.INF else from.lerp(end.origin, 0.55) + Vector3.UP * 1.6
	var shown := [hud.playing, hud.visor.visible, hud.draw_.visible]
	Game.sewing(false)
	hud.playing = false
	hud.visor.visible = false
	hud.draw_.visible = false
	player.visible = false
	Controls.release_all()
	eye.global_position = from
	eye.look_at(at)
	var first := eye.quaternion
	eye.fov = fov
	eye.current = true
	Game.fade(0.0, 0.0)
	var tap := Tap.new()
	eye.add_child(tap)
	var land: Variant = null                       # hills get in the way
	for q in ["look", "night"]:
		if land == null and get(q) is Object and (get(q) as Object).has_method("height"):
			land = get(q)
	var t := 0.0
	var rush := false
	while t < secs * stop and not over:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += minf(get_process_delta_time(), 0.05)
		if t < 0.8:
			tap.hit = false                             # that was for the card before
		elif tap.hit or (Controls.tapped("use") or Controls.tapped("jump") or Input.is_action_just_pressed("ui_accept")):
			break
		var k := t / secs
		var f := k * k * (3.0 - 2.0 * k)
		f = lerpf(f, k * k * k, 0.45)                              # slow over the roofs, then all at once
		var a := from.lerp(mid, f)
		var p := a.lerp(mid.lerp(end.origin, f), f)
		if land and k < 0.9:
			p.y = maxf(p.y, land.height(p.x, p.z) + 0.8)
		eye.global_position = p
		var see := Basis.looking_at((at - p).normalized(), Vector3.UP).get_rotation_quaternion() if p.distance_to(at) > 0.6 else first
		eye.quaternion = see.slerp(end.basis.get_rotation_quaternion(), smoothstep(0.42, 0.97, k) if stop >= 1.0 else 0.0)
		eye.fov = lerpf(fov, player.cam.fov, smoothstep(0.35, 1.0, k))
		if you and p.distance_to(end.origin) < 1.15:
			you.visible = false
		if not rush and k > 0.80:
			rush = true
			Sfx.ui("first_step", -8.0, 0.8)
	if you:
		you.queue_free()
	player.visible = true
	player.cam.current = true
	hud.playing = shown[0]
	hud.visor.visible = shown[1]
	hud.draw_.visible = shown[2]
	eye.queue_free()
	Game.sewing(true)
	Controls.release_all()
	return true

## The usual one: from high up behind you, over your shoulder.
func crane_down(back := 26.0, up := 12.0, across := 9.0, secs := 6.5) -> bool:
	var f := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	var r := Vector3(-f.z, 0, f.x)
	var me := player.global_position
	return await crane(me - f * back + r * across + Vector3.UP * up, me + f * 3.0 + Vector3.UP * 1.3, secs, me - f * back * 0.30 + r * across * 0.35 + Vector3.UP * (2.2 + up * 0.12))

func roll_film(film: Node3D) -> void:
	if Game.testing and not Game.has_meta("films"):
		film.free()
		return
	silence()
	Controls.release_all()
	var was := [player.free, player.looking, hud.playing]
	player.free = false
	player.looking = false
	player.visible = false
	hud.playing = false
	hud.draw_.visible = false
	hud.visor.visible = false
	hud.note_t = 0.0
	reel = film
	var walkers: Array = get_tree().get_nodes_in_group("hosts").filter(func(h): return h.visible)
	for h: Node3D in walkers:
		h.visible = false
	var ran := [is_processing(), is_physics_processing()]
	set_process(false)                       # nothing out there gets to start without you
	set_physics_process(false)
	Game.sewing(false)
	add_child(film)
	await film.finished
	film.queue_free()
	Game.sewing(true)
	reel = null
	set_process(ran[0])
	set_physics_process(ran[1])
	for h: Variant in walkers:
		if is_instance_valid(h):
			h.visible = true
	player.visible = true
	player.cam.current = true
	player.free = was[0]
	player.looking = was[1]
	hud.playing = was[2]
	hud.subs.clear()
	hud.caps.clear()
	hud.draw_.visible = true
	hud.visor.visible = true
	Controls.release_all()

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
