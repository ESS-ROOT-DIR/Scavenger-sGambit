extends Control
const UiScaleRule := preload("res://addons/ui_scale/ui_scale.gd")
const FatSlider := preload(
	"res://addons/fat_slider/fat_slider.gd")
const FatScrollbar := preload(
	"res://addons/fat_scrollbar/fat_scrollbar.gd")
## The gamepad remap panel, Hero BindingsUI pattern: bind(pad),
## open(), close(), one row per action with its current control.
## Tap a control button, press a pad button (or pull a trigger)
## to remap. Capture cancels with Esc or the Cancel button and
## leaves the mapping untouched. A control already driving
## another action refuses plainly and offers Swap; nothing
## changes until Swap is tapped. Every accepted change saves
## user://gamepad.json at once and emits changed so the caller
## re-applies InputMap live. Defaults restores GamepadLayout
## defaults (bindings and deadzone) and saves. Junk
## cannot crash or void it: null/impostor binds unbind
## and disarm capture, junk actions never arm or swap,
## junk controls read Unbound, NAN deadzone reads the
## default, and bind/open/capture before _ready is
## honoured once ready.

signal closed
signal changed

const GamepadLayout := preload("res://addons/input/gamepad_layout.gd")
const InputCompliance := preload("res://addons/input/input_compliance.gd")

const CONTROL_NAMES := {
	"a": "A", "b": "B", "x": "X", "y": "Y", "back": "Back",
	"start": "Start", "left_stick_click": "L3",
	"right_stick_click": "R3", "lb": "LB", "rb": "RB",
	"dpad_up": "D-Up", "dpad_down": "D-Down",
	"dpad_left": "D-Left", "dpad_right": "D-Right",
	"lt": "LT", "rt": "RT",
}

var _pad: RefCounted
var _list: VBoxContainer
var _panel: PanelContainer
var _box: VBoxContainer
var _feedback: Label
var _swap_button: Button
var _cancel_button: Button
var _deadzone: HSlider
var _waiting: String = ""
var _pending_swap: Dictionary = {}
var _opened := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = _opened
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	FatScrollbar.apply(scroll)
	_panel.add_child(scroll)
	var box := VBoxContainer.new()
	_box = box
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var back := Button.new()
	back.name = "Back"
	back.text = "< Back"
	back.pressed.connect(close)
	header.add_child(back)
	var title := Label.new()
	title.name = "Title"
	title.text = "Gamepad"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_feedback = Label.new()
	_feedback.name = "Feedback"
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_feedback)
	_swap_button = Button.new()
	_swap_button.name = "Swap"
	_swap_button.text = "Swap"
	_swap_button.visible = false
	_swap_button.pressed.connect(_confirm_swap)
	box.add_child(_swap_button)
	_cancel_button = Button.new()
	_cancel_button.name = "CancelCapture"
	_cancel_button.text = "Cancel (Esc)"
	_cancel_button.visible = false
	_cancel_button.pressed.connect(cancel_capture)
	box.add_child(_cancel_button)
	_list = VBoxContainer.new()
	_list.name = "List"
	box.add_child(_list)
	var dz_row := HBoxContainer.new()
	box.add_child(dz_row)
	var dz_label := Label.new()
	dz_label.text = "Stick deadzone"
	dz_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dz_row.add_child(dz_label)
	_deadzone = HSlider.new()
	_deadzone.name = "Deadzone"
	_deadzone.min_value = 0.0
	_deadzone.max_value = 0.4
	_deadzone.step = 0.01
	_deadzone.custom_minimum_size = Vector2(240, 0)
	FatSlider.apply(_deadzone)
	_deadzone.value_changed.connect(_on_deadzone_changed)
	dz_row.add_child(_deadzone)
	var defaults := Button.new()
	defaults.name = "Defaults"
	defaults.text = "Reset to Defaults"
	defaults.pressed.connect(reset_defaults)
	box.add_child(defaults)
	var close_button := Button.new()
	close_button.name = "Close"
	close_button.text = "Close"
	close_button.pressed.connect(close)
	box.add_child(close_button)
	_apply_scale()
	get_viewport().size_changed.connect(_apply_scale)
	_sync_capture_ui()
	_refresh()

static func _valid(pad: RefCounted) -> bool:
	return pad != null and is_instance_valid(pad) \
		and pad.get("bindings") is Dictionary \
		and pad.has_method("control_for") \
		and pad.has_method("remap") \
		and pad.has_method("reset_bindings") \
		and pad.has_method("set_deadzone") \
		and pad.has_method("to_dict")

func _disarm() -> void:
	_waiting = ""
	_pending_swap = {}
	if _swap_button != null:
		_swap_button.visible = false
	if _cancel_button != null:
		_cancel_button.visible = false

func _sync_capture_ui() -> void:
	if _cancel_button != null:
		_cancel_button.visible = _waiting != ""
	if _feedback != null and _waiting != "":
		_feedback.text = "Press a button for %s... (Esc cancels)" \
			% _waiting.capitalize()

func bind(pad: RefCounted) -> void:
	_pad = pad if _valid(pad) else null
	_disarm()
	_refresh()

func open() -> void:
	_opened = true
	visible = true
	# Reopening disarms a stale capture, like BindingsUI: a
	# capture armed before a tab switch must not remap
	# silently on the next pad press.
	_disarm()
	_refresh()

func close() -> void:
	_opened = false
	visible = false
	_disarm()
	closed.emit()

func waiting_action() -> String:
	return _waiting

func feedback_text() -> String:
	return _feedback.text if _feedback != null else ""

