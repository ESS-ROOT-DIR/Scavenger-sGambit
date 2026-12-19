extends SceneTree
## Fat sliders eyes-on: settings panel open, every
## slider thumb-sized.
## xvfb-run godot --resolution 1280x720 -s tests/fat_slider_shot.gd
const SettingsUI := preload(
	"res://addons/save/settings_ui.gd")
const SettingsRes := preload(
	"res://addons/save/settings.gd")
func _init() -> void:
	var settings: Control = SettingsUI.new()
	root.add_child(settings)
	await process_frame
	await process_frame
	settings.bind(SettingsRes.new())
	settings.open()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/fat_sliders.png")
	print("FAT SLIDER SHOT saved sliders=",
		settings.find_children("*", "HSlider",
			true, false).size())
	quit(0)
