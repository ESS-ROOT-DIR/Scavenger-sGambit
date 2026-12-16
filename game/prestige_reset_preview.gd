extends RefCounted
## Prestige reset PREVIEW: pure data for Micheal to rule on.
## Nothing here applies a reset. Tier names, perks, and the
## keep/reset split single-source from prestige.gd.
##
## MICHEAL RULING 2026-12-16 01:13: friendships and nemesis
## last only the week, one season. Shards gone. One relic kept
## with a roll to upgrade it a tier. Each real-life week: chance
## at a friend present and a main ability upgrade from drafts.
## Everything else accumulates. Supersedes reset_plan split.

const Prestige := preload("res://game/prestige.gd")

const WEEKLY_RESET := ["rival_dispositions", "shards"]
const WEEKLY_CHANCES := ["friend_present", "ability_upgrade_roll",
	"kept_relic_upgrade_roll"]
const PROTECTED_KEEP := ["owned_cartridges", "fish_log",
	"gold", "gems", "classes_won", "victories_by_difficulty",
	"unlocks", "difficulty_unlocked_max", "best_act",
	"farm_plots", "farm_storage", "heirlooms", "embers",
	"mail", "world_seed"]

const LABELS := {
	"rival_dispositions": "Friendships and nemesis (reroll weekly)",
	"friend_present": "Chance at a friend present",
	"ability_upgrade_roll": "Main ability upgrade from drafts",
	"kept_relic_upgrade_roll": "Kept relic roll to upgrade a tier",
	"farm_plots": "Farm plots and crops",
	"farm_storage": "Farm storage",
	"heirlooms": "Heirlooms",
	"fish_stock": "Fish stock",
	"embers": "Embers",
	"mail": "Mailbox",
	"mage_victory": "Class mastery record",
	"world_seed": "World seed",
	"shards": "Soul Shards (bank resets to 0)",
	"unlocks": "Store and class unlocks",
	"difficulty": "Selected difficulty",
	"difficulty_unlocked_max": "Difficulty ceiling",
	"best_act": "Best act record",
	"owned_cartridges": "Cartridge collection and scores",
	"fish_log": "Fish log",
	"gold": "Gold",
	"gems": "Gems",
	"classes_won": "Classes won record",
	"victories_by_difficulty": "Difficulty win record",
}

static func _labelled(keys: Array) -> Array:
	var out: Array = []
	for key in keys:
		out.append({"key": key,
			"label": LABELS.get(key, str(key))})
	return out

static func preview(tier: int) -> Dictionary:
	return {
		"tier": tier,
		"title": Prestige.title_of(tier),
		"would_reset": _labelled(WEEKLY_RESET),
		"would_keep": _labelled(PROTECTED_KEEP),
		"protected_keep_candidates": _labelled(PROTECTED_KEEP),
		"weekly_chances": _labelled(WEEKLY_CHANCES),
		"kept_relic": {"count": 1, "upgrade_roll": true},
		"perks_gained": Prestige.perks_of(tier),
		"warning": "Weekly season: friendships and nemesis reroll, shards gone, one relic kept with an upgrade roll. Everything else accumulates.",
		"requires_micheal_ruling": false,
	}

static func rows() -> Array:
	var out: Array = []
	for tier_def in Prestige.TIERS:
		out.append(preview(int(tier_def["tier"])))
	return out

## Verdict shape for a future caller. Refuses apply until
## Micheal's ruling flag is explicitly true.
static func verdict(tier: int, micheal_ruled: bool) -> Dictionary:
	if not micheal_ruled:
		return {"apply": false, "tier": tier,
			"requires_micheal_ruling": true,
			"reason": "Preview only. Micheal has not ruled on prestige reset."}
	return {"apply": true, "tier": tier,
		"requires_micheal_ruling": false,
		"weekly_reset": WEEKLY_RESET.duplicate(),
		"weekly_chances": WEEKLY_CHANCES.duplicate(),
		"kept_relic": {"count": 1, "upgrade_roll": true},
		"protected_keep": PROTECTED_KEEP.duplicate()}
