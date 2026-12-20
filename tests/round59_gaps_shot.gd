extends SceneTree
## Round fifty-nine eyes: selected bait chip on the
## pier, icon readable on its gold-trim plate, no
## name. Enlarged crop saved beside it.
## xvfb-run godot --resolution 1280x720 -s tests/round59_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 20:
		await process_frame
	var pier: Dictionary = farm.layout.get("pier", {})
	var landing: Vector2 = pier.get("landing", Vector2.ZERO)
	var dir: Vector2 = pier.get("dir", Vector2(-1, 0))
	var spot: Vector2 = landing + dir * 2.0
	farm.player.position = Vector3(spot.x, 1, spot.y)
	farm.meta.selected_bait = "koi_lure"
	farm.pond.bait_stock.stock["koi_lure"] = 3
	farm._refresh_hud()
	farm.set_process(false)
	farm.hud_bait_row.visible = true
	for i in 8:
		await process_frame
	farm.hud_bait_row.visible = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round59_bait_chip.png")
	# Enlarged chip crop, eyes on the icon itself.
	var chip: Control = farm.hud_bait_chips["koi_lure"]
	var rect := Rect2i(chip.get_global_rect())
	rect = rect.grow(10)
	var crop := img.get_region(rect)
	crop.resize(crop.get_width() * 4,
		crop.get_height() * 4, Image.INTERPOLATE_NEAREST)
	crop.save_png(
		"res://docs/shots/round59_bait_chip_big.png")
	print("SHOT round59_bait_chip")
	quit()
