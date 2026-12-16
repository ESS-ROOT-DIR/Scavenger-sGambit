extends Control
## Touch, keyboard and gamepad for the 2D motor. Left: move stick.
## Right: a jump button (hold for height). No look, no attack; a 2D
## game adds its own action buttons the same way. Note the stick is
## two-dimensional: its y, and the pad's left Y, go into move_input
## even though the 2D motor only reads x, so pushing the stick
## diagonally shrinks the horizontal speed.

const Bindings := preload("res://addons/input/bindings.gd")

var motor: Node
var bindings: Resource

var _fingers := {}   # touch index -> role
var _origin := Vector2.ZERO
var _stick := Vector2.ZERO
var _jump_was := false

const STICK_RADIUS := 90.0

func _ready() -> void:
	if bindings == null:
		bindings = Bindings.new()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## The jump button sits 2x in landscape, 1x in portrait, like the 3D ones.
func buttons() -> Dictionary:
	var s := get_viewport_rect().size
	var f: float = UiScale.factor(s)
	return {
		"jump": [Vector2(s.x - 100 * f, s.y - 130 * f), 72.0 * f],
	}

func _stick_radius() -> float:
	return STICK_RADIUS * UiScale.factor(get_viewport_rect().size)

func _draw() -> void:
	var font := get_theme_default_font()
	var all := buttons()
	var f: float = UiScale.factor(get_viewport_rect().size)
	for name in all:
		var at: Vector2 = all[name][0]
		var r: float = all[name][1]
		draw_circle(at, r, Color(1, 1, 1, 0.3 if name in _fingers.values() else 0.14))
		draw_string(font, at + Vector2(-r, 7 * f), name.capitalize(), HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(22 * f))
	if "move" in _fingers.values():
		var sr := _stick_radius()
		draw_arc(_origin, sr, 0, TAU, 40, Color(1, 1, 1, 0.3), 3.0)
		draw_circle(_origin + _stick * sr, 36 * f, Color(1, 1, 1, 0.3))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_lift(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		if _fingers.get(event.index) == "move":
			_stick = ((event.position - _origin) / _stick_radius()).limit_length(1.0)
			queue_redraw()

func _press(index: int, at: Vector2) -> void:
	var all := buttons()
	for name in all:
		if at.distance_to(all[name][0]) <= all[name][1]:
			_fingers[index] = name
			if name == "jump":
				motor.press_jump()
			return
	var size := get_viewport_rect().size
	if at.x < size.x * 0.5 and at.y > size.y * 0.4 and not "move" in _fingers.values():
		_fingers[index] = "move"
		_origin = at

func _lift(index: int) -> void:
	match _fingers.get(index):
		"move":
			_stick = Vector2.ZERO
		"jump":
			motor.release_jump()
	_fingers.erase(index)

func _physics_process(_delta: float) -> void:
	var keys := Vector2(
		float(_key(bindings.key("move_right"))) - float(_key(bindings.key("move_left"))),
		0.0)
	motor.move_input = (keys + _pad(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y) + _stick).limit_length(1.0)
	var jump := _key(bindings.key("jump")) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	if jump != _jump_was:
		_jump_was = jump
		if jump:
			motor.press_jump()
		else:
			motor.release_jump()

func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)

func _pad(x: JoyAxis, y: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(0, x), Input.get_joy_axis(0, y))
	return v if v.length() > 0.2 else Vector2.ZERO
