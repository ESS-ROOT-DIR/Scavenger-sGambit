extends SceneTree
## Play listing screenshots, release-staged: the hub and
## farm exactly as a release build shows them, with the
## unwired Gem Store / Rewards surfaces hidden by the
## same release gate law (addons/release_gate) and the
## profile line reading local progress, never a sign-in
## that does not exist. Editor builds are debug builds,
## so the staging hides the same nodes the gate hides
## in release; nothing else is touched.
## xvfb-run godot --resolution 1280x720 -s tests/play_listing_shot.gd

const ReleaseGate := preload("res://addons/release_gate/release_gate.gd")


func _hide_release_surfaces(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			var text: String = (child as Button).text
			if "Gem Store" in text or "Rewards" in text \
					or "Shop" in text:
				(child as Button).visible = false
		if child is Label:
			var label := child as Label
			if "Google Play" in label.text:
				label.text = ReleaseGate.profile_state_text(
					false, true, ReleaseGate.SIGN_IN_WIRED,
					"Local scavenger"
					+ " · progress stays on this device")
		_hide_release_surfaces(child)


func _save(path: String) -> void:
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("LISTING SHOT saved ", path, " ", img.get_size())


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(
		"res://docs/play_listing")
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 20:
		await process_frame
	_hide_release_surfaces(hub)
	await _save("res://docs/play_listing/01_hub.png")
	hub.queue_free()
	for i in 5:
		await process_frame
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 20:
		await process_frame
	# Daylight staging: phase is set from the real clock
	# in _ready, so stage it after, sky included.
	farm.phase = "day"
	farm.weather = "clear"
	farm._calendar_minute = int(
		Time.get_unix_time_from_system()) / 60
	if farm._env_res:
		farm._env_res.background_color = Color(0.45, 0.65, 0.85)
	farm.player.position = Vector3(0, 0.2, 10)
	farm.player.velocity = Vector3.ZERO
	farm.cam_yaw = 0.0
	farm.cam_dist = 10.0
	_hide_release_surfaces(farm)
	await _save("res://docs/play_listing/02_farm.png")
	quit(0)
