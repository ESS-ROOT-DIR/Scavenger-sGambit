extends RefCounted
## Tiered fish difficulty gates (Micheal, 2026-12-16): beat
## Normal to open tier 1 fish/farming upgrades, then Hard, Hell,
## Nightmare tiers. Difficulty order single-sourced from
## difficulty_gates.gd; no second order lives here.
##
## Pure data + verdicts, caller-applies. Prices are PLACEHOLDERS
## for Micheal to tune, flagged in every row. Rod/bait/fish ids
## reference the existing gear/bait/fishing tables; this module
## gates them, it does not redefine them.
## Pinned in tests/test_fish_tiers.gd.

const Gates := preload("res://game/difficulty_gates.gd")
const Gear := preload("res://game/fishing_gear.gd")
const Bait := preload("res://game/fishing_bait.gd")
const Fishing := preload("res://game/fishing.gd")

## Tier 0 is the starting pond. Tier t (1-4) opens on a victory
## at difficulty t-1 in Gates.TIERS order.
const TIERS := [
	{"tier": 0, "gate": "", "rods": ["twig"], "baits": ["worm"],
		"fish_pool": ["minnow", "perch"],
		"price_gold": 0, "price_shards": 0},
	{"tier": 1, "gate": "Normal", "rods": ["reed"],
		"baits": ["bread"], "fish_pool": ["carp"],
		"price_gold": 60, "price_shards": 25},
	{"tier": 2, "gate": "Hard", "rods": ["ironwood"],
		"baits": ["glow_grub"], "fish_pool": ["eel", "catfish"],
		"price_gold": 150, "price_shards": 60},
	{"tier": 3, "gate": "Hell", "rods": [],
		"baits": ["koi_lure"], "fish_pool": ["ember_koi"],
		"price_gold": 300, "price_shards": 120},
	{"tier": 4, "gate": "Nightmare", "rods": [],
		"baits": [], "fish_pool": [],
		"price_gold": 600, "price_shards": 250},
]

## Wins per Diablo tier from meta state. Accepts either
## victories_by_tier (array, Diablo order) or meta's
## victories_by_difficulty (dict keyed by OLD difficulty index
## [Normal, Hard, Nightmare, Hell], remapped by name exactly as
## main.gd does for archetype gates).
static func wins_by_tier(record: Dictionary) -> Array:
	var wins := [0, 0, 0, 0]
	var by_tier: Array = record.get("victories_by_tier", [])
	if by_tier.size() > 0:
		for t in mini(by_tier.size(), 4):
			wins[t] = maxi(int(by_tier[t]), 0)
		return wins
	var by_diff: Dictionary = record.get(
		"victories_by_difficulty", {})
	var remap := {0: 0, 1: 1, 2: 2, 3: 3}
	for key in by_diff:
		var old_tier := int(key)
		if remap.has(old_tier):
			wins[remap[old_tier]] = maxi(int(by_diff[key]), 0)
	return wins

## Highest fish tier open: one past the highest difficulty beaten
## in sequence, no skipping. Beat Normal only -> tier 1.
static func max_open_tier(record: Dictionary) -> int:
	var wins := wins_by_tier(record)
	var open := 0
	while open < Gates.TIERS.size() and int(wins[open]) >= 1:
		open += 1
	return open

static func tier_open(record: Dictionary, tier: int) -> bool:
	return clampi(tier, 0, TIERS.size() - 1) <= max_open_tier(record)

## Rows for shop/UI: every tier, gate named, locked marked,
## placeholder prices carrying both gold and shards.
static func rows(record: Dictionary) -> Array:
	var open := max_open_tier(record)
	var out: Array = []
	for row in TIERS:
		var t := int(row["tier"])
		out.append({"tier": t, "gate": str(row["gate"]),
			"locked": t > open,
			"gate_text": "" if t <= open else
				"Beat %s to unlock" % str(row["gate"]),
			"rods": row["rods"], "baits": row["baits"],
			"fish_pool": row["fish_pool"],
			"price_gold": int(row["price_gold"]),
			"price_shards": int(row["price_shards"]),
			"price_placeholder": t > 0})
	return out

## Which tier an item belongs to, -1 when not gated here.
static func item_tier(kind: String, item_id: String) -> int:
	for row in TIERS:
		var pool: Array = row.get(kind, [])
		if item_id in pool:
			return int(row["tier"])
	return -1

## Purchase verdict, caller applies: gate first, then both
## currencies. Refusal names the difficulty to beat.
static func purchase_verdict(record: Dictionary, tier: int,
		wallet: Dictionary) -> Dictionary:
	var t := clampi(tier, 0, TIERS.size() - 1)
	var row: Dictionary = TIERS[t]
	var gold := maxi(int(wallet.get("gold", 0)), 0)
	var shards := maxi(int(wallet.get("shards", 0)), 0)
	var base := {"tier": t, "price_gold": int(row["price_gold"]),
		"price_shards": int(row["price_shards"]),
		"price_placeholder": t > 0,
		"gold_after": gold, "shards_after": shards}
	if not tier_open(record, t):
		base.merge({"ok": false, "reason": "beat_%s"
			% str(row["gate"]).to_lower(),
			"message": "Beat %s to unlock tier %d"
				% [str(row["gate"]), t]})
		return base
	if gold < int(row["price_gold"]) \
			or shards < int(row["price_shards"]):
		base.merge({"ok": false, "reason": "needs_currency",
			"message": "Need %d gold + %d shards"
				% [int(row["price_gold"]),
					int(row["price_shards"])]})
		return base
	base.merge({"ok": true, "reason": "",
		"gold_after": gold - int(row["price_gold"]),
		"shards_after": shards - int(row["price_shards"]),
		"message": "Tier %d unlocked" % t}, true)
	return base
