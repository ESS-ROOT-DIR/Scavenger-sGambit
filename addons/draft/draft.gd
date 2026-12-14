extends RefCounted
## Weighted picks without repeats: roguelite upgrade cards, shop rolls,
## loot-pool offers, and affix rolling. Static, pure, seeded: hand it a
## RandomNumberGenerator and the same seed gives the same offers.
##
## An entry is a Dictionary: {"item": anything, "weight": 1.0,
## "rarity": "common", "tags": []}. Only "item" is required.

const DEFAULT_RARITY := {"common": 1.0, "uncommon": 0.5, "rare": 0.25, "epic": 0.1, "legendary": 0.03}

## Pick up to `count` distinct entries. `rarity_mult` scales weight by
## rarity name (pass luck-adjusted values to favour rare). `filter` is an
## optional Callable(entry) -> bool, e.g. skip skills the hero owns.
static func roll(pool: Array, count: int, rng: RandomNumberGenerator,
		rarity_mult := DEFAULT_RARITY, filter := Callable()) -> Array:
	var live: Array = []
	for e in pool:
		if filter.is_valid() and not bool(filter.call(e)):
			continue
		if _weight(e, rarity_mult) > 0.0:
			live.append(e)
	var out: Array = []
	while out.size() < count and not live.is_empty():
		var total := 0.0
		for e in live:
			total += _weight(e, rarity_mult)
		var r := rng.randf() * total
		var pick := live.size() - 1
		var acc := 0.0
		for i in range(live.size()):
			acc += _weight(live[i], rarity_mult)
			if r < acc:
				pick = i
				break
		out.append(live[pick])
		live.remove_at(pick)
	return out

## Roll stat modifiers for a drop. Pool rows:
## {"id", "slot": "prefix"|"suffix", "stat", "min", "max", "weight"}.
## At most `prefixes` + `suffixes` rows, one per stat, value rolled in
## [min, max]. Returns [{id, slot, stat, value}]; the game stamps them
## onto a base Weapon or Item copy.
static func roll_affixes(pool: Array, prefixes: int, suffixes: int,
		rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var used: Dictionary = {}
	for pair in [["prefix", prefixes], ["suffix", suffixes]]:
		var slot: String = pair[0]
		var entries: Array = []
		for row in pool:
			if row.get("slot", "") == slot:
				entries.append({"item": row, "weight": float(row.get("weight", 1.0))})
		var picks := roll(entries, entries.size(), rng, {}, Callable())
		var taken := 0
		for p in picks:
			var row: Dictionary = p["item"]
			if taken >= int(pair[1]):
				break
			if used.has(row["stat"]):
				continue
			used[row["stat"]] = true
			taken += 1
			out.append({"id": row["id"], "slot": slot, "stat": row["stat"],
				"value": snappedf(rng.randf_range(float(row["min"]), float(row["max"])), 0.01)})
	return out

static func _weight(e: Dictionary, rarity_mult: Dictionary) -> float:
	var w := float(e.get("weight", 1.0))
	var rar: String = str(e.get("rarity", ""))
	if rar != "" and rarity_mult.has(rar):
		w *= float(rarity_mult[rar])
	return w
