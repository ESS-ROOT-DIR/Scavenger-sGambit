extends SceneTree
## Farm rain eyes-on: visible streaks, UI present.
## xvfb-run godot --resolution 1280x720 -s tests/farm_rain_shot.gd
func _init() -> void:
	var farm: Node = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	farm.weather = "storm"
	farm.phase = "day"
	for i in 90:
		await process_frame
		farm._sky_fx(0.016)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/farm_rain.png")
	print("FARM RAIN SHOT ", img.get_size(), " ui ", farm.ui.visible, " touch ", farm.touch.visible, " rain ", farm._rain_fx.emitting)
	quit(0)
