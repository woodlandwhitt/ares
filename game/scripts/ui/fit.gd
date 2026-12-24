class_name Fit
extends RefCounted
## Words that stay where they can be read: inside the screen, clear of the camera hole, and small enough for their space.

static var log_: Array = []               # when it's being checked: [what, rect, bounds]
static var checking := false
static var _safe := Rect2()
static var _safe_t := -9999

## The part of a control that isn't under a phone's camera or its rounded corners.
static func safe(c: Control) -> Rect2:
	var r := Rect2(Vector2.ZERO, c.size)
	if OS.has_feature("mobile"):
		if Time.get_ticks_msec() - _safe_t > 1000:
			_safe_t = Time.get_ticks_msec()
			var win := Vector2(DisplayServer.window_get_size())
			var s := Rect2(DisplayServer.get_display_safe_area())
			s.position -= Vector2(DisplayServer.window_get_position())
			_safe = Rect2(s.position / win, s.size / win) if win.x > 0 and win.y > 0 and s.size.x > win.x * 0.5 else Rect2(0, 0, 1, 1)
		r = r.intersection(Rect2(_safe.position * c.size, _safe.size * c.size))
	return r.grow_individual(-14, -6, -14, -6)

static func wide(f: Font, s: String, n: int) -> float:
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x

## The biggest it can be, up to what's wanted, and still fit.
static func size(f: Font, s: String, want: int, room: float, least := 9) -> int:
	var w := wide(f, s, want)
	return want if w <= room else maxi(least, int(floor(want * room / w)))

static func lines(f: Font, s: String, n: int, room: float) -> PackedStringArray:
	var o := PackedStringArray()
	for para in s.split("\n"):
		var cur := ""
		for w in para.split(" "):
			var t := (cur + " " + w).strip_edges()
			if cur != "" and wide(f, t, n) > room:
				o.append(cur)
				cur = w
			else:
				cur = t
		o.append(cur)
	# no word left alone on the last line
	if o.size() > 1 and not o[-1].contains(" ") and o[-2].count(" ") > 2:
		var k := o[-2].rfind(" ")
		o[-1] = o[-2].substr(k + 1) + " " + o[-1]
		o[-2] = o[-2].substr(0, k)
	return o

## Lettering on something in the world: no wider than what it's written on, and clean from an angle.
static func label(l: Label3D, wide_: float) -> Label3D:
	var w := l.font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size
	if w > wide_:
		l.pixel_size *= wide_ / w
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return l

static func mark(what: String, r: Rect2, inside: Rect2) -> void:
	if not checking:
		return
	var f := Engine.get_process_frames()
	count += 1
	if not inside.grow(1.5).encloses(r):
		var k := "OUT   %s" % what
		if not _told.has(k):
			_told[k] = true
			print("%s  %s of %s" % [k, r, inside])
	if f != _frame:
		_frame = f
		log_.clear()
	for q: Array in log_:
		if q[2] == inside and q[0] != what and r.grow(-3.0).intersects((q[1] as Rect2).grow(-3.0)):
			var k := "OVER  %s | %s" % [q[0], what]
			if not _told.has(k):
				_told[k] = true
				print("%s  %s %s" % [k, q[1], r])
	log_.append([what, r, inside])

static var count := 0
static var _told := {}
static var _frame := -1
