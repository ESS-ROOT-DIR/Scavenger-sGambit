extends SceneTree
func _init() -> void:
	var N = load("res://game/nemesis_act5.gd")
	var state := {"apex_dead": true, "act": 3, "banked_shards": 99, "rivals": {}}
	var checks := []
	checks.append(N.offer(state)["offered"]) # direct positive control
	checks.append(N.choose(state, "extract")["banked_shards"] == 99)
	var src := FileAccess.get_file_as_string("res://game/main.gd")
	checks.append("NemesisAct5" in src or "nemesis_act5" in src) # wiring, fails until integrated
	var fails := checks.count(false)
	print("nemesis wire pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)
