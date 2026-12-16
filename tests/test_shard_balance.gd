extends SceneTree
func _init() -> void:
	var per_act := 20 * 1 + 5 * 1 + 10 * 2 + 2 * 5 + 10
	var full_run := per_act * 4 + 25
	var ladder := {"starfall": 1000, "monk": 800, "phantom": 600, "healer": 500, "mage": 400, "bomber": 350, "climber": 240}
	var checks := []
	checks.append(per_act == 65 and full_run == 285)
	checks.append(full_run < ladder["starfall"]) # no single run buys top
	checks.append(per_act < ladder["climber"]) # no single act buys cheapest
	checks.append(not (full_run * 10 < ladder["starfall"])) # inflated grant would fail
	print("shard balance per_act=%d full_run=%d ladder=%s" % [per_act, full_run, str(ladder)])
	var fails := checks.count(false)
	print("shard balance pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)
