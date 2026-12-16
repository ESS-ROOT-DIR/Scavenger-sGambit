extends SceneTree
const Meta := preload("res://game/meta.gd")
const RunEconomy := preload("res://game/run_economy.gd")
const Drops := preload("res://game/resource_drops.gd")
func _init() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var meta = Meta.new()
	meta.gold = 1000; meta.gems = 9; meta.shards = 500
	meta.earn_gold(Drops.gold_payout("gold", rng))
	var after_gold: int = meta.gold
	# Season reset: only shards clear, premium gold/gems survive.
	meta.season_week = "old_week"
	meta._apply_weekly_season()
	var checks := [
		after_gold >= 1080,
		meta.gold == after_gold,
		meta.gems == 9,
		meta.shards == 0,
		# Negative control: non-premium materials do not survive death.
		RunEconomy.convert_home([{"tier": 1, "count": 10}], false) == 0,
		RunEconomy.convert_home([{"tier": 1, "count": 10}], true) == 10,
	]
	var fails := checks.count(false)
	print("premium persistence pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)
