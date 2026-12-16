extends RefCounted
## Unlock progress / next-goal rows. Display data only, caller
## renders. Single source: archetype gates from
## archetype_unlocks, difficulty walk from difficulty_gates,
## skill gates from hero_level_gates. No numbers restated.
##
## Input meta state:
## {"victories_by_tier": [N,H,Hell,NM], "classes_won": [ids],
##  "best_act": int, "shards": int, "hero_level": int,
##  "owned": [archetype or unlock ids]}

const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
const DifficultyGates := preload("res://game/difficulty_gates.gd")
const HeroLevelGates := preload("res://game/hero_level_gates.gd")

static func _feat_state(meta: Dictionary) -> Dictionary:
	return {"classes_won": meta.get("classes_won", []),
		"best_act": int(meta.get("best_act", 0)),
		"victories_by_tier": meta.get("victories_by_tier",
			[0, 0, 0, 0])}

## Full progress view: archetype rows with exact missing
## requirement, nearest unlock highlighted, difficulty walk,
## skill gates opening next.
static func view(meta: Dictionary) -> Dictionary:
	var shards := int(meta.get("shards", 0))
	var level := int(meta.get("hero_level", 1))
	var rows := ArchetypeUnlocks.rows(_feat_state(meta), shards,
		meta.get("owned", []))
	var nearest := _nearest(rows, shards)
	for row in rows:
		row["nearest"] = str(row["id"]) == nearest
		row["missing"] = _missing(row, shards)
	return {"archetypes": rows, "nearest_unlock": nearest,
		"difficulties": ArchetypeUnlocks.difficulty_rows(
			_feat_state(meta),
			DifficultyGates.max_unlocked(_feat_state(meta))),
		"next_difficulty_gate": DifficultyGates.gate_text(
			_feat_state(meta)),
		"hero_level": level,
		"skills_open": HeroLevelGates.open_at(level),
		"next_skill_gate": HeroLevelGates.next_gate(level)}

## Exact missing requirement in plain words, "" when unlockable
## or owned. Feat first, then shards: money never masks mastery.
static func _missing(row: Dictionary, shards: int) -> String:
	if row["owned"]:
		return ""
	if not row["feat_met"]:
		return str(row["feat_text"])
	if not row["affordable"]:
		return "Need %d more shards." % (int(row["cost"]) - shards)
	return ""

## Nearest unlock: unlockable now first (cheapest), else feat-met
## closest shard gap, else earliest feat in gate order. Owned
## never counts. "" when everything is owned.
static func _nearest(rows: Array, shards: int) -> String:
	var best := ""
	var best_score := 1 << 30
	for row in rows:
		if row["owned"]:
			continue
		var score: int
		if row["can_unlock"]:
			score = int(row["cost"])
		elif row["feat_met"]:
			score = 10000 + (int(row["cost"]) - shards)
		else:
			# Feat-locked ranks by gate distance first: a Hard
			# pair is nearer than a Nightmare top-two.
			var feat: Dictionary = ArchetypeUnlocks.ARCHETYPES[
				str(row["id"])]["feat"]
			score = 20000 + int(feat.get("tier", 9)) * 1000 \
				+ int(row["cost"])
		if score < best_score:
			best_score = score
			best = str(row["id"])
	return best

## One-line next goal for hub/HUD: nearest archetype or the
## difficulty gate, whichever the player can act on first.
static func next_goal_line(meta: Dictionary) -> String:
	var v := view(meta)
	var nearest := str(v["nearest_unlock"])
	if nearest == "":
		return "Every archetype unlocked. %s" % str(
			v["next_difficulty_gate"])
	for row in v["archetypes"]:
		if str(row["id"]) == nearest:
			if row["can_unlock"]:
				return "Unlock %s now%s." % [row["title"],
					" (free)" if int(row["cost"]) == 0 else
					" for %d shards" % int(row["cost"])]
			return "Next unlock: %s. %s" % [row["title"],
				row["missing"]]
	return ""
