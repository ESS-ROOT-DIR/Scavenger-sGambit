extends RefCounted
## Ascension tiers: difficulty past Hell, as pure data. Caller
## applies the multipliers; this module never touches a save.
## Tier 0 is identity, pinned exactly against the shipped game:
## meta.gd difficulty table (enemy HP/damage per tier,
## rewards 1+0.75/d), main.gd rival Brain base (u_farm 55,
## u_fight 25, sight 25, aggression 0.75, tech rush 1.6 for 60s),
## run_config.gd phase multipliers (read-only reference, no
## difficulty numbers live there).
##
## Mismatches flagged plainly: rival eco pace is NOT difficulty
## scaled in main.gd today (u_farm is phase x tech rush only), so
## eco_mult here is a new axis, not a restatement. Gambit.gd
## duplicates meta's reward formula; ascension reward_mult stacks
## on top of difficulty reward, it does not replace it.

const Meta := preload("res://game/meta.gd")
const MAX_TIER := 10

## Shipped base numbers, tier 0 identity.
const BASE := {"u_farm": 55.0, "u_fight": 25.0, "sight": 25.0,
	"aggression": 0.75, "tech_rush": 1.6, "tech_rush_sec": 60.0}

## Per-tier scaling. Enemy stats grow slower than rewards early,
## eco pace is the real pressure: rivals gear faster every tier.
static func tier_table(tier: int) -> Dictionary:
	var t := clampi(tier, 0, MAX_TIER)
	return {
		"tier": t,
		"enemy_hp_mult": 1.0 + 0.12 * t,
		"enemy_damage_mult": 1.0 + 0.08 * t,
		"rival_eco_mult": 1.0 + 0.10 * t,
		"rival_aggression": minf(1.0, BASE["aggression"] + 0.02 * t),
		"rival_sight_mult": 1.0 + 0.02 * t,
		"tech_rush_sec": BASE["tech_rush_sec"] + 10.0 * t,
		"reward_mult": 1.0 + 0.15 * t,
		"shard_mult": 1.0 + 0.15 * t,
	}

## Combined with meta difficulty: difficulty sets the base table,
## ascension stacks multiplicatively on top.
static func combined(difficulty: int, tier: int) -> Dictionary:
	var d := clampi(difficulty, 0, 3)
	var a := tier_table(tier)
	return {
		"enemy_hp_mult": Meta.enemy_hp_mult(d) * a["enemy_hp_mult"],
		"enemy_damage_mult": Meta.enemy_damage_mult(d) * a["enemy_damage_mult"],
		"reward_mult": (1.0 + 0.75 * d) * a["reward_mult"],
		"rival_eco_mult": a["rival_eco_mult"],
		"rival_aggression": a["rival_aggression"],
		"rival_sight_mult": a["rival_sight_mult"],
		"tech_rush_sec": a["tech_rush_sec"],
	}

## Rival Brain utilities at a tier, phase multipliers from
## run_config applied by the caller on top of these bases.
static func rival_brain_base(tier: int) -> Dictionary:
	var a := tier_table(tier)
	return {"u_farm": BASE["u_farm"] * a["rival_eco_mult"],
		"u_fight": BASE["u_fight"],
		"sight": BASE["sight"] * a["rival_sight_mult"],
		"aggression": a["rival_aggression"],
		"tech_rush": BASE["tech_rush"],
		"tech_rush_sec": a["tech_rush_sec"]}

## Unlock gating from plain inputs:
## {"hell_victories": int, "ascension_wins": {tier: wins},
##  "prestige_tier": int}
## Ascension 1 opens on a Hell victory. Each tier win opens the
## next. Prestige caps the climb: cap = 2 + 2 per prestige tier,
## so deep ascension needs the prestige record behind it.
static func max_unlocked(record: Dictionary) -> int:
	if int(record.get("hell_victories", 0)) < 1:
		return 0
	var wins: Dictionary = record.get("ascension_wins", {})
	var unlocked := 1
	while unlocked <= MAX_TIER \
			and int(wins.get(str(unlocked), wins.get(unlocked, 0))) >= 1:
		unlocked += 1
	var cap := mini(MAX_TIER,
		2 + 2 * int(record.get("prestige_tier", 0)))
	return mini(unlocked, cap)

static func tier_unlocked(record: Dictionary, tier: int) -> bool:
	return clampi(tier, 0, MAX_TIER) <= max_unlocked(record)

static func next_gate_text(record: Dictionary) -> String:
	var unlocked := max_unlocked(record)
	if unlocked >= MAX_TIER:
		return "All ascension tiers unlocked."
	if int(record.get("hell_victories", 0)) < 1:
		return "Ascension 1 unlocks: win on Hell."
	var cap := mini(MAX_TIER,
		2 + 2 * int(record.get("prestige_tier", 0)))
	if unlocked >= cap:
		return "Ascension %d unlocks: prestige tier %d." % [
			unlocked + 1, int(ceil(float(unlocked + 1 - 2) / 2.0))]
	return "Ascension %d unlocks: win Ascension %d." % [
		unlocked + 1, unlocked]

## Serialize/clean for meta to persist later:
## {"ascension": int, "ascension_wins": {"1": wins, ...}}
static func serialize(state: Dictionary) -> Dictionary:
	return {"ascension": clampi(int(state.get("ascension", 0)),
			0, MAX_TIER),
		"ascension_wins": state.get("ascension_wins", {}).duplicate()}

static func clean(raw: Variant) -> Dictionary:
	var out := {"ascension": 0, "ascension_wins": {}}
	if not (raw is Dictionary):
		return out
	out["ascension"] = clampi(int(raw.get("ascension", 0)), 0, MAX_TIER)
	if raw.get("ascension_wins") is Dictionary:
		for key in raw["ascension_wins"]:
			var tier := int(key)
			var wins := int(raw["ascension_wins"][key])
			if tier >= 1 and tier <= MAX_TIER and wins > 0:
				out["ascension_wins"][str(tier)] = wins
	return out

## Record a win at a tier into a state dict (caller persists).
static func record_win(state: Dictionary, tier: int) -> void:
	if tier < 1 or tier > MAX_TIER:
		return
	if not (state.get("ascension_wins") is Dictionary):
		state["ascension_wins"] = {}
	var key := str(tier)
	state["ascension_wins"][key] = int(
		state["ascension_wins"].get(key, 0)) + 1
