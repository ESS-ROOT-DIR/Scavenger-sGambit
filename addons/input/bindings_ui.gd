extends Control
## The controls panel. bind(bindings), open(), close(). One row per action
## with its current key. Tap a key button and press a new key to rebind
## it; the change saves at once, though the save result is ignored.
## Escape is a bindable key like any other, and the row label can
## stay stale until the next refresh. It lists whatever actions the Bindings
## resource holds, so a game adds or removes actions by editing the
## bindings defaults, not this panel.

signal closed

const Bindings := preload("bindings.gd")
const FatScrollbar := preload("res://addons/fat_scrollbar/fat_scrollbar.gd")

var _bindings: Resource
var _list: VBoxContainer
var _panel: PanelContainer
var _box: VBoxContainer
var _waiting: String = ""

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
	title.text = "Controls"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_list = VBoxContainer.new()
	_list.name = "List"
	box.add_child(_list)
	var close_button := Button.new()
	close_button.name = "Close"
	close_button.text = "Close"
	close_button.pressed.connect(close)
	box.add_child(close_button)
	_apply_scale()
	get_viewport().size_changed.connect(_apply_scale)

func bind(bindings: Resource) -> void:
	_bindings = bindings
	_refresh()

func open() -> void:
	# A capture armed before a tab switch must not stay
	# live invisibly: the prompt is gone after refresh,
	# so the next key would rebind silently.
	_waiting = ""
	visible = true
	_refresh()

func close() -> void:
	visible = false
	_waiting = ""
	closed.emit()

func _refresh() -> void:
	if _bindings == null:
		return
	for child in _list.get_children():
		child.queue_free()
	for action in _bindings.keys:
		var row := HBoxContainer.new()
		_list.add_child(row)
		var label := Label.new()
		label.text = action.capitalize()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(label)
		var key_button := Button.new()
		key_button.name = "Key_" + action
		key_button.text = _key_name(_bindings.key(action))
		key_button.pressed.connect(func(): _wait_for_key(action, key_button))
		row.add_child(key_button)
	_apply_scale()

## The next key press becomes the binding for this action. It stores
## the layout keycode, while hero_input reads physical positions, so
## on a non-QWERTY layout the rebind lands on a different key.
func _wait_for_key(action: String, button: Button) -> void:
	_waiting = action
	button.text = "Press a key..."

func _input(event: InputEvent) -> void:
	if _waiting == "" or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: Key = event.keycode
		_bindings.rebind(_waiting, k)
		_bindings.save()
		_waiting = ""
		_refresh()

func _key_name(k: Key) -> String:
	if k == KEY_NONE:
		return "Unbound"
	return OS.get_keycode_string(k)

func _apply_scale() -> void:
	var vp := get_viewport_rect().size
	var f: float = UiScale.factor(vp)
	for label in find_children("*", "Label", true, false):
		var size := 32 if label.name == "Title" else 22
		label.add_theme_font_size_override("font_size", int(size * f))
	for button in find_children("*", "Button", true, false):
		button.custom_minimum_size = Vector2(160 * f, 56 * f)
		button.add_theme_font_size_override("font_size", int(22 * f))
	_fit_panel.call_deferred(vp, f)

## Size the panel to the content, mostly clamped to the viewport (the
## 120*f height floor can exceed a short viewport), after the fonts
## and controls are set, so the measurement sees the new sizes. The panel
## is centered; the ScrollContainer scrolls whatever does not fit.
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
