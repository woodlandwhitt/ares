extends Node
## Sfx: small sounds. ui() is heard in the helmet, at() is heard in the world, loop() keeps going until it's stopped.

signal heard(what: String, where: Variant)      # something worth writing down, for anyone who'd rather read it

var _cache := {}
var wordless := false                          # just things bumping about: it doesn't mean anything

## What a sound would be if you had to write it down. Only the ones that tell you something.
const WORDS := {"bird_call": "two chirps, then a rising whistle", "bird_copy": "a falling whistle", "host_step": "heavy footsteps", "listen": "something starts listening", "knock": "knock", "creak": "metal creaks", "door": "a door moves", "hatch": "a hatch moves", "shutter": "a shutter moves",
	"slam": "something slams shut", "breaker": "a breaker trips", "power_down": "the power goes down", "power_up": "the power comes up", "shred": "something being shredded", "fan_jam": "the fan jams",
	"choke": "a vent chokes", "burst": "a vent bursts", "palm": "a hand on the glass", "grille": "a grille drops", "printer": "a printer", "air_in": "air rushing in", "air_out": "air rushing out",
	"rumble": "a deep rumble", "roar_far": "a roar, from a long way off", "rattle": "windows rattling", "dog": "a dog barking", "mew": "a very small roar", "crash": "a crash", "ignition": "engines", "static": "static", "caught": "they've got you", "murmur": "a crowd, murmuring", "sandwalk": "sand shifting", "storm": "the storm",
	"spoons": "spoons, clinking", "pack": "", "hello_back": "something says hello back", "kettle": "a kettle, singing", "clock_ring": "an alarm clock", "drip": "a drip", "tummy": "a stomach", "humming": "somebody humming", "chute_pop": "a parachute, popping up", "crowd": "a crowd, a long way off", "dust_fall": "dust falling", "vital": "a heart monitor", "chute": "a parachute opens", "heart": "your heart, loud", "cutoff": "the line goes dead", "strain": "metal straining"}

func _tell(n: String, where: Variant, db: float) -> void:
	if wordless or db < -24.0 or not (Game.settings.captions or float(Game.settings.volume) < 0.01):
		return
	var k := n
	if not WORDS.has(k) and k.length() > 2 and k[-2] == "_":
		k = k.left(-2)
	if String(WORDS.get(k, "")) != "":
		heard.emit(WORDS[k], where)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func get_stream(n: String) -> AudioStream:
	if not _cache.has(n):
		var p := "res://audio/%s.ogg" % n
		_cache[n] = load(p) if ResourceLoader.exists(p) else null
	return _cache[n]

func ui(n: String, db := 0.0, pitch := 1.0, bus := "Suit", parent: Node = null) -> AudioStreamPlayer:
	_tell(n, null, db)
	var s := get_stream(n)
	if s == null or Game.testing:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.bus = bus
	var source: Node = parent if parent else self
	source.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p

func at(n: String, where: Vector3, db := 0.0, pitch := 1.0, size := 5.0) -> AudioStreamPlayer3D:
	_tell(n, where, db)
	var s := get_stream(n)
	if s == null or Game.testing:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = size
	p.bus = "World"
	add_child(p)
	p.global_position = where
	p.play()
	p.finished.connect(p.queue_free)
	return p

func loop(n: String, parent: Node, db := 0.0, bus := "World", size := 5.0) -> Node:
	_tell(n, (parent as Node3D).global_position if parent is Node3D and parent.is_inside_tree() and not parent.is_in_group("level") else null, db)
	var s := get_stream(n)
	if s == null or Game.testing:
		return null
	if s is AudioStreamOggVorbis:
		# Keep the cached one-shot unchanged when the same sample is looped.
		if not s.loop:
			s = s.duplicate()
			(s as AudioStreamOggVorbis).loop = true
	var p: Node
	if parent is Node3D and not parent.is_in_group("level") and parent != get_tree().current_scene:      # a whole place isn't anywhere in particular
		var q := AudioStreamPlayer3D.new()
		q.unit_size = size
		p = q
	else:
		p = AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.bus = bus
	parent.add_child(p)
	p.play()
	return p
