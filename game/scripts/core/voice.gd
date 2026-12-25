extends Node
## Voice: every spoken line, wherever it's heard from. A line in the suit is private; anything on a channel should go
## through Radio, which calls this and tells whatever is listening.

signal started(line: Dictionary, id: String, at: Variant)
signal finished(id: String)
signal silenced                            # everybody, all at once

var lines: Dictionary
var _busy := {}                 # id -> players speaking it

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	lines = Game.read_json("res://data/lines.json")
	_buses()

## The buses: Radio is squeezed to a handset's range, Ship is a speaker in a metal room, Outside is thin air.
func _buses() -> void:
	for n in ["Music", "World", "Radio", "Ship", "Suit", "Room", "TV"]:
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
	await get_tree().create_timer(secs, false).timeout
	if pl and is_instance_valid(pl):
		_busy.erase(pl)
		pl.queue_free()
	finished.emit(id)

## Whatever's being said from this one thing stops.
func hush(from: Node) -> void:
	for p in _busy.keys():
		if _busy[p] is Node and _busy[p] == from:
			if is_instance_valid(p):
				p.queue_free()
			_busy.erase(p)

func stop_all() -> void:
	for p in _busy:
		if is_instance_valid(p):
			p.queue_free()
	_busy.clear()
	silenced.emit()
