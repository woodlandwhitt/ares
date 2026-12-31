extends Node
## Film a robot: strip OUTDIR robot SECONDS [most]. The game runs dark between pictures, so a whole chapter takes a minute or two.
var out := ""
var every := 4.0
var most := 90
var n := 0
var t := 0.0
var busy := false
var last := 0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	every = float(a[2])
	if a.size() > 3:
		most = int(a[3])
	Game.testing = true
	Controls.touch_active = OS.has_environment("TOUCH")
	if OS.has_environment("FILMS"):
		Game.set_meta("films", true)
	_dark(true)
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(load("res://tests/%s.tscn" % a[1]).instantiate())

func _process(dt: float) -> void:
	t += dt
	if not busy:                                    # starting up turns it back on
		_dark(true)
	if busy or t < every:
		return
	t = 0.0
	busy = true
	var a := Time.get_ticks_msec()
	var up: Array = []
	if OS.has_environment("CLEAN"):
		up = get_tree().root.find_children("*", "CanvasLayer", true, false).filter(func(c): return c.visible)
		for c: CanvasLayer in up:
			c.visible = false
	_dark(false)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [out, n], 0.90)
	for c: Variant in up:
		if is_instance_valid(c):
			c.visible = true
	_dark(true)
	print("pic %d  %d ms, dark for %d ms  drawn %d" % [n, Time.get_ticks_msec() - a, a - last, Engine.get_frames_drawn()])
	last = Time.get_ticks_msec()
	n += 1
	busy = false
	if n >= most:
		get_tree().quit()

func _dark(yes: bool) -> void:
	RenderingServer.render_loop_enabled = not yes
	RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_DISABLED if yes else RenderingServer.VIEWPORT_UPDATE_ALWAYS)
