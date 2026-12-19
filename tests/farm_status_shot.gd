extends SceneTree
## Farm status panels eyes-on: farm top-left panel and
## hub bottom-right farm panel, buffs on.
## xvfb-run godot --resolution 1280x720 -s tests/farm_status_shot.gd
func _init() -> void:
	var now := int(Time.get_unix_time_from_system())
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 90:
		await process_frame
	farm.meta.active_food = "basic"
	farm.meta.active_food_until = now + 1500
	farm.meta.active_food_death_only = false
	farm.meta.active_elixir_until = now + 900
	farm.meta.active_elixir_death_only = false
	farm._refresh_hud()
	farm._say("Buffs on you, ready for battle.")
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/farm_status_panel.png")
	print("FARM STATUS SHOT saved")
	farm.queue_free()
	await process_frame
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 12:
		await process_frame
	hub._meta.active_food = "basic"
	hub._meta.active_food_until = now + 1500
	hub._meta.active_food_death_only = false
	hub._meta.active_elixir_until = now + 900
	hub._meta.active_elixir_death_only = false
	hub._refresh_farm_panel()
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/hub_farm_panel.png")
	print("HUB FARM SHOT saved")
	quit(0)
