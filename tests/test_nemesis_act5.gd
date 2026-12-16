extends SceneTree
const N := preload("res://game/nemesis_act5.gd")
func _init() -> void:
	var base := {"act": 3, "apex_dead": true, "banked_shards": 123, "difficulty": 3,
		"nemesis_farm_growth": 9.0, "season_week": "season_10",
		"rivals": {"Vex": {"disposition": "friendly", "friendship": 800},
			"Mara": {"disposition": "nemesis", "friendship": 0}}}
	var solo := base.duplicate(true)
	solo["rivals"] = {"Vex": {"disposition": "enemy", "friendship": 800}}
	var checks := {
		"face offered after apex": N.offer(base)["offered"],
		"not offered before apex": not N.offer({"act": 3, "apex_dead": false})["offered"],
		"extract banks ends": N.choose(base, "extract")["banked_shards"] == 123 and N.choose(base, "extract")["ended"],
		"friend ally downed": N.ally_for(base)["mode"] == "ally" and N.ally_for(base)["death"] == "downed",
		"enemy solo": N.ally_for(solo)["mode"] == "solo",
		"first reward offered": N.resolve_kill(base)["reward_choices"].size() == 3,
		"not twice same week": N.resolve_kill(base.merged({"nemesis_reward_week": "season_10"}))["reward_choices"].is_empty(),
		"death loadout only": N.resolve_death(base)["banked_shards_kept"] == 123 and N.resolve_death(base)["loadout_lost"],
		"farm growth capped": N.scaling(base)["farm_growth_capped"] == 1.0,
	}
	var fails := 0
	for k in checks:
		print(("PASS " if checks[k] else "FAIL ") + k)
		fails += 0 if checks[k] else 1
	print("nemesis act5 pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)
