extends SceneTree
func _init() -> void:
	var R = load("res://game/weekly_season_reset.gd")
	var meta := {"world_seed": 12345, "shards": 500, "unbanked_shards": 50,
		"drafted_relics": ["storm", "blood", "dash"], "trap_tier": 3,
		"unlocks": ["armory"], "crop_stock": {"wheat": 9},
		"rival_state": {"Vex": {"kind": "friend", "friendship": 99}}}
	var out: Dictionary = R.apply(meta, "season_1", "season_2")
	var m: Dictionary = out["meta"]
	var checks := []
	checks.append(out["due"] and m["shards"] == 0 and m["unbanked_shards"] == 0)
	checks.append(int(m["kept_relic"]["count"]) == 1 and m["kept_relic"].has("upgrade_roll"))
	checks.append(m["trap_tier"] == 3 and m["unlocks"] == ["armory"] and int(m["crop_stock"]["wheat"]) == 9)
	checks.append(not m["rival_state"].is_empty())
	var again: Dictionary = R.apply(m, "season_2", "season_2")
	checks.append(not again["due"]) # second kept relic refused same week
	var fails := checks.count(false)
	print("season reset keep pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)
