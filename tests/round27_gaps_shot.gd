extends SceneTree
## Round twenty-seven eyes: relic swap choice readable
## both ways. Incoming description wraps in the panel
## head, outgoing rows show description plus affix.
## Phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round27_gaps_shot.gd
const RelicDraftToolkit := preload(
	"res://addons/relic_draft_toolkit/relic_draft_toolkit.gd")

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	for i in 10:
		await physics_frame
	var rows: Array = []
	for relic in main._relics.slice(0, 5):
		rows.append(main._relic_row(relic))
	var incoming: Resource = main._relics[5]
	main._open_panel(RelicDraftToolkit.swap_title(
		incoming.title, incoming.description),
		"relic_swap")
	RelicDraftToolkit.build_swap_panel(rows,
		incoming.title, main._panel_button,
		func(_id: String) -> void: pass,
		func() -> void: pass)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round27_gaps.png")
	print("SHOT round27 panel=", main._panel_id,
		" rows=", rows.size())
	quit(0)
