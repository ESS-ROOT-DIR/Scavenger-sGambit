extends SceneTree
## Tend ladder rerun truth, standalone.
const Ladder := preload("res://game/tend_ladder.gd")
const PlotStages := preload("res://game/plot_stage_visuals.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	check("season bases 40 30 35 45",
		Ladder.base_seconds("spring", 0, false) == 40.0
		and Ladder.base_seconds("summer", 0, false) == 30.0
		and Ladder.base_seconds("autumn", 0, false) == 35.0
		and Ladder.base_seconds("winter", 0, false) == 45.0)
	check("shop hoe minus10 flat",
		Ladder.base_seconds("spring", 1, false) == 30.0
		and Ladder.base_seconds("winter", 1, false) == 35.0)
	check("legendary minus50 seasonal",
		Ladder.base_seconds("spring", 0, true) == 20.0
		and Ladder.base_seconds("winter", 0, true) == 22.5)
	check("night never affects hoeing",
		Ladder.seconds("spring", "clear", 0, false) == 40.0)
	check("tend cuts 20 33.34 50",
		PlotStages.tend_cut_for_tier(0) == 0.2
		and PlotStages.tend_cut_for_tier(1) == 0.3334
		and PlotStages.tend_cut_for_tier(2) == 0.5)
	# Stacking: rain20 + fert20 + 3 base tends = finish, clamped.
	var plot := {"state": "half", "half_at": 1000, "fertilized": true,
		"rain_bonus": 0.2, "tend_cut_total": 0.6}
	check("stack finishes no overshoot",
		PlotStages.clock_progress(plot, 1000) == 1.0)
	var plot2 := {"state": "half", "half_at": 1000, "fertilized": true,
		"rain_bonus": 0.5, "tend_cut_total": 1.5}
	check("overshoot clamped 1", PlotStages.clock_progress(plot2, 1000) == 1.0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
