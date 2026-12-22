extends SceneTree
## Round 118 eyes: decoration lock button popped
## up top left inside the house, under the status
## panel. xvfb-run godot --resolution 1600x900
##   -s tests/round118_decor_lock_shot.gd
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1600, 900)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 8:
		await process_frame
	farm.meta.premium_decorations = ["stone_lantern",
		"flower_arch", "koi_statue", "crystal_garden"]
	farm.meta.premium_decor_placements = {}
	farm.meta.premium_decor_locked = true
	farm._build_premium_decorations()
	var Layout = load("res://game/farm_layout.gd")
	var hut: Vector2 = Layout.hut_at()
	farm.player.position = Vector3(hut.x,
		farm.player.position.y, hut.y)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := "res://docs/shots/round118_decor_lock.png"
	root.get_texture().get_image().save_png(out)
	var btn = farm.find_child("DecorLockButton", true, false)
	print("SHOT ", out, " visible=",
		btn.visible if btn else "no button",
		" rect=", btn.get_global_rect() if btn else null)
	quit(0)
