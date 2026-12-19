extends SceneTree
## Synergy QoL: a legendary affix tag counts as synergy
## tier pressure (gear_affixes promise), green/purple
## affixes carry no tag and add none.
const RelicSynergy := preload("res://game/relic_synergy.gd")
const GearAffixes := preload("res://game/gear_affixes.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var probe = RelicSynergy.new()
	check(probe.has_method("synergy_bonus_with_affixes"),
		"affix synergy policy exists")
	var one_storm := ["static_core"]
	check(RelicSynergy.synergy_bonus(one_storm).is_empty(),
		"one storm relic alone no synergy")
	if probe.has_method("synergy_bonus_with_affixes"):
		var stormheart := GearAffixes.affix_of(
			"legendary", "stormheart")
		var bonus: Dictionary = probe.call(
			"synergy_bonus_with_affixes", one_storm, [stormheart])
		check(float(bonus.get("damage", 0.0)) == 0.08,
			"stormheart completes storm tier 1")
		var green := GearAffixes.affix_of(
			"green", "of_the_bulwark")
		var none: Dictionary = probe.call(
			"synergy_bonus_with_affixes", one_storm, [green])
		check(none.is_empty(), "green affix adds no synergy")
		var two_storm := ["static_core", "tempest_heart"]
		var tier2: Dictionary = probe.call(
			"synergy_bonus_with_affixes", two_storm, [stormheart])
		check(float(tier2.get("damage", 0.0)) == 0.16,
			"stormheart pushes two storm to tier 2")
		var plain: Dictionary = probe.call(
			"synergy_bonus_with_affixes", two_storm, [])
		check(float(plain.get("damage", 0.0)) == 0.08,
			"two storm alone tier 1 positive control")
	print("failures: ", failures)
	quit(1 if failures else 0)
