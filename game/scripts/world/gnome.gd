class_name Gnome
extends Node3D
## He was on the lawn, next to the fence, in nineteen fifty-something. There's no explanation for the rest of it.

const AT := {
	"backyard": [Vector3(-7.9, 0, 3.2), 0.0, "That's the gnome. He lives here."],
	"mars": [Vector3(-22.4, 9, -21.2), 0.7, "You know that gnome."],
	"wreck": [Vector3(8.8, 2, 7.6), 2.4, "There's a garden gnome in here. Nobody's going to believe you."],
	"deck": [Vector3(4.4, 2, 37.2), 1.2, "He hasn't said a word the whole time. He's better at this than you are."],
	"arrival": [Vector3(-2.4, 9, 0.8), 2.6, "One garden gnome. It isn't on the manifest."],
	"climb": [Vector3.INF, 0.4, "There's somebody little up here. He's got the best spot."],
	"hush": [Vector3(-8.2, 9, -57.0), 0.8, "a gnome?? a GNOME?? why is there a"],
	"bones": [Vector3(9.9, 10.42, 17.5), -1.9, "Ceramic. Early period. Smug."],
	"actual": [Vector3(-8.4, 2, 27.6), 1.5, "Him again."],
	"basin": [Vector3.INF, 0.0, ""]}

static func found() -> Array:
	return Game.progress.get_or_add("gnomes", [])

static func seen(ch: String) -> void:
	if not ch in found():
		found().append(ch)
		Game.save()
	if found().size() >= AT.size():
		Patches.give("gnomes")

## Put him out. Called when a chapter's had a moment to get itself built.
static func hide_in(level: Node, on: Node3D = null) -> void:
	var ch: String = level.chapter
	if not AT.has(ch) or ch == "basin":
		return
	var p: Vector3 = AT[ch][0]
	if ch == "climb":
		p = level.look.way(138.0, -14.0) + Vector3.UP * 4.0
	if ch != "backyard" and ch != "bones":
		await level.get_tree().physics_frame
		if not is_instance_valid(level) or not level.is_inside_tree():
			return
		var r: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3.UP * 14.0, 1))
		if r:
			p = r.position
		elif level.get("look") and level.look.has_method("on_ground"):
			p = level.look.on_ground(p.x, p.z)
		else:
			return
	var where: Node3D = on if on else level
	if ch != "backyard":                              # he's already out there
		var g := Props.put(where, "gnome", p, AT[ch][1], 0.8, 60.0)
		g.name = "Gnome"
	Thing.put(where, p + Vector3.UP * 0.32, "Look at the gnome", func():
		Sfx.at("tick", p + Vector3.UP * 0.4, -4.0, 0.6)
		var new := not ch in found()
		seen(ch)
		level.hud.tell("%s%s" % [AT[ch][2], "   (%d of %d)" % [found().size(), AT.size()] if new and found().size() > 1 else ""], 5.0), 2.4)
