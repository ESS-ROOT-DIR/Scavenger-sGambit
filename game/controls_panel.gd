extends Control
## The Controls surface: Hero BindingsUI (keyboard, ESDF
## primary) and GamepadBindingsUI (pad remap) behind two tabs,
## one open()/close() for both settings surfaces (title/hub
## settings scene and the in-match HUD settings panel).
## bind(bindings, pad). Keyboard rebinds save inside
## BindingsUI; pad changes emit changed. Either way the caller
## re-applies InputCompliance.apply_all on changed and closed,
## so new bindings are live before the player leaves settings.
## Only one tab is visible at a time; nothing underneath the
## open panel may be hit.

signal closed
signal changed

const BindingsUI := preload("res://addons/input/bindings_ui.gd")
const GamepadBindingsUI := preload("res://game/gamepad_bindings_ui.gd")

var _keyboard: Control
var _gamepad: Control
var _tab_keyboard: Button
var _tab_gamepad: Button
var _tab: String = "keyboard"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_keyboard = BindingsUI.new()
	_keyboard.name = "KeyboardBindings"
	add_child(_keyboard)
	_gamepad = GamepadBindingsUI.new()
	_gamepad.name = "GamepadBindings"
	add_child(_gamepad)
	# Panels sit below the tab row, never under it.
	_keyboard.offset_top = 72
	_gamepad.offset_top = 72
	# Each panel's own Back/Close returns to settings, not to
	# the other tab; the tabs are the way across.
	_keyboard.closed.connect(_on_panel_closed)
	_gamepad.closed.connect(_on_panel_closed)
	_gamepad.changed.connect(func() -> void: changed.emit())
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

func bind(bindings: Resource, pad: RefCounted) -> void:
	_keyboard.bind(bindings)
	_gamepad.bind(pad)

func open() -> void:
	visible = true
	show_tab(_tab)

func close() -> void:
	visible = false
	_keyboard.visible = false
	_gamepad.visible = false
	closed.emit()

func show_tab(tab: String) -> void:
	_tab = tab
	_keyboard.visible = tab == "keyboard"
	_gamepad.visible = tab == "gamepad"
	if tab == "keyboard":
		_keyboard.open()
	else:
		_gamepad.open()
	_tab_keyboard.disabled = tab == "keyboard"
	_tab_gamepad.disabled = tab == "gamepad"

func current_tab() -> String:
	return _tab

func gamepad_ui() -> Control:
	return _gamepad

func keyboard_ui() -> Control:
	return _keyboard

func _on_panel_closed() -> void:
	# A panel Back/Close while the wrapper is open means leave
	# Controls entirely. Tab switches set visibility directly
	# and never emit closed, so this cannot fire mid-switch.
	if visible:
		close()
