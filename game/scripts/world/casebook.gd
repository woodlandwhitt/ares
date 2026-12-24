class_name Casebook
extends Binder
## Chapter 4: the binder, once Zebra has started writing in it. The recycler's page, the letter from the box, and two pages
## where you put things side by side: which of these can't both be true, and where has it heard that?

signal paired(a: String, b: String)
signal sourced(i: int)

const DAY := 0
const AIR := 1
const LETTER := 2
const SIGNED := 3
const SHEETS := 4
const BOARD := 5
const HEARD := 6
const BLUE := Color("2b4a8a")
const CARDS := {
	"first": ["PAGE 1 OF THIS BINDER", "You will be the first crew ever sent to Mars."],
	"photo": ["THE PHOTOGRAPH", "Six people, in front of a ship called Providence."],
	"tape": ["THE TAPE, DAY 52", "\"We're all in here. All six.\" The bunk room."],
	"log": ["LAST NIGHT'S CALLS", "38 calls, all from the radio room. It never says a name."],
	"weld": ["THE LAST DOOR", "The radio room was welded shut from the hall. Nobody was in it."],
	"call": ["THE DISTRESS CALL", "Sent by hand, from the radio room. Day 63."],
	"hearts": ["VITAL SIGNS", "All six hearts stopped. Day 52, 04:10."],
	"letter": ["THE LETTER", "\"Somebody is still alive.\""]}

var valves: Array = [35, 60, 15]
var closed := 0                           # how many valves are right
var calls := 38
var cards: Array = []                     # which are on the table
var chosen := ""
var solved: Array = []                    # pairs already crossed out
var nudge := ""                           # a card that's worth another look
var asking := ""                          # the question at the top of the board
var sources: Array = []                   # [when, what]
var right := -1                           # the source that turned out to be it
var stamp := 0.0:                         # how far the ink has gone on the signed page
	set(v):
		stamp = v
		reprint()

func _ready() -> void:
	super()
	last = AIR
	tabs = [["DAY 2", DAY, Color("4f6b4a")], ["AIR", AIR, Color("2f7f7a")]]

## The box is open: its papers go in the binder.
func file_letter() -> void:
	last = SHEETS
	tabs = [["DAY 2", DAY, Color("4f6b4a")], ["AIR", AIR, Color("2f7f7a")], ["THE LETTER", LETTER, Color("28324a")], ["PAGE 40", SIGNED, Color("a8301c")], ["DATES", SHEETS, Color("7a5233")]]

func lay_out(which: Array, question: String) -> void:
	cards = which
	asking = question
	chosen = ""
	nudge = ""
	last = BOARD
	if tabs.size() < 6:
		tabs.append(["LOOK AGAIN", BOARD, Color("28324a")])
	open_at(BOARD)

func trace(list: Array) -> void:
	sources = list
	right = -1
	last = HEARD
	open_at(HEARD)

## The working pages keep their corners flat: there are cards there.
func _flat() -> bool:
	return spread >= BOARD

func _cell(i: int) -> Rect2:
	return Rect2(34 + (i % 4) * 296 + (12 if i % 4 > 1 else 0), 176 + (i / 4) * 318, 272, 292)

func _row(i: int) -> Rect2:
	return Rect2(672, 176 + i * 150, 524, 132)

func _poke(q: Vector2) -> bool:
	if spread == BOARD:
		for i in cards.size():
			if _cell(i).has_point(q):
				pick(cards[i])
				return true
	elif spread == HEARD and right < 0:
		for i in sources.size():
			if _row(i).has_point(q):
				Sfx.ui("tick", -8.0)
				sourced.emit(i)
				return true
	return false

func pick(k: String) -> void:
	Controls.buzz(12, 0.35)
	Sfx.ui("page_1", -14.0, 1.4)
	if chosen == k:
		chosen = ""
	elif chosen == "":
		chosen = k
	else:
		var a := chosen
		chosen = ""
		paired.emit(a, k)
	reprint()

