class_name Snapper
extends Node
## Kepler's camera. They gave Kepler that camera to photograph the antenna. A square of paper comes out of the bottom with whatever you were
## looking at on it, and, after a while, somebody you weren't.
##
## The photographs are really taken: a second camera, for one frame. There's a layer of the world that only that camera can see.

signal took(what: String, n: int)

const SEEN := 1 << 19                      # what only shows up in photographs
const NAMES := {"camp": "Home", "frost": "Shy ice", "spoons": "Spoons", "devil": "Dancing", "star": "First star", "moon": "In a hurry", "sunset": "Blue", "home": "Home, small", "ship": "The Providence", "loaf": "Loaf",
	"arch": "A door for giants", "": "Nice, though"}

var level: Node
var shots: Array = []                      # {id, picture}
var nice := {}
var on := true
var _view: SubViewport
var _cam: Camera3D
var _ghost: HostBody
var _me: CrewBody
var _card: Control
var _up := 0.0
var _show := 0.0
var _age := 0.0
var _flash := 0.0
var _now: Dictionary = {}
var _busy := false
var _after := false

func setup(l: Node) -> void:
	level = l
	_view = SubViewport.new()
	_view.size = Vector2i(512, 512)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.msaa_3d = Viewport.MSAA_2X
	add_child(_view)
	_cam = Camera3D.new()
	_cam.fov = 44.0
	_cam.far = 6000.0
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.add_child(_cam)
	_cam.current = true
	level.player.cam.cull_mask &= ~SEEN
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	_card = Control.new()
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_paint)
	layer.add_child(_card)

func _only_in_pictures(n: Node3D) -> void:
	for g: Node in n.find_children("*", "", true, false):
		if g is GeometryInstance3D:
			g.layers = SEEN
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif g is Light3D:
			g.visible = false

## Where the ground is, round here.
func _ground(p: Vector3) -> Vector3:
	return level.look.on_ground(p.x, p.z)

func _process(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt * 4.5)
	_age += dt
	_show = maxf(0.0, _show - dt)
	_up = lerpf(_up, 1.0 if _show > 0.0 else 0.0, 1.0 - exp(-dt * 7.0))
	_card.visible = _up > 0.01 or _flash > 0.0
	if _card.visible:
		_card.queue_redraw()
	if on and not _busy and level.hud.playing and not get_tree().paused and Controls.tapped("photo"):
		snap()

## What's in the middle of it, if it's anything.
func _subject() -> String:
	var e: Vector3 = level.player.cam.global_position
	var f: Vector3 = -level.player.cam.global_basis.z
	var best := ""
	var bd := 0.955
	for l: Dictionary in level.lovely:
		if not l.on.call():
			continue
		var d := f.dot((level._where(l) - e).normalized())
		if d > bd:
			bd = d
			best = l.id
	return best

func snap() -> void:
	_busy = true
	var id := _subject()
	var new := id != "" and not nice.has(id)
	if new:
		nice[id] = true
	var n := nice.size()
	Sfx.ui("snap", -4.0)
	Controls.buzz(28, 0.6)
	_flash = 1.0
	_cam.global_transform = level.player.cam.global_transform
	_somebody(n if new else 0)
	await _expose()
	_out(NAMES.get(id, NAMES[""]))
	took.emit(id if new else "", n)
	await level.wait(0.9)
	_busy = false
	if new and n == 6:
		await level.wait(3.2)
		await _behind()

func _expose() -> void:
	var t: Texture2D = null
	if DisplayServer.get_name() != "headless":
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		t = ImageTexture.create_from_image(_view.get_texture().get_image())
	else:
		await get_tree().process_frame
	if _ghost:
		_ghost.visible = false
	if _me:
		_me.visible = false
	_now = {"picture": t, "name": ""}
	_up = 0.0
	_show = 0.0
	shots.append(_now)

func _out(name_: String) -> void:
	_now.name = name_
	_age = 0.0
	_show = 5.2
	Sfx.ui("eject", -10.0)

