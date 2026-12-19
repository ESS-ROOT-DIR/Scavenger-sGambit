extends SceneTree
## Affix choices show numbers, not titles only.
const GearAffixes := preload("res://game/gear_affixes.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var bulwark := GearAffixes.affix_of("green", "of_the_bulwark")
	check("+2 armor" in GearAffixes.effect_text(bulwark),
		"bulwark effect text numbers")
	check("+2 armor" in GearAffixes.label(bulwark),
		"label carries effect numbers")
	var storm := GearAffixes.affix_of("legendary", "stormheart")
	check("Stormheart" in GearAffixes.label(storm)
		and "+12% damage" in GearAffixes.label(storm),
		"legendary label title and numbers")
	var grey := GearAffixes.affix_of("grey", "")
	check(GearAffixes.label(grey) == "Grey",
		"grey label unchanged")
	var wind := GearAffixes.affix_of("legendary", "windstep")
	check("dash cooldown" in GearAffixes.label(wind),
		"windstep dash cooldown named")
	print("failures: ", failures)
	quit(1 if failures else 0)
