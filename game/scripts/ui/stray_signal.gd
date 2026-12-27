extends Control
## An optional second frequency. Sweep the horizon, then hold still.
## Only the visor hears this channel. It never puts a voice on the air.

const WINDOWS := {"launch": 4, "mars": 1, "wreck": 5, "arrival": 0, "aboard": 2}
const SCRAPS := {
	"launch": "Cabin log, 06.59. Seven belts fastened. One fastened from outside.",
	"mars": "Boot test. Left sole split at the heel. Yours splits tomorrow.",
	"wreck": "Night watch. A dent in each pillow. On the underside.",
	"arrival": "Delivery receipt. Signed for by the person inside the box.",
	"aboard": "Passenger eight requests a window. All the windows face in."
}
var level: Node
var bearing := INF
var lock := 0.0
var age := 0.0
var beat := 0.0
var error := 0.0

static func listen(on: Node) -> void:
	if WINDOWS.has(on.chapter) and not on.chapter in Game.progress.get("scraps", []):
		var meter := new()
		meter.level = on
		on.hud.add_child(meter)

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false

func _process(dt: float) -> void:
	var h: Hud = level.hud
	var p: Player = level.player
	visible = not level.over and level.stage == WINDOWS[level.chapter] and h.playing and p.free and p.looking and not p.scripted and not h.reading() and h.choices.is_empty() and h.card.is_empty()
	if not visible:
		return
	age += dt
	if is_inf(bearing):
		bearing = p.yaw + [-1.0, 1.0].pick_random() * randf_range(0.95, 2.4)
		Sfx.ui("static", -19.0, 0.75)
	error = angle_difference(p.yaw, bearing)
	var near := absf(error) < 0.21
	lock = clampf(lock + dt * (0.82 if near else -1.6), 0.0, 1.0)
	beat -= dt
	if beat <= 0.0 and absf(error) < 0.7:
		beat = 0.35 + absf(error)
		Sfx.ui("tick", -17.0, 1.2 - absf(error))
	queue_redraw()
	if lock >= 1.0:
		var found: Array = Game.progress.get_or_add("scraps", [])
		found.append(level.chapter)
		Game.save()
		if found.size() == WINDOWS.size():
			Patches.give("passenger")
		Sfx.at("knock", p.cam.global_position + p.cam.global_basis.z, -5.0, 0.68)
		Controls.buzz(48, 0.45)
		h.tell("CH 8   •   %d/5     %s" % [found.size(), SCRAPS[level.chapter]], 7.0)
		queue_free()

func _draw() -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.095)
	var a := 1.0 if age < 13.0 or absf(error) < 0.72 else 0.44
	var ink := Color(Game.LISTENING, a)
	var label := "HOLD STILL" if absf(error) < 0.21 else ("TURN LEFT" if error > 0 else "TURN RIGHT")
	draw_rect(Rect2(c - Vector2(112, 26), Vector2(224, 49)), Color(Game.INK, a * 0.76))
	draw_string(Game.font("mono"), c - Vector2(108, 6), "CH 8   /   " + label, HORIZONTAL_ALIGNMENT_CENTER, 216, 16, ink)
	for i in range(-10, 11):
		var x := c.x + i * 9
		draw_line(Vector2(x, c.y + 3), Vector2(x, c.y + (13 if i % 5 == 0 else 8)), Color(ink, a * 0.6), 2)
	draw_circle(c + Vector2(-error * 90.0 / PI, 7), 4, ink)
	draw_rect(Rect2(c + Vector2(-100, 17), Vector2(200 * lock, 3)), Game.GREEN)
