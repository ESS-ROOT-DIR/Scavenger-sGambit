extends SceneTree
## Fish trophy record pins, positive controls included.
## Separate from test_scaffold.gd on purpose: schema owns that file.
## Run: godot --headless --fixed-fps 60 -s tests/test_fish_trophies.gd

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")
const FishLog := preload("res://game/fish_log.gd")
const Trophies := preload("res://game/fish_trophies.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_single_source()
	_test_size_roll()
	_test_records()
	_test_koi_centerpiece()
	_test_rows_and_clean()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _test_single_source() -> void:
	var size_keys: Array = Trophies.SIZE.keys()
	size_keys.sort()
	var pond: Array = Fishing.ORDER.duplicate()
	pond.sort()
	check("size table is keyed exactly by the fishing species table",
		size_keys == pond, size_keys)
	check("koi tier size ladder matches gear tier order length",
		Trophies.KOI_TIER_SIZE_MULT.size() == Gear.KOI_TIER_ORDER.size())
	var log := FishLog.new()
	var log_ids: Array = []
	for entry in log.entries():
		log_ids.append(entry.id)
	var row_ids: Array = []
	for row in Trophies.new().trophy_rows():
		row_ids.append(row.id)
	check("trophy rows and fish log entries cover the same pond",
		row_ids == Fishing.ORDER and log_ids == Fishing.ORDER, row_ids)
	var titles_match := true
	for row in Trophies.new().trophy_rows():
		if row.title != str(Fishing.FISH[row.id]["title"]) \
				or row.rarity != int(Fishing.FISH[row.id]["rarity"]):
			titles_match = false
	check("row titles and rarity come from the fishing table",
		titles_match)

func _test_size_roll() -> void:
	var a: Dictionary = Trophies.roll_size_seeded(4242, "catfish")
	var b: Dictionary = Trophies.roll_size_seeded(4242, "catfish")
	check("positive control: same seed rolls the same fish size",
		a.ok and a.weight_kg == b.weight_kg
		and a.length_cm == b.length_cm, a)
	var in_range := true
	for fish_id in Fishing.ORDER:
		for seed_value in range(0, 500):
			var rolled: Dictionary = Trophies.roll_size_seeded(
				seed_value, fish_id)
			if rolled.weight_kg < Trophies.min_weight(fish_id) - 0.01 \
					or rolled.weight_kg > Trophies.max_weight(fish_id):
				in_range = false
	check("rolled sizes stay inside every species range", in_range)
	check("higher koi tiers roll bigger ceilings",
		Trophies.max_weight("ember_koi", "phoenix")
			> Trophies.max_weight("ember_koi", "blaze")
		and Trophies.max_weight("ember_koi", "blaze")
			> Trophies.max_weight("ember_koi", "cinder"))
	check("unknown species rolls no size",
		not Trophies.roll_size_seeded(1, "ghost").ok)
	check("weight labels read grams under a kilo, kilos above",
		Trophies.weight_label(0.05) == "50 g"
		and Trophies.weight_label(2.5) == "2.50 kg")

func _test_records() -> void:
	var wall = Trophies.new()
	var first: Dictionary = wall.record_catch("carp", 1.20, "", 100)
	check("positive control: first catch takes the wall",
		first.ok and first.new_record
		and wall.record_for("carp").weight_kg == 1.20, first)
	var smaller: Dictionary = wall.record_catch("carp", 0.80, "", 101)
	check("positive control: smaller catch actually does not replace",
		not smaller.new_record
		and wall.record_for("carp").weight_kg == 1.20
		and wall.record_for("carp").day == 100, smaller)
	var equal: Dictionary = wall.record_catch("carp", 1.20, "", 102)
	check("equal catch does not replace the record holder",
		not equal.new_record and wall.record_for("carp").day == 100)
	var bigger: Dictionary = wall.record_catch("carp", 2.40, "", 103)
	check("positive control: bigger catch actually replaces the record",
		bigger.new_record and bigger.previous.weight_kg == 1.20
		and wall.record_for("carp").weight_kg == 2.40
		and wall.record_for("carp").day == 103, bigger)
	check("record weight clamps to the species ceiling",
		wall.record_catch("minnow", 50.0).record.weight_kg
			== Trophies.max_weight("minnow"))
	check("unknown species records nothing",
		not wall.record_catch("ghost", 1.0).ok
		and not wall.has_record("ghost"))
	var rolled: Dictionary = wall.roll_and_record(777, "eel", "", 104)
	check("positive control: roll and record lands a sized eel",
		rolled.ok and rolled.new_record and rolled.length_cm > 0
		and wall.has_record("eel"), rolled)

func _test_koi_centerpiece() -> void:
	var wall = Trophies.new()
	var centerpieces := 0
	for row in wall.trophy_rows():
		if row.centerpiece:
			centerpieces += 1
	check("exactly one centerpiece and it is the Ember Koi",
		centerpieces == 1 and wall.centerpiece().id == "ember_koi")
	wall.record_catch("ember_koi", 2.90, "cinder", 10)
	var lighter_higher: Dictionary = wall.record_catch("ember_koi",
		1.10, "blaze", 11)
	check("positive control: higher koi tier takes the wall over heavier",
		lighter_higher.new_record
		and wall.record_for("ember_koi").koi_tier == "blaze",
		lighter_higher)
	var heavier_lower: Dictionary = wall.record_catch("ember_koi",
		3.00, "ember", 12)
	check("heavier lower-tier koi does not take the wall back",
		not heavier_lower.new_record
		and wall.record_for("ember_koi").koi_tier == "blaze")
	var same_tier_bigger: Dictionary = wall.record_catch("ember_koi",
		2.00, "blaze", 13)
	check("same tier, bigger koi replaces",
		same_tier_bigger.new_record
		and wall.record_for("ember_koi").weight_kg == 2.00)
	var row: Dictionary = wall.centerpiece()
	check("centerpiece row carries tier title from gear table",
		row.has_record and row.koi_tier == "blaze"
		and row.koi_tier_title == str(Gear.KOI_TIERS["blaze"]["title"])
		and row.weight_label != "", row)
	check("tier on a non-koi is ignored",
		wall.record_catch("perch", 0.40, "phoenix").record.koi_tier == "")

func _test_rows_and_clean() -> void:
	var wall = Trophies.new()
	check("empty wall reports no records and no koi",
		wall.wall_completion() == {"filled": 0,
			"total": Fishing.ORDER.size(), "koi_on_wall": false}
		and not wall.centerpiece().has_record)
	wall.record_catch("catfish", 6.25, "", 50)
	wall.record_catch("ember_koi", 1.50, "ember", 51)
	var restored = Trophies.new()
	restored.apply_parsed(wall.serialize())
	check("serialize roundtrips the wall",
		restored.record_for("catfish").weight_kg == 6.25
		and restored.record_for("ember_koi").koi_tier == "ember"
		and restored.wall_completion().koi_on_wall)
	var dirty = Trophies.new()
	dirty.apply_parsed({"records": {
		"catfish": {"weight_kg": 999.0, "day": 5},
		"ember_koi": {"weight_kg": 999.0, "koi_tier": "phoenix"},
		"perch": {"weight_kg": -2.0},
		"eel": {"weight_kg": "huge"},
		"ghost": {"weight_kg": 5.0},
		"carp": {"weight_kg": 1.0, "koi_tier": "blaze"}}})
	check("clean clamps tampered weights to species ceilings",
		dirty.record_for("catfish").weight_kg
			== Trophies.max_weight("catfish")
		and is_equal_approx(dirty.record_for("ember_koi").weight_kg,
			Trophies.max_weight("ember_koi", "phoenix")), dirty.serialize())
	check("clean drops negative, non-numeric, and unknown records",
		not dirty.has_record("perch") and not dirty.has_record("eel")
		and not dirty.has_record("ghost"))
	check("clean strips koi tier off non-koi records",
		dirty.record_for("carp").koi_tier == "")
	var blank = Trophies.new()
	blank.apply_parsed("not a dictionary")
	check("non-dictionary save cleans to an empty wall",
		blank.wall_completion().filled == 0)
