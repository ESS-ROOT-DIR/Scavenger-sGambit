extends RefCounted
## Fish trophy records: biggest catch per species, for hub and farm
## display as data. Pure module, caller-applies: the pond rolls a
## size at catch, records it here, and persists serialize() in meta
## later. Species and rarity single-sourced from fishing.gd, koi
## tiers from fishing_gear.gd, pinned in tests/test_fish_trophies.gd.
##
## The Ember Koi is the centerpiece. Its row is flagged, its record
## compares tier before weight, and a higher tier always takes the
## wall over a heavier lower tier. That is the trophy the pond is
## for. Everything else is a personal best.

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")

const VERSION := 1

## Size ranges per species: the only new table here, keyed exactly
## by the fishing species table. Koi weight scales by tier.
const SIZE := {
	"minnow": {"min_kg": 0.02, "max_kg": 0.12, "max_cm": 9},
	"perch": {"min_kg": 0.10, "max_kg": 0.60, "max_cm": 28},
	"carp": {"min_kg": 0.50, "max_kg": 4.00, "max_cm": 65},
	"eel": {"min_kg": 0.30, "max_kg": 2.50, "max_cm": 95},
	"catfish": {"min_kg": 1.00, "max_kg": 9.00, "max_cm": 110},
	"ember_koi": {"min_kg": 0.40, "max_kg": 3.00, "max_cm": 70},
}
const KOI_TIER_SIZE_MULT := [1.0, 1.5, 2.2, 3.2] ## by tier order index

var records := {} ## species -> {weight_kg, koi_tier, day}

static func species_ok(fish_id: String) -> bool:
	return SIZE.has(fish_id) and Fishing.FISH.has(fish_id)

static func max_weight(fish_id: String, koi_tier: String = "") -> float:
	if not species_ok(fish_id):
		return 0.0
	var top := float(SIZE[fish_id]["max_kg"])
	if fish_id == "ember_koi":
		var idx := Gear.KOI_TIER_ORDER.find(koi_tier)
		if idx >= 0:
			top *= float(KOI_TIER_SIZE_MULT[idx])
	return top

static func min_weight(fish_id: String) -> float:
	if not species_ok(fish_id):
		return 0.0
	return float(SIZE[fish_id]["min_kg"])

## Seeded size at catch. Skewed small: most fish are ordinary, a
## wall fish is rare. Same seed and species, same fish.
static func roll_size(rng: RandomNumberGenerator, fish_id: String,
		koi_tier: String = "") -> Dictionary:
	if not species_ok(fish_id):
		return {"ok": false, "reason": "unknown_species"}
	var lo := min_weight(fish_id)
	var hi := max_weight(fish_id, koi_tier)
	var t := rng.randf()
	var weight := lo + (hi - lo) * t * t
	return {"ok": true, "fish_id": fish_id, "koi_tier": koi_tier,
		"weight_kg": snappedf(weight, 0.01),
		"length_cm": length_cm(fish_id, weight, koi_tier)}

static func roll_size_seeded(seed_value: int, fish_id: String,
		koi_tier: String = "") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return roll_size(rng, fish_id, koi_tier)

## Length from weight against the species ceiling, cube-root so a
## fish twice as heavy is not twice as long.
static func length_cm(fish_id: String, weight_kg: float,
		koi_tier: String = "") -> int:
	if not species_ok(fish_id):
		return 0
	var hi := max_weight(fish_id, koi_tier)
	var frac := clampf(weight_kg / hi, 0.0, 1.0)
	return int(round(pow(frac, 1.0 / 3.0)
		* float(SIZE[fish_id]["max_cm"])))

static func weight_label(weight_kg: float) -> String:
	if weight_kg < 1.0:
		return "%d g" % int(round(weight_kg * 1000.0))
	return "%.2f kg" % weight_kg

## Record a catch. Bigger replaces, smaller or equal does not.
## Koi compares tier first, then weight. Returns what happened so
## the pond can celebrate a new record.
func record_catch(fish_id: String, weight_kg: float,
		koi_tier: String = "", day_number: int = -1) -> Dictionary:
	if not species_ok(fish_id):
		return {"ok": false, "reason": "unknown_species"}
	var tier := koi_tier if fish_id == "ember_koi" \
		and Gear.KOI_TIERS.has(koi_tier) else ""
	var weight := clampf(weight_kg, min_weight(fish_id),
		max_weight(fish_id, tier))
	var previous: Dictionary = records.get(fish_id, {})
	var is_record := previous.is_empty() \
		or _beats(fish_id, weight, tier, previous)
	if is_record:
		records[fish_id] = {"weight_kg": snappedf(weight, 0.01),
			"koi_tier": tier, "day": day_number}
	return {"ok": true, "fish_id": fish_id, "new_record": is_record,
		"weight_kg": snappedf(weight, 0.01), "koi_tier": tier,
		"previous": previous.duplicate(),
		"record": (records[fish_id] as Dictionary).duplicate()}

