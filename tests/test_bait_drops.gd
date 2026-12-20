extends SceneTree
## Micheal got no worms/grubs in matches: rates/sources fixed,
## bag shows bait, farm pond transfer keeps stock.
const Loops := preload("res://game/match_loops.gd")
const PondAdapter := preload("res://game/fishing_pond_adapter.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	check("worm rates ore grasses", Loops.chance_for("iron") == 0.20 and Loops.chance_for("gold") == 0.20 and Loops.chance_for("herb") == 0.075 and Loops.last_hit_drop("herb", 0.07).id == "worm" and Loops.last_hit_drop("herb", 0.075).is_empty())
	check("grub rate tree", Loops.chance_for("tree") == 0.05 and Loops.last_hit_drop("tree", 0.04).id == "glow_grub" and Loops.last_hit_drop("tree", 0.05).is_empty())
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._meta.bait_stock = {}
	main._meta.bait = 0
	main._start_run("shield")
	finish_transition(main)
	main._rng.seed = 424242
	# Deplete nodes through the real death path until bait lands.
	# Act 1 gating: no iron nodes; herb worms, tree grubs.
	for kind in ["tree", "herb", "rock"]:
		var node: Node = null
		for n in main._nodes:
			if n.kind == kind:
				node = n
				break
		check("node exists " + kind, node != null)
		if node == null: continue
		node.health_node.last_attacker = main._player
		for i in 60:
			main._on_node_died(node)
	check("worms dropped in match", int(main._meta.bait_stock.get("worm", 0)) > 0, main._meta.bait_stock)
	check("grubs dropped in match", int(main._meta.bait_stock.get("glow_grub", 0)) > 0, main._meta.bait_stock)
	check("legacy worm mirror", main._meta.bait == int(main._meta.bait_stock.get("worm", 0)), [main._meta.bait, main._meta.bait_stock])
	var lines: Array = main._bag_lines()
	# Bag is materials found this run only (2026-12-19):
	# bait stock lives in meta/farm, never the match Bag.
	check("bag never shows bait stock", not lines.any(func(l: String) -> bool: return l.begins_with("Worm Bait") or l.begins_with("Glow Grub Bait")), lines)
	# Farm transfer: saved meta stock feeds pond adapter intact.
	var saved: Dictionary = main._meta.to_dict()
	var pond = PondAdapter.new(12345, {"bait_stock": saved["bait_stock"]})
	check("farm pond keeps worms", pond.bait_count("worm") == int(main._meta.bait_stock["worm"]), pond.bait_count("worm"))
	check("farm pond keeps grubs", pond.bait_count("glow_grub") == int(main._meta.bait_stock["glow_grub"]), pond.bait_count("glow_grub"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
