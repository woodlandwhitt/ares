extends Control
## The dial, switchboard and optical readout share the same inputs on
## phone, keyboard and controller. Touch hits use the painted cells.
const TEXT := Color("e6e3d7")
const GREEN := Color("68edd5")
const AMBER := Color("ffc376")
const RED := Color("ff705d")
const DIM := Color("90a7ad")
const INK := Color("0b171f")
const SHADE := Color("112932")
const STEPS := ["PUMP    /    CLOSED LOOP","DRIVE BUS    /    ISOLATE","SIGHT    /    COLLIMATE"]
const PASS_SECONDS := 1.35
const IMMEDIATE := .02
const DELAYED := .42
const MAP := ["THE QUIET SIDE","THE SHIP NEXT DOOR","HOME BY EAR"]
const NOTE := ["Land at the Meridian.","Bring back the recorder.","Fly the crew back to Mars."]
const PIPES := [10,12,6,8,4,5,5,1,1,3,11,10]
const DIRECTIONS := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
var mode := ""
var step := 0
var side := 0
var level
var tick := .0
var task := 0
var locks := 0
var value := .19
var sight := Vector2.ZERO
var goal := Vector2.ZERO
var which := 0
var tiles: Array = []
var live := {}
var bounds_: Array[Rect2] = []
var _origin := Vector2.ZERO
var _pitch := 0.
var _boot := .0
var _miss := .0
var _keytime := .0
var seed_ := 0
var target := Vector3.ZERO
var caption := ""
var range_m := 0.
var speed := 0.
var shield := 100
var ok := false
var locked := false
var aux := ""
var bar := 0.
var fault := false
var status := ""
var note := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func open(i: int,n: int) -> void:
	mode = "fix"
	task = i
	tick = 0.
	locks = 0
	value = .19
	which = 0
	seed_ = n
	_keytime = 0.
	_boot = .0
	_miss = .0
	tiles = PIPES.duplicate()
	sight = Vector2.ZERO
	if i==1:
		var rng := RandomNumberGenerator.new()
		rng.seed = n
		for k in 12:
			for j in rng.randi_range(1,3): tiles[k] = spun(tiles[k])
		tiles[0] = 5
		_power()
	_geometry()
	queue_redraw()

func _geometry() -> void:
	var safe := Fit.safe(self)
	_pitch = minf(safe.size.x*.102,safe.size.y*.144)
	_origin = safe.get_center()-Vector2(2,1.5)*_pitch+Vector2(0,8)
	bounds_.clear()
	for i in 12:
		var p := Vector2(i%4,floori(i/4.))
		bounds_.append(Rect2(_origin+p*_pitch,Vector2.ONE*_pitch))

func _input(event: InputEvent) -> void:
	if mode!="fix" or task!=1 or get_tree().paused or _boot>0.: return
	if event is InputEventScreenTouch:
		if not event.pressed: return
	elif event is InputEventMouseButton:
		if not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
		if event.device==InputEvent.DEVICE_ID_EMULATION or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: return
	else: return
	_geometry()
	var point: Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
	for i in bounds_.size():
		if bounds_[i].has_point(point):
			which = i
			_turn()
			get_viewport().set_input_as_handled()
			return

func spun(p: int) -> int:
	return ((p<<1)&15)|(p>>3)

func _power() -> void:
	live.clear()
	if not (int(tiles[0])&8): return
	var queue := [0]
	live[0] = true
	while not queue.is_empty():
		var i := int(queue.pop_front())
		var v := Vector2i(i%4,floori(i/4.))
		for k in 4:
			if not (int(tiles[i]) & (1<<k)): continue
			var q: Vector2i = v+DIRECTIONS[k]
			if not Rect2i(0,0,4,3).has_point(q): continue
			var j := q.x+4*q.y
			if not live.has(j) and int(tiles[j]) & (1<<((k+2)%4)):
				queue.append(j)
				live[j] = true

