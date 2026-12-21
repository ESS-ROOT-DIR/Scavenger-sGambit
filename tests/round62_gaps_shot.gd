extends SceneTree
## Round sixty-two eyes: farm plots walk. Player stands
## in the middle of a plot bed, mesh only, no hitbox
## lift, upright on gentle farm ground.
## xvfb-run godot --resolution 1600x900 -s tests/round62_gaps_shot.gd
func _init() -> void:
	root.size = Vector2i(1600, 900)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 30:
		await process_frame
	# First real plot bed in this save.
	var pp: Vector3 = farm.plot_pos[0]
	var plot_at := Vector2(pp.x, pp.z)
	farm.player.position = farm.terrain.ground_position(
		plot_at.x, plot_at.y, 0.1)
	farm.player.velocity = Vector3.ZERO
	farm.player.facing_yaw = 0.6
	farm.cam_yaw = 0.6
	farm.cam_dist = 7.0
	for i in 40:
		await physics_frame
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round62_farm_plots.png")
	print("SHOT round62_farm_plots player_y=",
		farm.player.position.y, " ground_y=",
		farm.terrain.height_at(plot_at.x, plot_at.y),
		" pos=", farm.player.position)
	# Mailbox: delete per mail, delete all read, no
	# close button, click off closes.
	farm._show_mail_panel()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round62_mailbox.png")
	print("SHOT round62_mailbox mail=", farm.meta.mail.size())
	quit()