func _content(l: float, r: float, b: Font, mono: Font) -> void:
	var text := Game.font("text")
	match spread:
		DAY:
			_head(l, 30, "DAY TWO")
			_para(l, 190, 520, "Crew: 7 of 7.\nShip: 0 of 1.\nAir: see page 26.\nCargo: 6 crates on the list.", 34)
			_para(l, 470, 520, "I'm writing down everything it says.\nSomebody should.  -Z", 34, BLUE)
			_head(r, 31, "CALLS SINCE SUNSET")
			for i in calls:
				@warning_ignore("integer_division")
				var x := r + 8 + (i / 5) * 62 + 0.0
				var y := 190.0
				if i >= 40:
					y = 330.0
				if i % 5 < 4:
					face.draw_line(Vector2(x + (i % 5) * 10, y), Vector2(x + (i % 5) * 10 - 3, y + 76), BLUE, 4.0, true)
				else:
					face.draw_line(Vector2(x - 8, y + 62), Vector2(x + 40, y + 12), BLUE, 4.0, true)
			_para(r, 350, 520, "One every nineteen minutes.\n\"Is anyone there? Please.\"\n\"Please. We can hear you.\"\n\"Don't go.\"\nThat's all of it. Then it starts again.", 34, BLUE)
		AIR:
			_head(l, 26, "AIR RECYCLER")
			_para(l, 180, 520, "Set each valve to its number, in this order.", 32)
			var names := ["RED", "WHITE", "YELLOW"]
			var paint := [RED, Color("8d8778"), Color("c08a1e")]
			for i in 3:
				var y := 268.0 + i * 128.0
				var gone: bool = i < closed
				face.draw_rect(Rect2(l, y, 520, 112), Color(paint[i], 0.10 if gone else 0.18))
				face.draw_rect(Rect2(l, y, 14, 112), paint[i])
				_t(b, l + 36, y + 70, "%d. %s" % [i + 1, names[i]], 46, Color(INK, 0.4 if gone else 1.0))
				_t(b, l + 300, y + 82, str(valves[i]), 82, Color(paint[i].darkened(0.25), 0.4 if gone else 1.0), 200, HORIZONTAL_ALIGNMENT_RIGHT)
				if gone:
					face.draw_line(Vector2(l + 30, y + 56), Vector2(l + 505, y + 56), BLUE, 5.0, true)
			_para(l, 700, 520, "Too high? It vents. Start that valve again.", 30, Color(INK, 0.75))
			_head(r, 27, "AIR RECYCLER, CONTINUED")
			_para(r, 190, 520, "Hold a valve and the needle climbs. Let go and it stays where it is.\n \nLet go close. Three either way will do.", 34)
			_para(r, 500, 520, "It will not do. Get it exact.  -Z", 34, BLUE)
		LETTER:
			face.draw_rect(Rect2(20, 20, W - 40, H - 40), Color("f6f2e6"))
			_t(b, l, 100, "THE FIRST FRONTIER INITIATIVE", 34, Color("28324a"))
			face.draw_rect(Rect2(l, 116, 520, 3), Color("28324a"))
			_para(l, 176, 530, "To the crew of Ares Actual.\n \nIf you are reading this, you have landed safely.\n \nThis is not a goodwill mission. We are sorry we could not tell you.\n \nA ship called Providence came here before you. There were six people on it.", 34, INK, text)
			_para(r, 176, 530, "They died violently.\nWe do not know how.\nWe do not know why.\n \nThen we received a distress call.\nSomebody is still alive.\nYou are the rescue.\n \nWe put your chance of success at 0.8 percent.\n \nThank you for volunteering.", 34, INK, text)
		SIGNED:
			_t(b, l, 112, "TERMS OF VOLUNTEERING", 44)
			face.draw_rect(Rect2(l, 130, 520, 5), Color("c4541f"))
			_t(text, l, 180, "Page 40. Signed copy.", 28, Color(INK, 0.7))
			_para(l, 262, 520, "40. In the event of mission failure, all personnel are considered to have", 46)
			var past := Game.font("text").get_string_size("to have ", HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
			face.draw_rect(Rect2(l + past, 398, 520 - past, 50), Color("14110f"))
			face.draw_rect(Rect2(l, 457, 300, 50), Color("14110f"))
			face.draw_set_transform(Vector2(l + 90, 700), -0.12)
			face.draw_rect(Rect2(-20, -62, 430, 92), Color(RED, 0.75 * stamp), false, 6.0)
			_t(b, 0, 6, "NOT FOR CREW", 60, Color(RED, 0.75 * stamp))
			face.draw_set_transform(Vector2.ZERO)
			_t(b, r, 112, "SIGNED", 44)
			face.draw_rect(Rect2(r, 130, 520, 5), Color("c4541f"))
			var y := 200.0
			for k: String in ["ares", "zebra", "nibs", "kepler", "reg", "buttons", "gary"]:
				_t(b, r, y + 26, String(Game.crew[k].name), 30, Color(INK, 0.75))
				face.draw_line(Vector2(r + 170, y + 32), Vector2(r + 510, y + 32), Color(INK, 0.35), 2.0)
				_scrawl(k, Vector2(r + 190, y + 18))
				y += 82
		SHEETS:
			_head(l, 1, "VITAL SIGNS: PROVIDENCE")
			var mono_n := ["PRUITT", "OKAFOR", "MARSH", "LINDQVIST", "HALE", "DELACROIX"]
			for i in 6:
				var y := 200.0 + i * 78.0
				_t(mono, l, y + 8, mono_n[i], 20, Color(INK, 0.75))
				var pts := PackedVector2Array()
				for j in 90:
					var x := j / 89.0
					var q := fmod(x * 13.0 + i * 0.37, 1.0)
					var h := 0.0
					if x < 0.74:
						h = (exp(-pow((q - 0.4) * 14.0, 2.0)) * 30.0 - exp(-pow((q - 0.55) * 12.0, 2.0)) * 12.0) * (1.0 + smoothstep(0.35, 0.74, x) * 0.5)
					pts.append(Vector2(l + 140 + x * 380, y - h))
				face.draw_polyline(pts, RED, 3.0, true)
			face.draw_dashed_line(Vector2(l + 140 + 0.74 * 380, 160), Vector2(l + 140 + 0.74 * 380, 640), Color(INK, 0.6), 2.0, 9.0)
			_t(b, l, 690, "DAY 52, 04:10", 48, INK, 520, HORIZONTAL_ALIGNMENT_RIGHT)
			_t(text, l, 734, "Six of six.", 32, INK, 520, HORIZONTAL_ALIGNMENT_RIGHT)
			_head(r, 2, "DISTRESS CALL")
			_para(r, 190, 520, "Sent from: Providence, radio room\nSent by: hand", 32)
			_para(r, 320, 520, "\"Is anyone there? Please.\"\n\"Please. We can hear you.\"\n\"Don't go.\"", 40)
			_t(b, r, 690, "DAY 63, 04:10", 48, INK, 520, HORIZONTAL_ALIGNMENT_RIGHT)
			_t(text, r, 734, "Voice not identified.", 32, INK, 520, HORIZONTAL_ALIGNMENT_RIGHT)
		BOARD:
			_t(b, 34, 84, asking, 44)
			_t(text, 34, 132, "Touch two that can't both be true.", 32, Color(INK, 0.75))
			for i in cards.size():
				_card(cards[i], _cell(i), b, text)
			for s: Array in solved:
				var i := cards.find(s[0])
				var j := cards.find(s[1])
				if i < 0 or j < 0:
					continue
				var p := _cell(i).get_center() + Vector2(0, 112)
				var q := _cell(j).get_center() + Vector2(0, 112)
				var c := (p + q) * 0.5 + Vector2(0, 34)
				var pts := PackedVector2Array()
				for n in 17:
					var v := n / 16.0
					pts.append(p.lerp(c, v).lerp(c.lerp(q, v), v))
				face.draw_polyline(pts, Color("b3261a"), 5.0, true)
				face.draw_circle(p, 10, Color("b3261a"))
				face.draw_circle(q, 10, Color("b3261a"))
		HEARD:
			_t(b, l, 112, "IT SAID:", 44)
			face.draw_rect(Rect2(l, 130, 520, 5), Color("c4541f"))
			_para(l, 230, 520, asking, 54, BLUE)
			_para(l, 560, 520, "Listen to the voice.\nWhere has it heard that?", 36)
			_t(b, r, 112, "WHERE FROM?", 44)
			face.draw_rect(Rect2(r, 130, 520, 5), Color("c4541f"))
			for i in sources.size():
				var q := _row(i)
				face.draw_rect(Rect2(q.position + Vector2(4, 5), q.size), Color(0, 0, 0, 0.12))
				face.draw_rect(q, Color("fbf7ea") if right != i else Color("d9e6cf"))
				face.draw_rect(q, Color(INK, 0.35), false, 2.0)
				_t(b, q.position.x + 20, q.position.y + 48, sources[i][0], 32, Color("28324a"))
				_t(text, q.position.x + 20, q.position.y + 96, sources[i][1], 30, INK)

func _scrawl(k: String, at: Vector2) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = hash(k)
	var pts := PackedVector2Array()
	for i in 40:
		pts.append(at + Vector2(i * (3.0 if k == "gary" else 6.5), sin(i * g.randf_range(0.7, 1.5) + i) * (16.0 if i % 9 < 5 else 7.0)))
	if k == "gary":
		pts = pts.slice(0, 9)                # he hasn't finished
	face.draw_polyline(pts, Color("1f3a7a"), 3.0, true)

func _card(k: String, q: Rect2, b: Font, text: Font) -> void:
	var c: Array = CARDS[k]
	var on := chosen == k
	if on:
		q.position += Vector2(0, -10)
	face.draw_rect(Rect2(q.position + Vector2(5, 7), q.size), Color(0, 0, 0, 0.20 if on else 0.12))
	face.draw_rect(q, Color("fbf7ea"))
	face.draw_rect(Rect2(q.position, Vector2(q.size.x, 52)), Color("28324a") if k != "first" else Color("c4541f"))
	var fs := 25
	while b.get_string_size(c[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > q.size.x - 24:
		fs -= 1
	_t(b, q.position.x + 12, q.position.y + 36, c[0], fs, Color("f4ead2"))
	_para(q.position.x + 14, q.position.y + 92, q.size.x - 26, c[1], 29, INK, text)
	if on or nudge == k:
		face.draw_rect(q.grow(4), Color("d9682f") if on else Color("2f7f7a"), false, 6.0)
