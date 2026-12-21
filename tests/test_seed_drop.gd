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
	check("seeds 0-2 all crops", Farm.seed_drop(0.0) == 0 and Farm.seed_drop(0.5) == 1 and Farm.seed_drop(0.99) == 2)
	check("harvest 1-3, fertilized doubles", Farm.harvest_yield(0.0) == 1 and Farm.harvest_yield(0.99) == 3 and Farm.harvest_yield(0.99, true) == 6 and Farm.seed_drop(0.99, true) == 4)
	var total := 0
	var any := 0
	for i in 10000:
		var d: int = Farm.seed_drop(float(i) / 10000.0)
		total += d
		if d > 0:
			any += 1
	check("even thirds: average one seed",
		any > 6500 and any < 6800 and total > 9900 and total < 10100,
		[any, total])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
