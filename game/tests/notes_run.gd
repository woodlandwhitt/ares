extends "res://tests/basin_run.gd"
const Notes := preload("res://scripts/ui/field_notes.gd")
func _ready() -> void:
	Game.testing = true
	Game.progress = {"chapter":"launch","done":{},"ends":[],"said":[],"heard":[],"back":{},"bones":0}
	for i in 2:
		Game.settings.text_size = 1.0 if i==0 else 2.0
		Game.progress.done = {"lost_reg":i==1,"lost_nibs":i==1,"lost_kepler":i==1,"told_odds":i==0,"told_door":i==0}
		for key: String in Notes.CARDS:
			var sheet := Notes.new()
			add_child(sheet)
			sheet.open(key)
			await tick(0.4)
			check(get_tree().paused and sheet.menu.items.size()==3,"read "+key)
			# Use the normal menu callback on the dummy renderer.
			sheet.menu._go(i)
			var written: String = Game.progress.field_notes.get(key,"")
			check(written==Notes.CARDS[key][i+3][0] and sheet.response!="","file "+key+" / "+written)
			await tick(0.4)
			sheet.menu._go(0)
			check(not get_tree().paused,"release input "+key)
			Game.progress = JSON.parse_string(JSON.stringify(Game.progress))
			await get_tree().process_frame
	var stamp: String = Game.progress.journal.launch
	var sheet := Notes.new()
	add_child(sheet)
	sheet.open("launch")
	await tick(0.35)
	sheet.menu._go(2)
	check(Game.progress.journal.launch==stamp and Game.progress.journal.size()==8,"closing preserves the last choice")
	check(Notes.account("bones",Game.progress.done,{}).begins_with("Reg hasn't"),"lost crew branch")
	check(Game.progress.done.lost_reg and Game.progress.done.lost_kepler and Game.progress.done.lost_nibs,"no crew status overwritten")
	get_tree().quit(1 if bad else 0)
