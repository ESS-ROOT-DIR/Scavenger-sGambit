extends SceneTree
## Round fifty-eight eyes: in-hand seed chip in the
## fence, icon readable on its backing plate above
## the water can. Enlarged crop saved beside it.
## xvfb-run godot --resolution 1280x720 -s tests/round58_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 20:
		await process_frame
	farm.player.position = Vector3(21, 1, -8)
	farm.hand_seed = "herb"
	farm.meta.seed_stock["herb"] = 12
	farm._refresh_hud()
	farm.set_process(false)
	farm.hud_seed_row.visible = true
	for i in 8:
		await process_frame
	farm.hud_seed_row.visible = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round58_seed_chip.png")
	# Enlarged chip crop, eyes on the icon itself.
	var chip: Control = farm.hud_seed_chips["herb"]
	var rect := Rect2i(chip.get_global_rect())
	rect = rect.grow(10)
	var crop := img.get_region(rect)
	crop.resize(crop.get_width() * 4,
		crop.get_height() * 4, Image.INTERPOLATE_NEAREST)
	crop.save_png(
		"res://docs/shots/round58_seed_chip_big.png")
	print("SHOT round58_seed_chip")
	quit()
