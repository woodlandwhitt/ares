extends RefCounted
## One flight to resume. The view on the right is live, so leave it free of type.
var slots: Array[Rect2] = []
var build := "BUILD %02d" % int(Game.read_json("res://data/build.json").build)
var _bounds := Rect2()
const INK := Color("100f14")
const GOLD := Color("ff985a")
const CREDIT := "Ian Whittington    /    WhitCo Productions"

func layout(safe: Rect2, count: int) -> void:
	if safe == _bounds and slots.size()==count:
		return
	_bounds = safe
	slots.clear()
	var h := safe.size.y
	var x := safe.position.x + safe.size.x*0.057
	var w := minf(h*0.65, safe.size.x*0.389)
	var y := safe.position.y + h*0.386
	slots.append(Rect2(x,y,w,h*0.13))
	for i in range(1,count):
		slots.append(Rect2(x,y+h*(0.155+(i-1)*0.088),w,h*0.085))

func paint(v: Control, items: Array, focus: int, zoom: float) -> void:
	var s := Fit.safe(v)
	layout(s,items.size())
	var h := s.size.y
	var r := slots[0]
	var x := r.position.x
	var w := r.size.x
	var y := s.position.y
	var f := Game.font("title")
	var b := Game.font("bold")
	var m := Game.font("mono")
	var t := Game.font("text")
	# Hold the black level under every label even on a tablet.
	var a := Color(INK,0.97)
	var d := Color(INK,0.0)
	var edge := r.end.x+14
	v.draw_rect(Rect2(0,0,edge,v.size.y),a)
	v.draw_polygon(PackedVector2Array([Vector2(edge,0), Vector2(edge+w*0.53,0), Vector2(edge+w*0.53,v.size.y),Vector2(edge,v.size.y)]),PackedColorArray([a,d,d,a]))
	var fs := Fit.size(f,"ARES",int(h*0.205),w)
	v.draw_string(f,Vector2(x-0.03*fs,y+h*0.246),"ARES",HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Game.CREAM)
	var sub := "H O U R   S E V E N"
	var ps := Fit.size(m,sub,int(h*0.034),w*0.77)
	v.draw_string(m,Vector2(x+1,y+h*0.316),sub,HORIZONTAL_ALIGNMENT_LEFT,-1,ps,GOLD)
	var rail := y+h*0.304
	v.draw_line(Vector2(x+Fit.wide(m,sub,ps)+16,rail),Vector2(x+w,rail),GOLD,2)
	v.draw_circle(Vector2(x+w-16,rail),5,GOLD)
	v.draw_arc(Vector2(x+w-16,rail),10,-PI*0.85,PI*0.85,32,GOLD,1.6,true)
	var k := minf(zoom,1.34)
	v.draw_rect(r,GOLD if focus==0 else Color("df824a"))
	var c := Vector2(r.end.x-w*0.083,r.get_center().y)
	v.draw_colored_polygon(PackedVector2Array([c+Vector2(-6,-11),c+Vector2(10,0),c+Vector2(-6,11)]),INK)
	var main := String(items[0][0])
	var note := String(items[0][1])
	var title := Fit.size(b,main,int(minf(h*0.046*k,h*0.052)),w*0.8)
	var info := Fit.size(t,note,int(minf(h*0.029*k,h*0.034)),w*0.8)
	v.draw_string(b,r.position+Vector2(w*0.05,h*0.059),main,HORIZONTAL_ALIGNMENT_LEFT,-1,title,INK)
	v.draw_string(t,r.position+Vector2(w*0.05,h*0.101),note,HORIZONTAL_ALIGNMENT_LEFT,-1,info,INK)
	for i in range(1,items.size()):
		var box := slots[i]
		var on := i==focus
		if on:
			v.draw_rect(box, Color(GOLD,0.11))
			v.draw_rect(Rect2(box.position+Vector2(0,8), Vector2(4,box.size.y-16)), GOLD)
		var n := Fit.size(b,items[i][0],int(minf(h*0.038*k,h*0.049)),w-66)
		v.draw_string(b,box.position+Vector2(17,box.size.y*0.5+n*0.33),items[i][0],HORIZONTAL_ALIGNMENT_LEFT,-1,n,GOLD if on else Color(Game.CREAM,0.90))
		if on:
			v.draw_string(b,box.position+Vector2(w-34,box.size.y*0.5+9),"›",HORIZONTAL_ALIGNMENT_LEFT,-1,30,GOLD)
	var foot := Vector2(x,y+h*0.954)
	v.draw_string(t,foot,CREDIT,HORIZONTAL_ALIGNMENT_LEFT,-1,Fit.size(t,CREDIT,17,w*0.73),Color(Game.CREAM,0.61))
	v.draw_string(m,foot,build,HORIZONTAL_ALIGNMENT_RIGHT,w,14,Color(Game.CREAM,0.61))
