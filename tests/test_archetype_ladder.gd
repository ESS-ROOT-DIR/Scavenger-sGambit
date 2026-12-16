extends SceneTree
func _init() -> void:
	var A = load("res://game/archetype_unlocks.gd")
	var want := {"shield":0,"archer":0,"climber":240,"bomber":350,"mage":400,"healer":500,"phantom":600,"monk":800,"starfall":1000}
	var checks := []
	for id in want: checks.append(A.cost_of(id) == want[id])
	checks.append(A.cost_of("climber") != 999) # wrong-price control
	checks.append(not A.feat_met({"victories_by_tier":[1,0,0,0]}, "bomber"))
	checks.append(A.feat_met({"victories_by_tier":[0,1,0,0]}, "bomber"))
	checks.append(A.feat_met({"victories_by_tier":[0,0,0,1]}, "starfall"))
	var fails := checks.count(false)
	print("archetype ladder pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)
