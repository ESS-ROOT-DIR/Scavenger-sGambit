extends Control
## The touch controls editor, gamepad panel pattern:
## bind(config), open(), close(). Preset (Default /
## Lefty / Compact), button size, opacity. Every change
## saves user://touch_controls.json at once and emits
## changed so the caller applies it live. Defaults
## restores approved geometry and saves.

signal closed
signal changed

const FatScrollbar := preload("res://addons/fat_scrollbar/fat_scrollbar.gd")
const FatSlider := preload(
	"res://addons/fat_slider/fat_slider.gd")

var _cfg: RefCounted
var _panel: PanelContainer
var _box: VBoxContainer
var _feedback: Label
var _preset_buttons := {}
var _size: HSlider
var _opacity: HSlider

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	FatScrollbar.apply(scroll)
	_panel.add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_box)
	var header := HBoxContainer.new()
	_box.add_child(header)
	var back := Button.new()
	back.name = "Back"
	back.text = "< Back"
	back.pressed.connect(close)
	header.add_child(back)
	var title := Label.new()
	title.name = "Title"
	title.text = "Touch"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_feedback = Label.new()
	_feedback.name = "Feedback"
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(_feedback)
	var preset_row := HBoxContainer.new()
	_box.add_child(preset_row)
	for preset in ["default", "lefty", "compact"]:
		var b := Button.new()
		b.name = "Preset_" + preset
		b.text = preset.capitalize()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(
			func() -> void: set_preset(preset))
		preset_row.add_child(b)
		_preset_buttons[preset] = b
	_size = _slider_row("Button size", 0.8, 1.3, 0.05,
		"Size", func(v: float) -> void:
			if _cfg:
				_cfg.set_size(v)
				_accept())
	_opacity = _slider_row("Opacity", 0.35, 1.0, 0.05,
		"Opacity", func(v: float) -> void:
			if _cfg:
				_cfg.set_opacity(v)
				_accept())
	var defaults := Button.new()
	defaults.name = "Defaults"
	defaults.text = "Reset to Defaults"
	defaults.pressed.connect(reset_defaults)
	_box.add_child(defaults)
	var close_button := Button.new()
	close_button.name = "Close"
	close_button.text = "Close"
	close_button.pressed.connect(close)
	_box.add_child(close_button)
	_apply_scale()
	get_viewport().size_changed.connect(_apply_scale)

func _slider_row(label_text: String, lo: float, hi: float,
		step: float, node_name: String,
		on_change: Callable) -> HSlider:
	var row := HBoxContainer.new()
	_box.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var slider := HSlider.new()
	slider.name = node_name
	slider.min_value = lo
	slider.max_value = hi
	slider.step = step
	slider.custom_minimum_size = Vector2(240, 0)
	FatSlider.apply(slider)
	slider.value_changed.connect(on_change)
	row.add_child(slider)
	return slider

func bind(cfg: RefCounted) -> void:
	_cfg = cfg
	_refresh()

func open() -> void:
	visible = true
	_refresh()

func close() -> void:
	visible = false
	closed.emit()

func set_preset(preset: String) -> void:
	if _cfg == null:
		return
	if _cfg.set_preset(preset):
		_accept()

func reset_defaults() -> void:
	if _cfg == null:
		return
	_cfg.reset()
	_feedback.text = "Touch defaults restored."
	_accept()

func _accept() -> void:
	_cfg.save()
	changed.emit()
	_refresh()

func _refresh() -> void:
	if _cfg == null or _size == null:
		return
	for preset in _preset_buttons:
		_preset_buttons[preset].disabled = \
			preset == _cfg.preset
	_size.set_value_no_signal(_cfg.size)
	_opacity.set_value_no_signal(_cfg.opacity)
	_feedback.text = "Preset %s, size %d%%, opacity %d%%." % [
		_cfg.preset.capitalize(),
		int(round(_cfg.size * 100.0)),
		int(round(_cfg.opacity * 100.0))]
	_apply_scale()

func _apply_scale() -> void:
	if not is_inside_tree():
		return
	var vp := get_viewport_rect().size
	var f: float = UiScale.factor(vp)
	for label in find_children("*", "Label", true, false):
		var size := 32 if label.name == "Title" else 22
		label.add_theme_font_size_override(
			"font_size", int(size * f))
	for button in find_children("*", "Button", true, false):
		button.custom_minimum_size = Vector2(160 * f, 56 * f)
		button.add_theme_font_size_override(
			"font_size", int(22 * f))
	for slider in find_children("*", "HSlider", true, false):
		slider.custom_minimum_size = Vector2(240 * f, 56 * f)
	_fit_panel.call_deferred(vp, f)

func _fit_panel(vp: Vector2, f: float) -> void:
	var w := minf(560.0 * f, vp.x - 48.0)
	if _box:
		_box.custom_minimum_size = Vector2(
			w - FatScrollbar.WIDTH, 0)
	var content := _box.get_combined_minimum_size() \
		if _box else Vector2.ZERO
	var h := maxf(minf(content.y, vp.y - 48.0), 120.0 * f)
	_panel.offset_left = -w / 2.0
	_panel.offset_right = w / 2.0
	_panel.offset_top = -h / 2.0
	_panel.offset_bottom = h / 2.0
