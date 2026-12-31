extends "res://scripts/levels/basin.gd"
## Part Two, 9. The Basin is shared with free play. The patrol and its clock are not.
const Camp := preload("res://scripts/world/roll_call.gd")
const PERKS := {
	"ares": "Commander. His recorder copies faster.",
	"zebra": "Writes down every knock.",
	"nibs": "Fastest runner. Extra jetpack fuel.",
	"kepler": "Snaps a wider signal ring.",
	"reg": "Makes a landing count from further away.",
	"buttons": "Can stray further from the recorder.",
	"gary": "Takes his time. So do the suits."
}
const SITES := {
	"Probes": Vector2(105, -43), "Lake": Vector2(-103, 56),
	"Ball field": Vector2(-7, 95), "Horns": Vector2(135, -161),
	"Arch": Vector2(60, 81), "Ridge": Vector2(19, -93)
}
const OPEN := {
	"launch": "One orbit. Right back in the same dent. Gary slept through both landings.",
	"goodwill": "The evening news says we made it home. We watched it from Mars.",
	"neighbors": "Gary set eight places for breakfast. He won't say who asked.",
	"dead": "We stayed. Something watered the garden while we slept."
}
const NOTES := {
	"ares": "Ares slept in his boots. These are bigger.",
	"zebra": "Zebra's new manual. Page one says SORRY. Page two is another page one.",
	"kepler": "Kepler took a picture in his sleep. It's the back of his own head.",
	"buttons": "One leaf under the pillow. A neat little bite out of the pillow.",
	"reg": "Reg drew a line in the dust. The prints step over it.",
	"nibs": "A tripwire made of spoons. Somebody tied it back up.",
	"gary": "Gary's alarm is set for Thursday. It has a snooze button."
}
const FOUND := {
	"kepler": "We found Kepler under the ridge. He'd used the last flash to show us where to dig.",
	"nibs": "Buttons heard spoons in a drain and crawled in after Nibs. They came out holding hands.",
	"reg": "Reg came back through a vent at dawn. He flew straight into Gary and stayed there."
}
const RECORDS := {
	"knock": "Three taps. The same three are stamped into a pipe marked BASIN AIR.",
	"flight": "From above, the pipes spell out a service road. A thousand miles to a town under the dust.",
	"listen": "Behind our voices, the camp alarm. The air recycler is down to twelve days of backup."
}
const VOICES := ["j15", "u75", "n97", "ba67"]
const REPLY := {
	"erase": "You erase the tape. From inside your helmet, eight heartbeats.",
	"invite": "You set out one more cup. A ring of warm tea appears under it.",
	"return": "You play all five pieces back. A belt unfastens outside the ship."
}
var book: Dictionary
var run: Dictionary
var camp: Camp
var bunks: Array[Thing] = []
var radio_box: Thing
var post: Node3D
var button: Thing
var light: MeshInstance3D
var hoop: MeshInstance3D
var recording := false
var charge := 0.0
var showing := false
var pulse := ""
var next_voice := 0
var pulse_log := ""
var _update_in := 0.0
var finished := false
var visitor: HostBody

func _welcome() -> void:
	chapter = "morning"
	if is_instance_valid(_loops.get("music")):              # it's got its own
		_loops.music.queue_free()
	_loops.erase("music")
	time_switch.label = "Read Gary's watch"
	Game.progress.walkabout_current = "walk"
	book = Game.progress.get_or_add("walk", {})
	var fresh := not book.has("run")
	if who == "gary":
		player.speed_scale = 3.0
	if fresh:
		var ending := String(Game.progress.done.get("ending", "launch"))
		if not ending in OPEN:
			ending = "launch"
		var sites := SITES.keys()
		sites.shuffle()
		if sites[0] == book.get("first", ""):
			sites.reverse()
		var jobs := ["knock", "flight", "listen"]
		jobs.shuffle()
		var code := randi_range(1, 6)
		book.run = {"ending": ending, "route": sites.slice(0, 3), "jobs": jobs,
			"bunks": [], "step": -1, "code": code, "errors": 0, "time": 0.0}
		Game.save()
	run = book.run
	var d: Dictionary = Game.progress.done
	run.get_or_add("crew", {"lost_kepler":d.get("lost_kepler",false),
		"lost_nibs":d.get("lost_nibs",false),"lost_reg":d.get("lost_reg",false)})
	run.get_or_add("notes", Game.progress.get("field_notes", {}).duplicate())
	Game.save()
	camp = Camp.new()
	add_child(camp)
	camp.pitch(look, WHOS)
	for i in WHOS.size():
		var t := Thing.put(camp, camp.beds[i], "Check " + WHOS[i].capitalize() + "'s bunk", _inspect.bind(i), 3.3)
		bunks.append(t)
		if WHOS[i] in run.bunks:
			_checked(i)
	radio_box = Thing.put(camp.receiver, camp.receiver.to_global(camp.receiver.get_meta("lens")), "Inspect the eighth stop", _receiver, 3.4)
	if fresh:
		var offset: Vector2 = {"dead": Vector2(-2, 0), "launch": Vector2(0, 2),
			"goodwill": Vector2(2, 0), "neighbors": Vector2(0, -2)}[run.ending]
		var start := Camp.CAMP + offset
		player.global_position = look.on_ground(start.x, start.y, 0.12)
		player.face(atan2(offset.x, offset.y), -0.17)
		player.reset_physics_interpolation()
		_intro()
	elif int(run.step) >= 0:
		# Resume at the last completed station. Restarting never skips a leg.
		if int(run.step) > 0 and player.global_position.distance_to(look.on_ground(1, -9.5)) < 1.0:
			var site: Vector2 = SITES[run.route[int(run.step) - 1]]
			player.global_position = look.on_ground(site.x, site.y + 5, 0.15)
			player.face(0.0)
			player.reset_physics_interpolation()
		hud.tell("The tape was still running.", 3.5)
	_restore()

