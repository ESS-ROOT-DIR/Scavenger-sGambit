extends SceneTree
## Round one hundred eleven eyes: daily favor button on
## the weekly friend's card, ready and Need states.
## xvfb-run godot --resolution 2400x1080 \
##   -s tests/round111_favor_shot.gd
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
	var meta = hub._meta
	meta.ensure_rivals(12345)
	meta.apply_weekly_season()
	meta.weekly_friend = {}
	meta.gift_stock = {"heartseed": 2,
		"moonpetal": 1, "eclipse_keepsake": 1}
	meta.gold = 250
	var friend := ""
	for person in meta.rival_state:
		meta.rival_state[person]["friendship"] = 0
		meta.rival_state[person]["herbs"] = 40
		meta.rival_state[person]["crops"] = 40
		meta.rival_state[person]["stock_gold"] = 400
		meta.rival_state[person]["interact_day"] = 0
		meta.rival_state[person]["stock_day"] = \
			hub._farm_day_now()
	# Iris first in the grid: pick her so the favor
	# button is in frame for the eyes shot.
	friend = "Iris"
	meta.choose_weekly_friend(friend)
	meta.farm_herbs = 99
	meta.crop_stock["berry"] = 99
	meta.fish_stock = {"perch": 9}
	hub._toggle_rivals()
	for i in 15:
		await process_frame
	await _shot("res://docs/shots/round111_favor_ready.png")
	meta.farm_herbs = 0
	meta.crop_stock["berry"] = 0
	meta.fish_stock = {}
	hub._refresh_rivals()
	for i in 15:
		await process_frame
	await _shot("res://docs/shots/round111_favor_need.png")
	quit()
