extends SceneTree
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var meta = load("res://game/meta.gd").new()
	meta.can_tier = 0
	check(meta.water_seconds() == 10.0 and meta.water_can_capacity() == 3, "base can 10s capacity 3")
	meta.can_tier = 1
	check(meta.water_seconds() == 8.0 and meta.water_can_capacity() == 9, "shop can 8s capacity 9")
	meta.can_tier = 2
	check(meta.water_seconds() == 2.0 and meta.water_can_capacity() == 36, "legendary gift can 2s capacity 36")
	meta.can_tier = 0
	meta.ad_boost_until = int(Time.get_unix_time_from_system()) + 600
	check(meta.water_seconds() == 8.0, "ad boost base watering 10-2=8s")
	meta.can_tier = 2
	check(meta.water_seconds() == 0.5, "ad boost legendary floored 0.5s")
	meta.ad_boost_until = 0
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.can_tier = 0
	farm.meta.farm_plots[0] = {"state": "seeded", "seed_kind": "herb"}
	farm._start_water(0)
	check(farm.water_plot == 0 and farm.hud_hoe.visible, "watering bar shows like tending")
	farm.water_start_unix = Time.get_unix_time_from_system() - 11.0
	farm._update_water(0.016)
	check(str(farm.meta.farm_plots[0].state) == "watered", "bar complete advances seeded to watered")
	print("failures: ", failures)
	quit(1 if failures else 0)
