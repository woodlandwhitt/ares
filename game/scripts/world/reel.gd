extends "res://scripts/world/stage_set.gd"
## Each shot owns its duration. Skipping tears down the current take immediately,
## including the playing voice. No old timer can start a shot over the next scene.
signal finished
const Subtitle := preload("res://scripts/ui/subtitle.gd")
var _row := {}
var _length := 0.0
var cam := Camera3D.new()
var card := Control.new()
var shots: Array = []
var shot := -1
var elapsed := 0.0
var duration := 0.0
var caption := ""
var header := ""
var channel := "Room"
var preview := false
var tape: AudioStreamPlayer
var line := ""
var done := false
var skip := Rect2()

func roll() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.current = true
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	layer.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.draw.connect(_caption)
	_next()

func _next() -> void:
	shot += 1
	if shot>=shots.size():
		finish()
		return
	elapsed = 0
	var row: Array = shots[shot]
	# Camera from, to, subject, field of view, minimum seconds, line id, silent insert.
	line = row[5]
	caption = row[6] if Game.settings.subtitles else ""
	cam.fov = row[3]
	duration = row[4]
	_length = duration
	if line!="":
		var l: Dictionary = Voice.lines[line]
		_length = Voice.length(line)
		duration = maxf(duration,_length+0.16)
		if Game.settings.subtitles:
			caption = l.name+"    /    "+l.text
		if preview:
			# An Archive screening must not count as dialogue heard in the campaign.
			if not Game.testing:
				if not tape:
					tape = AudioStreamPlayer.new()
					tape.bus = channel
					add_child(tape)
				tape.stream = Voice.stream(line)
				tape.play()
		else:
			Voice.speak(line,null,channel)
	cut()
	# Read the final credit after the director has disguised an unknown voice.
	var bits := caption.split("/",true,1)
	var name_ := bits[0].strip_edges() if bits.size()==2 else ""
	var color: Color = Game.CREAM
	if line!="" and name_==Voice.lines[line].name:
		color = Game.WHO.get(Voice.lines[line].who,Game.CREAM)
	_row = {"name":name_,"text":bits[-1].strip_edges(),"color":color}
	_dolly()
	card.queue_redraw()

# Long sounds such as the bridge motor and the last breath must pause and
# leave with the scene. The ordinary global UI player runs even in menus.
func cue(id: String, db: float, pitch := 1.0) -> void:
	Sfx.ui(id,db,pitch,"Suit",self)

func cut() -> void:
	pass

func _dolly() -> void:
	var r: Array = shots[shot]
	var t := smoothstep(0,duration,elapsed)*float(Game.settings.sway)
	cam.position = (r[0] as Vector3).lerp(r[1],t)
	cam.look_at(to_global(r[2]))

func _process(dt: float) -> void:
	if done or shot<0:
		return
	elapsed += dt
	if elapsed>=duration:
		_next()
	else:
		_dolly()
		if caption!="":
			card.queue_redraw()

func finish() -> void:
	if done:
		return
	done = true
	if preview and tape:
		tape.stop()
	elif line!="" and not preview:
		Voice.shush(line)
	card.visible = false
	finished.emit()

func _input(e: InputEvent) -> void:
	if done or Game.dev.open or (shot==0 and elapsed<0.28):
		return
	var hit := e.is_action_pressed("use") or e.is_action_pressed("jump")
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		hit = skip.has_point(e.position)
	if hit:
		get_viewport().set_input_as_handled()
		finish()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and not done and shot>=0 and not get_tree().paused:
		finish()

func _caption() -> void:
	var s := Fit.safe(card)
	var h := s.size.y
	var bar := Color(0.009,0.012,0.015,0.98)
	card.draw_rect(Rect2(0,0,card.size.x,s.position.y+h*0.097),bar)
	var m := Game.font("mono")
	skip = Rect2(s.end.x-150,s.position.y,146,h*0.10)
	card.draw_string(m,skip.position+Vector2(0,h*0.061),"SKIP  ›",HORIZONTAL_ALIGNMENT_CENTER,skip.size.x,19,Game.CREAM)
	card.draw_string(m,s.position+Vector2(25,h*0.061),header,HORIZONTAL_ALIGNMENT_LEFT,-1,Fit.size(m,header,19,s.size.x-205),AMBER)
	var y := s.end.y-h*0.097
	card.draw_rect(Rect2(0,y,card.size.x,card.size.y-y),bar)
	if caption!="":
		Subtitle.paint(card,s,_row,Subtitle.wrap(_row,s,s.size.x),Subtitle.baseline(s),elapsed/maxf(0.1,_length))
