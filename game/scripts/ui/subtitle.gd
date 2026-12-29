extends RefCounted
## One safe area, type scale and reading rhythm for in-world speech, recaps
## and the Archive. Keep the speaker still as pages turn on a long take.
const PAPER := Color("fffaf0")
const PANEL := Color(0.027,0.036,0.048,0.87)

static func wrap(row: Dictionary, safe: Rect2, width: float) -> Dictionary:
	var scale_ := clampf(float(Game.settings.text_size),1.0,2.0)
	var room := minf(width, minf(safe.size.x*0.64,900))
	var cached: Dictionary = row.get("_layout",{})
	if cached.get("room")==room and cached.get("scale")==scale_:
		return cached
	var f := Game.font("bold")
	var n := roundi(25*scale_)
	var ns := roundi(16*scale_)
	var gap := ceilf(n*1.26)
	var header := ceilf(ns*1.35) if row.name!="" else 0.0
	var full := Fit.lines(f,row.text,n,room-40)
	var lines := PackedStringArray()
	# Protect the edge when Fit's last-word correction joins two long words.
	var widest := 0.0
	for part in full:
		if Fit.wide(f,part,n)>room-40 and part.contains(" "):
			var at := part.rfind(" ")
			lines.append(part.left(at))
			lines.append(part.substr(at+1))
		else:
			lines.append(part)
	for part in lines:
		widest = maxf(widest,Fit.wide(f,part,n))
	var name_size := Fit.size(Game.font("mono"),row.name,ns,room-92)
	var head_w := Fit.wide(Game.font("mono"),row.name,name_size)
	var count := mini(2,lines.size())
	var w := minf(room,maxf(180.0,maxf(widest+40,head_w+224)))
	var layout := {"room":room,"scale":scale_,"n":n,"ns":name_size,"lines":lines,"gap":gap,
		"head":header,"head_w":head_w,"size":Vector2(w,20+header+gap*count)}
	row._layout = layout
	return layout

static func baseline(safe: Rect2) -> float:
	return floorf(safe.end.y-safe.size.y*0.084)

static func paint(view: Control, safe: Rect2, row: Dictionary, layout: Dictionary, y: float,
		progress: float, alpha := 1.0, direction := Vector2.ZERO, hint := "") -> Rect2:
	if not Game.settings.subtitles or row.text=="":
		return Rect2()
	var box := Rect2(Vector2(roundf(safe.get_center().x-layout.size.x*0.5),y-layout.size.y),layout.size)
	var tint := Color(row.get("color",Game.CREAM),alpha)
	var f := Game.font("bold")
	var mono := Game.font("mono")
	var x := box.get_center().x
	var top := box.position.y+10
	var lines: PackedStringArray = layout.lines
	var start := 0
	var chars := 0
	var target := int(clampf(progress,0,1)*String(row.text).length())
	while start+2<lines.size():
		chars += lines[start].length()+lines[start+1].length()+2
		if target<chars:
			break
		start += 2
	view.draw_rect(box,Color(PANEL,PANEL.a*alpha))
	if row.name!="":
		var mid := Vector2(x,top+layout.head*0.5)
		var name_w := float(layout.head_w)*0.5
		var side := minf(35.0,box.size.x*0.5-name_w-20)
		if direction!=Vector2.ZERO:
			var c := mid-Vector2(name_w+21,0)
			view.draw_colored_polygon(PackedVector2Array([c+direction*10,c+direction.rotated(2.55)*8,c+direction.rotated(-2.55)*8]),tint)
		else:
			view.draw_line(mid-Vector2(name_w+side,0),mid-Vector2(name_w+10,0),Color(tint,alpha*0.58),2)
		view.draw_string(mono,Vector2(x-name_w,top+layout.head*0.78),row.name,HORIZONTAL_ALIGNMENT_LEFT,-1,layout.ns,tint)
		if hint=="":
			view.draw_line(mid+Vector2(name_w+10,0),mid+Vector2(name_w+side,0),Color(tint,alpha*0.58),2)
		else:
			var fs := Fit.size(mono,hint,roundi(layout.ns*0.82),box.size.x*0.5-name_w-18)
			view.draw_string(mono,Vector2(x+name_w+9,top+layout.head*0.74),hint,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,tint)
		top += layout.head
	for i in range(start,mini(start+2,lines.size())):
		var part := lines[i]
		var n := Fit.size(f,part,layout.n,box.size.x-30)
		var p := Vector2(x-Fit.wide(f,part,n)*0.5,top+layout.gap*0.78)
		view.draw_string(f,p,part,HORIZONTAL_ALIGNMENT_LEFT,-1,n,Color(PAPER,alpha))
		top += layout.gap
	Fit.mark("subtitle "+row.text,box,safe)
	return box