func refit() -> void:
	super()
	if who == "nibs":
		player.tank += 0.45

func _radius() -> float:
	return 15.0 if who == "buttons" else 11.0

func _seconds() -> float:
	return 8.0 if who == "ares" else 10.0

func _intro() -> void:
	await hud.chapter_title("morning", 3.6)
	if (run.bunks as Array).is_empty():
		await roll_film(film("wake"))
	if (run.bunks as Array).is_empty():
		hud.tell(OPEN[run.ending], 6.0)

func film(which: String) -> Walk:
	var f := Walk.new()
	f.level = self
	f.section = which
	f.ground = func(x: float, z: float) -> Vector3: return look.on_ground(x, z)
	return f

func _checked(i: int) -> void:
	bunks[i].on = false
	camp.lamps[i].material_override = camp.lit(Game.TEAL)

func _bunk_note(id: String) -> String:
	if FOUND.has(id) and run.crew.get("lost_" + id, false):
		return FOUND[id]
	var notes: Dictionary = run.notes
	match id:
		"zebra":
			if notes.get("launch") == "names":
				return "Seven names on the back of a boarding pass. Zebra checks them every morning. Today there's an eighth tick."
		"ares":
			if notes.get("actual") == "fear":
				return "Ares left the badge on his pillow. Someone added ME TOO under his confession."
			if notes.get("mars") == "pair":
				return "The two-person rule is still pinned to his bunk. Two sets of boots beneath it. Both his size."
		"reg":
			if notes.get("wreck") == "drawing":
				return "Reg's drawing of the weld has a new detail. A small hand on the other side."
		"kepler":
			if notes.get("climb") == "print":
				return "The ridge print has changed again. Now the figure is bending down to look at us."
		"nibs":
			if notes.get("hush") == "relief":
				return "Nibs slept through his alarm. Buttons kept watch until dawn. Somebody kept watch over Buttons."
		"buttons":
			if notes.get("arrival") == "letters":
				return "Six letters to six families. Buttons put a leaf in each. A seventh envelope arrived overnight."
		"gary":
			if notes.get("bones") == "seat":
				return "Gary kept his promise. There's a folding chair by his bed. A little red dust in the seat."
	return NOTES[id]

func _inspect(i: int) -> void:
	if not bunks[i].on:
		return
	_checked(i)
	run.get_or_add("observations", []).append(_bunk_note(WHOS[i]))
	run.bunks.append(WHOS[i])
	Sfx.ui("paper", -6.0)
	hud.tell(_bunk_note(WHOS[i]), 6.0)
	Game.save()
	var n: int = run.bunks.size()
	if n == 3 or n == 6:
		_footsteps(n)
	if n == 7:
		radio_box.on = true
		Sfx.at("listen", radio_box.global_position, -2.0, 0.79, 9.0)
	_update_in = 0

func _footsteps(n: int) -> void:
	var behind := player.cam.global_basis.z.slide(Vector3.UP).normalized()
	var p := player.global_position
	for i in 4:
		await wait(0.63 - i * 0.048)
		var d := (6.0 if n == 3 else 4.0) - i * 1.1
		Sfx.at("host_step_%d" % (i % 3), p + behind * d, -5.0, 0.8, 4.0)
	Controls.buzz(42, 0.45)

