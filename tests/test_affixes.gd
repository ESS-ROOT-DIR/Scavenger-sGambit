extends SceneTree
## Unified fish+crop affix pins, positive controls included.
## Separate from test_scaffold.gd on purpose: schema owns that file.
## Run: godot --headless --fixed-fps 60 -s tests/test_affixes.gd

const Fishing := preload("res://game/fishing.gd")
const Crops := preload("res://game/crop_progression.gd")
const Affixes := preload("res://game/affixes.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _init() -> void:
	_test_pool_and_gates()
	_test_seeded_roll()
	_test_potency()
	_test_labels_and_clean()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _test_pool_and_gates() -> void:
	check("pool carries the named affixes in fixed order",
		Affixes.ORDER == ["of_embers", "of_the_furnace", "of_haste",
			"of_thorns", "of_moonwater", "of_ash", "of_fortune"])
	check("existing affixes keep their original potency ranges",
		Affixes.AFFIXES["of_embers"]["potency_min"] == 12
		and Affixes.AFFIXES["of_embers"]["potency_max"] == 20
		and Affixes.AFFIXES["of_the_furnace"]["potency_min"] == 15
		and Affixes.AFFIXES["of_the_furnace"]["potency_max"] == 25)
	check("common source rolls only tier-0 affixes",
		Affixes.eligible(0) == ["of_embers", "of_the_furnace", "of_haste"])
	check("tier 1 opens thorns and moonwater",
		Affixes.eligible(1).has("of_thorns")
		and Affixes.eligible(1).has("of_moonwater")
		and not Affixes.eligible(1).has("of_ash"))
	check("tier 2 opens the whole pool",
		Affixes.eligible(2).size() == Affixes.ORDER.size())
	check("fish tier is species rarity from fishing table",
		Affixes.source_tier("fish", "minnow")
			== int(Fishing.FISH["minnow"]["rarity"])
		and Affixes.source_tier("fish", "catfish") == 2
		and Affixes.source_tier("fish", "ghost") == -1)
	check("crop tier is seed rarity from crop progression",
		Affixes.source_tier("crop", "herb", "common") == 0
		and Affixes.source_tier("crop", "herb", "legendary")
			== Crops.RARITIES.size() - 1
		and Affixes.source_tier("crop", "ghost_crop") == -1)
	check("affinity sources roll their affix at triple weight",
		Affixes.roll_weight("of_moonwater", "eel")
			== float(Affixes.AFFIXES["of_moonwater"]["weight"])
				* Affixes.AFFINITY_WEIGHT_MULT
		and Affixes.roll_weight("of_moonwater", "minnow")
			== float(Affixes.AFFIXES["of_moonwater"]["weight"]))

func _test_seeded_roll() -> void:
	var a: Dictionary = Affixes.roll_seeded(4242, "fish", "eel")
	var b: Dictionary = Affixes.roll_seeded(4242, "fish", "eel")
	check("positive control: same seed and source reproduce the roll",
		a.ok and a.affix_id == b.affix_id
		and a.potency_pct == b.potency_pct and a.label == b.label, a)
	var c: Dictionary = Affixes.roll_seeded(4242, "crop", "ember_pepper",
		"rare")
	check("positive control: crop source rolls from the same pool",
		c.ok and Affixes.affix_ok(c.affix_id) and c.tier == 2
		and c.source_kind == "crop", c)
	check("unknown source rolls nothing",
		not Affixes.roll_seeded(1, "fish", "ghost").ok
		and not Affixes.roll_seeded(1, "rock", "herb").ok)
	var gated := true
	var rng := _rng(777)
	for i in 2000:
		var rolled: Dictionary = Affixes.roll(rng, "fish", "minnow")
		if int(Affixes.AFFIXES[rolled.affix_id]["min_tier"]) > 0:
			gated = false
	check("common fish never rolls a gated affix in 2000 rolls", gated)
	var seen := {}
	rng = _rng(31337)
	for i in 4000:
		seen[Affixes.roll(rng, "fish", "catfish").affix_id] = true
	check("tier-2 fish reaches the whole pool",
		seen.size() == Affixes.ORDER.size(), seen.keys())
	var moon := 0
	rng = _rng(2024)
	for i in 4000:
		if Affixes.roll(rng, "fish", "eel").affix_id == "of_moonwater":
			moon += 1
	var moon_plain := 0
	rng = _rng(2024)
	for i in 4000:
		if Affixes.roll(rng, "fish", "carp").affix_id == "of_moonwater":
			moon_plain += 1
	check("affinity source rolls its affix more often",
		moon > moon_plain, [moon, moon_plain])

func _test_potency() -> void:
	check("potency ladder is crop progression rarity mult, single source",
		Affixes.potency_mult(0) == float(Crops.RARITY_MULT[0])
		and Affixes.potency_mult(2) == float(Crops.RARITY_MULT[2])
		and Affixes.potency_mult(99)
			== float(Crops.RARITY_MULT[Crops.RARITY_MULT.size() - 1]))
	var in_range := true
	var rng := _rng(555)
	for i in 2000:
		var rolled: Dictionary = Affixes.roll(rng, "fish", "minnow")
		var spec: Dictionary = Affixes.AFFIXES[rolled.affix_id]
		if rolled.potency_pct < int(spec["potency_min"]) \
				or rolled.potency_pct > int(spec["potency_max"]):
			in_range = false
	check("tier-0 potency stays inside the table range", in_range)
	var scaled := true
	rng = _rng(556)
	for i in 2000:
		var rolled: Dictionary = Affixes.roll(rng, "crop", "herb",
			"legendary")
		var spec: Dictionary = Affixes.AFFIXES[rolled.affix_id]
		var hi := int(round(float(spec["potency_max"])
			* Affixes.potency_mult(4)))
		if rolled.potency_pct > hi:
			scaled = false
	check("legendary potency scales by the ladder, never past it", scaled)
	check("same-kind affixes stack to the cap",
		Affixes.stack_potency({"kind": "damage", "potency_pct": 30},
			{"kind": "damage", "potency_pct": 25})
			== Affixes.STACK_CAP_PCT
		and Affixes.stack_potency({"kind": "damage", "potency_pct": 10},
			{"kind": "damage", "potency_pct": 12}) == 22)
	check("different kinds do not merge",
		Affixes.stack_potency({"kind": "damage", "potency_pct": 10},
			{"kind": "heal", "potency_pct": 25}) == 25)

func _test_labels_and_clean() -> void:
	check("label keeps the existing save format",
		Affixes.label("of_embers", 16) == "of_embers +16%")
	var parsed: Dictionary = Affixes.parse_label("of_the_furnace +21%")
	check("positive control: stored label parses back to kind and potency",
		parsed.ok and parsed.affix_id == "of_the_furnace"
		and parsed.kind == "heal" and parsed.potency_pct == 21, parsed)
	check("malformed and unknown labels refuse",
		not Affixes.parse_label("embers 16").ok
		and not Affixes.parse_label("of_doom +99%").ok
		and not Affixes.parse_label("").ok)
	var rolled: Dictionary = Affixes.roll_seeded(99, "fish", "catfish")
	var restored: Dictionary = Affixes.clean(Affixes.serialize(rolled))
	check("serialize and clean roundtrip a roll",
		restored.ok and restored.affix_id == rolled.affix_id
		and restored.potency_pct == rolled.potency_pct
		and restored.kind == rolled.kind, restored)
	var tampered: Dictionary = Affixes.clean({"affix_id": "of_embers",
		"potency_pct": 9999, "kind": "godmode", "tier": 99})
	check("clean rebuilds kind from table and clamps potency",
		tampered.ok and tampered.kind == "damage"
		and tampered.potency_pct == Affixes.clamp_potency("of_embers", 9999)
		and tampered.potency_pct < 9999, tampered)
	check("clean refuses unknown affixes and non-dictionaries",
		not Affixes.clean({"affix_id": "of_doom"}).ok
		and not Affixes.clean("of_embers +16%").ok)
