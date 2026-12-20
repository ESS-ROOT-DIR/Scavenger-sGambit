extends SceneTree
## Act biome seed pins: act-gated kinds, difficulty affixes only.
## Run: godot --headless --fixed-fps 60 -s tests/test_act_seeds.gd
const ActSeeds := preload("res://game/act_seeds.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	check("positive control: each act own biome seed",
		ActSeeds.seed_for_act(0) == "swift_mint"
		and ActSeeds.seed_for_act(1) == "shadow_cap"
		and ActSeeds.seed_for_act(2) == "ember_pepper"
		and ActSeeds.seed_for_act(3) == "frost_mint"
		and ActSeeds.biome_for_act(2) == "wastes")
	# Farm plot gate Act 3 (Micheal 2026-12-20).
	check("gated through acts only, farm seeds Act3",
		not ActSeeds.unlocked("herb", 2)
		and ActSeeds.unlocked("herb", 3)
		and not ActSeeds.unlocked("swift_mint", 2)
		and ActSeeds.unlocked("swift_mint", 3)
		and not ActSeeds.unlocked("shadow_cap", 2)
		and ActSeeds.unlocked("shadow_cap", 3)
		and not ActSeeds.unlocked("frost_mint", 3)
		and ActSeeds.unlocked("frost_mint", 4))
	var both: Dictionary = ActSeeds.drop_roll(2, 0.0, 0.0)
	var none: Dictionary = ActSeeds.drop_roll(2, 0.99, 0.99)
	check("herb harvest drops seeds occasionally",
		both.herb_seed == 1 and both.act_seed == 1
		and both.act_kind == "ember_pepper"
		and none.herb_seed == 0 and none.act_seed == 0, [both, none])
	check("difficulty brings better affixes, never kinds",
		ActSeeds.affix_tier(0, 0.5) == 0
		and ActSeeds.affix_tier(3, 0.5) == 1
		and ActSeeds.affix_tier(3, 0.1) == 2
		and ActSeeds.affix_tier(0, 0.01) == 1)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
