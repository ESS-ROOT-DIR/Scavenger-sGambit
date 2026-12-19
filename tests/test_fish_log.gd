extends SceneTree
## Fish collection log and meal conversion pins. Separate from
## test_scaffold.gd on purpose: schema owns that file this round.
## Run: godot --headless --fixed-fps 60 -s tests/test_fish_log.gd

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")
const FishLog := preload("res://game/fish_log.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_single_source()
	_test_records()
	_test_completion()
	_test_meal_conversion()
	_test_serialize_clean()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

## The species table lives in fishing.gd and nowhere else.
func _test_single_source() -> void:
	var log = FishLog.new()
	var rows: Array = log.entries()
	var ids: Array = []
	for row in rows:
		ids.append(row.id)
	check("log entries are exactly the fishing pond order",
		ids == Fishing.ORDER, ids)
	var titles_match := true
	for row in rows:
		if row.title != str(Fishing.FISH[row.id]["title"]) \
				or row.rarity != int(Fishing.FISH[row.id]["rarity"]):
			titles_match = false
	check("log titles and rarity come from the species table", titles_match)
	var meal_keys: Array = FishLog.MEAL_VALUE.keys()
	meal_keys.sort()
	var order_sorted: Array = Fishing.ORDER.duplicate()
	# Tier-4 epic fish carry meal values before joining the pond
	# table (fishing_epic.gd TIER4_MEAL_VALUE, same 4/5).
	order_sorted.append_array(["nightmare_pike", "gloom_sturgeon"])
	order_sorted.sort()
	check("meal values cover species table plus tier-4 fish",
		meal_keys == order_sorted
		and FishLog.meal_value("nightmare_pike") == 4
		and FishLog.meal_value("gloom_sturgeon") == 5, meal_keys)
	var tier_ids: Array = []
	for row in log.koi_entries():
		tier_ids.append(row.id)
	check("koi entries are exactly the gear tier order",
		tier_ids == Gear.KOI_TIER_ORDER, tier_ids)

func _test_records() -> void:
	var log = FishLog.new()
	var first: Dictionary = log.record_catch("minnow")
	check("first catch is flagged and counted",
		first.ok and first.first_catch and first.count == 1
		and first.total_caught == 1, first)
	var second: Dictionary = log.record_catch("minnow")
	check("second catch is not a first",
		second.ok and not second.first_catch and second.count == 2
		and log.total_caught() == 2, second)
	var ghost: Dictionary = log.record_catch("ghost")
	check("unknown species records nothing",
		not ghost.ok and log.total_caught() == 2 and log.count("ghost") == 0,
		ghost)
	var koi: Dictionary = log.record_catch("ember_koi", "blaze")
	check("koi catch records species and tier firsts",
		koi.ok and koi.first_catch and koi.first_tier
		and koi.tier_count == 1 and log.best_koi_tier() == "blaze", koi)
	var koi2: Dictionary = log.record_catch("ember_koi", "cinder")
	check("lower tier does not replace the best tier record",
		not koi2.first_catch and koi2.first_tier
		and log.best_koi_tier() == "blaze"
		and log.tier_count("cinder") == 1, koi2)
	var legacy: Dictionary = log.record_catch("ember_koi")
	check("tierless legacy koi counts species only",
		legacy.ok and legacy.count == 3 and not legacy.first_tier
		and log.tier_count("cinder") == 1, legacy)
	var wrong: Dictionary = log.record_catch("perch", "phoenix")
	check("a tier on a non-koi is ignored",
		wrong.ok and not wrong.first_tier
		and log.tier_count("phoenix") == 0, wrong)
	check("discovered tracks lifetime counts",
		log.discovered("minnow") and log.discovered("ember_koi")
		and not log.discovered("eel"))

func _test_completion() -> void:
	var log = FishLog.new()
	var empty: Dictionary = log.completion()
	check("empty log is zero percent of ten",
		empty.species_found == 0 and empty.species_total == 6
		and empty.tiers_found == 0 and empty.tiers_total == 4
		and empty.percent == 0, empty)
	for id in Fishing.ORDER:
		log.record_catch(id, "cinder" if id == "ember_koi" else "")
	var partial: Dictionary = log.completion()
	check("all species plus one tier is seventy percent",
		partial.species_found == 6 and partial.tiers_found == 1
		and partial.percent == 70, partial)
	for tier in ["ember", "blaze", "phoenix"]:
		log.record_catch("ember_koi", tier)
	check("full log is one hundred percent",
		log.completion().percent == 100, log.completion())

func _test_meal_conversion() -> void:
	check("commons keep one fish one meal",
		FishLog.meal_value("minnow") == 1
		and FishLog.meal_value("perch") == 1)
	check("better fish cook into more meals",
		FishLog.meal_value("carp") == 2
		and FishLog.meal_value("eel") == 2
		and FishLog.meal_value("catfish") == 3)
	check("koi and unknown fish never convert",
		FishLog.meal_value("ember_koi") == 0
		and FishLog.meal_value("ghost") == 0)
	var stock := {"minnow": 3, "carp": 2, "catfish": 1,
		"ember_koi": 2, "ghost": 4, "eel": 0}
	var result: Dictionary = FishLog.convert_stock(stock)
	check("stock converts at table values",
		result.meals == 3 + 4 + 3, result)
	check("koi and unknown stock survive conversion untouched",
		result.remaining_stock == {"ember_koi": 2, "ghost": 4}, result)
	check("conversion does not mutate the input stock",
		stock == {"minnow": 3, "carp": 2, "catfish": 1,
			"ember_koi": 2, "ghost": 4, "eel": 0}, stock)
	check("empty stock converts to nothing",
		FishLog.convert_stock({}).meals == 0)

func _test_serialize_clean() -> void:
	var log = FishLog.new()
	log.record_catch("carp")
	log.record_catch("carp")
	log.record_catch("ember_koi", "ember")
	var saved: Dictionary = log.serialize()
	var restored = FishLog.new()
	restored.apply_parsed(saved)
	check("serialize roundtrips counts and tiers",
		restored.count("carp") == 2
		and restored.count("ember_koi") == 1
		and restored.tier_count("ember") == 1
		and restored.total_caught() == 3, saved)
	var dirty = FishLog.new()
	dirty.apply_parsed({"counts": {"minnow": 2.9, "ghost": 9, "eel": -3,
			"perch": "many", "carp": 0},
		"koi_tiers": {"cinder": 5, "eclipse": 2}})
	check("clean drops unknown, negative, and non-numeric counts",
		dirty.count("minnow") == 2 and dirty.total_caught() == 2,
		dirty.serialize())
	check("tier records never outnumber koi caught",
		dirty.tier_count("cinder") == 0, dirty.serialize())
	var capped = FishLog.new()
	capped.apply_parsed({"counts": {"ember_koi": 2},
		"koi_tiers": {"cinder": 5, "phoenix": 5}})
	check("excess tier records trim in tier order",
		capped.tier_count("cinder") == 2
		and capped.tier_count("phoenix") == 0, capped.serialize())
	var blank = FishLog.new()
	blank.apply_parsed("not a dictionary")
	check("non-dictionary save fragment cleans to empty",
		blank.total_caught() == 0 and blank.completion().percent == 0)
	var seeded = FishLog.new()
	check("stock seeds a fresh log as a migration floor",
		seeded.seed_from_stock({"perch": 2, "ghost": 1})
		and seeded.count("perch") == 2 and seeded.total_caught() == 2)
	check("seeding never overwrites an existing log",
		not seeded.seed_from_stock({"minnow": 10})
		and seeded.count("minnow") == 0)
