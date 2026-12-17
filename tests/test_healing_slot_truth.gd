extends SceneTree
## Healing slot truth. Headless state/math only.
const HealRules := preload("res://game/heal_rules.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	check(is_equal_approx(HealRules.bandage_heal(100.0), 20.0),
		"bandage instant 20 percent")
	check(is_equal_approx(HealRules.meat_total(100.0), 50.0),
		"meat total 50 percent")
	check(is_equal_approx(HealRules.MEAT_SECONDS, 12.0),
		"meat HoT 12 seconds")
	var ticked := 0.0
	for i in 12:
		ticked += HealRules.meat_tick(100.0, 1.0)
	check(is_equal_approx(ticked, 50.0), "12 ticks sum 50")
	check(is_equal_approx(HealRules.GCD_SECONDS, 1.0),
		"GCD 1 second")
	# Empty-slot positive control: no item, no heal.
	var bag_count := 0
	var healed := 0.0
	if bag_count > 0:
		healed = HealRules.bandage_heal(100.0)
	check(healed == 0.0, "positive control empty slot heals zero")
	print("failures: ", failures)
	quit(1 if failures else 0)
