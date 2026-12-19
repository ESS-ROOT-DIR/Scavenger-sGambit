extends RefCounted
## Relic synergy tags and rival draft policy. Pure functions: the
## game owns bodies and panels, this owns which relic a Brain wants
## and what a tag set does to that Brain. Every relic carries one
## tag; two of a tag is synergy tier 1, three or more is tier 2.
## Rivals draft real relics from the same pool the player drafts,
## weighted toward completing a synergy and toward their archetype,
## so a rival build is a build, not a flat stat drip.

const TAGS := {
	"stormcallers_crown": "storm", "static_core": "storm",
	"gravity_vortex": "storm",
	"auto_nova": "auto", "auto_volley": "auto",
	"auto_bigshot": "auto", "orbiting_blades": "auto",
	"blink_strike": "dash", "dash_nova": "dash",
	"feather_step": "dash",
	"blood_pact": "blood", "vampiric_swarm": "blood",
	"crit_explosion": "crit", "glass_cannon": "crit",
	"proc_doubler": "crit",
	"tempest_heart": "storm", "cyclone_sigil": "storm",
	"stormglass_lens": "storm",
	"auto_mortar": "auto", "auto_mend": "auto",
	"auto_snare": "auto", "auto_lance": "auto",
	"dash_aegis": "dash", "dash_trail": "dash",
	"slipstream": "dash",
	"crimson_aegis": "blood", "bloodrush": "blood",
	"keen_edge": "crit", "crit_cascade": "crit",
	"deadeye_lens": "crit",
}

## What each archetype reaches for first. A preference, not a lock:
## synergy completion outweighs it.
const ARCHETYPE_TAG := {
	"climber": "dash", "archer": "crit", "mage": "storm",
	"shield": "blood", "bomber": "auto", "healer": "blood",
	"phantom": "crit", "monk": "dash", "starfall": "auto",
	"grunt": "crit",
}

## Stat bonus per synergy tier, on top of the relics' own effects.
## Tier 2 is double tier 1. Damage is a fraction added to
## damage_scale; max_health is flat HP.
const SYNERGY_EFFECTS := {
	"storm": {"damage": 0.08},
	"auto": {"damage": 0.06, "max_health": 8.0},
	"dash": {"damage": 0.05, "move_speed": 0.06},
	"blood": {"max_health": 15.0},
	"crit": {"damage": 0.10},
}

static func tag_of(relic_id: String) -> String:
	return str(TAGS.get(relic_id, ""))

static func count_tags(owned_ids: Array) -> Dictionary:
	var counts := {}
	for id in owned_ids:
		var tag := tag_of(str(id))
		if tag != "":
			counts[tag] = int(counts.get(tag, 0)) + 1
	return counts

static func synergy_tier(owned_ids: Array, tag: String) -> int:
	var n := int(count_tags(owned_ids).get(tag, 0))
	if n >= 3:
		return 2
	if n == 2:
		return 1
	return 0

## Sum of the owned relics' own effects plus synergy tier bonuses.
## relics_by_id maps id -> Resource with an effects dictionary.
static func effect_totals(relics_by_id: Dictionary,
		owned_ids: Array, levels: Dictionary = {}) -> Dictionary:
	var totals := {}
	for id in owned_ids:
		var relic: Resource = relics_by_id.get(str(id))
		if relic == null:
			continue
		var mult := level_mult(int(levels.get(str(id), 1)))
		for stat in relic.effects:
			totals[stat] = float(totals.get(stat, 0.0)) \
				+ float(relic.effects[stat]) * mult
	var counts := count_tags(owned_ids)
	for tag in counts:
		var tier := synergy_tier(owned_ids, tag)
		if tier == 0:
			continue
		for stat in SYNERGY_EFFECTS[tag]:
			totals[stat] = float(totals.get(stat, 0.0)) \
				+ float(SYNERGY_EFFECTS[tag][stat]) * tier
	return totals

## Synergy tier bonuses alone, for a body whose relic effects are
## already counted elsewhere (the player's skill tree).
static func synergy_bonus(owned_ids: Array) -> Dictionary:
	return synergy_bonus_with_affixes(owned_ids, [])


## Synergy bonus counting legendary affix tags as tier
## pressure: one storm relic + Stormheart is storm tier 1.
## Green/purple affixes carry no tag and add nothing.
static func synergy_bonus_with_affixes(owned_ids: Array,
		affixes: Array) -> Dictionary:
	var totals := {}
	var counts := count_tags(owned_ids)
	for affix in affixes:
		if affix is Dictionary:
			var tag := str(affix.get("tag", ""))
			if tag in SYNERGY_EFFECTS:
				counts[tag] = int(counts.get(tag, 0)) + 1
	for tag in counts:
		var n := int(counts[tag])
		var tier := 2 if n >= 3 else 1 if n == 2 else 0
		if tier == 0:
			continue
		for stat in SYNERGY_EFFECTS[tag]:
			totals[stat] = float(totals.get(stat, 0.0)) \
				+ float(SYNERGY_EFFECTS[tag][stat]) * tier
	return totals

