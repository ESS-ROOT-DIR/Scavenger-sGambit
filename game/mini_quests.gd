extends RefCounted
## Mini quests (Micheal 2026-12-19): players love to click
## a button and get stuff for free even though they were
## doing the thing anyway. One-time collect quotas over the
## lifetime collected stats; the earn gate is the quota
## itself, met by playing, then claimed with one click for
## gold / gems / Soul Shards. When every quota is claimed,
## one large final gift, unnamed yet, unlocks. Pure state;
## meta owns collected / claimed and pays the rewards, main
## records collection where node yields are granted.
## Quotas and rewards are shaping for Micheal's hands.
## Round one hundred twenty: rewards raised worth
## tracking down (Micheal: higher than ordinary
## earnings), and the displayed reward is the paid
## reward, quest gold exempt from halving like ads
## and gold nodes.

const QUESTS := [
	{"id": "wood", "item": "wood", "title": "Wood",
		"quota": 250, "reward": {"gold": 500}},
	{"id": "stone", "item": "stone", "title": "Stone",
		"quota": 200, "reward": {"gold": 500}},
	{"id": "herb", "item": "herb", "title": "Herbs",
		"quota": 400, "reward": {"shards": 100}},
	{"id": "iron", "item": "iron_ore", "title": "Iron Ore",
		"quota": 120, "reward": {"gems": 50}},
	{"id": "ironwood", "item": "ironwood", "title": "Ironwood",
		"quota": 60, "reward": {"shards": 150}},
	{"id": "mithril", "item": "mithril", "title": "Mithril",
		"quota": 30, "reward": {"gems": 100}},
	{"id": "heartwood", "item": "heartwood",
		"title": "Heartwood", "quota": 20,
		"reward": {"shards": 250}},
	{"id": "gold", "item": "gold_ore", "title": "Gold",
		"quota": 25, "reward": {"gems": 150}},
]
## The large final gift, unnamed (Micheal has yet to name
## it). Shaping amounts.
const FINAL_GIFT := {"gold": 5000, "gems": 250, "shards": 500}
const CAP := 999999999

static func quest(id: String) -> Dictionary:
	for q in QUESTS:
		if str(q["id"]) == id:
			return q
	return {}

static func item_ids() -> Array:
	var out: Array = []
	for q in QUESTS:
		out.append(str(q["item"]))
	return out

## Lifetime collected per quest item; junk, negatives, and
## unknown items clean out, missing fill at zero.
static func clean_collected(raw: Variant) -> Dictionary:
	var out := {}
	for item in item_ids():
		out[item] = 0
	if raw is Dictionary:
		for item in item_ids():
			var v: Variant = raw.get(item, 0)
			out[item] = clampi(int(v), 0, CAP) \
				if typeof(v) in [TYPE_INT, TYPE_FLOAT] \
				and not is_nan(float(v)) \
				and not is_inf(float(v)) else 0
	return out

## Claimed quest ids: known only, once each.
static func clean_claimed(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for id in raw:
			if not quest(str(id)).is_empty() \
					and str(id) not in out:
				out.append(str(id))
	return out

static func record(collected: Dictionary, item_id: String,
		amount: int) -> void:
	if item_id not in item_ids() or amount <= 0:
		return
	collected[item_id] = clampi(
		int(collected.get(item_id, 0)) + amount, 0, CAP)

static func progress(collected: Dictionary,
		q: Dictionary) -> int:
	return mini(int(collected.get(str(q["item"]), 0)),
		int(q["quota"]))

static func quota_met(collected: Dictionary,
		q: Dictionary) -> bool:
	return int(collected.get(str(q["item"]), 0)) \
		>= int(q["quota"])

## Earn gate: quota met by playing and not yet claimed.
static func claimable(collected: Dictionary, claimed: Array,
		q: Dictionary) -> bool:
	return quota_met(collected, q) \
		and str(q["id"]) not in claimed

static func all_claimed(claimed: Array) -> bool:
	for q in QUESTS:
		if str(q["id"]) not in claimed:
			return false
	return true

static func reward_text(reward: Dictionary) -> String:
	var parts: Array[String] = []
	if int(reward.get("gold", 0)) > 0:
		parts.append("%d gold" % int(reward["gold"]))
	if int(reward.get("gems", 0)) > 0:
		parts.append("%d gems" % int(reward["gems"]))
	if int(reward.get("shards", 0)) > 0:
		parts.append("%d Soul Shards" % int(reward["shards"]))
	return " + ".join(parts)
