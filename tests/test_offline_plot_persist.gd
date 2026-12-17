extends SceneTree
## Fertilizer pests persist offline gap, standalone.
const Meta := preload("res://game/meta.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var meta = Meta.new()
	meta.farm_plots = [{"state": "half", "fertilized": true,
		"pest": {"kind": "aphids", "severity": 2}}]
	meta.fertilizer = 3
	meta.farm_wipe_v = 99
	meta.plot_count = 9
	var meta2 = Meta.new()
	meta2.apply_parsed(meta.to_dict())
	check("fertilized flag persists", bool(meta2.farm_plots[0].fertilized))
	check("pest persists severity", int(meta2.farm_plots[0].pest.severity) == 2)
	check("fertilizer bags persist", meta2.fertilizer == 3)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
