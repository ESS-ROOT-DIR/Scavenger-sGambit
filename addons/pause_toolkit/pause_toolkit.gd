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

## Forced-choice panels: a choice the run is waiting on.
## User toggles (pause/bag/craft/skills/store, Esc,
## Android back) must never replace one, or the choice
## and its continuation are lost (relic draft replaced
## by Bag left the act transition waiting forever).
## Internal flow still advances forced to forced through
## the game's own open calls; this gate is user entry.
const FORCED_PANELS := ["relic", "relic_affix",
	"relic_swap", "relic_retain", "relic_upgrade",
	"gambit_relic", "gambit_affix", "nemesis_choice",
	"nemesis_premium", "summary", "confirm", "prize",
	"loading"]

static func is_forced(panel_id: String) -> bool:
	return panel_id in FORCED_PANELS

## True when a user toggle may open next_id over the
## current panel. Ordinary panels switch freely.
static func can_user_replace(current_id: String,
		current_visible: bool, next_id: String) -> bool:
	if not current_visible or current_id == next_id:
		return true
	return not is_forced(current_id)

## Freeze a spawned subtree in pause even when its host
## is PROCESS_MODE_ALWAYS (main): projectiles, arcs and
## dust parented to main flew and hit behind panels.
static func freeze(node: Node) -> Node:
	node.process_mode = Node.PROCESS_MODE_PAUSABLE
	for child in node.get_children():
		freeze(child)
	return node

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
## rows (cooldown, texture, seed) are caller's controls.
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
## label (texture quality).
func label_button(button_name: String, text: String,
		on_press: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.pressed.connect(func() -> void:
		button.text = str(on_press.call()))
	return button

## Pause entries (Micheal 2026-12-19): Resume, Settings,
## Main Menu. Nothing else. Bag/Craft/Skills live on their
## own buttons, never in pause. Settings wraps origin
## "pause" so Back returns here; Main Menu clears it.
## Actions dict keys: resume, settings, main_menu.
func pause_entries(actions: Dictionary) -> Array:
	var entries: Array = [["Resume", actions["resume"]]]
	var settings_action: Callable = actions["settings"]
	entries.append(["Settings", func() -> void:
		open_from("pause", settings_action)])
	var menu_action: Callable = actions["main_menu"]
	entries.append(["Main Menu", func() -> void:
		clear_origin()
		menu_action.call()])
	return entries
