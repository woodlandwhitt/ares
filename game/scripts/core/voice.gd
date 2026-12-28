extends Node
## Voice: every spoken line, wherever it's heard from. A line in the suit is private; anything on a channel should go
## through Radio, which calls this and tells whatever is listening.

signal started(line: Dictionary, id: String, at: Variant)
signal finished(id: String)
signal silenced                            # everybody, all at once

var lines: Dictionary
signal skipped(id: String)

var _busy := {}                 # the player -> who or what it's coming from
var again := {}                 # lines you'd heard before, the last time round
var _cut := {}
var _saying := {}                # line -> the player it's coming out of
signal shushed(id: String)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	lines = Game.read_json("res://data/lines.json")
	_buses()

## The buses: Radio is squeezed to a handset's range, Ship is a speaker in a metal room, Outside is thin air.
func _buses() -> void:
	for n in ["Music", "World", "Radio", "Ship", "Suit", "Room", "TV", "Air"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Master")
	var r := AudioServer.get_bus_index("Radio")
	_fx(r, AudioEffectHighPassFilter.new(), {"cutoff_hz": 380.0, "db": 1})
	_fx(r, AudioEffectLowPassFilter.new(), {"cutoff_hz": 3300.0, "db": 1})
	_fx(r, AudioEffectDistortion.new(), {"mode": AudioEffectDistortion.MODE_ATAN, "drive": 0.12, "post_gain": 1.0})
	var s := AudioServer.get_bus_index("Ship")
	_fx(s, AudioEffectHighPassFilter.new(), {"cutoff_hz": 420.0})
	_fx(s, AudioEffectLowPassFilter.new(), {"cutoff_hz": 4200.0})
	_fx(s, AudioEffectReverb.new(), {"room_size": 0.72, "damping": 0.35, "wet": 0.32, "dry": 0.8, "hipass": 0.2})
	var o := AudioServer.get_bus_index("Room")
	_fx(o, AudioEffectLowPassFilter.new(), {"cutoff_hz": 20000.0})
	_fx(o, AudioEffectReverb.new(), {"room_size": 0.28, "damping": 0.7, "wet": 0.10, "dry": 0.95, "hipass": 0.3})
	var t := AudioServer.get_bus_index("TV")
	_fx(t, AudioEffectHighPassFilter.new(), {"cutoff_hz": 300.0})
	_fx(t, AudioEffectLowPassFilter.new(), {"cutoff_hz": 4300.0})
	_fx(AudioServer.get_bus_index("World"), AudioEffectLowPassFilter.new(), {"cutoff_hz": 20000.0})

## The music steps back while anyone's talking, and comes forward again when they've done. So does the wind, a little.
var _under := 0.0

func _process(dt: float) -> void:
	var on := 1.0 if not _busy.is_empty() else 0.0
	_under = move_toward(_under, on, dt * (3.6 if on > _under else 0.7))
	var k := _under * _under * (3.0 - 2.0 * _under)
	var v := float(Game.settings.music)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), (linear_to_db(v / 0.8) if v > 0.001 else -80.0) - 2.0 - (11.0 if Game.settings.dialogue_focus else 7.0) * k)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("World"), -3.0 * k if Game.settings.dialogue_focus else 0.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Air"), -3.5 * k)

func _fx(bus: int, e: AudioEffect, props: Dictionary) -> void:
	for k in props:
		e.set(k, props[k])
	AudioServer.add_bus_effect(bus, e)

## Outside on Mars the air barely carries sound: everything in the world is muffled except what comes through the suit.
func thin_air(on: bool) -> void:
	var e := AudioServer.get_bus_effect(AudioServer.get_bus_index("World"), 0) as AudioEffectLowPassFilter
	create_tween().tween_property(e, "cutoff_hz", 900.0 if on else 20000.0, 1.2)

## Eyes shut, head down: the room goes a long way off. 0 is awake, 1 is asleep.
func doze(v: float) -> void:
	var e := AudioServer.get_bus_effect(AudioServer.get_bus_index("Room"), 0) as AudioEffectLowPassFilter
	e.cutoff_hz = lerpf(20000.0, 420.0, pow(clampf(v, 0.0, 1.0), 0.35))

func stream(id: String) -> AudioStream:
	var p := "res://voice/%s.ogg" % id
	return load(p) if ResourceLoader.exists(p) else null

func length(id: String) -> float:
	var s := stream(id)
	return s.get_length() if s else 0.7 + String(lines[id].text).length() * 0.058

## Say a line. `at` is null for inside the helmet, or a Node3D or Vector3 for a place in the world.
func speak(id: String, at: Variant = null, bus := "", quiet := 0.0) -> void:
	var l: Dictionary = lines[id]
	if bus == "":
		bus = {"suit": "Suit", "crew": "Radio", "open": "Radio", "pa": "Ship", "tape": "Ship", "room": "Room", "tv": "TV"}[l.ch]
	var secs := length(id)
	var said: Array = Game.progress.get_or_add("said", [])
	again[id] = id in said and not Game.testing
	if not id in said:
		said.append(id)
	started.emit(l, id, at)
	var s := stream(id)
	var pl: Node = null
	if s and not Game.testing:
		if at == null:
			var p := AudioStreamPlayer.new()
			p.stream = s
			p.bus = bus
			p.volume_db = quiet
			add_child(p)
			pl = p
			p.play()
		else:
			var p := AudioStreamPlayer3D.new()
			p.stream = s
			p.bus = bus
			p.unit_size = 9.0
			p.max_db = 3.0
			p.volume_db = quiet + 3.0
			p.attenuation_filter_cutoff_hz = 6000.0
			add_child(p)
			p.global_position = at.global_position if at is Node3D else at
			pl = p
			p.play()
		_busy[pl] = at
		_saying[id] = pl
	if again[id]:                                   # you've sat through this one already, so it can be waved on
		_cut.erase(id)
		var t := 0.0
		while t < secs and not _cut.has(id):
			await get_tree().process_frame
			if not get_tree().paused:
				t += get_process_delta_time()
		_cut.erase(id)
	else:
		await get_tree().create_timer(secs, false).timeout
	if pl and is_instance_valid(pl):
		_busy.erase(pl)
		pl.queue_free()
	if _saying.get(id) == pl:
		_saying.erase(id)
	finished.emit(id)

func skip(id: String) -> void:
	if again.get(id, false):
		_cut[id] = true
		skipped.emit(id)

## Somebody stops in the middle of a word.
func shush(id: String) -> void:
	var p: Variant = _saying.get(id)
	_saying.erase(id)
	if p != null and is_instance_valid(p):
		_busy.erase(p)
		p.queue_free()
	shushed.emit(id)

## Whatever's being said from this one thing stops.
func hush(from: Node) -> void:
	for p in _busy.keys():
		if _busy[p] is Node and _busy[p] == from:
			for k in _saying.keys():
				if is_same(_saying[k], p):
					_saying.erase(k)
					shushed.emit(k)
			if is_instance_valid(p):
				p.queue_free()
			_busy.erase(p)

func stop_all() -> void:
	for p in _busy:
		if is_instance_valid(p):
			p.queue_free()
	_busy.clear()
	_saying.clear()
	silenced.emit()
