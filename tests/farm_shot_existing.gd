extends SceneTree
## Reproduce Micheal save: gift true persisted, plot_count 16.
func _init() -> void:
	var f := FileAccess.open("user://meta.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"farm_wipe_v": 2, "plot_count": 16,
		"gift_field_unlocked": true, "farm_plots": []}))
	f.close()
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 120:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("/tmp/farm_shot.png")
	print("FARM SHOT existing gift=", farm.meta.gift_field_unlocked,
		" plots=", farm.meta.plot_count, " visible=", farm.plot_pos.size(), " berries=", farm.berry_nodes.size())
	quit(0)
