extends RefCounted
## In reading order. Each slot keeps its position before and after a chapter unlocks.
## Marker, title, description and the line above the chapter's opening title.
const BOOK := {
	"backyard": ["P1", "Past Your Bedtime", "A backyard in the fifties.", "PROLOGUE ONE"],
	"opening": ["P2", "Next Question", "Stay awake. You're on TV.", "PROLOGUE TWO"],
	"launch": ["01", "Go for What Now", "Launch. Leaves. Hour seven.", "CHAPTER ONE"],
	"mars": ["02", "That's a Win", "Crash. Get up. Look confident.", "CHAPTER TWO"],
	"wreck": ["03", "Somebody Else's Ship", "Ducts. Dust. A voice.", "CHAPTER THREE"],
	"arrival": ["04", "Open on Arrival", "A box. A letter. Look again.", "CHAPTER FOUR"],
	"climb": ["05", "Has Anyone Looked Left", "A ridge, a star, a storm.", "CHAPTER FIVE"],
	"hush": ["06", "The Good Kind of Quiet", "One lamp. Seven friends. Silence.", "CHAPTER SIX"],
	"bones": ["07", "Interesting Bones", "Wings. Then public transport.", "CHAPTER SEVEN"],
	"actual": ["08", "Ares Actual", "One voice on the radio.", "CHAPTER EIGHT"],
	"morning": ["09", "Good Morning, Probably", "Seven bunks. Eight sets of tracks.", "CHAPTER NINE"],
	"road": ["10", "Are We There Yet", "Twelve days of air. Four miles an hour.", "CHAPTER TEN"],
	"street": ["11", "Main Street, Mars", "Power the recycler. Save a seat.", "CHAPTER ELEVEN"],
	"bird": ["12", "Pretty Bird", "Follow a whistle through the dark.", "CHAPTER TWELVE"],
	"dream": ["13", "Five More Minutes", "Blink to change the room.", "CHAPTER THIRTEEN"],
	"dish": ["14", "It's Only Us", "Turn the dish. Keep the line private.", "CHAPTER FOURTEEN"],
	"lodger": ["15", "The Lodger", "One guest. Three doors. Race Gary.", "CHAPTER FIFTEEN"],
	"wake": ["16", "Wake-Up Call", "Two sides of the glass. One voice.", "CHAPTER SIXTEEN"],
	"sender": ["17", "Return to Sender", "An unidentified object. Seven seats.", "CHAPTER SEVENTEEN"],
	"coast": ["18", "The Quiet Side", "Follow the lights around the planet.", "CHAPTER EIGHTEEN"],
	"double": ["19", "The Ship Next Door", "Breakfast for seven. Nobody home.", "CHAPTER NINETEEN"],
	"homeward": ["20", "Home by Ear", "Wait for the answer. Bring them home.", "CHAPTER TWENTY"],
	"meridian": ["XO", "Off the Dial", "1923, Ashfall, Mars. One dial.", "CROSSOVER"],
	"deck": ["EX", "Deck C", "The radio and what it brings.", "BONUS CHAPTER"]
}

static func card(key: String) -> Array:
	if not BOOK.has(key):
		return ["", ""]
	var entry: Array = BOOK[key]
	return [entry[3], String(entry[1]).to_upper()]

static func progress(key: String, tapes: Dictionary, scraps: Array) -> String:
	var tags := PackedStringArray()
	if (key if key != "actual" else "aboard") in scraps:
		tags.append("SIGNAL")
	if tapes.has(key):
		var found := int(tapes[key][0])
		var total := int(tapes[key][1])
		if key == "actual":
			found += int(tapes.aboard[0])
			total += int(tapes.aboard[1])
		tags.append("%d/%d TAPES" % [found,total])
	return "  ·  ".join(tags)

## All entries share a baseline, two font sizes and a trailing progress column.
## Fit once per layout, never shrink a single row because a tape was picked up.
var bounds := Rect2()
var slots: Array[Rect2] = []
var title_size := 0
var note_size := 0
var tag_size := 0
var gap := 0.0
var left := 0.0
var top := 0.0
var last_scale := 0.0

