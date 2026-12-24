extends RefCounted
## Weighted picks without repeats: roguelite upgrade cards, shop rolls,
## loot-pool offers, and affix rolling. Static, pure, seeded: hand it a
## RandomNumberGenerator and the same seed gives the same offers.
##
## An entry is a Dictionary: {"item": anything, "weight": 1.0,
## "rarity": "common", "tags": []}. Only "item" is required.
##
## Junk cannot rig a draft: junk pool entries and affix rows are
## skipped instead of voiding the roll, a junk weight or rarity
## multiplier reads 1.0 (zero or negative still bans the entry),
## the effective weight is capped finite so INF cannot make the
## pick deterministic, a null rng rolls nothing, and an affix
## range must be finite numbers (a reversed range swaps).

const DEFAULT_RARITY := {"common": 1.0, "uncommon": 0.5, "rare": 0.25, "epic": 0.1, "legendary": 0.03}
const MAX_WEIGHT := 1.0e12


static func _num(v: Variant, fallback: float) -> float:
	if typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v)):
		return float(v)
	return fallback


## Pick up to `count` distinct entries. `rarity_mult` scales weight by
## rarity name (pass luck-adjusted values to favour rare). `filter` is an
## optional Callable(entry) -> bool, e.g. skip skills the hero owns.
static func roll(pool: Array, count: int, rng: RandomNumberGenerator,
		rarity_mult := DEFAULT_RARITY, filter := Callable()) -> Array:
	if rng == null:
		return []
	var live: Array = []
	for e in pool:
		if not (e is Dictionary):
			continue
		if not e.has("item") or e["item"] == null:
			continue
		if filter.is_valid():
			var keep: Variant = filter.call(e)
			if not (keep is bool and keep):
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
	if rng == null:
		return []
	var out: Array = []
	var used: Dictionary = {}
	for pair in [["prefix", prefixes], ["suffix", suffixes]]:
		var slot: String = pair[0]
		var entries: Array = []
		for row in pool:
			if not (row is Dictionary):
				continue
			if row.get("slot", "") != slot:
				continue
			var id: Variant = row.get("id", null)
			var stat: Variant = row.get("stat", null)
			if not ((id is String and id.strip_edges() != "") \
					or id is int):
				continue
			if not (stat is String and stat.strip_edges() != ""):
				continue
			if typeof(row.get("min", null)) not in [TYPE_INT, TYPE_FLOAT] \
					or typeof(row.get("max", null)) not in [TYPE_INT, TYPE_FLOAT]:
				continue
			var lo := float(row["min"])
			var hi := float(row["max"])
			if not is_finite(lo) or not is_finite(hi):
				continue
			entries.append({"item": row,
				"weight": row.get("weight", 1.0)})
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
			var lo := minf(float(row["min"]), float(row["max"]))
			var hi := maxf(float(row["min"]), float(row["max"]))
			out.append({"id": row["id"], "slot": slot, "stat": row["stat"],
				"value": clampf(snappedf(rng.randf_range(lo, hi), 0.01), lo, hi)})
	return out


static func _weight(e: Dictionary, rarity_mult: Dictionary) -> float:
	var w := _num(e.get("weight", 1.0), 1.0)
	if w <= 0.0:
		return 0.0
	var rar: String = str(e.get("rarity", ""))
	if rar != "" and rarity_mult.has(rar):
		var m := _num(rarity_mult[rar], 1.0)
		if m <= 0.0:
			return 0.0
		w *= m
	return MAX_WEIGHT if not is_finite(w) else minf(w, MAX_WEIGHT)
