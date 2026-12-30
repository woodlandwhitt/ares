extends "res://scripts/world/intercept.gd"
## In the booth, choose which end of the last remaining circuit to save.
## Preview uses the same switch, without altering a single campaign decision.
const FILES := ["Short Break","The Weather Office","By Appointment","Something from Home"]
const REQUESTS := [
	["IMPACT","Light the oxygen cylinders","Spot air supplies through the dust."],
	["WEATHER","Divert the storm","Give Kepler clear sight at both forks."],
	["LIFT","Kill the amplifiers","Slow the suits during Ares’s speech."],
	["SLEEP","Send the street map","Mark every claim booth on Nibs’s visor."]]
const COPY := ["The last frame before the crash","The signed casualty report","Both voices on the lift","Gary’s stolen voice"]
const AFTER := ["CYLINDERS LIT","PRESSURE DROP","GAIN   −12 dB","MAP SENT"]
var episode := 0
var live := false
var waiting := false
var decision := ""
var focus := 0
var buttons: Array[Rect2] = []
var pivot := Node3D.new()
var lamp: MeshInstance3D
var _time := 0.0

func _ready() -> void:
	preview = true
	booth()
	# A physical lever and two lit stops below the printed order.
	pivot.position = Vector3(0,1.054,3.287)
	add_child(pivot)
	dynamic(pivot,Vector3(0,0.092,0),Vector3(0.029,0.2,0.029),STEEL,1)
	dynamic(pivot,Vector3(0,0.21,0),Vector3(0.087,0.087,0.087),BLACK,2)
	lamp = dynamic(self,Vector3(0,1.066,3.411),Vector3(0.23,0.025,0.065),AMBER)
	for x in [-0.27,0.27]:
		dynamic(self,Vector3(x,1.065,3.41),Vector3(0.082,0.013,0.046),ICE if x>0 else RED)
	mark_transfer()
	roll()

func mark_transfer() -> void:
	var bank := float([-3.0,3.0,-4.5,4.5][episode])
	var start := episode*6+1
	header = "EARTH     /     "+FILES[episode].to_upper()
	counter.text = ["LOSS OF SIGNAL","NEXT OF KIN","AUDIO RETURN  •  2","SLEEP STUDY"][episode]
	order.text = REQUESTS[episode][0]+"\nROUTE  0%d\nSTANDBY"%(episode+1)
	var from := Vector3(bank*1.24,2.35,3.05)
	var to := Vector3(bank,1.95,1.38)
	var target := Vector3(bank,1.78,0.1)
	var spool := Vector3(signf(bank)*2.25,1.39,2.96)
	var close := Vector3(0,1.51,4.05)
	shots = [
		[from,to,target,38,2.45,"mc%02d"%start,""],
		[spool+Vector3(-0.74,0.48,1.48),spool+Vector3(-0.12,0.14,1.35),spool-Vector3.UP*.08,44,2.5,"mc%02d"%(start+1),""],
		[Vector3(1.32,2.1,4.6),Vector3(0.1,1.8,4.4),Vector3(0,1.34,3.06),38,2.5,"mc%02d"%(start+2),""],
		[Vector3(0,1.52,4.12),close,Vector3(0,1.37,3.03),50,2.8,"mc%02d"%(start+3),""],
		[Vector3(0,1.72,1.4),Vector3(bank*0.07,1.72,1.04),Vector3(0,1.83,0.18),41,3.2,"mc%02d"%(start+5),""]]

func cut() -> void:
	match shot:
		0:
			cue("click_on",-7)
			if episode==0:
				screens[1].set_shader_parameter("redacted",true)
				cue("static",-12)
		1:
			cue("switch",-5)
			if episode==2:
				screens[0].set_shader_parameter("redacted",true)
		2:
			cue("printer",-9)
			order.text = REQUESTS[episode][0]+"\n01  CIRCUIT\nCHOOSE"
		3:
			cue("lever",-5)
			lamp.material_override = coat(ICE if decision=="send" else RED)
			order.text = "RETURN  0%d\n"%(episode+1)+(AFTER[episode] if decision=="send" else "FILED\nORIGINAL")
		4:
			cue("click",-7)
			leak.light_color = RED
			screens[3].set_shader_parameter("redacted",true)
		5: cue("static",-12)
		6: cue("knock",-5,0.65)

