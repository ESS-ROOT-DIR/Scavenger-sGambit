extends SceneTree
## Round one hundred thirty-two eyes: same farm
## stand at dawn, noon, and dusk. Daylight blends
## and the sun arcs while standing on the farm.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round132_daylight_shot.gd
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	farm.weather = "clear"
	for i in 20:
		await process_frame
	farm.player.position = Vector3(0, 0.2, 10)
	farm.player.velocity = Vector3.ZERO
	farm.cam_yaw = 0.0
	farm.cam_dist = 11.0
	for i in 12:
		await process_frame
	# Freeze the live clock so the forced hour holds
	# for the frame; camera already settled.
	farm.set_process(false)
	for row in [[6.0, "dawn"], [12.0, "noon"],
			[18.0, "dusk"]]:
		farm._sky_hour = float(row[0])
		farm._lightning_flash = 0.0
		farm._sky_fx(0.0)
		await RenderingServer.frame_post_draw
		var path := "res://docs/shots/round132_%s.png" \
			% str(row[1])
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
	quit(0)
