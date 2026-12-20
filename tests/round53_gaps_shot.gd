extends SceneTree
## Round fifty-three eyes: vine gem border on match
## page, soul shard shop, archetype pick. Before and
## after, one page at a time.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round53_gaps_shot.gd -- page=menu \
##   out=res://docs/shots/round53_menu.png
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var page := "menu"
	var out := "res://docs/shots/round53_menu.png"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("page="):
			page = arg.trim_prefix("page=")
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 20:
		await process_frame
	if page == "shop":
		matches._show_shard_shop()
	elif page == "classes":
		matches._show_classes(false)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("SHOT ", out)
	quit()