## The first couple are just photographs.
func _somebody(n: int) -> void:
	if n < 3 and not _after:
		return
	if _ghost == null:
		_ghost = HostBody.new()
		add_child(_ghost)
		_only_in_pictures(_ghost)
	var far: float = 1.15 if _after else {3: 19.0, 4: 9.0, 5: 4.4, 6: 2.3}.get(n, 0.0)
	_after = false
	if far <= 0.0:
		return
	var f := -_cam.global_basis.z
	f.y = 0.0
	f = f.normalized()
	var side := 0.0 if far < 2.0 else (0.20 if n % 2 == 1 else -0.22)
	var p := _cam.global_position + (f + f.cross(Vector3.UP) * side).normalized() * far
	_ghost.visible = true
	_ghost.global_position = _ground(p)
	# if that's off the edge of the picture, then it's wherever it has to be to be in it. There's nothing under it. You'd notice that second
	var head := _cam.global_transform.affine_inverse() * (_ghost.global_position + Vector3.UP * 1.72)
	var half := tan(deg_to_rad(_cam.fov * 0.5))
	if head.z > -0.3 or absf(head.y / -head.z) > half * 0.62 or far < 3.0:
		var x := side * 1.6 * half if far >= 2.0 else 0.0
		_ghost.global_position = _cam.global_transform * (Vector3(x, -half * (0.42 if far > 2.0 else 0.05), -1.0) * far) - Vector3.UP * 1.72
	var d := _cam.global_position - _ghost.global_position
	_ghost.rotation.y = atan2(-d.x, -d.z)
	_ghost.suit.gaze = _cam
	for i in 6:
		_ghost.suit._process(0.05)

## And then it takes one on its own.
func _behind() -> void:
	if not is_instance_valid(level.player) or level.stage > 3:
		return
	_busy = true
	await level.settled()
	var p: Player = level.player
	if _me == null:
		_me = CrewBody.make(String(p.who.id))
		add_child(_me)
		_only_in_pictures(_me)
	_me.visible = true
	_me.global_position = p.global_position
	_me.rotation.y = p.yaw
	_me.play("Idle", 0.7, 0.0)
	_me._process(0.1)
	var back := Basis(Vector3.UP, p.yaw) * Vector3(1.1, 0.0, 5.2)
	var at := _ground(p.global_position + back) + Vector3.UP * 1.74
	_cam.global_position = at
	_cam.look_at(p.global_position + Vector3.UP * 2.1)
	Sfx.ui("snap", -4.0)
	await _expose()
	_out("")
	_show = 8.0
	_after = true
	took.emit("me", 7)
	await level.wait(2.0)
	_busy = false

func _paint() -> void:
	var s := _card.size
	if _flash > 0.0:
		_card.draw_rect(Rect2(Vector2.ZERO, s), Color(1, 1, 1, _flash * (0.25 if bool(Game.settings.reduced_flash) else 0.75)))
	if _now.is_empty() or _up <= 0.01:
		return
	var w := minf(s.y * 0.40, 300.0)
	var h := w * 1.2
	var in_ := Fit.safe(_card)
	var c := Vector2(maxf(in_.position.x, 0.0) + w * 0.62 + 16.0, s.y * 0.40 + (1.0 - _up) * s.y)
	_card.draw_set_transform(c, -0.05 + 0.02 * sin(_age * 0.7), Vector2.ONE)
	_card.draw_rect(Rect2(-w * 0.5 + 5, -h * 0.5 + 8, w, h), Color(0, 0, 0, 0.35))
	_card.draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), Color("efe8d8"))
	var q := w * 0.88
	var r := Rect2(-q * 0.5, -h * 0.5 + w * 0.06, q, q)
	_card.draw_rect(r, Color("1a1512"))
	if _now.picture:
		var k := smoothstep(0.7, 3.4, _age)
		_card.draw_texture_rect(_now.picture, r, false, Color(lerpf(0.30, 1.04, k), lerpf(0.22, 0.98, k), lerpf(0.16, 0.90, k)))
		_card.draw_rect(r, Color(0.42, 0.30, 0.20, 0.75 * (1.0 - k)))
	var f := Game.font("text")
	var t: String = _now.name
	if t != "":
		var fs := Fit.size(f, t, int(w * 0.085), q)
		_card.draw_string(f, Vector2(-Fit.wide(f, t, fs) * 0.5, h * 0.5 - w * 0.075), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("3a2f28"))
	_card.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
