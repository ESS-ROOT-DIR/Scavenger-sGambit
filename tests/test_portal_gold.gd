extends SceneTree
## Portal preference + gold skin pins (Micheal 2026-12-18):
## last 30 s of an act rivals weight toward the center relic
## portal; gold nodes are skinned visible in matches (they had
## no visual branch and spawned invisible).
## Run: godot --headless --fixed-fps 60 -s tests/test_portal_gold.gd

const Brain := preload("res://addons/ai/brain.gd")

var failures := 0
var checks := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Weight ramp exact: 0 before window, 90 at 30 s, 220 open.
	check("portal weight zero before last 30s",
		Brain.portal_weight(31.0) == 0.0
		and Brain.portal_weight(300.0) == 0.0)
	check("portal weight 90 at 30s left",
		is_equal_approx(Brain.portal_weight(30.0), 90.0),
		Brain.portal_weight(30.0))
	check("portal weight ramps up as clock drops",
		Brain.portal_weight(20.0) > Brain.portal_weight(30.0)
		and Brain.portal_weight(10.0) > Brain.portal_weight(20.0)
		and Brain.portal_weight(1.0) > Brain.portal_weight(10.0))
	check("portal weight max at open and holds",
		Brain.portal_weight(0.0) == 220.0
		and Brain.portal_weight(-5.0) == 220.0)

	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	# Act 4 gold chance is highest; gold must exist and be skinned.
	main.build_act(3)
	var gold_nodes: Array = []
	for node in main._nodes:
		if node.kind == "gold":
			gold_nodes.append(node)
	check("gold nodes spawn in match", gold_nodes.size() > 0,
		gold_nodes.size())
	var skinned := 0
	for node in gold_nodes:
		var nuggets := 0
		var host := false
		for child in node.get_children():
			if child is MeshInstance3D and child.visible:
				if str(child.name).begins_with("gold_nugget"):
					nuggets += 1
					var mat: Material = child.material_override
					if mat is StandardMaterial3D \
							and mat.metallic > 0.9 \
							and mat.albedo_color.r > 0.9 \
							and mat.albedo_color.g > 0.6:
						pass
					else:
						nuggets = -99
				if str(child.name) == "gold_host_rock":
					host = true
		if nuggets >= 8 and host:
			skinned += 1
	var first_kids: Array = []
	for c in gold_nodes[0].get_children():
		first_kids.append(str(c.name) + ":" + str(c.visible if c is Node3D else "-"))
	check("every gold node wears gold nuggets on host rock",
		skinned == gold_nodes.size() and skinned > 0,
		[skinned, gold_nodes.size(), first_kids])

	# Rival portal wiring: weight follows the act clock.
	var rival: Node3D = main._rivals[1]
	main.elapsed = RunConfig.act_length(main.act) - 31.0
	main._tick_rivals(0.016)
	check("rival portal weight zero at 31s left",
		rival.brain.u_portal == 0.0, rival.brain.u_portal)
	main.elapsed = RunConfig.act_length(main.act) - 10.0
	main._tick_rivals(0.016)
	check("rival portal weight live at 10s left, center target",
		rival.brain.u_portal > 150.0
		and rival.brain.portal_pos == Vector3.ZERO,
		rival.brain.u_portal)
	# Behavior: rival on the rim heads for center, goal portal.
	for creature in main._creatures:
		creature.global_position = Vector3(-50, 2, -50)
	main._player.global_position = Vector3(-50, 2, 50)
	rival.global_position = main._terrain.ground_position(30.0, 0.0, 0.1)
	rival.health = rival.max_health
	var saw_portal := false
	var start_dist := Vector2(rival.global_position.x,
		rival.global_position.z).length()
	for i in 240:
		await physics_frame
		main.elapsed = RunConfig.act_length(main.act) - 10.0
		if str(rival.brain.last_intent.get("goal", "")) == "portal":
			saw_portal = true
	var end_dist := Vector2(rival.global_position.x,
		rival.global_position.z).length()
	check("rival chooses portal goal in last 30s", saw_portal,
		rival.brain.last_intent)
	check("rival actually closes on center portal",
		end_dist < start_dist - 2.0, [start_dist, end_dist])
	print("portal/gold pin: %d PASS %d FAIL" % [checks - failures, failures])
	quit(1 if failures > 0 else 0)