func layout(safe: Rect2, entries: Array, scale_: float) -> void:
	if safe == bounds and last_scale == scale_:
		return
	bounds = safe
	last_scale = scale_
	slots.clear()
	left = safe.position.x + safe.size.x * 0.045
	top = safe.position.y + safe.size.y * 0.141
	var w := safe.size.x * 0.91
	var col := (w-24.0)*0.5
	var pitch := (safe.end.y-12-top)/ceilf((entries.size()-1)*0.5)
	var height := pitch-2
	gap = clampf(col*0.12,56,80)
	var bold := Game.font("bold")
	var text := Game.font("text")
	var mono := Game.font("mono")
	tag_size = int(minf(16*scale_,height*0.30))
	title_size = int(minf(30*scale_,height*0.542))
	note_size = int(minf(19*scale_,height*0.345))
	for i in entries.size()-1:
		var side := 1 if i==entries.size()-2 else i%2
		var r := Rect2(left+side*(col+24),top+floorf(i*0.5)*pitch,col,height)
		slots.append(r)
		var width := col-gap-17
		title_size = Fit.size(bold,entries[i][0],title_size,width)
		var reserve := Fit.wide(mono,entries[i][3],tag_size)+20 if entries[i][3]!="" else 0.0
		note_size = Fit.size(text,entries[i][1],note_size,width-reserve)
	slots.append(Rect2(left+w-158,top-82,158,60))

func navigate(i: int, dx: int, dy: int) -> int:
	var last := BOOK.size()
	if i == last:
		return (1 if dy > 0 else last-1) if dy != 0 else last
	var single := last%2==1
	if single and i==last-1:
		return (last if dy>0 else i-1) if dy!=0 else i
	if dx != 0:
		return i ^ 1
	var dest := i + 2*dy
	if single and dest==last:
		return last-1
	return last if dest < 0 or dest >= last else dest

func paint(view: Control, entries: Array, focus: int) -> void:
	var mono := Game.font("mono")
	var bold := Game.font("bold")
	var text := Game.font("text")
	var back := slots[-1]
	view.draw_string(Game.font("title"),Vector2(left,top-31),"CHAPTERS",HORIZONTAL_ALIGNMENT_LEFT,-1,50,Game.CREAM)
	view.draw_line(Vector2(left,top-12),Vector2(back.end.x,top-12),Game.ORANGE,3)
	view.draw_rect(back,Color(Game.ORANGE,0.23 if focus == entries.size()-1 else 0.06))
	view.draw_rect(back,Game.ORANGE if focus == entries.size()-1 else Color(Game.CREAM,0.42),false,2)
	view.draw_string(bold,back.position+Vector2(0,39),"‹   Back",HORIZONTAL_ALIGNMENT_CENTER,back.size.x,24,Game.CREAM)
	for i in entries.size()-1:
		var r := slots[i]
		var on := focus == i
		var entry: Array = entries[i]
		var locked: bool = entry[4]
		var accent := Game.ORANGE if on else (Color(Game.CREAM,0.55) if locked else Color("ffb47f"))
		var y := r.position.y+r.size.y*0.482
		var x := r.position.x+gap
		var y2 := y+r.size.y*0.40
		view.draw_rect(r,Color(Game.ORANGE,0.17) if on else Color(Game.CREAM,0.042))
		if on:
			view.draw_rect(Rect2(r.position,Vector2(4,r.size.y)),Game.ORANGE)
		view.draw_string(mono,Vector2(r.position.x,y),entry[2],HORIZONTAL_ALIGNMENT_CENTER,gap,tag_size+3,accent)
		view.draw_string(bold,Vector2(x,y),entry[0],HORIZONTAL_ALIGNMENT_LEFT,-1,title_size,Color(Game.CREAM,0.62 if locked else 1.0))
		view.draw_string(text,Vector2(x,y2),entry[1],HORIZONTAL_ALIGNMENT_LEFT,-1,note_size,Color(Game.CREAM,0.95 if on else 0.76))
		if entry[3] != "":
			view.draw_string(mono,Vector2(x,y2),entry[3],HORIZONTAL_ALIGNMENT_RIGHT,r.end.x-x-16,tag_size,accent)
