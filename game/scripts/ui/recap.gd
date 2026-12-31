class_name Recap
extends CanvasLayer
## Previously, on ARES: about twenty seconds of it, and all of it yours. Nothing here is new. Every line is one that was
## said while you were playing, and which ones they are depends on what you did.

signal over

## [the chapter it's from, the picture, what's said, when it's shown, how much it matters]. In the order they happened.
static func beats(d: Dictionary) -> Array:
	var gone := func(k: String) -> bool: return bool(d.get(k, false))
	return [
		["backyard", "yard", ["kid19"], 3],
		["opening", "press", ["o04"], 1],
		["launch", "capsule", ["e18", "e19"], 2],
		["mars", "camp", ["m16"], 4],
		["mars", "prints", ["m49"], 3],
		["wreck", "door", ["u88"] if gone.call("told_door") else ["u84", "u90"], 5 if d.has("told_door") else 2],
		["arrival", "letter", ["g59", "g60", "g61"] if gone.call("told_odds") else ["g62", "g63"], 5 if d.has("told_odds") else 0],
		["climb", "star" if gone.call("lost_kepler") else "lantern", ["j57"] if gone.call("lost_kepler") else ["j81"], 20 if gone.call("lost_kepler") else 6],
		["hush", "list" if gone.call("lost_nibs") else "den", ["n99"] if gone.call("lost_nibs") else ["n80"], 20 if gone.call("lost_nibs") else 6],
		["bones", "tube" if gone.call("lost_reg") else "hall", ["q48"] if gone.call("lost_reg") else ["q78"], 20 if gone.call("lost_reg") else 5],
		["bones", "across", ["q70"], 4],
		["actual", "ship", ["a61"], 8],
		["morning", "eight", ["wk02"], 4],
		["road", "road", ["wk22", "wk23", "wk24"], 5],
		["street", "street", ["wk27", "wk28"], 5],
		["bird", "bird", ["wk38"], 7],
		["dream", "beds", ["wk48", "wk49", "wk50"], 7],
		["dish", "dish", ["far10"], 5],
		["lodger", "hotel", ["inn27", "inn28"], 6],
		["wake", "glass", ["bell40", "bell41"], 8],
		["sender", "saucer", ["arc65", "arc66"], 7],
		["coast", "ocean", ["arc75", "arc76"], 5],
		["double", "twin", ["arc88"], 7],
		["homeward", "home", ["arc105"], 9],
	]

## How far somebody's got, with the later chapters on the end. Those keep a logbook each.
static func reached(p: Dictionary) -> int:
	var far := Game.ORDER.find(String(p.get("chapter", "backyard")))
	if (p.get("ends", []) as Array).is_empty():
		return far
	far = Game.ORDER.size()
	for i in Game.WALK.size():
		if (p.get(Game.log_key(Game.WALK[i]), {}) as Dictionary).has("answer"):
			far = Game.ORDER.size() + i + 1
	return far

const LEAST := 13.0
const MOST := 21.0

## What to show somebody who's got this far. The latest first, whoever's missing always, and then back into order.
static func pick(p: Dictionary) -> Array:
	var far := reached(p)
	var way: Array = Game.ORDER + Game.WALK
	var said: Array = p.get("said", [])
	var all := []
	var n := 0
	for b: Array in beats(p.get("done", {})):
		n += 1
		var c := way.find(b[0])
		if c >= far or (said.size() > 40 and not (b[2] as Array).all(func(k): return k in said)):
			continue
		var secs := 0.7
		for k: String in b[2]:
			secs += Voice.length(k) + 0.25
		all.append({"chapter": b[0], "still": b[1], "lines": b[2], "secs": secs, "rank": float(b[3]) + 1.1 * c - 0.6 * (far - c), "n": n})
	all.sort_custom(func(a, b): return a.rank > b.rank)
	var out := []
	var t := 0.0
	for b: Dictionary in all:
		if t + float(b.secs) <= MOST or t < LEAST:
			out.append(b)
			t += b.secs
	out.sort_custom(func(a, b): return a.n < b.n)
	return out

## What it's called, wherever they're about to be.
static func coming(p: Dictionary) -> String:
	if (p.get("ends", []) as Array).is_empty():
		return String(CALLED.get(String(p.chapter), "ARES"))
	var i := reached(p) - Game.ORDER.size()
	return String(Passage.Chapters.BOOK[Game.WALK[mini(i, Game.WALK.size() - 1)]][1])

static func any(p: Dictionary) -> bool:
	return not pick(p).is_empty()

var face: Control
var shots: Array = []
var now := {}
var _pic: Texture2D
var _was: Texture2D
var _k := 0.0                          # how far into this picture
var _t := 0.0
var _i := -1
var _card := 1.0
const Subtitle := preload("res://scripts/ui/subtitle.gd")
var _sub := {}
var _music: Node
var _ending := false

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	face = Control.new()
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_STOP
	face.gui_input.connect(_touch)
	face.draw.connect(_paint)
	add_child(face)
	Voice.started.connect(_said)
	_play()

