extends RefCounted
## Weekly season reset, caller-applies. Micheal ruling
## 2026-12-16 01:13: friendships/nemesis reroll weekly via the
## existing cycle seed, shards gone, one relic kept with upgrade
## roll, friend-present and ability-upgrade chances pending for
## the draft system, everything else accumulates untouched.
## No clock reads: caller supplies stored and current week keys.

const PrestigeGate := preload("res://game/prestige_gate.gd")
const RivalState := preload("res://game/rival_state.gd")
const Preview := preload("res://game/prestige_reset_preview.gd")

## meta: meta-shaped Dictionary. Week keys like "season_12".
## Returns {due, meta (new dict when due, input when not),
## kept_relic, pending}. Idempotent within a week: caller
## stores current week key after applying, second call no-ops.
static func apply(meta: Dictionary, stored_week: String,
		current_week: String) -> Dictionary:
	if stored_week == current_week:
		return {"due": false, "meta": meta, "kept_relic": {},
			"pending": {}}
	if stored_week == "":
		# First launch initializes the week, never resets a new game.
		var init := meta.duplicate(true)
		init["season_week"] = current_week
		return {"due": false, "meta": init, "kept_relic": {},
			"pending": {}, "initialized": true}
	var out := meta.duplicate(true)
	var cycle := _week_number(current_week)
	var seed_value := PrestigeGate.cycle_seed(
		int(out.get("world_seed", 0)), cycle)
	# Reset ONLY friendships/nemesis and shards, in the real
	# meta shape: fresh rival_state (friendship zeroed, kinds
	# rerolled), banked and unbanked shards gone.
	out["rival_state"] = RivalState.build(seed_value, {})
	out.erase("rival_dispositions")
	out["shards"] = 0
	out["unbanked_shards"] = 0
	out["season_week"] = current_week
	# Exactly one kept relic, seeded deterministic pick + roll.
	var kept := _kept_relic(out, seed_value)
	out["kept_relic"] = kept
	return {"due": true, "meta": out, "kept_relic": kept,
		"pending": {"friend_present": true,
			"ability_upgrade": true},
		"cycle": cycle, "seed": seed_value,
		"reset_keys": Preview.WEEKLY_RESET.duplicate()}

static func _week_number(week_key: String) -> int:
	var digits := ""
	for ch in week_key:
		if ch >= "0" and ch <= "9":
			digits += ch
	return int(digits) if digits != "" else 0

static func _kept_relic(meta: Dictionary, seed_value: int) -> Dictionary:
	var drafted: Array = meta.get("drafted_relics", [])
	if drafted.is_empty():
		var existing: Dictionary = meta.get("kept_relic", {})
		if existing.is_empty():
			return {}
		drafted = [str(existing.get("id", ""))]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 40503 + 7
	var pick := str(drafted[rng.randi_range(0, drafted.size() - 1)])
	# Upgrade roll: 25% up a tier, deterministic per seed.
	var roll := rng.randf()
	return {"id": pick, "count": 1,
		"upgrade_roll": roll, "upgraded": roll < 0.25}
