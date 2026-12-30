extends SceneTree
## Round179 input eyes before/after sync: controls
## panel keyboard/gamepad/touch tabs, phone aspect
## 2400x1080, fresh defaults, no saved rebinds.
## xvfb-run godot --resolution 2400x1080 -s \
##   tests/round179_bindings_shot.gd -- before

const Bindings := preload("res://addons/input/bindings.gd")
const ControlsPanel := preload(
	"res://game/controls_panel.gd")
const GamepadLayout := preload(
	"res://game/gamepad_layout.gd")
const TouchConfig := preload(
	"res://game/touch_controls_config.gd")

func _shot(path: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var suffix := str(args[0]) if args.size() > 0 \
		else "after"
	root.size = Vector2i(2400, 1080)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.05, 0.13)
	bg.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var panel: Control = ControlsPanel.new()
	root.add_child(panel)
	for i in 3:
		await process_frame
	panel.bind(Bindings.new(), GamepadLayout.new(),
		TouchConfig.new())
	panel.open()
	await _shot(
		"res://docs/shots/round179_bindings_%s.png"
		% suffix)
	panel.show_tab("gamepad")
	await _shot(
		"res://docs/shots/round179_bindings_gamepad_%s.png"
		% suffix)
	panel.show_tab("touch")
	await _shot(
		"res://docs/shots/round179_bindings_touch_%s.png"
		% suffix)
	quit(0)
