extends RefCounted
## Fish tier shop adapter over fish_tiers.gd: owned-tier state,
## shop rows joining gate + owned + placeholder prices, and a
## purchase verdict returning the new state for the caller to
## save. Gates and prices single-sourced from fish_tiers.gd,
## never redefined here. Pure data, caller-applies.
## Pinned in tests/test_fish_tier_shop.gd.

const FishTiers := preload("res://game/fish_tiers.gd")

const VERSION := 1

## Owned state shape meta persists as one field:
## {version, owned_tier} where owned_tier is the highest fish
## tier bought. Tier 0 is owned by everyone from the start.
static func default_state() -> Dictionary:
	return {"version": VERSION, "owned_tier": 0}

## Missing field (old save), junk, or out-of-range values all
## migrate to a clean state; never above the top tier.
static func deserialize(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return default_state()
	var owned := clampi(int(raw.get("owned_tier", 0)), 0,
		FishTiers.TIERS.size() - 1)
	return {"version": VERSION, "owned_tier": owned}

static func serialize(state: Dictionary) -> Dictionary:
	return deserialize(state)

static func owned_tier(state: Dictionary) -> int:
	return int(deserialize(state)["owned_tier"])

## Shop rows: gate state and owned state and placeholder prices
## in one row per tier, ready to render.
static func rows(record: Dictionary, state: Dictionary,
		wallet: Dictionary) -> Array:
	var owned := owned_tier(state)
	var gold := maxi(int(wallet.get("gold", 0)), 0)
	var shards := maxi(int(wallet.get("shards", 0)), 0)
	var out: Array = []
	for row in FishTiers.rows(record):
		var t := int(row["tier"])
		var is_owned := t <= owned
		out.append({"tier": t, "gate": row["gate"],
			"locked": bool(row["locked"]) and not is_owned,
			"gate_text": "" if is_owned else row["gate_text"],
			"owned": is_owned,
			"next": t == owned + 1,
			"rods": row["rods"], "baits": row["baits"],
			"fish_pool": row["fish_pool"],
			"price_gold": int(row["price_gold"]),
			"price_shards": int(row["price_shards"]),
			"price_placeholder": bool(row["price_placeholder"]),
			"can_afford": gold >= int(row["price_gold"])
				and shards >= int(row["price_shards"])})
	return out

## Buy the next tier up (tiers buy in order, no skipping).
## Returns {ok, reason, message, state, gold_after, shards_after}
## where state is the new owned-tier state to save. Any refusal
## returns the input state unchanged.
static func purchase(record: Dictionary, state: Dictionary,
		tier: int, wallet: Dictionary) -> Dictionary:
	var clean := deserialize(state)
	var owned := int(clean["owned_tier"])
	var gold := maxi(int(wallet.get("gold", 0)), 0)
	var shards := maxi(int(wallet.get("shards", 0)), 0)
	var base := {"state": clean, "gold_after": gold,
		"shards_after": shards, "tier": tier}
	if tier <= owned:
		base.merge({"ok": false, "reason": "already_owned",
			"message": "Tier %d already owned" % tier}, true)
		return base
	if tier != owned + 1:
		base.merge({"ok": false, "reason": "buy_in_order",
			"message": "Buy tier %d first" % (owned + 1)}, true)
		return base
	var verdict: Dictionary = FishTiers.purchase_verdict(
		record, tier, wallet)
	if not bool(verdict.get("ok", false)):
		base.merge({"ok": false,
			"reason": str(verdict.get("reason", "")),
			"message": str(verdict.get("message", ""))}, true)
		return base
	base.merge({"ok": true, "reason": "",
		"message": str(verdict["message"]),
		"state": {"version": VERSION, "owned_tier": tier},
		"gold_after": int(verdict["gold_after"]),
		"shards_after": int(verdict["shards_after"])}, true)
	return base