## How a tag set bends a Brain. Multipliers default to 1, adds to 0;
## the game applies these over its phase utilities every tick, so
## synergy is behavior, not just numbers on the body.
static func brain_bias(owned_ids: Array) -> Dictionary:
	var bias := {"u_fight": 1.0, "u_farm": 1.0, "aggression": 0.0,
		"dash_bonus": 0.0, "kite_scale": 1.0, "sight": 1.0}
	var counts := count_tags(owned_ids)
	for tag in counts:
		var tier := synergy_tier(owned_ids, tag)
		if tier == 0:
			continue
		match tag:
			"dash":
				bias["dash_bonus"] += 0.15 * tier
				bias["aggression"] += 0.05 * tier
			"blood":
				bias["u_fight"] *= 1.0 + 0.2 * tier
				bias["aggression"] += 0.1 * tier
			"storm":
				bias["kite_scale"] *= 1.0 + 0.2 * tier
				bias["sight"] *= 1.0 + 0.1 * tier
			"auto":
				## Autos work while hands farm: farm more, kite wider.
				bias["u_farm"] *= 1.0 + 0.15 * tier
				bias["kite_scale"] *= 1.0 + 0.1 * tier
			"crit":
				bias["u_fight"] *= 1.0 + 0.15 * tier
				bias["aggression"] += 0.05 * tier
	return bias

## One rival draft pick from the pool it does not already own.
## Weight: base 1, +3 if it completes or extends a synergy the
## rival is building (owned tag count >= 1), +1.5 archetype tag.
## Deterministic for a given rng state; empty pool returns "".
static func draft_pick(pool_ids: Array, owned_ids: Array,
		archetype: String, rng: RandomNumberGenerator) -> String:
	var counts := count_tags(owned_ids)
	var pref := str(ARCHETYPE_TAG.get(archetype, ""))
	var total := 0.0
	var weights: Array[float] = []
	for id in pool_ids:
		var tag := tag_of(str(id))
		var w := 1.0
		if int(counts.get(tag, 0)) >= 1:
			w += 3.0
		if tag == pref:
			w += 1.5
		weights.append(w)
		total += w
	if total <= 0.0:
		return ""
	var roll := rng.randf() * total
	for i in pool_ids.size():
		roll -= weights[i]
		if roll < 0.0:
			return str(pool_ids[i])
	return str(pool_ids[pool_ids.size() - 1])

## Rival starting relics by difficulty (Micheal 2026-12-18):
## Normal none, Hard one random, Hell two, Nightmare three.
const RIVAL_START_RELICS := [0, 1, 2, 3]
const PLAYER_RELIC_CAP := 5
const RELIC_LEVEL_CAP := 5
static func rival_start_count(difficulty: int) -> int:
	return RIVAL_START_RELICS[clampi(difficulty, 0, 3)]

## Relic levels (prestige kept relic upgrades weekly): stats
## scale +25% per level past 1. Behavior changes at level 3
## (extra target / wider radius / faster procs) and again at 5.
static func level_mult(level: int) -> float:
	return 1.0 + 0.25 * float(clampi(level, 1, RELIC_LEVEL_CAP) - 1)
static func behavior(relic_id: String, level: int) -> Dictionary:
	var lv := clampi(level, 1, RELIC_LEVEL_CAP)
	var out := {"level": lv, "stat_mult": level_mult(lv),
		"proc_mult": 1.0, "extra_targets": 0, "radius_mult": 1.0,
		"extra_blades": 0, "heal_cap_mult": 1.0}
	if lv >= 2:
		out["proc_mult"] = 1.25
	if lv >= 3:
		out["proc_mult"] = 1.5
		out["extra_targets"] = 1
		out["radius_mult"] = 1.25
		out["extra_blades"] = 1
		out["heal_cap_mult"] = 1.5
	if lv >= 4:
		out["proc_mult"] = 1.75
		out["radius_mult"] = 1.5
	if lv >= 5:
		out["proc_mult"] = 2.0
		out["extra_targets"] = 2
		out["radius_mult"] = 1.75
		out["extra_blades"] = 2
		out["heal_cap_mult"] = 2.0
	return out

## Double options, synergy aligned: first option is drawn from
## the aligned pool (archetype tag or a tag already owned) when
## one exists, second is a weighted draw from the rest. Two
## distinct relics, never one already owned.
static func draw_two_options(pool_ids: Array, owned_ids: Array,
		archetype: String, rng: RandomNumberGenerator) -> Array:
	var pool: Array = []
	for id in pool_ids:
		if str(id) not in owned_ids and str(id) not in pool:
			pool.append(str(id))
	if pool.is_empty():
		return []
	var counts := count_tags(owned_ids)
	var pref := str(ARCHETYPE_TAG.get(archetype, ""))
	var aligned: Array = []
	for id in pool:
		var tag := tag_of(str(id))
		if tag == pref or int(counts.get(tag, 0)) >= 1:
			aligned.append(id)
	var first := draft_pick(aligned if not aligned.is_empty() else pool,
		owned_ids, archetype, rng)
	var out: Array = [first]
	var rest: Array = pool.filter(func(id: Variant) -> bool:
		return str(id) != first)
	if not rest.is_empty():
		out.append(draft_pick(rest, owned_ids + out, archetype, rng))
	return out
