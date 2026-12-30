extends Control
const UiScaleRule := preload("res://addons/ui_scale/ui_scale.gd")
## Touch, keyboard and gamepad for the 2D motor. Left: move stick.
## Right: a jump button (hold for height). No look, no attack; a 2D
## game adds its own action buttons the same way. Note the stick is
## two-dimensional: its y, and the pad's left Y, go into move_input
## even though the 2D motor only reads x, so pushing the stick
## diagonally shrinks the horizontal speed.
##
## Junk cannot script-error or poison the drive: a null,
## impostor or freed motor is simply not called, an impostor
## bindings reads the shipped defaults, and a junk press,
## drag or stick value reads inert instead of NAN.

const Bindings := preload("res://addons/input/bindings.gd")

var motor: Node
var bindings: Resource

var _fingers := {}   # touch index -> role
var _origin := Vector2.ZERO
var _stick := Vector2.ZERO
var _jump_was := false
var _default_bindings: Resource

const STICK_RADIUS := 90.0

func _ready() -> void:
	if bindings == null:
		bindings = Bindings.new()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Only a live motor that has the method gets called.
func _motor_ok(method: String) -> bool:
	return is_instance_valid(motor) and motor.has_method(method)

## The bindings actually read: an impostor/freed bindings
## reads the shipped defaults, never script-errors.
func _bindings() -> Resource:
	if is_instance_valid(bindings) and bindings.has_method("key"):
		return bindings
	if _default_bindings == null:
		_default_bindings = Bindings.new()
	return _default_bindings

func _key_for(action: String) -> Key:
	var raw: Variant = _bindings().key(action)
	if typeof(raw) in [TYPE_INT, TYPE_FLOAT] 			and is_finite(float(raw)):
		var k := int(raw)
		if k > 0 and k < 5000000:
			return k as Key
	return KEY_NONE

## The jump button sits 2x in landscape, 1x in portrait, like the 3D ones.
func buttons() -> Dictionary:
	if not is_inside_tree():
		return {}
	var s := get_viewport_rect().size
	var f: float = UiScaleRule.factor(s)
	return {
		"jump": [Vector2(s.x - 100 * f, s.y - 130 * f), 72.0 * f],
	}

func _stick_radius() -> float:
	var r := STICK_RADIUS * UiScaleRule.factor(
		get_viewport_rect().size)
	return r if is_finite(r) and r > 0.0 else STICK_RADIUS

func _draw() -> void:
	var font := get_theme_default_font()
	var all := buttons()
	var f: float = UiScaleRule.factor(get_viewport_rect().size)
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
		if _fingers.get(event.index) == "move" 				and event.position.is_finite():
			var next: Vector2 = ((event.position - _origin)
				/ _stick_radius()).limit_length(1.0)
			# A junk drag is inert; the stick keeps its value.
			if next.is_finite():
				_stick = next
			queue_redraw()

func _press(index: int, at: Vector2) -> void:
	if not at.is_finite() or not is_inside_tree():
		return
	var all := buttons()
	for name in all:
		if at.distance_to(all[name][0]) <= all[name][1]:
			_fingers[index] = name
			if name == "jump" and _motor_ok("press_jump"):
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
			if _motor_ok("release_jump"):
				motor.release_jump()
	_fingers.erase(index)

func _physics_process(_delta: float) -> void:
	var keys := Vector2(
		float(_key(_key_for("move_right")))
			- float(_key(_key_for("move_left"))),
		0.0)
	# A poisoned stick reads still, never NAN into the motor.
	var stick := Vector2(
		0.0 if is_nan(_stick.x) else clampf(_stick.x, -1.0, 1.0),
		0.0 if is_nan(_stick.y) else clampf(_stick.y, -1.0, 1.0))
	if is_instance_valid(motor) and "move_input" in motor:
		motor.move_input = (keys
			+ _pad(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
			+ stick).limit_length(1.0)
	var jump := _key(_key_for("jump")) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	if jump != _jump_was:
		_jump_was = jump
		if jump:
			if _motor_ok("press_jump"):
				motor.press_jump()
		else:
			if _motor_ok("release_jump"):
				motor.release_jump()

func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)

func _pad(x: JoyAxis, y: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(0, x), Input.get_joy_axis(0, y))
	return v if v.length() > 0.2 else Vector2.ZERO
