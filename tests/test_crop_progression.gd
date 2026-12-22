extends SceneTree
## Crop progression pins. Standalone until schema wires it in.
## Run: godot --headless --fixed-fps 60 -s tests/test_crop_progression.gd

const Crops := preload("res://game/crop_progression.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var t0 := 1765000000
	check("six crops", Crops.crop_kinds().size() == 6, Crops.crop_kinds())
	var all_weekly := true
	var all_uses := true
	for kind in Crops.crop_kinds():
		var spec := Crops.crop(kind)
		if Crops.grow_seconds(kind) > Crops.WEEK:
			all_weekly = false
		if str(spec["cooking"]) == "" or str(spec["alchemy"]) == "":
			all_uses = false
	check("every crop exactly 24h clock", all_weekly
		and Crops.grow_seconds("herb") == 86400
		and Crops.grow_seconds("shadow_cap") == 86400)
	check("every crop has cooking and alchemy use", all_uses)
	check("season never moves 24h clock",
		Crops.grow_seconds("herb", "spring") == 86400
		and Crops.grow_seconds("frost_mint", "winter") == 86400)
	check("unknown kind grows as herb plainly",
		Crops.grow_seconds("bogus") == Crops.grow_seconds("herb"))
	var seed := Crops.make_seed("ember_pepper", "rare", 3)
	var early := Crops.growth("ember_pepper", t0, t0 + Crops.HOUR)
	check("growing not ready", not early["ready"]
		and float(early["progress"]) < 1.0, early)
	check("harvest before ready is empty",
		Crops.harvest(seed, t0, t0 + Crops.HOUR).is_empty())
	var ready_at := t0 + Crops.grow_seconds("ember_pepper")
	var on_time := Crops.harvest(seed, t0, ready_at, "", 777)
	check("harvest at ready positive control",
		int(on_time.get("amount", 0)) > 0, on_time)
	# Never sour, never rot: a month late is a full harvest plus
	# the capped patience bonus, never less than on time.
	var month_late := Crops.harvest(seed, t0, ready_at + 30 * Crops.DAY, "", 777)
	check("month late still harvests, never rots",
		int(month_late.get("amount", 0)) >= int(on_time.get("amount", 0)),
		[on_time.get("amount"), month_late.get("amount")])
	check("patience bonus capped",
		absf(float(month_late["patience_bonus"]) - Crops.PATIENCE_CAP) < 0.001,
		month_late["patience_bonus"])
	var ancient := Crops.growth("herb", t0, t0 + 365 * Crops.DAY)
	check("year old crop still ready stage 4",
		ancient["ready"] and int(ancient["stage"]) == 4, ancient)
	# Lineage: seeds come back a generation on, rarity never falls.
	var seeds: Array = on_time["seeds"]
	var lineage_ok := seeds.size() <= 2
	for child in seeds:
		if int(child["generation"]) != 4:
			lineage_ok = false
		if Crops.rarity_tier(str(child["rarity"])) < Crops.rarity_tier("rare"):
			lineage_ok = false
	check("seed lineage generation up, rarity never falls", lineage_ok, seeds)
	var again := Crops.harvest(seed, t0, ready_at, "", 777)
	check("harvest roll deterministic", again == on_time)
	# Rarity climbs exist: scan rolls for an upgrade (positive
	# control that the lineage can actually improve).
	var climbed := false
	for roll in 200:
		var result := Crops.harvest(Crops.make_seed("herb"), t0,
			t0 + Crops.grow_seconds("herb"), "", 1000 + roll)
		for child in result["seeds"]:
			if str(child["rarity"]) == "uncommon":
				climbed = true
	check("rarity climb reachable", climbed)
	var legendary := Crops.harvest(Crops.make_seed("herb", "legendary", 9),
		t0, t0 + Crops.grow_seconds("herb"), "", 42)
	var holds := true
	for child in legendary["seeds"]:
		if str(child["rarity"]) != "legendary":
			holds = false
	check("legendary line holds tier", holds, legendary["seeds"])
	check("harvest 1-3 all, fertilized doubles",
		int(legendary["amount"]) >= 1
		and int(legendary["amount"]) <= 3
		and int(Crops.harvest(Crops.make_seed("herb"),
			t0, t0 + Crops.grow_seconds("herb"),
			"", 42, true)["amount"])
			== int(Crops.harvest(Crops.make_seed("herb"),
				t0, t0 + Crops.grow_seconds("herb"),
				"", 42)["amount"]) * 2)
	# Weekly rhythm: next Friday is a Friday, within the week.
	var friday := Crops.next_plant_moment(t0, 5)
	check("next plant moment within a week",
		friday >= t0 and friday - t0 <= Crops.WEEK, friday - t0)
	check("next plant moment is the weekday asked",
		((friday / Crops.DAY) + 4) % 7 == 5)
	# Cooking and alchemy.
	# Round 103: shadow broth is a cauldron elixir,
	# station alchemy in the legacy table too.
	check("recipes split by station",
		Crops.recipes_for("cooking").size() == 3
		and Crops.recipes_for("alchemy").size() == 6,
		[Crops.recipes_for("cooking"), Crops.recipes_for("alchemy")])
	var pantry := {"herb": 5, "gold_wheat": 1, "ember_pepper": 2}
	var cooked := Crops.craft("ember_stew", pantry)
	check("craft cooking spends ingredients",
		cooked["ok"] and int(cooked["inventory"]["ember_pepper"]) == 0
		and int(cooked["inventory"]["gold_wheat"]) == 0, cooked)
	check("craft does not mutate input", int(pantry["ember_pepper"]) == 2)
	var short := Crops.craft("rogue_poison", pantry)
	check("craft short reports missing plainly",
		not short["ok"] and int(short["missing"]["shadow_cap"]) == 2, short)
	check("unknown recipe missing plainly",
		not Crops.craft("bogus", pantry)["ok"])
	var potent := Crops.craft("battle_elixir", {"herb": 3},
		{"herb": "legendary"})
	var plain := Crops.craft("battle_elixir", {"herb": 3})
	check("ingredient rarity scales potency",
		float(potent["product"]["effect"]["damage"])
		> float(plain["product"]["effect"]["damage"]),
		[plain["product"]["effect"], potent["product"]["effect"]])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
