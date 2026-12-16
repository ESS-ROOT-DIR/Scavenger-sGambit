extends RefCounted
## Diablo-style affixes unified over fish and crops. Pure module:
## no nodes, no clock, no meta. Callers roll at cook/harvest time,
## store the result, and apply kind + potency themselves. Rolled
## once, never rerolled on eat, same law as the existing meal affix.
##
## One pool for both sources. Fish tier is species rarity from
## fishing.gd (0 commons, 1 carp/eel, 2 catfish/koi). Crop tier is
## seed rarity from crop_progression.gd (0 common to 4 legendary).
## Potency scales by crop_progression RARITY_MULT for both, so a
## rare fish and a rare crop hit the same multiplier ladder.
##
## Labels keep the existing save format "of_embers +16%", which
## main.gd already parses. Of Embers and Of the Furnace keep their
## original potency ranges exactly. Pinned in tests/test_affixes.gd.

const Fishing := preload("res://game/fishing.gd")
const Crops := preload("res://game/crop_progression.gd")

const VERSION := 1
const STACK_CAP_PCT := 40 ## two same-kind affixes never exceed this
const AFFINITY_WEIGHT_MULT := 3.0

## Fixed order. Iteration order is part of determinism: never sort it.
const ORDER := ["of_embers", "of_the_furnace", "of_haste",
	"of_thorns", "of_moonwater", "of_ash", "of_fortune"]

## min_tier gates the affix behind source rarity. affinity lists
## source ids (fish species or crop kinds) that roll it at triple
## weight: the ingredient leans toward its nature.
const AFFIXES := {
	"of_embers": {"title": "Of Embers", "kind": "damage",
		"min_tier": 0, "potency_min": 12, "potency_max": 20,
		"weight": 30.0, "affinity": ["ember_pepper", "catfish"]},
	"of_the_furnace": {"title": "Of the Furnace", "kind": "heal",
		"min_tier": 0, "potency_min": 15, "potency_max": 25,
		"weight": 30.0, "affinity": ["carp", "gold_wheat"]},
	"of_haste": {"title": "Of Haste", "kind": "haste",
		"min_tier": 0, "potency_min": 8, "potency_max": 14,
		"weight": 25.0, "affinity": ["eel", "swift_mint"]},
	"of_thorns": {"title": "Of Thorns", "kind": "thorns",
		"min_tier": 1, "potency_min": 6, "potency_max": 12,
		"weight": 15.0, "affinity": ["perch", "herb"]},
	"of_moonwater": {"title": "Of Moonwater", "kind": "ward",
		"min_tier": 1, "potency_min": 8, "potency_max": 15,
		"weight": 15.0, "affinity": ["eel", "catfish", "frost_mint"]},
	"of_ash": {"title": "Of Ash", "kind": "dot",
		"min_tier": 2, "potency_min": 4, "potency_max": 9,
		"weight": 10.0, "affinity": ["shadow_cap", "ember_pepper"]},
	"of_fortune": {"title": "Of Fortune", "kind": "luck",
		"min_tier": 2, "potency_min": 10, "potency_max": 20,
		"weight": 10.0, "affinity": ["gold_wheat", "ember_koi"]},
}

static func affix_ok(affix_id: String) -> bool:
	return AFFIXES.has(affix_id)

## Source tier: fish rarity, crop seed rarity. Unknown source is -1.
static func source_tier(source_kind: String, source_id: String,
		crop_rarity: String = "common") -> int:
	match source_kind:
		"fish":
			if Fishing.FISH.has(source_id):
				return int(Fishing.FISH[source_id]["rarity"])
		"crop":
			if Crops.CROPS.has(source_id):
				return Crops.rarity_tier(crop_rarity)
	return -1

## Potency multiplier ladder, single-sourced from crop progression.
static func potency_mult(tier: int) -> float:
	var clamped := clampi(tier, 0, Crops.RARITY_MULT.size() - 1)
	return float(Crops.RARITY_MULT[clamped])

## Affixes a source can roll, pool order, rarity gate applied.
static func eligible(tier: int) -> Array:
	var out: Array = []
	for affix_id in ORDER:
		if tier >= int(AFFIXES[affix_id]["min_tier"]):
			out.append(affix_id)
	return out

static func roll_weight(affix_id: String, source_id: String) -> float:
	if not AFFIXES.has(affix_id):
		return 0.0
	var w := float(AFFIXES[affix_id]["weight"])
	if source_id in AFFIXES[affix_id]["affinity"]:
		w *= AFFINITY_WEIGHT_MULT
	return w