func _said(l: Dictionary, _id: String, _at: Variant) -> void:
	_sub = {"start":_t, "length":maxf(0.1,Voice.length(_id)), "name": l.name, "text": l.text, "color": Game.WHO.get(l.who, Game.CREAM)}

func _touch(e: InputEvent) -> void:
	if ((e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed) and _t > 0.5:
		face.accept_event()
		finish()

func _process(dt: float) -> void:
	_t += dt
	_k += dt
	if _t > 0.5 and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("use")):
		finish()
	face.queue_redraw()

func finish() -> void:
	if _ending:
		return
	_ending = true
	Voice.stop_all()
	if _music and is_instance_valid(_music):
		create_tween().tween_property(_music, "volume_db", -60.0, 0.7)
	over.emit()

func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout

func _play() -> void:
	shots = pick(Game.progress)
	_music = Sfx.loop("music_true", self, -9.0, "Music")
	Sfx.ui("title_hit", -5.0, 1.0, "Music")
	await _wait(2.2)
	for i in shots.size():
		if _ending or not is_inside_tree():
			return
		_i = i
		now = shots[i]
		_was = _pic
		_pic = load("res://stills/%s.jpg" % now.still)
		_k = 0.0
		_card = 0.0
		await _wait(0.45)
		for id: String in now.lines:
			if _ending:
				return
			await Voice.speak(id)
			await _wait(0.2)
		_sub = {}
		await _wait(0.25)
	if _ending:
		return
	_was = _pic
	_pic = null
	_k = 0.0
	_i = -1
	_card = 2.0
	Sfx.ui("title_hit", -5.0, 1.0, "Music")
	await _wait(1.9)
	finish()

func _picture(t: Texture2D, k: float, a: float, way: float) -> void:
	var s := face.size
	var z := 1.03 + 0.05 * k
	var q := t.get_size()
	var f := maxf(s.x / q.x, s.y / q.y) * z
	var w := q * f
	face.draw_texture_rect(t, Rect2((s - w) * 0.5 + Vector2(way * (k - 0.5) * s.x * 0.022, 0), w), false, Color(1, 1, 1, a))

func _paint() -> void:
	var s := face.size
	var safe := Fit.safe(face)
	face.draw_rect(Rect2(Vector2.ZERO, s), Color.BLACK)
	var on := smoothstep(0.0, 0.35, _k)
	if _was and on < 1.0:
		_picture(_was, 1.0, 1.0 - on, 1.0 if _i % 2 else -1.0)
	if _pic:
		_picture(_pic, clampf(_k / maxf(2.0, float(now.get("secs", 4.0))), 0.0, 1.2), on, -1.0 if _i % 2 else 1.0)
	var h := maxf(s.y * 0.07, (s.y - s.x / 2.39) * 0.5)
	face.draw_rect(Rect2(0, 0, s.x, h), Color.BLACK)
	face.draw_rect(Rect2(0, s.y - h, s.x, h + 1), Color.BLACK)
	var mono := Game.font("mono")
	var title := Game.font("title")
	if _card > 0.5:
		var a := smoothstep(0.0, 0.25, _k if _card > 1.5 else _t)
		var top := "PREVIOUSLY, ON" if _card < 1.5 else "AND NOW"
		var big := "ARES" if _card < 1.5 else coming(Game.progress)
		var fs := Fit.size(title, big, int(s.y * (0.26 if _card < 1.5 else 0.15)), s.x * 0.84)
		face.draw_string(mono, Vector2(s.x * 0.5 - Fit.wide(mono, top, 22) * 0.5, s.y * 0.40), top, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Game.ORANGE, a))
		face.draw_string(title, Vector2(s.x * 0.5 - Fit.wide(title, big, fs) * 0.5, s.y * 0.42 + fs * 0.92), big, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Game.CREAM, a))
		Fit.mark(big, Rect2(s.x * 0.5 - Fit.wide(title, big, fs) * 0.5, s.y * 0.42, Fit.wide(title, big, fs), fs), safe)
	if not _sub.is_empty() and Game.settings.subtitles:
		Subtitle.paint(face,safe,_sub,Subtitle.wrap(_sub,safe,safe.size.x),Subtitle.baseline(safe),(_t-_sub.start)/_sub.length)
	if _t > 0.8:
		var sk := "TAP TO SKIP" if Controls.on_phone() else "SPACE TO SKIP"
		face.draw_string(mono, Vector2(safe.end.x - Fit.wide(mono, sk, 14) - 14.0, maxf(24.0, h * 0.62)), sk, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Game.CREAM, 0.6))

const CALLED := {"opening": "Next Question", "launch": "Go for What Now", "mars": "That's a Win", "wreck": "Somebody Else's Ship", "arrival": "Open on Arrival", "climb": "Has Anyone Looked Left", "hush": "The Good Kind of Quiet",
	"bones": "Interesting Bones", "actual": "Ares Actual", "aboard": "Ares Actual"}