func _receiver() -> void:
	if finished or not radio_box.on or not hud.choices.is_empty():
		return
	if int(run.step) == -1:
		hud.tell("Seven beds. Eight stops. Three stations heard it. Bring their tapes home.", 6.0)
		Sfx.ui("power_down", -5.0)
		_next()
	elif int(run.step) == 3:
		visitor.listen(player.eye(), 0.9)
		_menu = [["Erase the eighth voice", _answer.bind("erase")], ["Set a place for it", _answer.bind("invite")]]
		if Patches.have("passenger"):
			_menu.append(["Play the five scraps back", _answer.bind("return")])
		_menu.append(["Step away", func(): pass])
		hud.choose(_menu.map(func(x): return x[0]))

func _job() -> String:
	var index := int(run.step)
	return run.jobs[index] if index >= 0 and index < 3 else ""

func _restore() -> void:
	var index := int(run.step)
	radio_box.on = (index == -1 and run.bunks.size() == 7) or index == 3
	if index == 3:
		radio_box.label = "Answer the eighth voice"
		# Already waiting when the player gets back. Always one more than the count.
		visitor = HostBody.new()
		camp.add_child(visitor)
		var at := camp.receiver.position + Vector3(1.15, 0, -1.15)
		visitor.position = look.on_ground(at.x, at.z)
		visitor.rotation.y = -PI / 4
		visitor.glow = 0.35
	var dark := index >= 1
	night = dark
	_lamp.visible = dark
	if dark:
		look.set_night()
		look.night = true
		look.fire.light_energy = 2.2
		air_of("air_night")
	elif index == 0:
		look.set_dusk(0.91)
	else:
		look.set_morning(0.06, 0.18)
	if index >= 0 and index < 3:
		post = camp.station(SITES[run.route[index]])
		light = camp._mark(post, post.get_meta("lens"), Game.ORANGE)
		var labels := {"knock": "Play the knocks", "listen": "Start recording", "flight": "Raise the signal ring"}
		button = Thing.put(post, post.to_global(post.get_meta("lens")), labels[_job()], _start_job, 3.4)
	_update_in = 0

func _next() -> void:
	recording = false
	charge = 0.0
	showing = false
	pulse = ""
	if post:
		post.queue_free()
		post = null
		hoop = null
	for h in hosts:
		h.queue_free()
	hosts.clear()
	run.step = int(run.step) + 1
	Game.save()
	_restore()

func _start_job() -> void:
	if not button.on or not hud.choices.is_empty():
		return
	Sfx.ui("button", -5.0)
	button.on = false
	match _job():
		"knock":
			_knocks()
		"flight":
			hoop = camp.gate(post)
			if who == "kepler":
				hoop.scale *= 1.5
			if run.notes.get("climb") == "sky":
				hoop.scale *= 1.25
			hud.tell("Hold JUMP. Pass through the blue ring, then land by the light.", 7)
		"listen":
			_q.clear()
			silence()
			recording = true
			_set_radio(true)
			light.material_override = camp.lit(Game.RED)
			hud.tell("Stay within %d m. Keep moving. Radio off freezes them AND the tape." % int(_radius()), 7)
			_ambush()
	_update_in = 0

func _ambush() -> void:
	var side := player.cam.global_basis.x.slide(Vector3.UP).normalized()
	for s in [-1, 1]:
		var h := _host(post.position + side * 8.5 * s)
		h.pace = 0.48 if who == "gary" else (0.79 if who == "buttons" else 1.03)
		h.rotation.y = atan2(side.x * s, side.z * s)
		if Game.settings.difficulty == 0:
			break
	Sfx.at("suit_move", hosts[0].position, -1.0, 0.7, 10.0)

func _code(n: int) -> String:
	var words := PackedStringArray()
	for bit in [4, 2, 1]:
		words.append("High" if n & bit else "Low")
	return "  ·  ".join(words)

func _knocks() -> void:
	showing = true
	pulse_log = ""
	hud.tell("Remember three knocks. Match the pitch, in order.", 3.0)
	await wait(1.25)
	for bit in [4, 2, 1]:
		var high := int(run.code) & int(bit)
		Sfx.at("knock", post.position, -2.0, 1.48 if high else 0.68, 9.0)
		light.material_override = camp.lit(Game.TEAL if high else Game.ORANGE)
		pulse = "HIGH" if high else "LOW"
		pulse_log += ("H " if high else "L ")
		Controls.buzz(28 if high else 95, 0.48)
		await wait(0.67)
		pulse = ""
		light.material_override = camp.lit(Game.INK)
		await wait(0.28)
	showing = false
	button.on = true
	light.material_override = camp.lit(Game.ORANGE)
	if player.global_position.distance_to(post.position) > 6.0:
		return
	var options := [int(run.code), int(run.code) ^ 1, int(run.code) ^ 4]
	options.shuffle()
	_menu = []
	for n: int in options:
		_menu.append([_code(n), _match_knocks.bind(n)])
	_menu.append(["Replay knocks", _replay_knocks])
	hud.choose(_menu.map(func(x): return x[0]))

