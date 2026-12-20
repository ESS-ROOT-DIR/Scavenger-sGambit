extends RefCounted
const SaveClean := preload("res://addons/save_clean/save_clean.gd")
## Fish collection log and meal conversion as pure functions over a
## small state dictionary. No nodes, no clock, no meta: the caller
## owns saving (serialize/apply_parsed are the seam) and applies meal
## conversions to stock. Species come only from fishing.gd and koi
## tiers only from fishing_gear.gd, single-sourced, pinned in
## tests/test_fish_log.gd.

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")

const VERSION := 1

## Meals one fish cooks into at the furnace. Commons keep the
## original 1 fish = 1 meal. Ember Koi converts to nothing: a koi is
## embers and a trophy, and cooking one would be a trap choice.
const MEAL_VALUE := {
	"chub": 1,
	"perch": 1,
	"carp": 2,
	"eel": 2,
	"catfish": 3,
	"ember_koi": 0,
	# Tier-4 placeholder meal values, Micheal tunes.
	"nightmare_pike": 4,
	"gloom_sturgeon": 5,
}

var counts := {} ## species id -> lifetime caught
var koi_tiers := {} ## tier id -> lifetime caught

## Record one catch. Returns what the UI needs to celebrate:
## {ok, first_catch, first_tier, count, tier_count, total_caught}.
## Unknown species change nothing. A tier only counts on a koi;
## a koi with no tier (legacy catch) counts as species only.
func record_catch(fish_id: String, koi_tier: String = "") -> Dictionary:
	if not Fishing.FISH.has(fish_id):
		return {"ok": false, "first_catch": false, "first_tier": false,
			"count": 0, "tier_count": 0, "total_caught": total_caught()}
	var first_catch := count(fish_id) == 0
	counts[fish_id] = count(fish_id) + 1
	var first_tier := false
	var tier_n := 0
	if fish_id == "ember_koi" and Gear.KOI_TIERS.has(koi_tier):
		first_tier = tier_count(koi_tier) == 0
		koi_tiers[koi_tier] = tier_count(koi_tier) + 1
		tier_n = tier_count(koi_tier)
	return {"ok": true, "first_catch": first_catch,
		"first_tier": first_tier, "count": count(fish_id),
		"tier_count": tier_n, "total_caught": total_caught()}

func count(fish_id: String) -> int:
	return int(counts.get(fish_id, 0))

func tier_count(tier_id: String) -> int:
	return int(koi_tiers.get(tier_id, 0))

func total_caught() -> int:
	var n := 0
	for id in Fishing.ORDER:
		n += count(id)
	return n

func discovered(fish_id: String) -> bool:
	return count(fish_id) > 0

## Highest koi tier ever caught, or "" if none. Tier order is the
## gear table's order, cinder up to phoenix.
func best_koi_tier() -> String:
	var best := ""
	for tier in Gear.KOI_TIER_ORDER:
		if tier_count(tier) > 0:
			best = tier
	return best

## Collection screen rows, pond order, titles and rarity straight
## from the species table.
func entries() -> Array:
	var out: Array = []
	for id in Fishing.ORDER:
		out.append({"id": id, "title": str(Fishing.FISH[id]["title"]),
			"rarity": int(Fishing.FISH[id]["rarity"]),
			"count": count(id), "discovered": discovered(id),
			"meal_value": meal_value(id)})
	return out

func koi_entries() -> Array:
	var out: Array = []
	for tier in Gear.KOI_TIER_ORDER:
		out.append({"id": tier, "title": str(Gear.KOI_TIERS[tier]["title"]),
			"count": tier_count(tier),
			"discovered": tier_count(tier) > 0,
			"embers": int(Gear.KOI_TIERS[tier]["embers"])})
	return out

## Species plus koi tiers, one honest percentage.
func completion() -> Dictionary:
	var species_found := 0
	for id in Fishing.ORDER:
		if discovered(id):
			species_found += 1
	var tiers_found := 0
	for tier in Gear.KOI_TIER_ORDER:
		if tier_count(tier) > 0:
			tiers_found += 1
	var total: int = Fishing.ORDER.size() + Gear.KOI_TIER_ORDER.size()
	return {"species_found": species_found,
		"species_total": Fishing.ORDER.size(),
		"tiers_found": tiers_found,
		"tiers_total": Gear.KOI_TIER_ORDER.size(),
		"percent": int(round(100.0 * float(species_found + tiers_found)
			/ float(total)))}

static func meal_value(fish_id: String) -> int:
	return int(MEAL_VALUE.get(fish_id, 0))

## Convert a fish stock dictionary (meta's fish_stock shape) into
## meals. Pure: input is not mutated. Koi and unknown ids stay in
## remaining_stock untouched; everything else cooks at MEAL_VALUE.
static func convert_stock(stock: Dictionary) -> Dictionary:
	var meals := 0
	var remaining := {}
	var converted := {}
	for id in stock:
		var n := _clean_count(stock[id])
		if n <= 0:
			continue
		var value := meal_value(str(id))
		if value <= 0:
			remaining[str(id)] = n
			continue
		meals += n * value
		converted[str(id)] = n
	return {"meals": meals, "converted": converted,
		"remaining_stock": remaining}

func serialize() -> Dictionary:
	return {"version": VERSION, "counts": counts.duplicate(),
		"koi_tiers": koi_tiers.duplicate()}

## Clean a parsed save fragment. Unknown species and tiers drop,
## non-positive and non-numeric counts drop, and tier records can
## never outnumber the koi actually caught.
func apply_parsed(raw: Variant) -> void:
	counts = {}
	koi_tiers = {}
	if not raw is Dictionary:
		return
	var raw_counts: Variant = raw.get("counts", null)
	if raw_counts is Dictionary and raw_counts.has("minnow"):
		# Pre-rename saves: minnow was always chub.
		raw_counts = raw_counts.duplicate()
		raw_counts["chub"] = int(raw_counts.get("chub", 0)) \
			+ int(raw_counts["minnow"])
		raw_counts.erase("minnow")
	counts = _clean_counts(raw_counts, Fishing.ORDER)
	var tiers := _clean_counts(raw.get("koi_tiers", null),
		Gear.KOI_TIER_ORDER)
	var koi_left := count("ember_koi")
	for tier in Gear.KOI_TIER_ORDER:
		var n := mini(int(tiers.get(tier, 0)), koi_left)
		if n > 0:
			koi_tiers[tier] = n
			koi_left -= n

## Migration floor for saves that predate the log: seed lifetime
## counts from fish currently in stock. Undercounts history, never
## invents catches. No-op once the log has any record.
func seed_from_stock(stock: Dictionary) -> bool:
	if total_caught() > 0:
		return false
	counts = _clean_counts(stock, Fishing.ORDER)
	return total_caught() > 0

static func _clean_count(raw: Variant) -> int:
	return SaveClean.clamped_int(raw, 0, 999999)

static func _clean_counts(raw: Variant, known_ids: Array) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for id in raw:
		if str(id) in known_ids:
			var n := _clean_count(raw[id])
			if n > 0:
				out[str(id)] = n
	return out
