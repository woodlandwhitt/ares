class_name StarChart
extends Binder
## The chart screwed to the antenna's desk. The first crew drew it, and named things after what they missed.
## You hold it like the binder: drag it, pinch it. Then you look up and count.

const NIGHT := Color("141b2e")
const CHALK := Color("e9e2cf")
const X0 := -56.0                         # degrees across, and up, that it covers
const X1 := 60.0
const Y0 := 8.0
const Y1 := 58.0

func _ready() -> void:
	super()
	tabs = []
	last = 0

func _flat() -> bool:
	return true

func _at(s: Array) -> Vector2:
	return Vector2(remap(float(s[0]), X0, X1, 70, W - 70), remap(float(s[1]), Y0, Y1, H - 150, 130))

func _print() -> void:
	for i in 8:
		face.draw_rect(Rect2(-14 - i * 5, -10 - i * 3, W + 28 + i * 10, H + 28 + i * 9), Color(0, 0, 0, 0.055))
	face.draw_rect(Rect2(-10, -10, W + 20, H + 20), Color("8d8c88"))
	face.draw_rect(Rect2(0, 0, W, H), NIGHT)
	var b := Game.font("bold")
	var text := Game.font("text")
	_t(b, 60, 74, "THE SKY FROM THE RIDGE, AT SUNDOWN", 44, CHALK)
	_t(text, W - 560, 74, "Drawn by Pruitt. Named by everybody.", 28, Color(CHALK, 0.6), 500, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 5:
		var y := remap(10.0 + i * 10.0, Y0, Y1, H - 150, 130)
		face.draw_dashed_line(Vector2(60, y), Vector2(W - 60, y), Color(CHALK, 0.10), 1.5, 8.0)
	for g: Array in [[ClimbLook.KETTLE, "THE KETTLE", [[0, 1], [1, 2], [2, 3], [3, 0], [1, 4]], Vector2(-60, 120)], [ClimbLook.WALK, "THE LONG WALK HOME", [[0, 1], [1, 2], [2, 3], [3, 4]], Vector2(10, 74)],
			[ClimbLook.DOG, "MARSH'S DOG", [[0, 1], [1, 2], [2, 3]], Vector2(-30, -44)], [ClimbLook.HAT, "OKAFOR'S HAT", [[0, 1], [1, 2]], Vector2(-20, 62)]]:
		var s: Array = g[0]
		for l: Array in g[2]:
			var p := _at(s[l[0]])
			var q := _at(s[l[1]])
			var d := (q - p).normalized() * 16.0
			face.draw_line(p + d, q - d, Color(CHALK, 0.45), 2.5, true)
		_t(b, _at(s[0]).x + g[3].x, _at(s[0]).y + g[3].y, g[1], 26, Color("d9a45e"))
	for s: Array in ClimbLook.charted():
		var p := _at(s)
		var r := 4.0 + 5.0 * float(s[2])
		face.draw_circle(p, r, CHALK, true, -1.0, true)
		for k in 4:
			var d := Vector2.from_angle(k * PI * 0.5 + 0.2) * r * 2.3
			face.draw_line(p + d * 0.5, p + d, Color(CHALK, 0.7), 2.0, true)
	# the ground, and where the sun goes
	var pts := PackedVector2Array([Vector2(0, H), Vector2(0, H - 96)])
	for i in 41:
		pts.append(Vector2(W * i / 40.0, H - 96 - 18.0 * sin(i * 0.8) * sin(i * 0.31) - (26.0 if i > 25 and i < 32 else 0.0)))
	pts.append(Vector2(W, H))
	face.draw_colored_polygon(pts, Color("3a2219"))
	var sx := remap(0.0, X0, X1, 70, W - 70)
	face.draw_circle(Vector2(sx, H - 74), 13, Color("9cc4e0"), true, -1.0, true)
	_t(b, sx - 160, H - 28, "SUNSET.  CAMP'S UNDER IT", 24, CHALK, 320, HORIZONTAL_ALIGNMENT_CENTER)
	for c in [Vector2(26, 26), Vector2(W - 26, 26), Vector2(26, H - 26), Vector2(W - 26, H - 26)]:
		face.draw_circle(c, 11, Color("a9a8a3"), true, -1.0, true)
		face.draw_line(c - Vector2(7, 5), c + Vector2(7, 5), Color("4a4945"), 3.0, true)
