extends SceneTree
## Round175 crafting/hotbar eyes before/after sync:
## Bag panel over square hotbar and round actions,
## phone aspect.
## xvfb-run godot --resolution 2400x1080 -s \
##   tests/round175_crafting_hotbar_shot.gd -- after
func _snap(suffix: String) -> void:
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round175_crafting_hotbar_%s.png"
		% suffix)
	print("SHOT round175 crafting hotbar ", suffix)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var suffix := str(args[0]) if args.size() > 0 \
		else "after"
	root.size = Vector2i(2400, 1080)
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	main._run_over = false
	if main._panel:
		main._panel.visible = false
	main._bag.add(main._items["wood"], 3)
	main._bag.add(main._items["mithril"], 1)
	main._bag.add(main._items["herb"], 5)
	main._toggle_bag_panel()
	print("ROUND175 panel=", main._panel.position,
		" size=", main._panel.size,
		" hotbar=", main._hotbar.position,
		" size=", main._hotbar.size,
		" lines=", main._bag_lines())
	await _snap(suffix + "_bag")
	main._toggle_bag_panel()
	await _snap(suffix + "_hud")
	quit(0)
