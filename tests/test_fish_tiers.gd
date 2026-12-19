extends SceneTree
## Tiered fish difficulty gate pins, positive controls included.
## Run: godot --headless --fixed-fps 60 -s tests/test_fish_tiers.gd

const Gates := preload("res://game/difficulty_gates.gd")
const Gear := preload("res://game/fishing_gear.gd")
const Bait := preload("res://game/fishing_bait.gd")
const Fishing := preload("res://game/fishing.gd")
const FishTiers := preload("res://game/fish_tiers.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var fresh := {"victories_by_difficulty": {}}
	var beat_normal := {"victories_by_difficulty": {"0": 1}}
	var rich := {"gold": 9999, "shards": 9999}

	check("positive control: beating Normal actually opens tier 1",
		FishTiers.tier_open(beat_normal, 1)
		and FishTiers.max_open_tier(beat_normal) == 1)
	var refused: Dictionary = FishTiers.purchase_verdict(fresh, 1, rich)
	check("positive control: not beating Normal actually refuses",
		not refused.ok and refused.reason == "beat_normal"
		and refused.message.contains("Beat Normal")
		and refused.gold_after == 9999, refused)
	check("positive control: higher tiers stay locked after only Normal",
		not FishTiers.tier_open(beat_normal, 2)
		and not FishTiers.tier_open(beat_normal, 4)
		and FishTiers.rows(beat_normal)[2].gate_text
			== "Beat Hard to unlock")
	var bought: Dictionary = FishTiers.purchase_verdict(
		beat_normal, 1, rich)
	check("positive control: prices carry both gold and shards",
		bought.ok and bought.price_gold > 0
		and bought.price_shards > 0
		and bought.price_placeholder
		and bought.gold_after == 9999 - bought.price_gold
		and bought.shards_after == 9999 - bought.price_shards, bought)
	check("gate order single-sourced from difficulty_gates",
		FishTiers.TIERS[1].gate == Gates.TIERS[0]
		and FishTiers.TIERS[2].gate == Gates.TIERS[1]
		and FishTiers.TIERS[3].gate == Gates.TIERS[2]
		and FishTiers.TIERS[4].gate == Gates.TIERS[3])
	# Meta load migrates old indices to Diablo order
	# (difficulty_migration.gd), so stored wins key Hell at 2.
	var migrated_save := {"victories_by_difficulty":
		{"0": 1, "1": 1, "2": 1}}
	check("migrated-index wins: Hell beaten opens tier 3, not 4",
		FishTiers.max_open_tier(migrated_save) == 3
		and FishTiers.wins_by_tier(migrated_save) == [1, 1, 1, 0],
		FishTiers.wins_by_tier(migrated_save))
	check("no skipping: Nightmare win alone opens nothing past 0",
		FishTiers.max_open_tier({"victories_by_tier":
			[0, 0, 0, 5]}) == 0)
	var ids_ok := true
	for row in FishTiers.TIERS:
		for rod in row.rods:
			ids_ok = ids_ok and Gear.RODS.has(rod)
		for bait in row.baits:
			ids_ok = ids_ok and Bait.BAITS.has(bait)
		for fish in row.fish_pool:
			ids_ok = ids_ok and Fishing.FISH.has(fish)
	check("every gated id exists in gear/bait/fishing tables", ids_ok)
	check("item_tier finds gated items, unknown is ungated",
		FishTiers.item_tier("rods", "reed") == 1
		and FishTiers.item_tier("baits", "koi_lure") == 3
		and FishTiers.item_tier("rods", "ghost") == -1)
	var broke: Dictionary = FishTiers.purchase_verdict(
		beat_normal, 1, {"gold": 9999, "shards": 0})
	check("open gate but short shards refuses, wallet unchanged",
		not broke.ok and broke.reason == "needs_currency"
		and broke.gold_after == 9999, broke)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
