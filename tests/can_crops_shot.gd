extends SceneTree
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 60:
		await process_frame
	var kinds := ["herb","swift_mint","frost_mint","gold_wheat","ember_pepper","shadow_cap"]
	for i in mini(9, farm.meta.farm_plots.size()):
		farm.meta.farm_plots[i]["state"] = ["seeded","watered","half","full"][i % 4]
		farm.meta.farm_plots[i]["seed_kind"] = kinds[i % 6]
	farm._refresh_crops()
	farm._show_tool("watering_can", 999.0)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/shots/can_crops_buttons.png")
	var b: Dictionary = farm.touch.buttons()
	print("SHOT action=", b["interact"], " bag=", b["bag"],
		" action_bottom=", b["interact"][0].y + b["interact"][1],
		" bag_bottom=", b["bag"][0].y + b["bag"][1])
	quit(0)
