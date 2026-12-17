extends SceneTree
## Pinned farm layout guard. Headless geometry only.
const Touch := preload("res://game/touch_controls.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var fb: Dictionary = Touch.FARM_BUTTONS
	check(fb.size() == 3, "three farm buttons")
	check(float(fb["interact"]["radius"]) == 84.0, "Action radius 84")
	check(fb["interact"]["offset"] == Vector2(-286, -146),
		"Action offset pinned")
	check(float(fb["bag"]["radius"]) == 48.0
		and fb["bag"]["offset"] == Vector2(-110, -110),
		"Bag small right pinned")
	check(float(fb["crafting"]["radius"]) == 48.0
		and fb["crafting"]["offset"] == Vector2(-110, -240),
		"Crafting small right above Bag")
	# Action bottom aligns Bag bottom.
	var action_bottom: float = -146.0 + 84.0
	var bag_bottom: float = -110.0 + 48.0
	check(action_bottom == bag_bottom, "Action bottom aligns Bag")
	# Moved-button positive control.
	var moved := Vector2(-286, -146) + Vector2(40, 0)
	check(moved != fb["interact"]["offset"],
		"positive control moved button detected")
	print("failures: ", failures)
	quit(1 if failures else 0)
