extends SceneTree
## Round one hundred eight eyes: Rivals hearts/favor cards
## and Classes relic detail without JSON.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round108_rivals_relic_shot.gd
func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
func _init() -> void:
	root.size = Vector2i(2400, 1080)
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 25:
		await process_frame
	hub._meta.ensure_rivals(12345)
	hub._meta.gift_stock = {"heartseed": 2,
		"moonpetal": 1, "eclipse_keepsake": 1}
	hub._meta.weekly_friend = {}
	hub._meta.gold = 250
	for person in hub._meta.rival_state:
		hub._meta.rival_state[person]["herbs"] = 40
		hub._meta.rival_state[person]["crops"] = 40
		hub._meta.rival_state[person]["stock_gold"] = 400
		hub._meta.rival_state[person]["stock_day"] = \
			hub._farm_day_now()
	hub._toggle_rivals()
	for i in 15:
		await process_frame
	await _shot("res://docs/shots/round108_rivals.png")
	hub._toggle_rivals()
	hub._meta.earned_relic_affixes = {"atlas": {
		"blink_strike": {"rarity": "legendary",
			"affix_id": "stormheart"}}}
	hub._show_class_relic_detail("atlas", "blink_strike")
	for i in 15:
		await process_frame
	await _shot("res://docs/shots/round108_relic_detail.png")
	quit()
