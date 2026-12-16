extends SceneTree
## Fish tier shop adapter pins, positive controls included.
## Run: godot --headless --fixed-fps 60 -s tests/test_fish_tier_shop.gd

const FishTiers := preload("res://game/fish_tiers.gd")
const Shop := preload("res://game/fish_tier_shop.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var beat_normal := {"victories_by_difficulty": {"0": 1}}
	var fresh := {"victories_by_difficulty": {}}
	var rich := {"gold": 9999, "shards": 9999}
	var state := Shop.default_state()

	var bought: Dictionary = Shop.purchase(beat_normal, state, 1, rich)
	check("positive control: buying open tier marks it owned",
		bought.ok and Shop.owned_tier(bought.state) == 1
		and bought.gold_after
			== 9999 - int(FishTiers.TIERS[1]["price_gold"])
		and bought.shards_after
			== 9999 - int(FishTiers.TIERS[1]["price_shards"])
		and Shop.owned_tier(state) == 0, bought)
	var locked: Dictionary = Shop.purchase(fresh, state, 1, rich)
	check("positive control: locked tier refuses, state unchanged",
		not locked.ok and locked.reason == "beat_normal"
		and locked.state == state
		and locked.gold_after == 9999, locked)
	var round: Dictionary = Shop.deserialize(
		Shop.serialize(bought.state))
	check("positive control: serialize round-trip preserves owned tier",
		Shop.owned_tier(round) == 1, round)
	check("positive control: missing-field save defaults to tier 0",
		Shop.owned_tier(Shop.deserialize(null)) == 0
		and Shop.owned_tier(Shop.deserialize({})) == 0
		and Shop.owned_tier(Shop.deserialize("junk")) == 0)
	check("tampered owned tier clamps to the top tier",
		Shop.owned_tier(Shop.deserialize({"owned_tier": 99}))
			== FishTiers.TIERS.size() - 1
		and Shop.owned_tier(Shop.deserialize(
			{"owned_tier": -3})) == 0)
	var rows: Array = Shop.rows(beat_normal, bought.state, rich)
	check("rows join gate, owned, and placeholder prices",
		rows[0].owned and rows[1].owned and not rows[1].locked
		and rows[2].locked and rows[2].next
		and rows[2].gate_text == "Beat Hard to unlock"
		and rows[2].price_placeholder
		and rows[2].price_gold
			== int(FishTiers.TIERS[2]["price_gold"]), rows[2])
	var skip: Dictionary = Shop.purchase(beat_normal, state, 2, rich)
	check("tiers buy in order, skipping refuses unchanged",
		not skip.ok and skip.reason == "buy_in_order"
		and skip.state == state, skip)
	var again: Dictionary = Shop.purchase(beat_normal,
		bought.state, 1, rich)
	check("already-owned tier refuses, no double charge",
		not again.ok and again.reason == "already_owned"
		and again.gold_after == 9999, again)
	var broke: Dictionary = Shop.purchase(beat_normal, state, 1,
		{"gold": 9999, "shards": 0})
	check("short currency refuses, state unchanged",
		not broke.ok and broke.reason == "needs_currency"
		and broke.state == state, broke)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
