extends SceneTree
## Fertilizer truth current tree, standalone.
const PlotStages := preload("res://game/plot_stage_visuals.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	check("20pct cut constant", PlotStages.FERTILIZER_CUT == 0.2)
	var plot := {"state": "half", "half_at": 1000, "fertilized": true}
	check("fertilized progress includes cut",
		absf(PlotStages.clock_progress(plot, 1000) - 0.2) < 0.0001, PlotStages.clock_progress(plot, 1000))
	plot["fertilized"] = false
	check("dry unfertilized control zero", PlotStages.clock_progress(plot, 1000) == 0.0)
	var farm_text := FileAccess.get_file_as_string("res://game/farm.gd")
	check("15 ember bag", farm_text.contains("15 embers"))
	var farm = load("res://game/farm.gd").new()
	farm.meta.fertilizer = 1
	var fertilized_plot := {"state": "half", "fertilized": true}
	check("once per plot guard",
		not farm._apply_bag_fertilizer(fertilized_plot)
		and farm.meta.fertilizer == 1)
	farm.free()
	check("watered half only gate",
		farm_text.contains('state in ["watered", "half"]') or farm_text.contains('"watered", "half"'))
	check("white stones refresh wired", farm_text.contains("_refresh_fertilizer_stones"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
