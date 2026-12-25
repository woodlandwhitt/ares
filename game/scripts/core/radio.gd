extends Node
## Radio: who is transmitting, from where, right now. This is what the Hosts hear, and it's the whole game:
## while anything is on the air they walk toward the nearest voice, and when the air is empty they don't move at all.

signal began(t: Tx)
signal ended(t: Tx)

class Tx:
	var id := ""
	var who := ""
	var at: Variant                # Node3D or Vector3
	var left := 0.0
	var cut := false               # somebody stopped it
	var loud := false              # a shout: every Host turns to it, however far
	func where() -> Vector3:
		if at is Vector3:
			return at
		return at.global_position if is_instance_valid(at) else Vector3.INF

var live: Array[Tx] = []
var tape := "p01"                 # the last thing anyone transmitted: what a tape player would have caught
var log_: Array[String] = []

func _ready() -> void:
	(func(): Voice.skipped.connect(_cut_short)).call_deferred()

func _cut_short(id: String) -> void:
	for t in live:
		if t.id == id:
			t.left = 0.0

func _physics_process(dt: float) -> void:
	for t in live.duplicate():
		t.left -= dt
		if t.left <= 0.0:
			live.erase(t)
			ended.emit(t)

## Put a line on the air from a place. Returns when it's finished.
func say(id: String, at: Variant, opts := {}) -> void:
	var l: Dictionary = Voice.lines[id]
	var t := Tx.new()
	t.id = id
	t.who = l.who
	t.at = at
	t.left = Voice.length(id)
	t.loud = opts.get("loud", false)
	live.append(t)
	log_.append(id)
	Game.heard(id)
	if opts.get("tape", true):
		tape = id
	if opts.get("mine", false):
		Game.last_said = id
	began.emit(t)
	var world: bool = l.ch in ["pa", "tape", "room"] or opts.get("world", false)
	if opts.get("mine", false) and l.ch == "room":
		world = false                              # your own voice isn't over there
	if not world and not l.ch in ["room", "tv"]:
		Sfx.ui("click_on", -14.0)
	await Voice.speak(id, at if world else null, opts.get("bus", ""))
	if l.click and not opts.get("copy", false) and not t.cut:
		Sfx.ui("click", -7.0)

func busy() -> bool:
	return not live.is_empty()

## The voice a Host standing here would walk to: a shout first, otherwise whichever is nearest.
func nearest(from: Vector3, reach := 60.0) -> Tx:
	var best: Tx = null
	var bd := reach
	for t in live:
		var p := t.where()
		if p == Vector3.INF:
			continue
		var d := from.distance_to(p)
		if t.loud:
			return t
		if d < bd:
			bd = d
			best = t
	return best

func cut(who := "") -> void:
	for t in live.duplicate():
		if who == "" or t.who == who:
			t.cut = true
			live.erase(t)
			ended.emit(t)

func clear() -> void:
	live.clear()
