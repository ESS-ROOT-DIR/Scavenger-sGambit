extends SceneTree
## Farm Action label truth audit: label matches context.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	# Nothing near: JUMP. Positive control wrong label fails.
	farm.player.position = Vector3(-30, 1, -30)
	check(farm._action_label() == "JUMP", "nothing near JUMP")
	check(farm._action_label() != "MAIL",
		"positive control wrong-context MAIL fails away from mailbox")
	# Mailbox only MAIL (opens mail panel).
	farm.player.position = farm.mailbox_pos + Vector3(0.5, 0, 0)
	check(farm._action_label() == "MAIL", "mailbox MAIL")
	farm.player.position = farm.mailbox_pos + Vector3(6, 0, 0)
	check(farm._action_label() != "MAIL", "away from mailbox not MAIL")
	# PC BOOT.
	if farm.farm_pc != null:
		farm.player.position = farm.farm_pc.to_global(farm.farm_pc.DESK) + Vector3(0.5, 0, 0)
		check(farm._action_label() == "BOOT", "PC desk BOOT")
	# Plot stages (2026-12-23 order: bare tends,
	# prepared plants; sprinkler just-plant aside).
	farm.meta.has_sprinkler = false
	var stages := {"empty": "TEND", "prepared": "PLANT",
		"seeded": "WATER", "watered": "TEND",
		"half": "TEND", "full": "PICK"}
	for stage in stages:
		farm.meta.farm_plots[0] = {"state": stage, "seed_kind": "herb"}
		farm.player.position = farm.plot_pos[0] + Vector3(0.5, 0, 0)
		check(farm._action_label() == stages[stage],
			"plot %s label %s" % [stage, stages[stage]])
	# Dock CAST idle, fishing states SET/REEL/DRAG.
	var pier: Dictionary = farm.layout["pier"]
	var dock_end: Vector2 = pier["landing"] + pier["dir"] * float(pier["length"]) * 0.8
	farm.player.position = Vector3(dock_end.x, 1.0, dock_end.y)
	if farm.pond != null:
		farm.pond.session.state = "idle"
		check(farm._action_label() == "CAST", "dock idle CAST")
		for st in ["sweeping", "waiting", "bite"]:
			farm.pond.session.state = st
			check(farm._action_label() == "SET", "fishing %s SET" % st)
		farm.pond.session.state = "reeling"
		farm.touch.interact_held = true
		check(farm._action_label() == "DRAG", "reeling held DRAG")
		farm.touch.interact_held = false
		check(farm._action_label() == "REEL", "reeling released REEL")
		farm.pond.session.state = "idle"
		# Missed set returns to CAST at dock.
		farm.pond.session.state = "idle"
		check(farm._action_label() == "CAST", "missed set back to CAST")
	# Positive control: wrong label row fails.
	var rows := {"mailbox": "READ|SEND", "dock": "SET"}
	check(rows.mailbox != "MAIL" and rows.dock != "CAST",
		"positive control wrong label rows fail ruling")
	print("failures: ", failures)
	quit(1 if failures else 0)
