extends SceneTree
## Round twelve eyes-on: fresh run armor slot empty
## (mithril no longer walks in free), rival Atlas in
## frame wearing crafted iron (stats only, no armor
## skin visual per law).
## xvfb-run godot --resolution 1280x720 -s tests/round12_armor_shot.gd
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_meta("armor_id", "mithril_armor")
	main.set_meta("armor_step", 2)
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	if main._loading_overlay:
		main._loading_overlay.visible = false
	if main._panel:
		main._panel.visible = false
	# Rival Atlas crafts iron live through the tick.
	for i in main._rivals.size():
		if main._rival_archetype(i) == "shield":
			var rival: Node3D = main._rivals[i]
			rival.bag.add(main._items["iron_ore"], 3)
			rival.bag.add(main._items["hide"], 1)
			main._rival_armor_clock = 0.0
			main._tick_rival_armor(1.0)
			print("ROUND12 rival armor=",
				rival.get_meta("armor_id", "?"),
				" value=", rival.health_node.armor)
	var center: Vector3 = main._terrain.ground_position(
		0.0, -6.0, 0.2)
	for i in 60:
		await process_frame
		var idx := 0
		for rival in main._rivals:
			if idx < 3:
				rival.global_position = center + Vector3(
					float(idx - 1) * 1.8, 0.2, 0.0)
				rival.visible = true
				idx += 1
			else:
				rival.global_position = Vector3(-40, 2, -40)
				rival.visible = false
		for creature in main._creatures:
			creature.global_position = Vector3(40, 2, -40)
			creature.visible = false
		main._player.global_position = main._terrain \
			.ground_position(0.0, 4.0, 0.2)
		main._cam_yaw = 0.0
		main._cam_pitch = 0.5
		main._cam_dist = 10.0
		main._started = true
		main._revealed = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://docs/shots/round12_armor.png")
	print("ROUND12 SHOT ", img.get_size(),
		" player_armor=", main.get_meta("armor_id", "?"),
		" slot3=", main._hotbar.slot_item(3)
			if main._hotbar else "?")
	quit(0)