func _beats(fish_id: String, weight: float, tier: String,
		previous: Dictionary) -> bool:
	if fish_id == "ember_koi":
		var new_idx := Gear.KOI_TIER_ORDER.find(tier)
		var old_idx := Gear.KOI_TIER_ORDER.find(
			str(previous.get("koi_tier", "")))
		if new_idx != old_idx:
			return new_idx > old_idx
	return weight > float(previous.get("weight_kg", 0.0))

## Roll and record in one call for the pond catch site.
func roll_and_record(seed_value: int, fish_id: String,
		koi_tier: String = "", day_number: int = -1) -> Dictionary:
	var sized := roll_size_seeded(seed_value, fish_id, koi_tier)
	if not sized.get("ok", false):
		return sized
	var outcome := record_catch(fish_id, float(sized["weight_kg"]),
		koi_tier, day_number)
	outcome["length_cm"] = sized["length_cm"]
	return outcome

func record_for(fish_id: String) -> Dictionary:
	return (records.get(fish_id, {}) as Dictionary).duplicate()

func has_record(fish_id: String) -> bool:
	return records.has(fish_id)

## Trophy rows for display, pond order. The koi row is flagged as
## the centerpiece; display puts it where the wall wants it.
func trophy_rows() -> Array:
	var out: Array = []
	for fish_id in Fishing.ORDER:
		var record: Dictionary = records.get(fish_id, {})
		var weight := float(record.get("weight_kg", 0.0))
		var tier := str(record.get("koi_tier", ""))
		out.append({"id": fish_id,
			"title": str(Fishing.FISH[fish_id]["title"]),
			"rarity": int(Fishing.FISH[fish_id]["rarity"]),
			"centerpiece": fish_id == "ember_koi",
			"has_record": not record.is_empty(),
			"weight_kg": weight,
			"weight_label": weight_label(weight) if weight > 0.0 else "",
			"length_cm": length_cm(fish_id, weight, tier)
				if weight > 0.0 else 0,
			"koi_tier": tier,
			"koi_tier_title": str(Gear.KOI_TIERS[tier]["title"])
				if Gear.KOI_TIERS.has(tier) else "",
			"day": int(record.get("day", -1))})
	return out

## The centerpiece row on its own, for the top of the wall.
func centerpiece() -> Dictionary:
	for row in trophy_rows():
		if row["centerpiece"]:
			return row
	return {}

## How many species have a fish on the wall, of the pond total.
func wall_completion() -> Dictionary:
	return {"filled": records.size(), "total": Fishing.ORDER.size(),
		"koi_on_wall": records.has("ember_koi")}

## --- Serialize / clean seam for meta later ---

func serialize() -> Dictionary:
	return {"version": VERSION, "records": records.duplicate(true)}

func apply_parsed(raw: Variant) -> void:
	records = {}
	if not raw is Dictionary:
		return
	var raw_records: Variant = raw.get("records", {})
	if not raw_records is Dictionary:
		return
	for fish_id in Fishing.ORDER:
		var entry: Variant = raw_records.get(fish_id, {})
		if not entry is Dictionary:
			continue
		var raw_weight: Variant = entry.get("weight_kg", 0)
		if not raw_weight is int and not raw_weight is float:
			continue
		if float(raw_weight) <= 0.0:
			continue
		var tier := str(entry.get("koi_tier", "")) \
			if fish_id == "ember_koi" \
			and Gear.KOI_TIERS.has(str(entry.get("koi_tier", ""))) else ""
		var weight := clampf(float(raw_weight), min_weight(fish_id),
			max_weight(fish_id, tier))
		var raw_day: Variant = entry.get("day", -1)
		records[fish_id] = {"weight_kg": snappedf(weight, 0.01),
			"koi_tier": tier,
			"day": int(raw_day) if raw_day is int or raw_day is float
				else -1}
