extends SceneTree
## Seasonal animals pins: shipped facts exact, seasonal presence,
## drops and uses actually work.
## Run: godot --headless --fixed-fps 60 -s tests/test_seasonal_animals.gd

const SeasonalAnimals := preload("res://game/seasonal_animals.gd")
const Creature := preload("res://game/creature.gd")
const SeasonClock := preload("res://game/season_clock.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_shipped()
	_test_seasons()
	_test_drops_uses()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _test_shipped() -> void:
	check("seasons match season clock",
		SeasonalAnimals.SEASONS == SeasonClock.SEASONS)
	for kind in ["rabbit", "rat", "bat", "beast"]:
		check("shipped animal spec " + kind,
			Creature.SPECS.has(kind)
			and SeasonalAnimals.ANIMALS[kind]["skin"] == Creature.SPECS[kind]["skin"]
			and SeasonalAnimals.ANIMALS[kind]["hp"] == Creature.SPECS[kind]["hp"]
			and SeasonalAnimals.ANIMALS[kind]["title"] == Creature.SPECS[kind]["title"])
	check("shipped drop baseline",
		SeasonalAnimals.SHIPPED_DROP == {"hide": 1, "meat": 1, "shards": 2})
	# Every animal skin is a real shipped skin name.
	var skins := {}
	for kind in Creature.SPECS:
		skins[Creature.SPECS[kind]["skin"]] = true
	var skins_ok := true
	for kind in SeasonalAnimals.ANIMALS:
		skins_ok = skins_ok and skins.has(SeasonalAnimals.ANIMALS[kind]["skin"])
	check("all skins exist in creature specs", skins_ok)
	# New items really are new: no item file ships for them yet.
	var new_ok := true
	for item in SeasonalAnimals.NEW_ITEMS:
		new_ok = new_ok and not FileAccess.file_exists(
			"res://data/items/" + item + ".tres")
		new_ok = new_ok and item not in SeasonalAnimals.EXISTING_ITEMS
	check("new items flagged and absent", new_ok)
	for item in SeasonalAnimals.EXISTING_ITEMS:
		check("existing item ships " + item,
			FileAccess.file_exists("res://data/items/" + item + ".tres"))

func _test_seasons() -> void:
	# Positive control: each season has its signature animal and
	# only its signature, common animals persist year round.
	var signature := {"spring": "fawn", "summer": "boar",
		"autumn": "stag", "winter": "wolf"}
	for season in SeasonalAnimals.SEASONS:
		var present := SeasonalAnimals.animals_for_season(season)
		check("signature present " + season,
			present.has(signature[season]), present)
		for kind in ["rabbit", "rat", "bat", "beast"]:
			check("common present " + season + " " + kind,
				present.has(kind), present)
	check("fawn spring only",
		SeasonalAnimals.present_in("fawn", "spring")
		and not SeasonalAnimals.present_in("fawn", "winter"))
	check("wolf winter not spring",
		SeasonalAnimals.present_in("wolf", "winter")
		and not SeasonalAnimals.present_in("wolf", "spring"))
	# Spawn plan scales: rabbits peak spring, bats crash winter,
	# seasonal-only absent means zero count, beast grows with act.
	check("rabbit spring peak",
		SeasonalAnimals.spawn_plan("spring")["rabbit"]
		> SeasonalAnimals.spawn_plan("winter")["rabbit"])
	check("bat winter crash",
		SeasonalAnimals.spawn_plan("winter")["bat"]
		< SeasonalAnimals.spawn_plan("summer")["bat"])
	check("fawn absent winter plan",
		not SeasonalAnimals.spawn_plan("winter").has("fawn"))
	check("beast act scaling",
		SeasonalAnimals.spawn_plan("summer", 3)["beast"]
		> SeasonalAnimals.spawn_plan("summer", 0)["beast"])

func _test_drops_uses() -> void:
	# Baseline always, deterministic per seed, reagents actually
	# drop across seeds (positive control), guaranteed drops land.
	var base := SeasonalAnimals.drops_for("rabbit", 42)
	check("drop baseline always",
		base["hide"] >= 1 and base["meat"] >= 1 and base["shards"] == 2, base)
	check("drops deterministic",
		SeasonalAnimals.drops_for("boar", 7) == SeasonalAnimals.drops_for("boar", 7))
	check("guaranteed venison lands",
		SeasonalAnimals.drops_for("stag", 1).get("venison", 0) == 2)
	var foot_seen := false
	var wing_seen := false
	for seed_v in range(300):
		foot_seen = foot_seen or SeasonalAnimals.drops_for("rabbit", seed_v).has("rabbit_foot")
		wing_seen = wing_seen or SeasonalAnimals.drops_for("bat", seed_v).has("bat_wing")
	check("rare reagents actually drop", foot_seen and wing_seen)
	check("unknown animal baseline only",
		SeasonalAnimals.drops_for("dragon", 1) == {"hide": 1, "meat": 1, "shards": 2})
	# Every drop item has a use or is baseline; every use input is
	# a known item; cooking and alchemy both represented.
	var drop_items := {}
	for kind in SeasonalAnimals.ANIMALS:
		for drop in SeasonalAnimals.ANIMALS[kind]["drops"]:
			drop_items[drop["item"]] = true
	for item in drop_items:
		check("drop has use " + item,
			item in ["meat", "hide"]
			or not SeasonalAnimals.uses_for(item).is_empty())
	var kinds_seen := {}
	for use_id in SeasonalAnimals.USES:
		kinds_seen[SeasonalAnimals.USES[use_id]["kind"]] = true
		for item in SeasonalAnimals.USES[use_id]["inputs"]:
			check("use input known " + use_id + " " + item,
				item in SeasonalAnimals.NEW_ITEMS
				or item in SeasonalAnimals.EXISTING_ITEMS)
	check("cooking and alchemy both present",
		kinds_seen.has("cooking") and kinds_seen.has("alchemy"))
	check("venison cooks",
		SeasonalAnimals.uses_for("venison").has("cooked_venison"))
