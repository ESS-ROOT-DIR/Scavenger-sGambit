extends SceneTree
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.shards = 0
	main._meta.unbanked_shards = 0
	main.act = 0
	main._endless_loop = 0
	# amount 1 -> exact 0.5 -> ceil 1 each time, no remainder carry.
	main._earn_shards(1, "node")
	check("half earn ceils to 1", main._meta.shards == 1)
	main._earn_shards(1, "node")
	check("second half ceils again no remainder", main._meta.shards == 2)
	# Remainder-carry control: floor/remainder model would give 1 total.
	check("remainder model differs", main._meta.shards != 1)
	var costs := {"starfall": 3000, "monk": 2360, "phantom": 1990,
		"healer": 1320, "mage": 910, "bomber": 550, "climber": 340}
	var AU := preload("res://game/archetype_unlocks.gd")
	for id in costs:
		check("price " + id, AU.cost_of(id) == costs[id])
	print("failures: ", failures)
	quit(1 if failures else 0)
