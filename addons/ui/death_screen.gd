extends Control
const UiScaleRule := preload("res://addons/ui_scale/ui_scale.gd")
## The game-over screen. set_consequences(lines, can_respawn),
## open(), close(). Call set_consequences after _ready; before that
## the labels do not exist and it crashes. It shows what the death
## cost and offers Respawn (when the
## consequences allow it) and Quit to Menu. It never respawns or quits
## itself; it emits signals and the game acts.

signal respawn_pressed
signal quit_pressed

var _panel: PanelContainer
var _box: VBoxContainer
var _lines: Label
var _respawn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(_panel)
	var box := VBoxContainer.new()
	_box = box
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.add_child(box)
	var title := Label.new()
	title.name = "Title"
	title.text = "GAME OVER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_lines = Label.new()
	_lines.name = "Lines"
	_lines.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_lines)
	_respawn = Button.new()
	_respawn.name = "Respawn"
	_respawn.text = "Respawn"
	_respawn.pressed.connect(func(): respawn_pressed.emit())
	box.add_child(_respawn)
	var quit := Button.new()
	quit.name = "Quit"
	quit.text = "Quit to Menu"
	quit.pressed.connect(func(): quit_pressed.emit())
	box.add_child(quit)
	_apply_scale()
	get_viewport().size_changed.connect(_apply_scale)

func set_consequences(lines: PackedStringArray, can_respawn: bool) -> void:
	_lines.text = "\n".join(lines) if not lines.is_empty() else "The run ends here."
	_respawn.visible = can_respawn
	_respawn.disabled = not can_respawn

func open() -> void:
	visible = true

func close() -> void:
	visible = false

func _apply_scale() -> void:
	var vp := get_viewport_rect().size
	var f: float = UiScaleRule.factor(vp)
	for label in find_children("*", "Label", true, false):
		var size := 40 if label.name == "Title" else 22
		label.add_theme_font_size_override("font_size", int(size * f))
	for button in find_children("*", "Button", true, false):
		button.custom_minimum_size = Vector2(220 * f, 64 * f)
		button.add_theme_font_size_override("font_size", int(24 * f))
	_fit_panel.call_deferred(vp, f)

func _fit_panel(vp: Vector2, f: float) -> void:
	var w := minf(480.0 * f, vp.x - 48.0)
	if _box:
		_box.custom_minimum_size = Vector2(w, 0)
	var content := _box.get_combined_minimum_size() if _box else Vector2.ZERO
	var h := minf(content.y, vp.y - 48.0)
	h = maxf(h, 120.0 * f)
	_panel.offset_left = -w / 2.0
	_panel.offset_right = w / 2.0
	_panel.offset_top = -h / 2.0
	_panel.offset_bottom = h / 2.0