func _turn() -> void:
	if _boot>0: return
	tiles[which] = spun(tiles[which])
	_power()
	Sfx.ui("breaker",-11,1.22)
	if live.has(11) and int(tiles[11])&2: _valid()

func act() -> void:
	if _boot>0. or _miss>0.: return
	if task==1:
		_turn()
		return
	if (task==0 and absf(value-pressure())<=tolerance()) or (task==2 and sight.distance_to(goal)<aperture()):
		_valid()
	else:
		_miss = .42
		Sfx.ui("alarm",-14)
		Controls.buzz(35,.56)
		level.run.slips += 1

func _valid() -> void:
	locks += 1
	Sfx.ui("button",-3,1.+locks*.115)
	Controls.buzz(25,.4)
	_boot = .52
	if task==2: sight = Vector2.ZERO

func pressure() -> float:
	return [.4,.75,.51][mini(locks,2)]

func aperture() -> float:
	return [.21,.14,.106][int(Game.settings.difficulty)]

func tolerance() -> float:
	return [.122,.093,.071][int(Game.settings.difficulty)]

func advance(dt: float) -> bool:
	tick += dt
	_miss = maxf(0.,_miss-dt)
	if _boot>0.:
		_boot -= dt
		if _boot<=0. and (task==1 or locks>=3): return true
		return false
	var move := Controls.move()
	match task:
		0:
			value = clampf(value+dt*(.42 if Controls.held("jump") else -.205),0.,1.)
		1:
			_keytime = maxf(0.,_keytime-dt)
			if move.length()<.25: _keytime = 0.
			elif _keytime==0.:
				_keytime = .233
				if absf(move.x)>absf(move.y): which = wrapi(which+int(signf(move.x)),0,12)
				else: which = wrapi(which-4*int(signf(move.y)),0,12)
		2:
			var s := tick*.51+seed_%7+locks*1.89
			goal = Vector2(cos(s),sin(s))*(.51+sin(s*1.81)*.19)
			sight = (sight+move*Vector2(1,-1)*dt*1.28+Controls.look(dt)*.69).limit_length(.97)
	if Controls.tapped("use"): act()
	return false

func _process(_dt: float) -> void:
	if mode!="": queue_redraw()

