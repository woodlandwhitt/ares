extends Node
## Controls: keyboard, mouse, gamepad and touch, gathered into one set of values the player reads each frame.

var touch_move := Vector2.ZERO        # from the stick: x right, y forward
var touch_look := Vector2.ZERO        # pixels dragged since it was last read
var touch_neck := 0.0                 # pixels dragged up on the neck slider since it was last read
var bot_neck := 0.0
var touch_active := false
var bot_move := Vector2.ZERO          # the test player's hands
var _mouse := Vector2.ZERO
var _held := {}
var _tapped := {}

const AXES := {"forward": [KEY_W, JOY_AXIS_LEFT_Y, -1], "back": [KEY_S, JOY_AXIS_LEFT_Y, 1], "left": [KEY_A, JOY_AXIS_LEFT_X, -1], "right": [KEY_D, JOY_AXIS_LEFT_X, 1],
	"look_up": [KEY_UP, JOY_AXIS_RIGHT_Y, -1], "look_down": [KEY_DOWN, JOY_AXIS_RIGHT_Y, 1], "look_left": [KEY_LEFT, JOY_AXIS_RIGHT_X, -1], "look_right": [KEY_RIGHT, JOY_AXIS_RIGHT_X, 1]}
const BUTTONS := {"jump": [KEY_SPACE, JOY_BUTTON_A], "use": [KEY_E, JOY_BUTTON_X], "radio": [KEY_R, JOY_BUTTON_Y], "ability": [KEY_F, JOY_BUTTON_B],
	"run": [KEY_SHIFT, JOY_BUTTON_LEFT_STICK], "thumb": [KEY_T, JOY_BUTTON_DPAD_UP], "pause": [KEY_ESCAPE, JOY_BUTTON_START], "hint": [KEY_H, JOY_BUTTON_DPAD_DOWN],
	"neck_up": [KEY_Q, JOY_BUTTON_RIGHT_SHOULDER], "neck_down": [KEY_Z, JOY_BUTTON_RIGHT_STICK],
	"pick1": [KEY_1, JOY_BUTTON_DPAD_LEFT], "pick2": [KEY_2, JOY_BUTTON_LEFT_SHOULDER], "pick3": [KEY_3, JOY_BUTTON_DPAD_RIGHT]}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in AXES:
		InputMap.add_action(a, 0.2)
		var k := InputEventKey.new()
		k.physical_keycode = AXES[a][0]
		InputMap.action_add_event(a, k)
		var j := InputEventJoypadMotion.new()
		j.axis = AXES[a][1]
		j.axis_value = AXES[a][2]
		InputMap.action_add_event(a, j)
	for a in BUTTONS:
		InputMap.add_action(a)
		var k := InputEventKey.new()
		k.physical_keycode = BUTTONS[a][0]
		InputMap.action_add_event(a, k)
		var j := InputEventJoypadButton.new()
		j.button_index = BUTTONS[a][1]
		InputMap.action_add_event(a, j)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		touch_active = true
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse += (e as InputEventMouseMotion).relative

func _process(_dt: float) -> void:
	for a in _tapped.keys():
		_tapped[a] -= 1
		if _tapped[a] < 0:
			_tapped.erase(a)

func move() -> Vector2:
	return (Vector2(Input.get_axis("left", "right"), Input.get_axis("back", "forward")) + touch_move + bot_move).limit_length(1.0)

func look(dt: float) -> Vector2:
	var v := _mouse * 0.0024 + touch_look * 0.0040
	v += Vector2(Input.get_axis("look_left", "look_right"), Input.get_axis("look_up", "look_down")) * 2.5 * dt
	_mouse = Vector2.ZERO
	touch_look = Vector2.ZERO
	if bool(Game.settings.gyro) and OS.has_feature("mobile"):
		var g := Input.get_gyroscope()
		v += Vector2(-g.x, -g.y) * dt * 0.9
	if bool(Game.settings.invert_y):
		v.y = -v.y
	return v * float(Game.settings.sensitivity)

## Metres of neck asked for this frame.
func neck(dt: float) -> float:
	var v := touch_neck * 0.0125 + (Input.get_axis("neck_down", "neck_up") + bot_neck) * 2.6 * dt
	touch_neck = 0.0
	return v

func held(a: String) -> bool:
	return Input.is_action_pressed(a) or _held.get(a, false)

func tapped(a: String) -> bool:
	if _tapped.has(a):
		_tapped.erase(a)
		return true
	return Input.is_action_just_pressed(a)

func press(a: String) -> void:
	_held[a] = true
	_tapped[a] = 3

func release(a: String) -> void:
	_held.erase(a)

func release_all() -> void:
	_held.clear()
	_tapped.clear()
	touch_move = Vector2.ZERO
	touch_look = Vector2.ZERO
	touch_neck = 0.0
	_mouse = Vector2.ZERO

func on_phone() -> bool:
	return OS.has_feature("mobile") or touch_active

func buzz(ms: int, amount := 0.5) -> void:
	if bool(Game.settings.vibration) and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, amount)
