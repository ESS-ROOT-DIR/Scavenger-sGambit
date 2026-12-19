extends SceneTree
## Farm spawn saved (Micheal 2026-12-19): player
## position close to where left, camera angle preserved.
const Meta := preload("res://game/meta.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var m = Meta.new()
	m.set_farm_spawn(5.0, -12.0, 1.25, 14.0)
	m.save_meta("user://farm_spawn_pin.json")
	var m2 = Meta.new()
	m2.load_meta("user://farm_spawn_pin.json")
	check("spawn survives save load",
		absf(float(m2.farm_spawn.get("x", 0.0)) - 5.0) < 0.001
		and absf(float(m2.farm_spawn.get("z", 0.0)) + 12.0) < 0.001
		and absf(float(m2.farm_spawn.get("yaw", 0.0)) - 1.25) < 0.001
		and absf(float(m2.farm_spawn.get("dist", 0.0)) - 14.0) < 0.001,
		m2.farm_spawn)
	check("tampered spawn cleaned empty",
		Meta.clean_farm_spawn({"x": "east", "z": 0, "yaw": 0, "dist": 9}).is_empty()
		and Meta.clean_farm_spawn(null).is_empty())
	var clamped := Meta.clean_farm_spawn(
		{"x": 999, "z": -999, "yaw": 99, "dist": 999})
	check("spawn clamped rim and zoom",
		clamped["x"] == 39.0 and clamped["z"] == -39.0
		and clamped["dist"] == 30.0
		and absf(float(clamped["yaw"])) <= PI, clamped)
	m2.wipe(0, false)
	check("wipe clears saved spawn", m2.farm_spawn.is_empty())
	# Live farm restores position + camera.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var original: Dictionary = farm.meta.farm_spawn.duplicate()
	farm.player.position.x = 3.0
	farm.player.position.z = -6.0
	farm.cam_yaw = -0.75
	farm.cam_dist = 11.0
	farm._save_farm_spawn()
	check("live save records pos and camera",
		absf(float(farm.meta.farm_spawn["x"]) - 3.0) < 0.001
		and absf(float(farm.meta.farm_spawn["yaw"]) + 0.75) < 0.001
		and absf(float(farm.meta.farm_spawn["dist"]) - 11.0) < 0.001,
		farm.meta.farm_spawn)
	farm.queue_free()
	await process_frame
	var farm2 = load("res://game/farm.tscn").instantiate()
	root.add_child(farm2)
	await process_frame
	await process_frame
	check("reentry spawns close, camera preserved",
		absf(farm2.player.position.x - 3.0) < 0.6
		and absf(farm2.player.position.z + 6.0) < 0.6
		and absf(farm2.cam_yaw + 0.75) < 0.001
		and absf(farm2.cam_dist - 11.0) < 0.001,
		[farm2.player.position, farm2.cam_yaw, farm2.cam_dist])
	farm2.meta.farm_spawn = original
	farm2.meta.save_meta()
	farm2.queue_free()
	print("failures: ", failures)
	quit(1 if failures else 0)
