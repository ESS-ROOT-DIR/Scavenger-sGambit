extends RefCounted
## Playable archetype gates: feat + shard cost, pure caller-applies.
## Costs single-sourced from meta.gd UNLOCKS at runtime (read, not
## copied); free classes and Starfall have no store entry.
##
## LOCKED gates (Micheal, 2026-12-15 night, corrected 00:11):
## Climber costs shards, purchasable in Normal, no feat; beat Hard unlocks
## two more (Bomber, Mage); beat Hell two more (Healer,
## Phantom); beat Nightmare unlocks Monk and Starfall, the top
## two: melee and caster (Micheal 2026-12-15 23:39, Starfall
## 500 shards, no Mage-win feat). Costs otherwise meta UNLOCKS.
##
## Feat state: {"classes_won": [ids], "best_act": int (act+1 at
## build, meta convention), "victories_by_tier": [N,H,Hell,NM]}
## Difficulty progression derives from difficulty_gates.gd.

const Meta := preload("res://game/meta.gd")
const DifficultyGates := preload("res://game/difficulty_gates.gd")

const ARCHETYPES := {
	"shield": {"title": "Atlas", "unlock_id": "", "feat": {}},
	"archer": {"title": "Artemis", "unlock_id": "", "feat": {}},
	"climber": {"title": "Zephyr", "unlock_id": "class_climber",
		"feat": {}},
	"bomber": {"title": "Vulcan", "unlock_id": "class_bomber",
		"feat": {"kind": "beat_difficulty", "tier": 0}},
	"mage": {"title": "Merlin", "unlock_id": "class_mage",
		"feat": {"kind": "beat_difficulty", "tier": 0}},
	"healer": {"title": "Vesta", "unlock_id": "class_healer",
		"feat": {"kind": "beat_difficulty", "tier": 1}},
	"phantom": {"title": "Lilith", "unlock_id": "class_phantom",
		"feat": {"kind": "beat_difficulty", "tier": 1}},
	"monk": {"title": "Wukong", "unlock_id": "class_monk",
		"feat": {"kind": "beat_difficulty", "tier": 2}},
	"starfall": {"title": "Hyperion",
		"unlock_id": "class_starfall",
		"cost_override": 3000,
		"feat": {"kind": "beat_difficulty", "tier": 2}},
}

static func cost_of(archetype: String) -> int:
	if ARCHETYPES.get(archetype, {}).has("cost_override"):
		return int(ARCHETYPES[archetype]["cost_override"])
	var unlock_id := str(ARCHETYPES.get(archetype, {}).get(
		"unlock_id", ""))
	if unlock_id == "" or unlock_id not in Meta.UNLOCKS:
		return 0
	return int(Meta.UNLOCKS[unlock_id]["cost"])

static func feat_met(state: Dictionary, archetype: String) -> bool:
	var feat: Dictionary = ARCHETYPES.get(archetype, {}).get("feat", {})
	match str(feat.get("kind", "")):
		"":
			return true
		"reach_act":
			return int(state.get("best_act", 0)) >= int(feat["act"])
		"win_any":
			return not state.get("classes_won", []).is_empty()
		"win_as":
			return str(feat["class_id"]) in state.get("classes_won", [])
		"beat_difficulty":
			var wins: Array = state.get("victories_by_tier", [])
			var tier := int(feat["tier"])
			return tier < wins.size() and int(wins[tier]) >= 1
	return false

static func feat_text(archetype: String) -> String:
	var feat: Dictionary = ARCHETYPES.get(archetype, {}).get("feat", {})
	match str(feat.get("kind", "")):
		"":
			return ""
		"reach_act":
			return "Clear Act %d." % (int(feat["act"]) - 1)
		"win_any":
			return "Win a match."
		"win_as":
			return "Win a match as %s." % str(
				ARCHETYPES[feat["class_id"]]["title"])
		"beat_difficulty":
			return "Beat %s difficulty." % DifficultyGates.TIERS[
				int(feat["tier"])]
	return ""

## Eligibility rows for class select / store. owned: unlock ids
## or archetype ids the save already holds. Human reasons on
## every locked row; shards alone never open a feat gate.
static func rows(state: Dictionary, shards: int,
		owned: Array) -> Array:
	var out: Array = []
	for id in ARCHETYPES:
		var cost := cost_of(id)
		var is_owned: bool = id in owned \
			or str(ARCHETYPES[id]["unlock_id"]) in owned \
			or (cost == 0 and feat_met(state, id)
				and str(ARCHETYPES[id]["unlock_id"]) == "")
		var feat_ok := feat_met(state, id) or bool(state.get("soulshard_purchases", false))
		var affordable := shards >= cost
		var reason := ""
		if not is_owned:
			if not feat_ok:
				reason = feat_text(id)
			elif not affordable:
				reason = "Need %d shards (have %d)." % [cost, shards]
		out.append({"id": id, "title": ARCHETYPES[id]["title"],
			"cost": cost, "owned": is_owned,
			"feat_met": feat_ok, "feat_text": feat_text(id),
			"provisional_feat": bool(ARCHETYPES[id]["feat"].get(
				"provisional", false)),
			"affordable": affordable,
			"can_unlock": not is_owned and feat_ok and affordable,
			"reason": reason})
	return out

## Buy outcome, caller applies shard deduction + unlock grant.
static func buy(state: Dictionary, shards: int, owned: Array,
		archetype: String) -> Dictionary:
	for row in rows(state, shards, owned):
		if row["id"] == archetype:
			if row["owned"]:
				return {"applied": false, "reason": "Already unlocked."}
			if not row["can_unlock"]:
				return {"applied": false, "reason": row["reason"]}
			return {"applied": true, "id": archetype,
				"unlock_id": str(ARCHETYPES[archetype]["unlock_id"]),
				"cost": int(row["cost"]),
				"shards_after": shards - int(row["cost"])}
	return {"applied": false, "reason": "Unknown archetype."}

## Difficulty progression walk, derived from difficulty_gates:
## Normal -> Hard -> Hell -> Nightmare, beat previous.
static func difficulty_rows(state: Dictionary,
		selected: int) -> Array:
	return DifficultyGates.settings_rows(
		{"victories_by_tier": state.get("victories_by_tier", [])},
		selected)

static func serialize(state: Dictionary) -> Dictionary:
	return clean(state)

## Tamper clamping: known classes, sane acts, non-negative wins.
static func clean(raw: Variant) -> Dictionary:
	var out := {"classes_won": [], "best_act": 0,
		"victories_by_tier": [0, 0, 0, 0]}
	if not (raw is Dictionary):
		return out
	if raw.get("classes_won") is Array:
		for id in raw["classes_won"]:
			if str(id) in ARCHETYPES \
					and str(id) not in out["classes_won"]:
				out["classes_won"].append(str(id))
	out["best_act"] = clampi(int(raw.get("best_act", 0)), 0, 5)
	if raw.get("victories_by_tier") is Array:
		for t in mini(4, raw["victories_by_tier"].size()):
			out["victories_by_tier"][t] = maxi(0,
				int(raw["victories_by_tier"][t]))
	return out
