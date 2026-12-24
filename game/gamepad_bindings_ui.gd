extends Control
## The gamepad remap panel, Hero BindingsUI pattern: bind(pad),
## open(), close(), one row per action with its current control.
## Tap a control button, press a pad button (or pull a trigger)
## to remap. Capture cancels with Esc or the Cancel button and
## leaves the mapping untouched. A control already driving
## another action refuses plainly and offers Swap; nothing
## changes until Swap is tapped. Every accepted change saves
## user://gamepad.json at once and emits changed so the caller
## re-applies InputMap live. Defaults restores GamepadLayout
## defaults (bindings and deadzone) and saves.

signal closed
signal changed

const GamepadLayout := preload("res://game/gamepad_layout.gd")
const InputCompliance := preload("res://game/input_compliance.gd")
const FatScrollbar := preload("res://addons/fat_scrollbar/fat_scrollbar.gd")
const FatSlider := preload(
	"res://addons/fat_slider/fat_slider.gd")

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

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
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

func bind(pad: RefCounted) -> void:
	_pad = pad
	_refresh()

func open() -> void:
	visible = true
	_refresh()

func close() -> void:
	visible = false
	_waiting = ""
	_pending_swap = {}
	closed.emit()

func waiting_action() -> String:
	return _waiting

func feedback_text() -> String:
	return _feedback.text

func start_capture(action: String) -> void:
	_waiting = action
	_pending_swap = {}
	_swap_button.visible = false
	_cancel_button.visible = true
	_feedback.text = "Press a button for %s... (Esc cancels)" % action.capitalize()
	_refresh()

## Cancel leaves the mapping exactly as it was. No save, no
## changed signal.
func cancel_capture() -> void:
	if _waiting == "":
		return
	_waiting = ""
	_cancel_button.visible = false
	_feedback.text = "Cancelled. Nothing changed."
	_refresh()

func reset_defaults() -> void:
	if _pad == null:
		return
	_pad.reset_bindings()
	_waiting = ""
	_pending_swap = {}
	_swap_button.visible = false
	_cancel_button.visible = false
	InputCompliance.save_pad(_pad)
	_feedback.text = "Gamepad defaults restored."
	changed.emit()
	_refresh()

func _confirm_swap() -> void:
	if _pending_swap.is_empty():
		return
	var result: Dictionary = _pad.remap(
		str(_pending_swap["action"]), str(_pending_swap["control"]), true)
	_pending_swap = {}
	_swap_button.visible = false
	_accept(result)

func _accept(result: Dictionary) -> void:
	InputCompliance.save_pad(_pad)
	_feedback.text = str(result["feedback"])
	changed.emit()
	_refresh()

func _on_deadzone_changed(value: float) -> void:
	if _pad == null or not visible:
		return
	_pad.set_deadzone(value, _pad.deadzone_outer, _pad.curve)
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
	_cancel_button.visible = false
	var result: Dictionary = _pad.remap(action, control)
	if bool(result["ok"]):
		_accept(result)
	else:
		# Conflict: refuse plainly, change nothing, offer swap.
		_pending_swap = {"action": action, "control": control}
		_feedback.text = "%s Tap Swap to trade, or pick another button." \
			% str(result["feedback"])
		_swap_button.text = "Swap %s with %s" % [
			action.capitalize(), str(result["conflict_with"]).capitalize()]
		_swap_button.visible = true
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
	if _pad == null or _list == null:
		return
	for child in _list.get_children():
		child.queue_free()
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
		button.text = "Press a button..." if _waiting == action \
			else str(CONTROL_NAMES.get(_pad.control_for(action), _pad.control_for(action)))
		button.pressed.connect(func() -> void: start_capture(action))
		row.add_child(button)
	if _deadzone:
		_deadzone.set_value_no_signal(_pad.deadzone_inner)
	_apply_scale()

func _apply_scale() -> void:
	if not is_inside_tree():
		return
	var vp := get_viewport_rect().size
	var f: float = UiScale.factor(vp)
	for label in find_children("*", "Label", true, false):
		var size := 32 if label.name == "Title" else 22
		label.add_theme_font_size_override("font_size", int(size * f))
	for button in find_children("*", "Button", true, false):
		button.custom_minimum_size = Vector2(160 * f, 56 * f)
		button.add_theme_font_size_override("font_size", int(22 * f))
	for slider in find_children("*", "HSlider", true, false):
		slider.custom_minimum_size = Vector2(240 * f, 56 * f)
	_fit_panel.call_deferred(vp, f)

func _fit_panel(vp: Vector2, f: float) -> void:
	var w := minf(560.0 * f, vp.x - 48.0)
	if _box:
		_box.custom_minimum_size = Vector2(w - FatScrollbar.WIDTH, 0)
	var content := _box.get_combined_minimum_size() if _box else Vector2.ZERO
	var h := minf(content.y, vp.y - 48.0)
	h = maxf(h, 120.0 * f)
	_panel.offset_left = -w / 2.0
	_panel.offset_right = w / 2.0
	_panel.offset_top = -h / 2.0
	_panel.offset_bottom = h / 2.0