## Roll one affix for a fish or crop source. Seeded by the caller's
## RNG: same seed, same source, same affix and potency.
static func roll(rng: RandomNumberGenerator, source_kind: String,
		source_id: String, crop_rarity: String = "common") -> Dictionary:
	var tier := source_tier(source_kind, source_id, crop_rarity)
	if tier < 0:
		return {"ok": false, "reason": "unknown_source"}
	var pool := eligible(tier)
	var total := 0.0
	for affix_id in pool:
		total += roll_weight(affix_id, source_id)
	var pick := rng.randf() * total
	var chosen: String = pool[pool.size() - 1]
	for affix_id in pool:
		pick -= roll_weight(affix_id, source_id)
		if pick < 0.0:
			chosen = affix_id
			break
	var base := rng.randi_range(int(AFFIXES[chosen]["potency_min"]),
		int(AFFIXES[chosen]["potency_max"]))
	var potency := int(round(float(base) * potency_mult(tier)))
	return {"ok": true, "affix_id": chosen,
		"title": str(AFFIXES[chosen]["title"]),
		"kind": str(AFFIXES[chosen]["kind"]),
		"potency_pct": potency, "tier": tier,
		"source_kind": source_kind, "source_id": source_id,
		"label": label(chosen, potency)}

static func roll_seeded(seed_value: int, source_kind: String,
		source_id: String, crop_rarity: String = "common") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return roll(rng, source_kind, source_id, crop_rarity)

## Existing save label format: "of_embers +16%".
static func label(affix_id: String, potency_pct: int) -> String:
	return "%s +%d%%" % [affix_id, potency_pct]

## Parse a stored label back. Unknown affix or malformed label
## returns ok false; potency clamps to what the table can produce.
static func parse_label(text: String) -> Dictionary:
	var at := text.find(" +")
	if at <= 0 or not text.ends_with("%"):
		return {"ok": false, "reason": "malformed"}
	var affix_id := text.substr(0, at)
	if not AFFIXES.has(affix_id):
		return {"ok": false, "reason": "unknown_affix"}
	var potency := int(text.substr(at + 2).trim_suffix("%"))
	return {"ok": true, "affix_id": affix_id,
		"title": str(AFFIXES[affix_id]["title"]),
		"kind": str(AFFIXES[affix_id]["kind"]),
		"potency_pct": clamp_potency(affix_id, potency),
		"label": label(affix_id, clamp_potency(affix_id, potency))}

static func clamp_potency(affix_id: String, potency_pct: int) -> int:
	if not AFFIXES.has(affix_id):
		return 0
	var lo := int(AFFIXES[affix_id]["potency_min"])
	var hi := int(round(float(AFFIXES[affix_id]["potency_max"])
		* potency_mult(Crops.RARITY_MULT.size() - 1)))
	return clampi(potency_pct, lo, hi)

## Two same-kind affixes stack to a cap; different kinds do not
## merge here, the caller applies each. Returns total potency pct.
static func stack_potency(a: Dictionary, b: Dictionary) -> int:
	if str(a.get("kind", "")) == "" \
			or str(a.get("kind", "")) != str(b.get("kind", "")):
		return maxi(int(a.get("potency_pct", 0)),
			int(b.get("potency_pct", 0)))
	return mini(int(a.get("potency_pct", 0))
		+ int(b.get("potency_pct", 0)), STACK_CAP_PCT)

## Serialize/clean seam for meta later. Kind and title rebuild from
## the table; a tampered save cannot invent potency or kind.
static func serialize(affix: Dictionary) -> Dictionary:
	return {"version": VERSION,
		"affix_id": str(affix.get("affix_id", "")),
		"potency_pct": int(affix.get("potency_pct", 0)),
		"tier": int(affix.get("tier", 0)),
		"source_kind": str(affix.get("source_kind", "")),
		"source_id": str(affix.get("source_id", ""))}

static func clean(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {"ok": false, "reason": "malformed"}
	var affix_id := str(raw.get("affix_id", ""))
	if not AFFIXES.has(affix_id):
		return {"ok": false, "reason": "unknown_affix"}
	var potency := clamp_potency(affix_id,
		int(raw.get("potency_pct", 0)) if raw.get("potency_pct") is int
			or raw.get("potency_pct") is float else 0)
	return {"ok": true, "affix_id": affix_id,
		"title": str(AFFIXES[affix_id]["title"]),
		"kind": str(AFFIXES[affix_id]["kind"]),
		"potency_pct": potency,
		"tier": clampi(int(raw.get("tier", 0)) if raw.get("tier") is int
			or raw.get("tier") is float else 0,
			0, Crops.RARITY_MULT.size() - 1),
		"label": label(affix_id, potency)}
