extends Node
## The visor only. No campaign progress, live voice or hidden input required.
const Meter := preload("res://scripts/ui/stray_signal.gd")
class Room extends Level:
	var stage := -1

func _ready() -> void:
	Game.testing = true
	Game.progress = {"chapter":"aboard", "checkpoint":1, "done":{}, "heard":[], "ends":["launch"]}
	var bad := 0
	for id: String in Meter.WINDOWS:
		var room := Room.new()
		room.chapter = id
		add_child(room)
		room.base()
		room.player.set_physics_process(false)
		room.hud.playing = true
		var meter := room.hud.get_child(-1) as Meter
		await get_tree().process_frame
		if meter == null or meter.visible:
			bad += 1
			continue
		room.stage = Meter.WINDOWS[id]
		for frame in 4: await get_tree().process_frame
		if not meter.visible or is_inf(meter.bearing):
			bad += 1
			continue
		room.player.yaw = meter.bearing
		for frame in 84: await get_tree().process_frame
		var ok: bool = id in Game.progress.get("scraps", []) and not Radio.busy()
		print("  %s %s" % ["ok" if ok else "FAIL", id])
		if not ok: bad += 1
		room.queue_free()
		await get_tree().process_frame
	if not Patches.have("passenger"): bad += 1
	print("   FAILED %d" % bad if bad else "   all good")
	get_tree().quit(bad)
