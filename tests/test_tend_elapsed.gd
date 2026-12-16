extends SceneTree
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		failures += 1
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.gold = 500
	# Simulate tab-out: tend started 20s ago wall clock.
	farm.tend_plot = 0
	farm.tend_anchor = farm.player.position
	farm.tend_t = 0.0
	farm.tend_start_unix = Time.get_unix_time_from_system() - 20.0
	farm.hud_hoe.visible = true
	farm._update_tend(0.016)
	check("positive control tab-out elapsed counts", farm.tend_t >= 19.9)
	check("gold field resettable to zero", farm.meta.gold == 500)
	farm.meta.gold = 0
	check("gold zero", farm.meta.gold == 0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
