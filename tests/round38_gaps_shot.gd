extends SceneTree
## Round thirty-eight eyes: rivals table phone aspect,
## creator one body, outfit whole + accessory trim.
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var hub: Node = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 20:
		await process_frame
	# Seed stock so the table reads representative.
	var day: int = hub._farm_day_now()
	var farms = load("res://game/rival_farms.gd")
	farms.accrue(hub._meta.rival_state,
		int(hub._meta.world_seed), day)
	for name in hub._meta.rival_state:
		var e: Dictionary = hub._meta.rival_state[name]
		e["kills_of_player"] = 2
		e["deaths"] = 3
		e["damage_to_player"] = 210
		e["damage_from_player"] = 340
		e["healing_done"] = 55
	hub._toggle_rivals()
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round38_rivals.png")
	print("SHOT round38 rivals")
	hub._rivals_panel.visible = false
	hub._open_vessel_creator()
	for i in 15:
		await process_frame
	var creator: Node = hub._vessel_creator
	var Creator = load(
		"res://addons/character_creator/character_creator.gd")
	var d: Dictionary = creator.data.duplicate(true)
	Creator.apply_outfit_color(d, "6b1e2e")
	Creator.apply_accessory_color(d, "c9a44a")
	d["outfit"]["cape"] = true
	creator.set_data(d)
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round38_creator.png")
	var bodies := hub.find_children(
		"CharacterCreator", "", true, false).size()
	print("SHOT round38 creator bodies=", bodies,
		" outfit=", d["outfit"]["primary"],
		"/", d["outfit"]["secondary"],
		" trim=", d["outfit"]["trim"])
	hub.queue_free()
	for i in 5:
		await process_frame
	var matches: Node = load("res://game/matches.tscn").instantiate() \
		if ResourceLoader.exists("res://game/matches.tscn") else null
	if matches == null:
		matches = load("res://game/matches.gd").new()
		matches.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(matches)
	for i in 15:
		await process_frame
	matches._meta.shards = 5000
	matches._meta.unlocks = []
	matches._show_menu()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round38_shop_smoke.png")
	print("SHOT round38 shop smoke buyable=",
		matches._shard_shop_buyable())
	matches.queue_free()
	for i in 5:
		await process_frame
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	main._start_run("archer")
	main._transition_stage = -1
	main.build_act(0)
	main._transition_stage = -1
	main._started = true
	main._revealed = true
	var relic0: Resource = main._relics[0]
	main._run_relics.append(str(relic0.id))
	main._show_relic_detail(str(relic0.id))
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round38_relic_detail.png")
	print("SHOT round38 relic detail ", relic0.title)
	quit(0)
