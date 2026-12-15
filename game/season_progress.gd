extends RefCounted
## Seasonal challenge/bounty progress over SeasonClock. Pure
## functions over a caller-owned store Dictionary:
##   { "season_<week>": {"week": int, "season": String,
##       "metrics": {metric: int},
##       "claimed": {"challenge": bool, "bounty": bool}} }
## One entry per season week, keyed by SeasonClock.progress_key,
## so last season never bleeds into this one. Caller persists the
## store and applies claimed rewards; this module never touches a
## save or a currency.

const SeasonClock := preload("res://game/season_clock.gd")
const KEEP_WEEKS := 8

static func _fresh_entry(unix_sec: int) -> Dictionary:
	var info := SeasonClock.at(unix_sec)
	return {"week": int(info["week"]), "season": str(info["season"]),
		"metrics": {}, "claimed": {"challenge": false, "bounty": false}}

## Get-or-create this week's entry, normalized so a hand-edited or
## older save cannot crash the readers.
static func entry_for(store: Dictionary, unix_sec: int) -> Dictionary:
	var key := SeasonClock.progress_key(unix_sec)
	if not (store.get(key) is Dictionary):
		store[key] = _fresh_entry(unix_sec)
	var entry: Dictionary = store[key]
	if not (entry.get("metrics") is Dictionary):
		entry["metrics"] = {}
	if not (entry.get("claimed") is Dictionary):
		entry["claimed"] = {"challenge": false, "bounty": false}
	entry["week"] = SeasonClock.week_index(unix_sec)
	entry["season"] = SeasonClock.season_of(unix_sec)
	return entry

static func _def_for(kind: String, unix_sec: int) -> Dictionary:
	return SeasonClock.challenge_of(unix_sec) if kind == "challenge" \
		else SeasonClock.bounty_of(unix_sec)

static func _progress_of(entry: Dictionary, def: Dictionary) -> int:
	return int(entry["metrics"].get(str(def["metric"]), 0))

## Record metric increments for the current week. Any metric is
## stored (future tables may read it); only the week's challenge
## and bounty metrics can complete. Returns what changed so the
## caller can toast exactly once per completion.
static func record(store: Dictionary, unix_sec: int, metric: String,
		amount: int = 1) -> Dictionary:
	var entry := entry_for(store, unix_sec)
	var before := {}
	for kind in ["challenge", "bounty"]:
		before[kind] = _progress_of(entry, _def_for(kind, unix_sec))
	if amount > 0:
		entry["metrics"][metric] = int(
			entry["metrics"].get(metric, 0)) + amount
	var newly: Array = []
	for kind in ["challenge", "bounty"]:
		var def := _def_for(kind, unix_sec)
		if str(def["metric"]) == metric \
				and int(before[kind]) < int(def["target"]) \
				and _progress_of(entry, def) >= int(def["target"]):
			newly.append(str(def["id"]))
	return {"week": int(entry["week"]), "metric": metric,
		"count": int(entry["metrics"].get(metric, 0)),
		"newly_completed": newly}

## Display-ready status for both tracks this week.
static func status(store: Dictionary, unix_sec: int) -> Dictionary:
	var entry := entry_for(store, unix_sec)
	var out := {"week": int(entry["week"]),
		"season": str(entry["season"])}
	for kind in ["challenge", "bounty"]:
		var def := _def_for(kind, unix_sec)
		var progress := _progress_of(entry, def)
		var target := int(def["target"])
		var claimed := bool(entry["claimed"].get(kind, false))
		out[kind] = {"id": str(def["id"]), "title": str(def["title"]),
			"metric": str(def["metric"]), "progress": progress,
			"target": target, "complete": progress >= target,
			"claimed": claimed,
			"claimable": progress >= target and not claimed,
			"reward_shards": int(def.get("reward_shards", 0)),
			"reward_embers": int(def.get("reward_embers", 0))}
	return out

## Claim one track's reward. Returns the reward for the caller to
## apply, or {} when incomplete or already claimed. Claiming is
## idempotent: a second claim pays nothing.
static func claim(store: Dictionary, unix_sec: int,
		kind: String) -> Dictionary:
	if kind not in ["challenge", "bounty"]:
		return {}
	var entry := entry_for(store, unix_sec)
	var def := _def_for(kind, unix_sec)
	if _progress_of(entry, def) < int(def["target"]):
		return {}
	if bool(entry["claimed"].get(kind, false)):
		return {}
	entry["claimed"][kind] = true
	return {"id": str(def["id"]), "kind": kind,
		"shards": int(def.get("reward_shards", 0)),
		"embers": int(def.get("reward_embers", 0))}

static func claim_all(store: Dictionary, unix_sec: int) -> Array:
	var out: Array = []
	for kind in ["challenge", "bounty"]:
		var reward := claim(store, unix_sec, kind)
		if not reward.is_empty():
			out.append(reward)
	return out

## Completed-but-unclaimed rewards in weeks about to age out, so
## the caller can warn or auto-claim before pruning eats them.
static func expired_unclaimed(store: Dictionary, unix_sec: int,
		keep_weeks: int = KEEP_WEEKS) -> Array:
	var cutoff := SeasonClock.week_index(unix_sec) - keep_weeks + 1
	var out: Array = []
	for key in store:
		var entry: Variant = store[key]
		if not (entry is Dictionary):
			continue
		if int(entry.get("week", -1)) >= cutoff:
			continue
		var season := str(entry.get("season", ""))
		if season not in SeasonClock.CHALLENGES:
			continue
		for kind in ["challenge", "bounty"]:
			var def: Dictionary = SeasonClock.CHALLENGES[season] \
				if kind == "challenge" else SeasonClock.BOUNTIES[season]
			var metrics: Dictionary = entry.get("metrics", {})
			var claimed: Dictionary = entry.get("claimed", {})
			if int(metrics.get(str(def["metric"]), 0)) >= int(def["target"]) \
					and not bool(claimed.get(kind, false)):
				out.append({"key": key, "id": str(def["id"]),
					"kind": kind})
	return out

## Drop entries older than keep_weeks (current week always kept).
## Returns how many entries were removed.
static func prune(store: Dictionary, unix_sec: int,
		keep_weeks: int = KEEP_WEEKS) -> int:
	var cutoff := SeasonClock.week_index(unix_sec) - keep_weeks + 1
	var removed := 0
	for key in store.keys():
		var entry: Variant = store[key]
		var week := -1
		if entry is Dictionary:
			week = int(entry.get("week", -1))
		if week < cutoff:
			store.erase(key)
			removed += 1
	return removed

## Sanitize a loaded store: keep only well-formed season entries
## with non-negative integer metrics. Returns a new dictionary.
static func clean(raw: Variant) -> Dictionary:
	var out := {}
	if not (raw is Dictionary):
		return out
	for key in raw:
		var entry: Variant = raw[key]
		if not str(key).begins_with("season_") \
				or not (entry is Dictionary):
			continue
		var metrics := {}
		if entry.get("metrics") is Dictionary:
			for metric in entry["metrics"]:
				var n := int(entry["metrics"][metric])
				if n > 0:
					metrics[str(metric)] = n
		var claimed := {"challenge": false, "bounty": false}
		if entry.get("claimed") is Dictionary:
			for kind in claimed:
				claimed[kind] = bool(entry["claimed"].get(kind, false))
		out[key] = {"week": int(entry.get("week", -1)),
			"season": str(entry.get("season", "")),
			"metrics": metrics, "claimed": claimed}
	return out
