extends Node
## Sfx: small sounds. ui() is heard in the helmet, at() is heard in the world, loop() keeps going until it's stopped.

var _cache := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func get_stream(n: String) -> AudioStream:
	if not _cache.has(n):
		var p := "res://audio/%s.ogg" % n
		_cache[n] = load(p) if ResourceLoader.exists(p) else null
	return _cache[n]

func ui(n: String, db := 0.0, pitch := 1.0, bus := "Suit") -> AudioStreamPlayer:
	var s := get_stream(n)
	if s == null or Game.testing:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.bus = bus
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p

func at(n: String, where: Vector3, db := 0.0, pitch := 1.0, size := 5.0) -> AudioStreamPlayer3D:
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
	var s := get_stream(n)
	if s == null or Game.testing:
		return null
	if s is AudioStreamOggVorbis:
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
