extends RefCounted
## Pause toolkit: modular pause/settings wiring, caller-applies.
## Owns the origin a subpanel was opened from (Back/Close
## returns there, never the match or the wrong menu), builds
## the real SettingsUI so in-match settings have volume/frame
## parity with title/hub, and shapes the pause button list.
## The game owns panels and scene changes; this owns the
## pause contract. No main-scene mass: main only dispatches.
const SettingsUI := preload("res://addons/save/settings_ui.gd")

## Panel a subpanel (settings/bag/craft/skills/store) was
## opened from: "pause", "main", "hub", or "" for no origin
## (Close resumes play).
var origin := ""
var settings_ui: Control

func open_from(from: String, action: Callable) -> void:
	origin = from
	action.call()

## Consume the origin: where Back/Close should return.
func take_origin() -> String:
	var taken := origin
	origin = ""
	return taken

func clear_origin() -> void:
	origin = ""

func settings_open() -> bool:
	return settings_ui != null and settings_ui.visible

static func any_open(controls: Array) -> bool:
	for control in controls:
		if control != null and control.visible:
			return true
	return false

## Build the settings surface once. Save/Back/Close all save
## inside SettingsUI and emit applied/closed; the caller
## applies (buses/frame cap) and returns to origin. Extra
## rows (cooldown, texture, dev, seed) are caller's controls.
func build_settings_ui(layer: CanvasLayer, settings_res: Resource,
		on_applied: Callable, on_closed: Callable,
		on_controls: Callable, extra_rows: Array) -> Control:
	settings_ui = SettingsUI.new()
	settings_ui.name = "SettingsUI"
	settings_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(settings_ui)
	# Dark panel over a live match: default panel style is
	# transparent there, sliders float over the world.
	for child in settings_ui.get_children():
		if child is PanelContainer:
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.05, 0.05, 0.09, 0.94)
			style.border_color = Color(0.85, 0.65, 0.2)
			style.set_border_width_all(2)
			style.set_corner_radius_all(14)
			style.content_margin_left = 18
			style.content_margin_right = 18
			style.content_margin_top = 14
			style.content_margin_bottom = 14
			child.add_theme_stylebox_override("panel", style)
	settings_ui.bind(settings_res)
	settings_ui.applied.connect(on_applied)
	settings_ui.closed.connect(on_closed)
	settings_ui.controls_requested.connect(func() -> void:
		settings_ui.visible = false
		on_controls.call())
	for row in extra_rows:
		settings_ui.add_extra_row(row)
	return settings_ui

## Load before bind, every open: sliders show saved values,
## never stale defaults (settings-fix law).
func open_settings(settings_res: Resource) -> void:
	settings_res.load_settings()
	settings_ui.bind(settings_res)
	settings_ui.open()

## A settings extra-row button whose press returns its new
## label (texture quality, dev mode toggles).
func label_button(button_name: String, text: String,
		on_press: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.pressed.connect(func() -> void:
		button.text = str(on_press.call()))
	return button

## Pause entries in order: Resume first, subpanels wrapped
## with origin "pause" so their Back returns here, then
## Main Menu and Exit. Actions dict keys: resume, bag, craft,
## skills, store, settings, main_menu, exit.
func pause_entries(actions: Dictionary) -> Array:
	var entries: Array = [["Resume", actions["resume"]]]
	for row in [["Bag", "bag"], ["Craft", "craft"],
			["Skills", "skills"], ["Store", "store"],
			["Settings", "settings"]]:
		var action: Callable = actions[row[1]]
		entries.append([row[0], func() -> void:
			open_from("pause", action)])
	for row in [["Main Menu", "main_menu"], ["Exit to Home", "exit"]]:
		var action: Callable = actions[row[1]]
		entries.append([row[0], func() -> void:
			clear_origin()
			action.call()])
	return entries
