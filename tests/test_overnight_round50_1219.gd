extends SceneTree
## Round fifty (Micheal 2026-12-20 09:48 EST): fish
## dinner +2 grasses, fishing meal +2 fungi, farm
## logoff position exact, HUD bars half with icons
## left, water/hoe center top, cast bar same size
## gold blue border.
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _run() -> void:
	var Recipes := load("res://game/farm_recipes.gd")
	var fm: Dictionary = Recipes.recipe("fishing_meal")
	check("fishing meal +2 fungi",
		int(fm.get("ingredients", {}).get("shadow_cap", 0)) == 2,
		fm)
	check("fishing meal keeps grilled fish berry mint, no ember",
		int(fm["ingredients"].get("grilled_fish_grey", 0)) == 1
		and int(fm.get("embers", 0)) == 0
		and int(fm["ingredients"].get("berry", 0)) == 1
		and int(fm["ingredients"].get("swift_mint", 0)) == 1)
	root.size = Vector2i(1280, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	var water: ProgressBar = farm.hud_water
	var hoe: ProgressBar = farm.hud_hoe
	var reel: ProgressBar = farm.reel_bar
	check("water bar in farm element",
		water != null and water.size.y == 16.0
		and farm.hud_farm_element.is_ancestor_of(water),
		water.size if water else "missing")
	check("action bar in farm element grey idle",
		hoe != null and hoe.size.y == 14.0
		and farm.hud_farm_element.is_ancestor_of(hoe)
		and farm.hud_action_fill.bg_color
			== Color(0.45, 0.45, 0.48),
		hoe.size if hoe else "missing")
	check("reel bar half both dims",
		reel != null and reel.size == Vector2(210, 10),
		reel.size if reel else "missing")
	for pair in [["WaterCanIcon", water],
			["RodIcon", reel]]:
		var icon: TextureRect = farm.find_child(
			pair[0], true, false)
		var bar: ProgressBar = pair[1]
		check(pair[0] + " left of bar with texture",
			icon != null and icon.texture != null
			and bar != null
			and icon.get_global_rect().end.x
				<= bar.get_global_rect().position.x + 1.0,
			[icon.get_global_rect() if icon else "missing",
				bar.get_global_rect() if bar else "missing"])
	var cx := 640.0
	check("farm element center top",
		absf(farm.hud_farm_element.get_global_rect()
			.get_center().x - cx) < 30.0
		and farm.hud_farm_element.get_global_rect()
			.position.y < 40.0,
		[water.get_global_rect(), hoe.get_global_rect()])
	var cast: Control = farm.cast_bar
	check("cast bar same size",
		cast != null and cast.size == Vector2(600, 64),
		cast.size if cast else "missing")
	var gold: Control = farm.find_child(
		"CastGoldBorder", true, false)
	var blue: Control = farm.find_child(
		"CastBlueBorder", true, false)
	check("cast gold blue border wrap",
		gold != null and blue != null
		and gold.get_global_rect().encloses(
			cast.get_global_rect())
		and blue.get_global_rect().encloses(
			cast.get_global_rect()))
	# Position exact: move, pause-notify, spawn reads back.
	farm.player.position = Vector3(5.25, 1.0, -7.5)
	farm.cam_yaw = 0.75
	farm._notification(
		Node.NOTIFICATION_APPLICATION_PAUSED)
	check("spawn save timer present",
		farm.get("_spawn_save_t") != null)
	check("pause persists exact position",
		absf(float(farm.meta.farm_spawn.get("x", 0.0))
			- 5.25) < 0.01
		and absf(float(farm.meta.farm_spawn.get("z", 0.0))
			+ 7.5) < 0.01,
		farm.meta.farm_spawn)
	farm._perfect_ember_ding()
	check("coin ding sound bank loaded",
		farm._farm_sound != null
		and farm._farm_sound.bank.sounds.has("gem_pickup")
		and farm._farm_sound.bank.sounds.has("coin_caught")
		and farm.last_perfect_ember_sound == "gem_pickup")
	farm.queue_free()
	print("round50: %s, failures: %d"
		% ["ok" if failures == 0 else "red", failures])
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run.call_deferred()
