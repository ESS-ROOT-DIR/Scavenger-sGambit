extends SceneTree
## Round sixty-one eyes: mailbox list (no rival stuff),
## grey mail popup with claim inside, grill/oven menus.
## xvfb-run godot --resolution 1600x900 -s tests/round61_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1600, 900)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 30:
		await process_frame
	farm._show_mail_panel()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round61_mailbox_list.png")
	print("SHOT round61_mailbox_list mail=",
		farm.meta.mail.size())
	for entry in farm.meta.mail:
		if str(entry.get("kind", "")) == "grant":
			farm._show_mail_popup(entry)
			break
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round61_mailbox_claim.png")
	print("SHOT round61_mailbox_claim shards=",
		farm.meta.shards)
	# Grill / oven menus: fish dinners per tier, 6/6 rows,
	# no ember cost on foods. Stock every tier so lit
	# rows read against grey.
	farm.meta.fish_stock = {"perch": 2, "carp": 2,
		"catfish": 3}
	farm.meta.farm_herbs = 9
	farm.meta.crop_stock = {"berry": 2, "swift_mint": 2,
		"shadow_cap": 2, "ember_pepper": 2, "herb": 2,
		"gold_wheat": 2}
	for mode in ["grill", "oven"]:
		farm._show_bag(mode, true)
		for i in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(
			"res://docs/shots/round61_" + mode + ".png")
		print("SHOT round61_" + mode)
	quit()
