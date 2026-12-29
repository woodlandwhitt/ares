extends "res://scripts/world/reel.gd"
## The cabin and the actors stay in place. Each reverse angle is framed
## from the seated head or buckle in this particular ship.
var cast := {}
var belts := {}
var section: String
var saved := {}

func play_in(level: Level, scene: String, actors: Dictionary, restraints: Dictionary) -> void:
	section = scene
	cast = actors
	belts = restraints
	var looking := level.player.looking
	var playing := level.hud.playing
	var draw := level.hud.draw_.visible
	var visor := level.hud.visor.visible
	var visible_ := level.player.visible
	Controls.release_all()
	level.player.looking = false
	level.player.visible = false
	level.hud.playing = false
	level.hud.draw_.hide()
	level.hud.visor.hide()
	for k in cast:
		var b: CrewBody = cast[k]
		saved[k] = [b.gaze,b.droop,b.aims.duplicate(true)]
	level.add_child(self)
	await finished
	level.player.cam.current = true
	for k in saved:
		var b: CrewBody = cast[k]
		b.stop_speaking()
		b.gaze = saved[k][0]
		b.droop = saved[k][1]
		b.aims = saved[k][2]
	level.player.visible = visible_
	level.player.looking = looking
	level.hud.subs.clear()
	level.hud.caps.clear()
	level.hud.draw_.visible = draw
	level.hud.visor.visible = visor
	level.hud.playing = playing
	Controls.release_all()
	queue_free()

func _head(k: String) -> Vector3:
	var rig: Skeleton3D = cast[k].skel
	return to_local(rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Head")).origin)

func _close(k: String, eye: Vector3, width: float, id: String, lower := .065, hold := .0) -> void:
	var focus := _head(k)-Vector3.UP*lower
	var from := focus+eye
	shots.append([from,from.lerp(focus,.058),focus,width,hold,id,""])

func _ready() -> void:
	cam.near = .027
	match section:
		"check":
			header = "ARES    /    CABIN CHECK"
			var release: Vector3 = to_local(belts.nibs.to_global(belts.nibs.latch))
			shots.append([release+Vector3(.042,.084,-.183),release+Vector3(.023,.082,-.154),release,38,.86,"",""])
			_close("nibs",Vector3(-.15,.04,-.58),45,"rig01")
			_close("reg",Vector3(.19,.02,-.69),42,"rig02")
			_close("ares",Vector3(-.38,.065,-.627),51,"rig03",.017)
			_close("reg",Vector3(.16,.018,-.60),46,"rig04",.025)
			_close("nibs",Vector3(-.12,.00,-.49),37,"",.024,.92)
		"climb":
			header = "ARES    /    POWERED ASCENT"
			_close("buttons",Vector3(-.15,.025,-.75),48,"rig05")
			var reply: Array = {"o09":["rig08","rig09"],"o10":["rig10","rig11"]}.get(Game.progress.done.get("press_reply",""),["rig06","rig07"])
			_close("ares",Vector3(-.345,-.037,-.64),48,reply[0],.015)
			_close("buttons",Vector3(-.08,.017,-.674),42,reply[1],.04)
			_close("gary",Vector3(.306,.05,-.525),47,"",.056,.91)
		"branch":
			header = "ASCENT STAGE    /    SIX SEATS"
			_close("zebra",Vector3(.39,.042,-.84),44,"rig12",.026)
			_close("gary",Vector3(.45,.063,.79),42,"rig13")
			var at := _head("kepler")
			_close("kepler",Vector3(.35,1.45,-.69)-at,52,"rig14",.014)
			_close("buttons",Vector3(-.76,.038,.32),42,"rig15")
			_close("gary",Vector3(.36,.061,.64),39,"rig16",.044)
			_close("zebra",Vector3(.38,.067,-.735),42,"",.005,.76)
	roll()

func cut() -> void:
	# Let the reverse angle hold on the listener after the punchline.
	if line!="" and cast.has(Voice.lines[line].who):
		var speaker: CrewBody = cast[Voice.lines[line].who]
		speaker.gaze = to_global(shots[shot][0])
	match line:
		"rig01":
			cast.nibs.gaze = belts.nibs.to_global(belts.nibs.latch)
			cast.nibs.droop = -.55
		"rig02":
			cast.nibs.aims.l = [Vector3(-.73,.24,-.4),Vector3(-.1,.91,-.3),1.0]
			cast.nibs.aims.r = [Vector3(.73,.24,-.4),Vector3(.1,.91,-.3),1.0]
			cast.nibs.gaze = to_global(_head("reg"))
		"rig04":
			cast.nibs.gaze = to_global(shots[-1][0])
			cast.reg.droop = -.23
		"rig05":
			cast.buttons.droop = -.15
			cast.buttons.aims.r = [Vector3(.48,-.29,-.79),Vector3(.16,.93,-.32),.86]
		"rig07","rig09","rig11":
			cast.buttons.aims.erase("r")
			cast.gary.gaze = to_global(shots[-1][0])
		"rig13":
			cast.gary.aims.r = [Vector3(.54,-.24,-.73),Vector3(.28,.91,-.29),.94]
		"rig16":
			cast.gary.droop = -.32
			cast.zebra.gaze = to_global(shots[-1][0])
		"":
			if section=="check":
				if shot==0:
					cue("latch",-10)
				else:
					cast.nibs.droop = -.78
			elif section=="climb":
				cast.gary.droop = .29
			else:
				cast.zebra.droop = .28