func _replay_knocks() -> void:
	if button.on and player.position.distance_to(post.position) <= 6:
		_start_job()

func _match_knocks(n: int) -> void:
	if _job() != "knock" or not button.on:
		return
	if n == int(run.code):
		_recovered("Three knocks on the tape. Four on the inside of your visor.")
		for i in 4:
			await wait(0.44)
			Sfx.ui("knock", -7, 0.93)
	else:
		run.errors = int(run.errors) + 1
		Game.save()
		Sfx.ui("palm", -5.0)
		hud.tell("That was the answer it wanted. Try the recording again.", 4.0)

func _recovered(line: String) -> void:
	silence()
	Sfx.ui("power_up", -8)
	var clue: String = RECORDS.get(_job(), line)
	run.get_or_add("evidence", []).append(line+" "+clue)
	hud.tell(clue, 7.0)
	_next()

func _answer(reply: String) -> void:
	if finished or int(run.step) != 3 or (reply == "return" and not Patches.have("passenger")):
		return
	finished = true
	player.free = false
	hud.playing = false
	radio_box.on = false
	var replies: Array = book.get_or_add("replies", [])
	if not reply in replies:
		replies.append(reply)
	book.answer = reply
	book.evidence = run.get("evidence", [])
	book.observations = run.get("observations", [])
	book.first = run.route[0]
	book.best = minf(float(book.get("best", INF)), float(run.time))
	book.runs = int(book.get("runs", 0)) + 1
	book.erase("run")
	Game.save()
	Patches.give("morning")
	if int(run.errors) == 0:
		Patches.give("untouched")
	if replies.size() == 3:
		Patches.give("answers")
	silence()
	Sfx.ui("cutoff", -4)
	hud.list = []
	hud.point_t = 0
	hud.tell(REPLY[reply], 6.0)
	match reply:
		"invite":
			look.set_down("cans", visitor.position.x - 0.46, visitor.position.z + 0.46)
			Sfx.ui("spoons", -6)
			visitor.at_glass = true
			visitor.reach_out()
			await wait(6)
		"return":
			for lamp in camp.lamps:
				lamp.material_override = camp.lit(Game.LISTENING)
				Sfx.at("switch", lamp.global_position, -5, 0.8, 10)
				await wait(0.48)
			visitor.glow = 0.0
			Sfx.at("suit_move", visitor.position, -1, 0.65)
			await wait(2.64)
		"erase":
			for i in 8:
				Sfx.ui("heart", -12.0 + i, 1.15 - 0.06 * i)
				await wait(0.75)
	visitor.queue_free()
	look.set_day()
	look.fire.light_energy = 0.8
	look.set_morning(0.35)
	night = false
	_lamp.visible = false
	air_of("air_mars")
	await wait(1.6)
	hud.note_t = 0.0
	await roll_film(film("leave"))
	Game.carry_on("road", "ROLL CALL    /    %d S    /    BEST %d S" % [int(run.time), int(book.best)], "SEVEN PRESENT",
		"The town powers our recycler. Twelve days of air. Gary takes the wheel. Nibs packs eleven lunches.")

func _process(dt: float) -> void:
	if finished:
		return
	super(dt)
	if over or not hud.playing or not player.free or run.is_empty():
		return
	run.time = float(run.time) + dt
	if hoop:
		var diff := player.global_position - hoop.global_position
		var flat := Vector2(diff.x, diff.z).length()
		if hoop.visible and absf(diff.y) < 1.1 and flat < 2.7 * hoop.scale.x:
			hoop.hide()
			Sfx.ui("ping", -2.0)
			light.material_override = camp.lit(Game.TEAL)
			hud.tell("Land within nine metres of the light." if who == "reg" else "Land within five metres of the light.", 5)
		elif not hoop.visible and player.is_on_floor() and flat <= (9.0 if who == "reg" else 5.0):
			_recovered("Kepler's photo shows you in the air. Someone below, holding your shadow.")
	elif recording:
		_record(dt)
	_update_in -= dt
	if _update_in <= 0:
		_update_in = 0.15
		_guide()

