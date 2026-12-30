extends Control
## The Controls surface: Hero BindingsUI (keyboard, ESDF
## primary), GamepadBindingsUI (pad remap), and
## TouchBindingsUI (preset/size/opacity) behind three tabs,
## one open()/close() for both settings surfaces (title/hub
## settings scene and the in-match HUD settings panel).
## bind(bindings, pad). Keyboard rebinds save inside
## BindingsUI; pad changes emit changed. Either way the caller
## re-applies InputCompliance.apply_all on changed and closed,
## so new bindings are live before the player leaves settings.
## Only one tab is visible at a time; nothing underneath the
## open panel may be hit. Round179: catalog controls_panel
## omitted (two tabs, no touch surface); this composer is
## the shipped adapter over catalog keyboard/gamepad
## panels, with catalog junk guards: bind/open/tab before
## _ready is honoured once ready, junk tab reads keyboard.

signal closed
signal changed

const BindingsUI := preload("res://addons/input/bindings_ui.gd")
const GamepadBindingsUI := preload("res://game/gamepad_bindings_ui.gd")
const TouchBindingsUI := preload("res://game/touch_bindings_ui.gd")
const TouchConfig := preload("res://game/touch_controls_config.gd")

var _keyboard: Control
var _gamepad: Control
var _touch: Control
var _touch_cfg: RefCounted
var _tab_keyboard: Button
var _tab_gamepad: Button
var _tab_touch: Button
var _tab: String = "keyboard"
var _bindings: Resource
var _pad: RefCounted
var _bound := false
var _opened := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = _opened
	_keyboard = BindingsUI.new()
	_keyboard.name = "KeyboardBindings"
	add_child(_keyboard)
	_gamepad = GamepadBindingsUI.new()
	_gamepad.name = "GamepadBindings"
	add_child(_gamepad)
	_touch = TouchBindingsUI.new()
	_touch.name = "TouchBindings"
	add_child(_touch)
	# Panels sit below the tab row, never under it.
	_keyboard.offset_top = 72
	_gamepad.offset_top = 72
	_touch.offset_top = 72
	# Each panel's own Back/Close returns to settings, not to
	# the other tab; the tabs are the way across.
	_keyboard.closed.connect(_on_panel_closed)
	_gamepad.closed.connect(_on_panel_closed)
	_gamepad.changed.connect(func() -> void: changed.emit())
	_touch.closed.connect(_on_panel_closed)
	_touch.changed.connect(func() -> void: changed.emit())
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tabs.offset_top = 8
	add_child(tabs)
	_tab_keyboard = Button.new()
	_tab_keyboard.name = "TabKeyboard"
	_tab_keyboard.text = "Keyboard"
	_tab_keyboard.custom_minimum_size = Vector2(180, 56)
	_tab_keyboard.pressed.connect(func() -> void: show_tab("keyboard"))
	tabs.add_child(_tab_keyboard)
	_tab_gamepad = Button.new()
	_tab_gamepad.name = "TabGamepad"
	_tab_gamepad.text = "Gamepad"
	_tab_gamepad.custom_minimum_size = Vector2(180, 56)
	_tab_gamepad.pressed.connect(func() -> void: show_tab("gamepad"))
	tabs.add_child(_tab_gamepad)
	_tab_touch = Button.new()
	_tab_touch.name = "TabTouch"
	_tab_touch.text = "Touch"
	_tab_touch.custom_minimum_size = Vector2(180, 56)
	_tab_touch.pressed.connect(func() -> void: show_tab("touch"))
	tabs.add_child(_tab_touch)
	if _bound:
		_keyboard.bind(_bindings)
		_gamepad.bind(_pad)
		_touch.bind(_touch_cfg)
	if _opened:
		show_tab(_tab)

func bind(bindings: Resource, pad: RefCounted,
		touch_cfg: RefCounted = null) -> void:
	_bindings = bindings
	_pad = pad
	_bound = true
	_touch_cfg = touch_cfg if touch_cfg != null \
		else TouchConfig.load_config()
	if _keyboard != null:
		_keyboard.bind(bindings)
	if _gamepad != null:
		_gamepad.bind(pad)
	if _touch != null:
		_touch.bind(_touch_cfg)

func open() -> void:
	_opened = true
	visible = true
	show_tab(_tab)

func close() -> void:
	_opened = false
	visible = false
	if _keyboard != null:
		_keyboard.visible = false
	if _gamepad != null:
		_gamepad.visible = false
	if _touch != null:
		_touch.visible = false
	closed.emit()

func show_tab(tab: String) -> void:
	_tab = tab if tab in ["keyboard", "gamepad",
		"touch"] else "keyboard"
	if _keyboard == null or _gamepad == null \
			or _touch == null:
		return
	_keyboard.visible = _tab == "keyboard"
	_gamepad.visible = _tab == "gamepad"
	_touch.visible = _tab == "touch"
	if _tab == "keyboard":
		_keyboard.open()
	elif _tab == "gamepad":
		_gamepad.open()
	else:
		_touch.open()
	_tab_keyboard.disabled = _tab == "keyboard"
	_tab_gamepad.disabled = _tab == "gamepad"
	_tab_touch.disabled = _tab == "touch"

func current_tab() -> String:
	return _tab

func gamepad_ui() -> Control:
	return _gamepad

func keyboard_ui() -> Control:
	return _keyboard

func touch_ui() -> Control:
	return _touch

func touch_config() -> RefCounted:
	return _touch_cfg

func _on_panel_closed() -> void:
	# A panel Back/Close while the wrapper is open means leave
	# Controls entirely. Tab switches set visibility directly
	# and never emit closed, so this cannot fire mid-switch.
	if visible:
		close()
