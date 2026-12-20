extends SceneTree
## Round fifty eyes: half HUD bars icons left center
## top, cast bar gold blue border.
## xvfb-run godot --resolution 1280x720 -s tests/round50_gaps_shot.gd
func _shot(path: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 20:
		await process_frame
	farm.hud_water.visible = true
	farm.hud_water.value = farm.hud_water.max_value * 0.7
	farm.hud_water_icon.visible = true
	farm.hud_hoe.visible = true
	farm.hud_hoe.max_value = 10.0
	farm.hud_hoe.value = 6.0
	farm.hud_hoe_icon.visible = true
	farm.reel_bar.visible = true
	farm.reel_bar.value = 0.5
	farm.hud_rod_icon.visible = true
	farm.set_process(false)
	farm.cast_bar.visible = true
	for i in 3:
		await process_frame
	farm.reel_bar.visible = true
	farm.hud_rod_icon.visible = true
	farm.cast_bar.visible = true
	await _shot("res://docs/shots/round50_hud.png")
	quit()