func start_capture(action: String) -> void:
	if not _valid(_pad) \
			or action not in GamepadLayout.ACTIONS:
		return
	_waiting = action
	_pending_swap = {}
	if _swap_button != null:
		_swap_button.visible = false
	_sync_capture_ui()
	_refresh()

## Cancel leaves the mapping exactly as it was. No save, no
## changed signal.
func cancel_capture() -> void:
	if _waiting == "":
		return
	_waiting = ""
	if _cancel_button != null:
		_cancel_button.visible = false
	if _feedback != null:
		_feedback.text = "Cancelled. Nothing changed."
	_refresh()

func reset_defaults() -> void:
	if not _valid(_pad):
		return
	_pad.reset_bindings()
	_disarm()
	InputCompliance.save_pad(_pad)
	if _feedback != null:
		_feedback.text = "Gamepad defaults restored."
	changed.emit()
	_refresh()

func _confirm_swap() -> void:
	var action := str(_pending_swap.get("action", ""))
	var control := str(_pending_swap.get("control", ""))
	_disarm()
	if not _valid(_pad) \
			or action not in GamepadLayout.ACTIONS \
			or control not in GamepadLayout.CONTROLS:
		return
	_accept(_pad.remap(action, control, true))

func _accept(result: Dictionary) -> void:
	if not _valid(_pad):
		return
	InputCompliance.save_pad(_pad)
	if _feedback != null:
		_feedback.text = str(result.get("feedback", ""))
	changed.emit()
	_refresh()

func _on_deadzone_changed(value: float) -> void:
	if not _valid(_pad) or not visible or is_nan(value):
		return
	_pad.set_deadzone(clampf(value, 0.0, 0.4),
		_pad.deadzone_outer, _pad.curve)
	InputCompliance.save_pad(_pad)
	changed.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _waiting == "":
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_ESCAPE:
		cancel_capture()
		get_viewport().set_input_as_handled()
		return
	var control := ""
	if event is InputEventJoypadButton and event.pressed:
		control = _control_for_button(int(event.button_index))
	elif event is InputEventJoypadMotion and event.axis_value > 0.5:
		control = _control_for_axis(int(event.axis))
	if control == "":
		return
	get_viewport().set_input_as_handled()
	var action := _waiting
	_waiting = ""
	if _cancel_button != null:
		_cancel_button.visible = false
	if not _valid(_pad) \
			or action not in GamepadLayout.ACTIONS:
		return
	var result: Dictionary = _pad.remap(action, control)
	if bool(result.get("ok", false)):
		_accept(result)
	elif str(result.get("reason", "")) == "conflict":
		# Conflict: refuse plainly, change nothing, offer swap.
		_pending_swap = {"action": action, "control": control}
		if _feedback != null:
			_feedback.text = "%s Tap Swap to trade, or pick another button." \
				% str(result.get("feedback", ""))
		if _swap_button != null:
			_swap_button.text = "Swap %s with %s" % [
				action.capitalize(),
				str(result.get("conflict_with", "")).capitalize()]
			_swap_button.visible = true
		_refresh()
	else:
		if _feedback != null:
			_feedback.text = str(result.get("feedback", ""))
		_refresh()

func _control_for_button(button_index: int) -> String:
	for control in GamepadLayout.BUTTON_INDEX:
		if int(GamepadLayout.BUTTON_INDEX[control]) == button_index:
			return control
	return ""

func _control_for_axis(axis: int) -> String:
	for control in ["lt", "rt"]:
		if int(GamepadLayout.AXIS_INDEX[control]) == axis:
			return control
	return ""

func _refresh() -> void:
	if _list == null:
		return
	for child in _list.get_children():
		child.queue_free()
	if not _valid(_pad):
		_apply_scale()
		return
	for action in GamepadLayout.ACTIONS:
		var row := HBoxContainer.new()
		_list.add_child(row)
		var label := Label.new()
		label.text = action.capitalize()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(label)
		var button := Button.new()
		button.name = "Pad_" + action
		var control := str(_pad.control_for(action))
		button.text = "Press a button..." if _waiting == action \
			else str(CONTROL_NAMES.get(control, "Unbound"))
		button.pressed.connect(func() -> void: start_capture(action))
		row.add_child(button)
	if _deadzone:
		var dz: Variant = _pad.get("deadzone_inner")
		_deadzone.set_value_no_signal(clampf(
			float(dz) if typeof(dz) in [TYPE_INT, TYPE_FLOAT] \
				and not is_nan(float(dz)) \
				else GamepadLayout.DEADZONE_INNER_DEFAULT,
			0.0, 0.4))
	_apply_scale()

func _apply_scale() -> void:
	if not is_inside_tree():
		return
	var vp := get_viewport_rect().size
	var f: float = UiScaleRule.factor(vp)
	for label in find_children("*", "Label", true, false):
		var size := 32 if label.name == "Title" else 22
		label.add_theme_font_size_override("font_size", int(size * f))
	for button in find_children("*", "Button", true, false):
		button.custom_minimum_size = Vector2(160 * f, 56 * f)
		button.add_theme_font_size_override("font_size", int(22 * f))
	_fit_panel.call_deferred(vp, f)

func _fit_panel(vp: Vector2, f: float) -> void:
	if _panel == null:
		return
	var w := minf(560.0 * f, vp.x - 48.0)
	if _box:
		_box.custom_minimum_size = Vector2(
			w - FatScrollbar.WIDTH, 0)
	var content := _box.get_combined_minimum_size() if _box else Vector2.ZERO
	var h := minf(content.y, vp.y - 48.0)
	h = maxf(h, 120.0 * f)
	_panel.offset_left = -w / 2.0
	_panel.offset_right = w / 2.0
	_panel.offset_top = -h / 2.0
	_panel.offset_bottom = h / 2.0
