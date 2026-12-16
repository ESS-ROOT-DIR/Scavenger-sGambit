extends RefCounted
## Difficulty Diablo gates (Micheal, 2026-12-15): Normal -> Hard
## -> Hell -> Nightmare. Beat the previous difficulty to unlock
## the next. Locked tiers show locked in settings, never
## selectable. Scaling is match-only: enemy stats, rewards, XP.
## The farm never reflects difficulty — no farm multiplier exists
## here on purpose.
##
## AUDIT vs shipped code, plainly: meta.gd today orders tiers
## [Normal, Hard, Nightmare, Hell] and gates them on Act 2 clear
## / any victory / Act 3 on Nightmare. The Diablo order swaps
## Hell and Nightmare and gates on beating the previous tier.
## Existing saves store difficulty as an index, so index 2 means
## Nightmare in old saves and Hell in new ones: old_to_new()
## remaps by name, and wiring MUST run it once on load or veteran
## saves silently change difficulty. XP is not difficulty-scaled
## in main.gd today (_gain_xp flat); xp_mult is a new axis.
## Enemy/reward numbers single-source from meta.gd formulas.

const Meta := preload("res://game/meta.gd")

const TIERS := ["Normal", "Hard", "Hell", "Nightmare"]
const OLD_ORDER := ["Normal", "Hard", "Nightmare", "Hell"]

## Scaling at a tier. scope is always "match": farm, fishing,
## mailbox, and rival farms read none of this.
static func scaling(tier: int) -> Dictionary:
	var t := clampi(tier, 0, TIERS.size() - 1)
	return {"tier": t, "name": TIERS[t], "scope": "match",
		"enemy_hp_mult": Meta.enemy_hp_mult(t),
		"enemy_damage_mult": Meta.enemy_damage_mult(t),
		"reward_mult": Meta.reward_mult(t),
		"xp_mult": 1.0 + 0.5 * t,
		"farm_mult": 1.0}

## Unlock state from plain inputs:
## {"victories_by_tier": [wins at Normal, Hard, Hell, Nightmare]}
## Tier 0 always open. Tier t opens on a victory at t-1. No
## skipping: beating Normal twice never opens Hell.
static func max_unlocked(record: Dictionary) -> int:
	var wins: Array = record.get("victories_by_tier", [])
	var unlocked := 0
	while unlocked < TIERS.size() - 1:
		var w := int(wins[unlocked]) if unlocked < wins.size() else 0
		if w < 1:
			break
		unlocked += 1
	return unlocked

static func unlocked(record: Dictionary, tier: int) -> bool:
	return clampi(tier, 0, TIERS.size() - 1) <= max_unlocked(record)

static func gate_text(record: Dictionary) -> String:
	var max_tier := max_unlocked(record)
	if max_tier >= TIERS.size() - 1:
		return "All difficulties unlocked."
	return "%s unlocks: beat %s." % [TIERS[max_tier + 1],
		TIERS[max_tier]]

## Settings presentation: every tier listed, locked ones marked
## with the gate, selection refused on locked tiers.
static func settings_rows(record: Dictionary,
		selected: int) -> Array:
	var max_tier := max_unlocked(record)
	var rows: Array = []
	for t in TIERS.size():
		var s := scaling(t)
		rows.append({"tier": t, "name": TIERS[t],
			"locked": t > max_tier,
			"selected": t == selected,
			"gate": "" if t <= max_tier else
				"Beat %s to unlock." % TIERS[t - 1],
			"label": "%s — enemies +%d%% HP, rewards x%.2f, XP x%.1f%s"
				% [TIERS[t],
					int(round((s["enemy_hp_mult"] - 1.0) * 100.0)),
					s["reward_mult"], s["xp_mult"],
					" [locked]" if t > max_tier else ""]})
	return rows

## Select a tier for the next match. Locked selection refuses and
## keeps the current tier; the scene never starts locked.
static func select(record: Dictionary, current: int,
		wanted: int) -> Dictionary:
	if unlocked(record, wanted):
		return {"applied": true, "tier": clampi(wanted, 0, 3)}
	return {"applied": false, "tier": clampi(current, 0, 3),
		"reason": gate_text(record)}

## Record a victory at a tier (caller persists). Returns the
## newly unlocked tier, or -1 when nothing opened.
static func record_victory(record: Dictionary, tier: int) -> int:
	var before := max_unlocked(record)
	if not (record.get("victories_by_tier") is Array):
		record["victories_by_tier"] = [0, 0, 0, 0]
	while record["victories_by_tier"].size() < TIERS.size():
		record["victories_by_tier"].append(0)
	var t := clampi(tier, 0, TIERS.size() - 1)
	record["victories_by_tier"][t] = int(
		record["victories_by_tier"][t]) + 1
	var after := max_unlocked(record)
	return after if after > before else -1

## Old save index -> new index, by name. Old 2 Nightmare -> new 3;
## old 3 Hell -> new 2. Run once on load during wiring.
static func old_to_new(old_index: int) -> int:
	var tier_name: String = OLD_ORDER[clampi(old_index, 0, 3)]
	return TIERS.find(tier_name)

static func serialize(record: Dictionary) -> Dictionary:
	return {"victories_by_tier": _clean_wins(
		record.get("victories_by_tier", []))}

static func clean(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"victories_by_tier": [0, 0, 0, 0]}
	return {"victories_by_tier": _clean_wins(
		raw.get("victories_by_tier", []))}

static func _clean_wins(raw: Variant) -> Array:
	var out := [0, 0, 0, 0]
	if raw is Array:
		for t in mini(TIERS.size(), raw.size()):
			out[t] = maxi(0, int(raw[t]))
	return out
