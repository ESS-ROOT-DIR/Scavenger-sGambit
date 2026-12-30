extends "res://addons/input/gamepad_bindings_ui.gd"
## Shipped gamepad remap surface over catalog
## panel (round179): catalog junk guards land
## (null/impostor bind unbinds and disarms,
## pre-ready bind/open honoured, NAN deadzone
## reads default); shipped nine rows and
## deadzone slider size stay exact via
## game/input_adapter.gd. Catalog hotbar rows
## are hidden and hotbar capture refused, so
## the player surface is the shipped nine.

const Adapter := preload("res://game/input_adapter.gd")
const ShippedUiScale := preload(
	"res://addons/ui_scale/ui_scale.gd")

func start_capture(action: String) -> void:
	if Adapter.is_hotbar(action):
		return
	super(action)

func _refresh() -> void:
	super()
	for button in find_children("*", "Button", true, false):
		if str(button.name) in ["Pad_hotbar_prev",
				"Pad_hotbar_next"]:
			var row: Node = button.get_parent()
			if row is Control:
				(row as Control).visible = false

## Catalog dropped the shipped slider sizing;
## restore 240f x 56f so the deadzone row keeps
## its shipped height at every scale.
func _apply_scale() -> void:
	super()
	if not is_inside_tree():
		return
	var f: float = ShippedUiScale.factor(
		get_viewport_rect().size)
	for slider in find_children("*", "HSlider", true, false):
		slider.custom_minimum_size = Vector2(240 * f, 56 * f)
