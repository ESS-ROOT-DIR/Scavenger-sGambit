extends RefCounted
## Difficulty select rows, display data only. Single source:
## tiers/gates from difficulty_gates, archetype pairs derived
## from archetype_unlocks feat data (Micheal 2026-12-15 21:48:
## Climber purchasable Normal, Bomber/Mage beat Hard, Healer/
## Phantom beat Hell, Monk + Starfall beat Nightmare, top two melee/caster),
## featured act from season_clock. No numbers restated.

const DifficultyGates := preload("res://game/difficulty_gates.gd")
const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
const SeasonClock := preload("res://game/season_clock.gd")

## Archetypes whose feat is beating this tier, derived live from
## archetype_unlocks so a gate ruling moves rows automatically.
static func archetypes_for_tier(tier: int) -> Array:
	var out: Array = []
	for id in ArchetypeUnlocks.ARCHETYPES:
		var feat: Dictionary = ArchetypeUnlocks.ARCHETYPES[id]["feat"]
		if str(feat.get("kind", "")) == "beat_difficulty" \
				and int(feat.get("tier", -1)) == tier:
			out.append(id)
	out.sort()
	return out

## Rows for the difficulty select screen.
## meta: {"victories_by_tier": [N,H,Hell,NM], "now": unix}
static func rows(meta: Dictionary) -> Array:
	var wins: Array = meta.get("victories_by_tier", [0, 0, 0, 0])
	var record := {"victories_by_tier": wins}
	var max_open := DifficultyGates.max_unlocked(record)
	var now := int(meta.get("now", 0))
	var featured := SeasonClock.featured_act(now) if now > 0 else 0
	var season := SeasonClock.season_of(now) if now > 0 else ""
	var recommended := recommended_tier(meta)
	var out: Array = []
	for tier in DifficultyGates.TIERS.size():
		var cleared := tier < wins.size() and int(wins[tier]) >= 1
		var locked := tier > max_open
		var opens: Array = []
		if tier + 1 < DifficultyGates.TIERS.size():
			opens.append(DifficultyGates.TIERS[tier + 1]
				+ " difficulty")
		for id in archetypes_for_tier(tier):
			opens.append(str(ArchetypeUnlocks.ARCHETYPES[id]["title"])
				+ " archetype")
		var scaling := DifficultyGates.scaling(tier)
		out.append({"tier": tier,
			"name": DifficultyGates.TIERS[tier],
			"locked": locked, "cleared": cleared,
			"open": not locked,
			"recommended": tier == recommended,
			"gate": "" if not locked else "Beat %s to unlock."
				% DifficultyGates.TIERS[tier - 1],
			"beating_opens": opens,
			"archetypes": archetypes_for_tier(tier),
			"label": "%s — enemies +%d%% HP, rewards x%.2f, XP x%.1f%s%s"
				% [DifficultyGates.TIERS[tier],
					int(round((scaling["enemy_hp_mult"] - 1.0)
						* 100.0)),
					scaling["reward_mult"], scaling["xp_mult"],
					" [locked]" if locked else "",
					" [cleared]" if cleared else ""],
			"featured_act": featured, "season": season,
			"season_tag": "" if season == "" else
				"%s season, Act %d featured" % [season, featured]})
	return out

## Recommended row: highest open uncleared tier. All cleared
## recommends Nightmare (the farm never reflects any of this).
static func recommended_tier(meta: Dictionary) -> int:
	var wins: Array = meta.get("victories_by_tier", [0, 0, 0, 0])
	var max_open := DifficultyGates.max_unlocked(
		{"victories_by_tier": wins})
	var best := max_open
	for tier in range(max_open + 1):
		if tier >= wins.size() or int(wins[tier]) < 1:
			best = tier
	return best

## Special row beside the ladder: Climber free in Normal.
## Starfall rides the Nightmare row with Monk.
static func special_rows() -> Array:
	return [
		{"id": "climber", "cost": ArchetypeUnlocks.cost_of("climber"),
			"note": "Purchasable in Normal, %d shards." % ArchetypeUnlocks.cost_of("climber")},
		{"id": "starfall",
			"cost": ArchetypeUnlocks.cost_of("starfall"),
			"note": ArchetypeUnlocks.feat_text("starfall")},
	]