func _text(p: Vector2,msg: String,sz: int,color := TEXT,face := "bold",width := 0.) -> void:
	var ft := Game.font(face)
	if width>0.: sz = Fit.size(ft,msg,sz,width)
	var d := ft.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz)
	var at := p+Vector2(-.5*d.x,sz*.322)
	draw_string_outline(ft,at,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color(.006,.012,.024,.74))
	draw_string(ft,at,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func _draw() -> void:
	if mode=="": return
	var safe := Fit.safe(self)
	var c := safe.get_center()
	match mode:
		"fix":
			_geometry()
			_repair(c,safe.size)
		"helm": _pilot(c,safe.size)
		"descent": _landing(c,safe.size)
		"light","echo": _message(c,safe.size)
		"chart": _chart(c,safe.size)
		"record": _channels(c,safe.size)
		"escape":
			_text(c+Vector2(0,-safe.size.y*.24),"COLLAR   /   %.1f S"%bar,27,RED if bar<9. else AMBER,"mono")

func _repair(c: Vector2,s: Vector2) -> void:
	var w := minf(s.x*.517,728.)
	var h := s.y*.761
	var r := Rect2(c-Vector2(w,h)*.5,Vector2(w,h))
	draw_rect(r,Color(.021,.061,.079,.974))
	draw_rect(r,Color(GREEN,.42),false,2)
	_text(c-Vector2(0,h*.397),STEPS[task],24,GREEN,"mono",w*.87)
	var note_ := ""
	if task==1:
		for i in 12:
			var b := bounds_[i]
			draw_rect(b.grow(-3.),Color("244650") if i==which else SHADE)
			draw_rect(Rect2(b.position+Vector2(5,5),Vector2(_pitch-10,3)),Color(TEXT,.13))
			draw_rect(b.grow(-3.),AMBER if i==which else DIM,false,3 if i==which else 1)
			var at := b.get_center()
			var col := GREEN if live.has(i) else DIM
			for j in 4:
				if int(tiles[i])&(1<<j):
					var tip := at+Vector2(DIRECTIONS[j])*_pitch*.48
					draw_line(at,tip,INK,17)
					draw_line(at,tip,col,9)
					draw_line(at,tip,Color(TEXT,.5),2)
					draw_circle(at.lerp(tip,.83),5.,col)
			draw_circle(at,15.,INK)
			draw_circle(at,11.,col)
			draw_circle(at,6.,SHADE)
			if live.has(i): draw_circle(at,3.+sin(tick*6.),TEXT)
		_text(bounds_[0].get_center()-Vector2(_pitch*.82,0),"IN",19,GREEN)
		_text(bounds_[11].get_center()+Vector2(_pitch*.82,0),"OUT",19,AMBER)
		note_ = "Tap tiles to turn them. Connect IN to OUT." if Controls.on_phone() else "Move to a tile. E turns it. Connect IN to OUT."
	elif task==0:
		var broad := w*.79
		var left := c-Vector2(broad*.5,0.)
		draw_rect(Rect2(left-Vector2(0,29),Vector2(broad,58)),SHADE)
		draw_rect(Rect2(left+Vector2(broad*(pressure()-tolerance()),-29),Vector2(broad*2*tolerance(),58)),Color("278ee7"))
		for i in 41:
			var f := left+Vector2(i*broad/40.,28.)
			draw_line(f,f-Vector2(0,17 if i%5==0 else 9),TEXT,1.5)
		var x := left+Vector2(value*broad,0)
		draw_line(x-Vector2(0,52),x+Vector2(0,39),AMBER,5.)
		_text(c-Vector2(0,h*.177),"%03d kPa"%roundi(value*100),36,AMBER,"mono")
		note_ = "Hold PUMP. Tap LOCK in the blue." if Controls.on_phone() else "Hold SPACE. Press E in the blue."
	else:
		var radius := h*.238
		draw_circle(c,radius,SHADE)
		draw_arc(c,radius,0,TAU,64,DIM,2.)
		for i in 27:
			var p := Vector2.from_angle(i*6.8)*fposmod(i*.21,.92)
			draw_circle(c+p*radius,1.+i%2,Color(TEXT,.42))
		draw_circle(c+goal*radius,6,AMBER)
		var v := c+sight*radius
		draw_arc(v,aperture()*radius,0,TAU,32,GREEN,3,true)
		draw_line(v-Vector2(8,0),v+Vector2(8,0),GREEN,2.)
		draw_line(v-Vector2(0,8),v+Vector2(0,8),GREEN,2.)
		note_ = "Drag the ring over the gold star. Tap SET." if Controls.on_phone() else "Steer the ring onto the gold star. Press E."
	if task!=1:
		for j in 3: draw_circle(c+Vector2((j-1)*27,h*.297),7,GREEN if j<locks else DIM)
	if _boot>0.: note_ = "LOCKED"
	if _miss>0.: note_ = "Missed. Try again."
	_text(c+Vector2(0,h*.406),note_,21,RED if _miss>0. else TEXT,"bold",w*.94)
func _pilot(c: Vector2,s: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var p := cam.unproject_position(target)
	var front := not cam.is_position_behind(target)
	var d := (p-c).normalized()
	if not front: d = -d if d.length()>.1 else Vector2.LEFT
	if d.length()<.01: d = Vector2.UP
	var space_ := s*Vector2(.25,.19)
	var inside := front and absf(p.x-c.x)<space_.x and absf(p.y-c.y)<space_.y
	var col := RED if fault else (GREEN if ok else AMBER)
	if not inside:
		var dist := minf(space_.x/maxf(absf(d.x),.001),space_.y/maxf(absf(d.y),.001))
		p = c+d*dist
		draw_colored_polygon(PackedVector2Array([p+d*19.,p+d.orthogonal()*10.,p-d.orthogonal()*10.]),col)
	else:
		for j in 4: draw_arc(p,25.,PI*.5*j+.19,PI*.5*(j+1)-.19,10,col,3,true)
		if locked: draw_arc(p,35.,-.12,TAU-.12,48,Color(col,.66),1.5,true)
	_text(p+Vector2(0,-46. if p.y>c.y+s.y*.105 else 46.),caption+"    "+("%d m"%roundi(range_m)),20,col,"mono")
	var strip := c-Vector2(0,s.y*.416)
	var wide := minf(482.,s.x*.398)
	draw_rect(Rect2(strip-Vector2(wide*.5,24.),Vector2(wide,48)),Color(INK,.87))
	draw_rect(Rect2(strip-Vector2(wide*.5,24.),Vector2(wide*clampf(speed/165.,0.,1.),3.)),GREEN)
	_text(strip+Vector2(-wide*.309,2),"%03d m/s"%roundi(speed),21,TEXT,"mono",wide*.276)
	_text(strip+Vector2(0,2),status,19,AMBER if locked else TEXT,"mono",wide*.28)
	_text(strip+Vector2(wide*.312,2),"HULL %d"%shield,19,GREEN if shield>35 else RED,"mono",wide*.29)
	if aux!="":
		var here := c-Vector2(0,s.y*.311)
		draw_rect(Rect2(here-Vector2(188,21),Vector2(376,42)),Color(INK,.85))
		_text(here,aux,20,col,"mono",355.)
		if bar>0.: draw_rect(Rect2(here+Vector2(-188,20),Vector2(376*bar,3)),col)
	if note!="":
		_text(c+Vector2(0,s.y*.235),note,19,TEXT,"bold",s.x*.48)

func _chart(c: Vector2,s: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(.013,.024,.043,.88))
	var w := minf(824.,s.x*.69)
	var x := c.x-w*.5
	_text(c-Vector2(0,s.y*.335),"INTERLUDE    /    NINETEEN MINUTES EARLY",21,AMBER,"mono",w)
	_text(c-Vector2(0,s.y*.229),"THREE LEGS HOME",49,TEXT,"title",w)
	var a := c-Vector2(w*.5,s.y*.101)
	var pitch := s.y*.122
	draw_line(a+Vector2(19,0),a+Vector2(19,2.*pitch),Color(GREEN,.57),2.)
	for i in 3:
		var p := a+Vector2(19,pitch*i)
		draw_circle(p,9.,GREEN if i==0 else DIM)
		draw_circle(p,4.,INK)
		draw_rect(Rect2(x+39,p.y-pitch*.42,w-39,pitch*.84),Color(GREEN if i==0 else DIM,.16))
		_text(p+Vector2(52,0),str(18+i),24,GREEN if i==0 else TEXT,"mono")
		_text(p+Vector2(w*.318,0),MAP[i],22,TEXT,"bold",w*.37)
		_text(p+Vector2(w*.725,0),NOTE[i],20,DIM,"bold",w*.396)
	_text(c+Vector2(0,s.y*.274),"OCEAN WORLD     /     DOUBLE     /     MARS",18,GREEN,"mono",w)
	_text(c+Vector2(0,s.y*.36),"Tap NEXT to take the helm" if Controls.on_phone() else "Press E to take the helm",23,TEXT)

# Both replies have the same waveform. Only one let you finish speaking.
func _channels(c: Vector2,s: Vector2) -> void:
	var w := minf(576.,s.x*.52)
	var p := c-Vector2(w*.5,s.y*.286)
	var row := s.y*.049
	draw_rect(Rect2(p-Vector2(14,6),Vector2(w+28,row*3.22)),Color(INK,.96))
	var labels := ["SEND","A","B"]
	for i in 3:
		var at := p+Vector2(100,(i+.5)*row)
		var color := AMBER if i==0 else GREEN
		_text(at-Vector2(57,0),labels[i],18,color,"mono")
		var offset := DELAYED if i==side+1 else IMMEDIATE
		var active := 1 if bar<.5 else 2
		var played := clampf(bar*2.-maxi(i-1,0),0.,1.)
		if bar<1. and (i==0 or i==active):
			played = fmod(bar*2.,1.)
			var head := at+Vector2(played*(w-106.),0)
			draw_line(head-Vector2(0,row*.44),head+Vector2(0,row*.44),TEXT,2.)
		for j in 116:
			var f := float(j)/116.
			var t := (f-offset)*3.2
			var a := 1.
			if t>0. and t<1. and f<=played:
				a = row*.41*sin(t*PI)*(.4+.6*absf(sin(t*43.)))
			var spot := at+Vector2(f*(w-106.),0)
			draw_line(spot-Vector2(0,a),spot+Vector2(0,a),color if f<=played else DIM,2.)
	if bar>=1.:
		_text(c-Vector2(0,s.y*.348),"WHICH VOICE WAITED?    /    %d OF 2"%(step+1),21,TEXT,"mono",w)

func _message(c: Vector2,s: Vector2) -> void:
	var m := c-Vector2(0,s.y*.275)
	var w := minf(600.,s.x*.54)
	var rect := Rect2(m-Vector2(w*.5,s.y*.117),Vector2(w,s.y*.234))
	draw_rect(rect,Color(INK,.91))
	draw_line(rect.position,rect.position+Vector2(w,0),AMBER,3)
	if mode=="light":
		_text(m-Vector2(0,s.y*.069),"MERIDIAN     /     NIGHT REGISTER",19,AMBER,"mono",w*.9)
		_text(m,"Seven signatures. One key still on the hook.",23,TEXT,"bold",w*.94)
		_text(m+Vector2(0,s.y*.063),"Room 8     /     O. Okafor     /     Arrival tomorrow",18,GREEN,"mono",w*.92)
		return
	_text(m-Vector2(0,s.y*.071),"NIBS    /    KNOCK BACK IN REVERSE",19,AMBER,"mono",w*.94)
	var order: Array = level.run.order
	for j in order.size():
		var at := m+Vector2((j-(order.size()-1)*.5)*69,-3.)
		var sent := j>=order.size()-step
		draw_circle(at,20.,GREEN if sent else (AMBER if j==side else SHADE))
		_text(at,str(int(order[j])+1),23,INK if sent or j==side else TEXT,"mono")
	_text(m+Vector2(0,s.y*.071),"Wrong pane. Read the remaining numbers backwards." if bar>0. else "Last sound first. Choose a pane of glass.",19,RED if bar>0. else TEXT,"bold",w*.92)

func _landing(c: Vector2,s: Vector2) -> void:
	var h := c-Vector2(0,s.y*.35)
	var w := minf(510.,s.x*.42)
	draw_rect(Rect2(h-Vector2(w*.5,50),Vector2(w,100)),Color(INK,.89))
	var col := GREEN if ok else AMBER
	var mode_ := "ASSIST" if locked else "MANUAL"
	_text(h-Vector2(0,24),"MERIDIAN    /    %03d m    /    %s"%[roundi(range_m),mode_],20,col,"mono",w*.9)
	var mid := h+Vector2(0,15)
	var unit := w*.016
	draw_line(mid-Vector2(w*.42,0),mid+Vector2(w*.42,0),DIM,2.)
	draw_rect(Rect2(mid-Vector2(unit*4.2,9),Vector2(unit*8.4,18)),Color(GREEN,.45))
	for i in 11:
		var at := mid+Vector2((i-5)*unit*5,0)
		draw_line(at-Vector2(0,5),at+Vector2(0,5),DIM,2.)
	draw_circle(mid+Vector2(unit*speed,0),9.,TEXT)
	var tip := "Steer left or right. AIM centers. BRAKE slows." if Controls.on_phone() else "A / D to steer. R centers. Space slows."
	if ok: tip = "Tap LAND for touchdown" if Controls.on_phone() else "Press E for touchdown"
	elif bar>=.88: tip = "Ease left to the green zone" if speed>0. else "Ease right to the green zone"
	_text(c+Vector2(0,s.y*.234),tip,21,TEXT,"bold",s.x*.49)
