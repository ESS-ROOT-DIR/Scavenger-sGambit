extends SceneTree
## Match last-hit farm loop pins.
## Run: godot --headless --fixed-fps 60 -s tests/test_match_loops.gd
const Loops := preload("res://game/match_loops.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	check("positive control: ore last hit can drop worm",
		Loops.last_hit_drop("iron", 0.0).id == "worm"
		and Loops.last_hit_drop("gold", 0.19).id == "worm")
	check("ore worm is 20 percent, not more",
		Loops.chance_for("iron") == 0.20
		and Loops.last_hit_drop("iron", 0.20).is_empty()
		and Loops.last_hit_drop("iron", 0.99).is_empty())
	check("tree grub 5 percent halved",
		Loops.chance_for("tree") == 0.05
		and Loops.last_hit_drop("tree", 0.0).id == "glow_grub"
		and Loops.last_hit_drop("tree", 0.05).is_empty())
	check("rock fertilizer, grasses worm",
		Loops.last_hit_drop("rock", 0.0).id == "fertilizer"
		and Loops.chance_for("herb") == 0.075
		and Loops.last_hit_drop("herb", 0.0).id == "worm"
		and Loops.last_hit_drop("unknown", 0.0).is_empty())
	check("ironwood Act1 rare share 0.01, rises later",
		Loops.ironwood_share(0) == 0.0
		and Loops.ironwood_share(0) < Loops.ironwood_share(3))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
