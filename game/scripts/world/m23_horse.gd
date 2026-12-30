class_name M23Horse
extends Node3D
## Off the Dial: a horse from 1923 Meridian. The model is Quaternius' horse from "Ultimate Animated Animals" (CC0),
## packed for Ashfall: Meridian (models/m23/horse.glb), scaled to a real horse and coloured in a coat of the day.
## Here it stands on a lawn with nothing to eat, and only moves while somebody's on the air.

const S := 0.45
const COATS := [
	[Color(0.4, 0.21, 0.1), Color(0.3, 0.15, 0.07), Color(0.46, 0.27, 0.15), Color(0.16, 0.14, 0.12), Color(0.06, 0.05, 0.045), Color(0.1, 0.07, 0.05)],
	[Color(0.54, 0.28, 0.11), Color(0.44, 0.21, 0.08), Color(0.62, 0.37, 0.18), Color(0.24, 0.2, 0.16), Color(0.47, 0.23, 0.09), Color(0.2, 0.12, 0.08)],
	[Color(0.09, 0.085, 0.08), Color(0.07, 0.065, 0.06), Color(0.16, 0.15, 0.14), Color(0.12, 0.11, 0.1), Color(0.04, 0.04, 0.04), Color(0.08, 0.07, 0.06)],
	[Color(0.64, 0.62, 0.59), Color(0.5, 0.49, 0.47), Color(0.74, 0.73, 0.7), Color(0.26, 0.25, 0.24), Color(0.4, 0.39, 0.38), Color(0.24, 0.23, 0.22)]]
var ap: AnimationPlayer
var _want := "Idle"
var _still := false

static func make(coat: int) -> M23Horse:
	var h := M23Horse.new()
	var m := (load("res://models/m23/horse.glb") as PackedScene).instantiate() as Node3D
	m.scale = Vector3.ONE * S
	h.add_child(m)
	var mi := m.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var img := Image.create(16, 1, false, Image.FORMAT_RGB8)
	var c: Array = COATS[coat % COATS.size()]
	var cols := [c[0], c[1], c[2], c[3], c[4], c[5], Color(0.8, 0.78, 0.74), Color(0.02, 0.02, 0.02)]
	for i in 16:
		img.set_pixel(i, 0, cols[i] if i < cols.size() else Color(0.1, 0.07, 0.05))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.66
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.visibility_range_end = 110.0
	h.ap = m.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for a in h.ap.get_animation_list():
		h.ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	return h

func _play(want: String) -> void:
	for a in [want, want.to_lower(), "Idle"]:
		if ap.has_animation(a):
			ap.play(a, 0.4)
			return
	var list := ap.get_animation_list()
	if list.size() > 0:
		ap.play(list[0], 0.4)

## Head down, looking for grass on Mars.
func graze() -> void:
	_want = "Eating"
	if ap:
		_play(_want)

## The radio rule holds for horses: while the air's quiet, it doesn't move at all.
func _process(_dt: float) -> void:
	if ap == null:
		return
	var still := not Radio.busy()
	if still != _still:
		_still = still
		ap.speed_scale = 0.0 if still else 1.0
