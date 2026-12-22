extends SceneTree
## Round one hundred twenty-two (Micheal 2026-12-22
## 15:33 EST): "vestas ascension bubble doesn't
## follow her in the air. plus, we could probably
## use a sexy actor animation for that!" The gold
## bubble was pinned to the ground as a landing
## mark; it wraps her and rides her now, rise,
## hover, and slow fall, player and rival Sable.
## Princess float was a static pose; it sways.
var failures := 0
var passes := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._meta.victories_by_difficulty = {"0": 1, "1": 1, "2": 1}
	main._meta.difficulty = 3
	main._reset_run(false)
	main._start_run("healer")
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._level = 7
	main._vesta_ascent()
	main._tick_vesta_ascent()
	var bubble := main.get_node_or_null(
		"VestaGoldBubble") as MeshInstance3D
	check("gold bubble exists on ascent", bubble != null)
	# She rises and drifts sideways: bubble rides her
	# body centre, never the ground under her.
	main._player.global_position += Vector3(3.0, 4.0, -2.0)
	main._tick_vesta_ascent()
	var want: Vector3 = main._player.global_position \
		+ Vector3(0, 0.95, 0)
	check("bubble follows her in the air",
		bubble != null and bubble.visible
		and bubble.global_position.distance_to(want) < 0.3,
		bubble.global_position if bubble else "none")
	# Slow fall after the 5s: still wrapped until land.
	main.set_meta("vesta_ascent_until", 0.001)
	main._player.global_position += Vector3(1.0, -1.0, 0.5)
	main._tick_vesta_ascent()
	want = main._player.global_position + Vector3(0, 0.95, 0)
	check("bubble rides the slow fall too",
		bubble != null and bubble.visible
		and bubble.global_position.distance_to(want) < 0.3,
		bubble.global_position if bubble else "none")
	# Rival Sable: same bubble, same pose, in tick_sky.
	var sable: Node3D = null
	for rival in main._rivals:
		if str(rival.get_meta("archetype")) == "healer":
			sable = rival
	check("Sable present on Nightmare", sable != null)
	if sable != null:
		var Kit = load(
			"res://addons/rival_class_abilities/rival_class_abilities.gd")
		sable.set_meta("ascent_until",
			Kit.GameClock.now() + 5.0)
		sable.global_position += Vector3(0, 4.0, 0)
		Kit.tick_sky(sable, main._rival_kit_hooks(), 0.016)
		var rb := sable.get_node_or_null(
			"VestaGoldBubble") as MeshInstance3D
		check("rival bubble wraps Sable in the air",
			rb != null and rb.visible
			and rb.global_position.distance_to(
				sable.global_position
				+ Vector3(0, 0.95, 0)) < 0.3,
			rb.global_position if rb else "none")
		check("rival wears the princess float pose",
			str(sable.get("pose_flag")) == "princess_float",
			str(sable.get("pose_flag")))
	# Sexy float: pose moves over time, arms out wide.
	var Vessel = load("res://game/vessel.gd")
	var Skin = load("res://game/actor_skin.gd")
	var visual := CharacterBody3D.new()
	root.add_child(visual)
	var rig: Node3D = Skin.apply_data(visual,
		Vessel.mantle_data({}, "healer"), "medium", "healer")
	var anim = load("res://addons/anim/limb_anim.gd").new()
	anim.rig = rig
	anim.body = visual
	var joint_root: Node3D = rig.get_node_or_null("Rig")
	if joint_root == null \
			or joint_root.get_node_or_null("ArmL") == null:
		joint_root = rig
	anim._idle_phase = 0.0
	anim.pose(0.0, 0.0, "staff_thrust", 1.0, false, true,
		false, false, "princess_float", "healer")
	var arm_l: Node3D = joint_root.get_node("ArmL")
	var leg_l: Node3D = joint_root.get_node("LegL")
	var z0 := arm_l.rotation.z
	var leg0 := leg_l.rotation.x
	var rig_y0 := rig.position.y
	anim._idle_phase = 1.1
	anim.pose(0.0, 0.0, "staff_thrust", 1.0, false, true,
		false, false, "princess_float", "healer")
	check("princess float sways, not a statue",
		absf(arm_l.rotation.z - z0) > 0.05
		and absf(leg_l.rotation.x - leg0) > 0.03,
		[z0, arm_l.rotation.z, leg0, leg_l.rotation.x])
	check("arms spread wide in the float",
		absf(arm_l.rotation.z) > 0.7, arm_l.rotation.z)
	check("rig bobs with the float",
		absf(rig.position.y - rig_y0) > 0.02,
		[rig_y0, rig.position.y])
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
