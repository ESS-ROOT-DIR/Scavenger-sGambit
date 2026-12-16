extends SceneTree
## Harvest seed drop pins: occasionally, not self-sustaining.
## Run: godot --headless --fixed-fps 60 -s tests/test_seed_drop.gd
const Farm := preload("res://game/farm.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	check("positive control: low roll drops seeds", Farm.seed_drop(0.0) == 2 and Farm.seed_drop(0.2) == 1)
	check("most harvests drop none", Farm.seed_drop(0.35) == 0 and Farm.seed_drop(0.99) == 0)
	var total := 0
	var any := 0
	for i in 10000:
		var d: int = Farm.seed_drop(float(i) / 10000.0)
		total += d
		if d > 0:
			any += 1
	check("about a third drop, average under half a seed",
		any > 3000 and any < 4000 and total > 3500 and total < 4500,
		[any, total])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