func _next() -> void:
	if shot==2 and decision=="":
		waiting = true
		caption = ""
		elapsed = duration
		card.queue_redraw()
		return
	super()

func _choose(i: int) -> void:
	if not waiting or done:
		return
	waiting = false
	decision = "file" if i==0 else "send"
	shots[3][5] = "mc%02d"%(6*episode+4+i)
	if live:
		Game.progress.get_or_add("night_desk",{})[str(episode)] = decision
		Game.save()
		if Game.four_originals():
			Patches.give("originals")
	var fourth: bool = live and Game.four_originals() and not Game.progress.get("desk_coda",false)
	if fourth or (not live and episode==3 and Game.progress.get("desk_coda",false)):
		shots.append_array([
			[Vector3(-3.1,1.3,4.3),Vector3(-2.65,1.4,4.2),Vector3(-2.25,1.39,2.91),34,3.6,"mc25",""],
			[Vector3(4.5,1.9,1.92),Vector3(4.5,1.9,1.33),Vector3(4.5,1.8,0.15),36,3.9,"mc26",""]])
	Controls.release_all()
	_next()

func _process(dt: float) -> void:
	if done:
		return
	_time += dt
	if waiting:
		for spool in reels:
			spool.rotation.z -= dt*1.85
		card.queue_redraw()
		return
	super(dt)
	if shot>=3:
		pivot.rotation.z = move_toward(pivot.rotation.z,0.87 if decision=="file" else -0.87,dt*4)
	if live and shot==6 and elapsed>=1.0 and not Game.progress.get("desk_coda",false):
		Game.progress.desk_coda = true
		Game.save()

func _input(e: InputEvent) -> void:
	if not waiting or done:
		super(e)
		return
	var press := -1
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		for i in buttons.size():
			if buttons[i].has_point(e.position):
				press = i
		if skip.has_point(e.position):
			finish()
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
		focus = 1-focus
		cue("tick",-9)
	elif e.is_action_pressed("pick1"):
		press = 0
	elif e.is_action_pressed("pick2"):
		press = 1
	elif e.is_action_pressed("use") or e.is_action_pressed("ui_accept"):
		press = focus
	elif e.is_action_pressed("jump") or e.is_action_pressed("pause"):
		finish()
	else:
		return
	get_viewport().set_input_as_handled()
	if press>=0:
		_choose(press)

func _caption() -> void:
	super()
	if not waiting:
		return
	var r := Fit.safe(card)
	var mono := Game.font("mono")
	var f := Game.font("bold")
	var w := minf(527,(r.size.x-80)*0.46)
	var scale_ := minf(1.5,float(Game.settings.text_size))
	var h := 109*scale_
	var y := r.position.y+r.size.y*0.85-h
	var center := r.get_center().x
	var prompt := "NIGHT DESK    /    ONE CIRCUIT" if live else "ARCHIVE    /    PREVIEW ONLY"
	card.draw_rect(Rect2(center-w-12,y-46,2*w+24,45),Color(BLACK,0.94))
	card.draw_string(mono,Vector2(center-w,y-15),prompt,HORIZONTAL_ALIGNMENT_CENTER,2*w,20,AMBER)
	buttons.clear()
	for i in 2:
		var area := Rect2(center+(-w-12 if i==0 else 12),y,w,h)
		buttons.append(area)
		var tone := AMBER if i==0 else ICE
		var selected := focus==i and not Controls.on_phone()
		card.draw_rect(area,Color("14242c") if selected else Color("0a1119"))
		card.draw_rect(area,Color(tone,0.95 if selected else 0.48),false,2.5)
		card.draw_rect(Rect2(area.position,Vector2(5,h)),tone)
		var title := "Keep the original" if i==0 else String(REQUESTS[episode][1])
		var detail := String(COPY[episode]) if i==0 else String(REQUESTS[episode][2])
		var x := area.position.x+24
		card.draw_string(f,Vector2(x,y+h*0.42),title,HORIZONTAL_ALIGNMENT_LEFT,-1,Fit.size(f,title,roundi(27*scale_),w-50),tone)
		card.draw_string(Game.font("text"),Vector2(x,y+h*0.76),detail,HORIZONTAL_ALIGNMENT_LEFT,-1,Fit.size(Game.font("text"),detail,roundi(19*scale_),w-50),Game.CREAM)
