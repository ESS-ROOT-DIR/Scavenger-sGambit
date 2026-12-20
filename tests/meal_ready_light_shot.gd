extends SceneTree
## Meal ready-light eyes-on: brick oven panel, Basic
## Meal lit green (1 cookable fish), Rare/Legendary
## dark, Ember Koi in stock never counts as fish.
## xvfb-run godot --resolution 1280x720 -s tests/meal_ready_light_shot.gd
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 12:
		await process_frame
	farm.meta.fish_stock = {"ember_koi": 1, "minnow": 1}
	farm.meta.farm_herbs = 0
	farm.meta.embers = 0
	farm._show_bag("oven", true)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/meal_ready_light.png")
	var basic: Button = farm.find_child(
		"MealCraftButton_basic", true, false)
	var rare: Button = farm.find_child(
		"MealCraftButton_rare", true, false)
	print("MEAL READY LIGHT SHOT basic=", basic.modulate if basic else "missing",
		" rare=", rare.modulate if rare else "missing")
	quit(0)