func _record(dt: float) -> void:
	var close := player.global_position.distance_to(post.position) <= _radius()
	if radio_on and close:
		if not Radio.busy():
			Radio.say(VOICES[next_voice % VOICES.size()], player, {"tape": false, "copy": true})
			next_voice += 1
		charge += dt
		hud.ring = minf(charge / _seconds(), 1.0)
		if charge >= _seconds():
			_recovered("Tape full. All seven voices, recorded before we landed.")
	elif not close and Radio.busy():
		silence()

func caught(by: Node) -> void:
	if not recording or not player.free or Game.has_meta("safe"):
		return
	run.errors = int(run.errors) + 1
	Game.save()
	recording = false
	charge = 0
	await super(by)
	for h in hosts:
		h.queue_free()
	hosts.clear()
	player.global_position = post.position + Vector3(0, 0.5, 4)
	player.global_position.y = look.height(player.position.x, player.position.z) + 0.15
	player.reset_physics_interpolation()
	player.face(0.0)
	button.on = true
	light.material_override = camp.lit(Game.ORANGE)
	hud.tell("Try again. Circle the light or jump over them. Your other tapes are safe.", 6.0)

func _guide() -> void:
	var target := goal() as Node3D
	if target and _ping_t <= 0.0:
		hud.point_at = target
		hud.point_t = 1.5
	var index := int(run.step)
	var scraps: Array = Game.progress.get("scraps", [])
	if index == -1:
		hud.list = [["BUNKS", "%d / 7" % run.bunks.size(), run.bunks.size() == 7], ["TRACKS", "Check the beds" if run.bunks.size() < 7 else "Eighth stop", false]]
	elif index == 3:
		hud.list = [["TAPES", "3 / 3", true], ["RETURN", "Camp radio", false], ["CH 8", "%d / 5 scraps" % scraps.size(), scraps.size() == 5]]
		if player.position.distance_to(radio_box.global_position) < 15.0 and once("home_again"):
			Sfx.at("listen", visitor.position, -1, 0.7, 12)
			hud.tell("Seven of you came back. Eight of you are here.", 5)
	else:
		var detail := button.label
		if showing:
			detail = pulse if pulse != "" else "Listen..."
		elif hoop:
			detail = "Fly up" if hoop.visible else "Land by light"
		elif recording:
			detail = "Radio on!" if not radio_on else ("Move closer" if player.position.distance_to(post.position) > _radius() else "Keep moving")
		hud.list = [["TAPES", "%d / 3" % index, false], ["SITE", run.route[index], false], ["TASK", detail, false]]
		if recording:
			var metres := player.position.distance_to(post.position)
			hud.list.append(["RANGE", "%.1f / %d m" % [metres, int(_radius())], false, metres > _radius()])
			hud.list.append(["COPY", "%d%%" % int(100 * charge / _seconds()), false, true])
		if who == "zebra" and _job() == "knock" and pulse_log != "":
			hud.list.append(["NOTES", pulse_log, false])

func goal() -> Variant:
	if finished:
		return null
	if int(run.step) == -1:
		var best: Thing
		for t in bunks:
			if t.on and (best == null or t.position.distance_to(player.position) < best.position.distance_to(player.position)):
				best = t
		if best:
			return best
	if post:
		return hoop if hoop and hoop.visible else button
	return radio_box

func route_mark() -> Array:
	var target := goal() as Node3D
	return [target.global_position, "Tape %d" % (int(run.step) + 1) if post else "Roll call"] if target else []

func hint() -> void:
	var tip := "Follow the orange arrow. Hold JUMP to fly. The map is in your kit."
	if recording:
		tip = "Keep the radio on and circle the light. The tape pauses outside the marked range."
	elif int(run.step) == 3:
		tip = "Back to the radio. The third reply needs five signals from Chapters 1, 2, 3, 4 and 8."
	hud.tell(tip, 6)

func _talk_to(k: String) -> void:
	if not finished and not showing and not recording:
		super(k)

func _talkers_(dt: float) -> void:
	if not recording and not showing and not finished and hosts.is_empty() and hud.note_t <= 0.0:
		super(dt)

func _pass_time() -> void:
	hud.tell("Gary's watch stopped at the eighth footprint.", 4)

func _sit_up() -> void:
	_pass_time()

func _nights(_dt: float) -> void:
	# Only the two suits at the live recorder belong to this night.
	pass

func music_now() -> Array:
	if recording and not hosts.is_empty():
		return ["music_chase", -17.0]
	var at := int(run.get("step", -1))
	return ["music_morning", -14.0] if at < 1 or finished else ["music_dish", -17.0]

## For the developer menu.
func showpieces() -> Array:
	return [["Opening film", func(): roll_film(film("wake"))], ["Closing film", func(): roll_film(film("leave"))]]
