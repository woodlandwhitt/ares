extends Control
## Two-axis radar plot. A full ring locks, with the same cues for muted play.
var aim := Vector2.ZERO
var target := Vector2.ZERO
var hold := 0.0
var radius := 0.15
var moving := false

func _draw() -> void:
	var safe := Fit.safe(self)
	var half := minf(safe.size.y*0.214,safe.size.x*0.136)
	var c := safe.get_center()
	var extent := Vector2.ONE*half
	var r := Rect2(c-extent,extent*2)
	var color := Color("95f4d7")
	draw_rect(r.grow(10),Color(0.018,0.038,0.06,0.68))
	for i in range(-4,5):
		var k := half*i*0.25
		var ink := Color(color,0.47 if i==0 else 0.18)
		draw_line(c+Vector2(k,-half),c+Vector2(k,half),ink,1.5)
		draw_line(c+Vector2(-half,k),c+Vector2(half,k),ink,1.5)
	var t := c+target*Vector2(half,-half)
	var a := c+aim*Vector2(half,-half)
	var ring := radius*half
	draw_circle(t,ring,Color(color,0.22))
	draw_circle(t,ring,color,false,2,true)
	draw_circle(t,4,color,true,-1,true)
	if hold>0:
		draw_arc(t,ring+5,-PI/2,TAU*hold-PI/2,46,Game.CREAM,5,true)
	draw_line(a-Vector2(13,0),a+Vector2(13,0),Game.ORANGE,4)
	draw_line(a-Vector2(0,13),a+Vector2(0,13),Game.ORANGE,4)
	if a.distance_to(t)>ring*1.6:
		draw_dashed_line(a,t,Color(Game.CREAM,0.74),2,5)
	var b := Game.font("bold")
	var legend := "Move + into the ring and hold"
	var hint := "Stick" if Controls.on_phone() else "WASD"
	var top := ("02    /    FOLLOW THE DRIFT" if moving else "01    /    NULL THE ECHO")
	for i in 2:
		var text := top if i==0 else hint+"    /    "+legend
		var y := r.position.y-40 if i==0 else r.end.y+42
		var fs := Fit.size(b,text,23,safe.size.x*0.45)
		draw_string_outline(b,Vector2(0,y),text,HORIZONTAL_ALIGNMENT_CENTER,size.x,fs,6,Color.BLACK)
		draw_string(b,Vector2(0,y),text,HORIZONTAL_ALIGNMENT_CENTER,size.x,fs,Game.CREAM)
