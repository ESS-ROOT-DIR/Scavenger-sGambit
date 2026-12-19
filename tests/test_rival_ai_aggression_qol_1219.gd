extends SceneTree
## Rival AI: cached false aggression roll must not defeat
## predator hunt (aggression 1.0 when player wounded).
const Brain := preload("res://addons/ai/brain.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var probe = Brain.new()
	check(probe.has_method("aggression_allows"),
		"aggression policy exists")
	if probe.has_method("aggression_allows"):
		check(bool(probe.call("aggression_allows", false, 1.0)),
			"predator aggression overrides cached false")
		check(not bool(probe.call("aggression_allows", false, 0.75)),
			"normal aggression cached false stands")
		check(bool(probe.call("aggression_allows", true, 0.75)),
			"cached true fights")
	print("failures: ", failures)
	quit(1 if failures else 0)
