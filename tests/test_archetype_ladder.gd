extends SceneTree
func _init() -> void:
	var A = load("res://game/archetype_unlocks.gd")
	var want := {"shield":0,"archer":0,"climber":340,"bomber":550,"mage":910,"healer":1320,"phantom":1990,"monk":2360,"starfall":3000}
	var checks := []
	for id in want: checks.append(A.cost_of(id) == want[id])
	checks.append(A.cost_of("climber") != 999) # wrong-price control
	checks.append(not A.feat_met({"victories_by_tier":[0,0,0,0]}, "bomber"))
	checks.append(A.feat_met({"victories_by_tier":[1,0,0,0]}, "bomber"))
	checks.append(A.feat_met({"victories_by_tier":[0,0,1,0]}, "starfall"))
	var fails := checks.count(false)
	print("archetype ladder pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)
