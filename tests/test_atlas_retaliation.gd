extends SceneTree
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
## Atlas: no increased back damage, retaliation 3x, 5s ICD,
## only on back attack, applies max (5) bleed stacks.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func make_body(team: String, pos: Vector3, back_immune: bool) -> Node3D:
	var body := Node3D.new()
	body.position = pos
	root.add_child(body)
	var health: Node = load("res://addons/combat/health.gd").new()
	health.name = "Health"
	health.team = team
	health.max_health = 1000.0
	health.health = 1000.0
	health.armor = 0.0
	health.back_immune = back_immune
	body.add_child(health)
	return body

func hit_amount(defender: Node3D, attacker: Node3D, weapon: Resource) -> float:
	var before: float = defender.get_node("Health").health
	defender.get_node("Health").take_hit({"damage": 10.0, "kind": "slash",
		"mode": "melee", "team": "rival", "from": attacker, "weapon": weapon})
	return before - defender.get_node("Health").health

func _init() -> void:
	await process_frame
	var weapon: Resource = load("res://addons/combat/weapon.gd").new()
	weapon.damage_variance = 0.0
	weapon.back_attack_mult = 2.0
	# Defender facing -z (default basis). Attacker front at -z, back at +z.
	var front_atk := make_body("rival", Vector3(0, 0, -2), false)
	var back_atk := make_body("rival", Vector3(0, 0, 2), false)
	var atlas := make_body("player", Vector3.ZERO, true)
	var atlas_front := hit_amount(atlas, front_atk, weapon)
	var atlas_back := hit_amount(atlas, back_atk, weapon)
	check("atlas front damage plain", atlas_front == 10.0, atlas_front)
	check("atlas back same as front", atlas_back == atlas_front, [atlas_front, atlas_back])
	# Positive control: non-Atlas back bonus still works.
	var other := make_body("player", Vector3(10, 0, 0), false)
	var other_front_atk := make_body("rival", Vector3(10, 0, -2), false)
	var other_back_atk := make_body("rival", Vector3(10, 0, 2), false)
	var other_front := hit_amount(other, other_front_atk, weapon)
	var other_back := hit_amount(other, other_back_atk, weapon)
	check("non-atlas back bonus works", other_back == other_front * 2.0,
		[other_front, other_back])

	# Retaliation on real main scene: back attacker, 3x fresh
	# scale, 5s ICD stamped on connect, body facing not camera.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	main._class_id = "shield"
	main._player.set_class("shield")
	main._started = true
	main._transition_stage = -1
	# Live match staging: loading cover down, revealed,
	# or auto-craft correctly refuses behind the panel.
	main._revealed = true
	main._player.process_mode = Node.PROCESS_MODE_PAUSABLE
	if main._panel:
		main._panel.visible = false
	main._panel_id = ""
	for id in ["wood", "stone", "iron_ore", "herb"]:
		main._bag.add(main._items[id], 30)
	for i in 8:
		main._auto_craft_tick()
	main._recompute_stats(false)
	check("recompute sets atlas back immune", main._player_health.back_immune)
	var sword: Resource = main._best_weapon()
	sword.damage_variance = 0.0
	main._abilities.crit_chance = 0.0
	# Stale scale and camera facing the attacker: neither
	# may change the counter. Body facing is the gate.
	main._player_attacker.damage_scale = 99.0
	main._player_attacker._wait = 5.0
	main._cam_yaw = PI
	main._player.facing_yaw = 0.0
	var enemy := CharacterBody3D.new()
	root.add_child(enemy)
	enemy.global_position = main._player.global_position + Vector3(0, 0, 2)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.5
	shape.shape = sphere
	enemy.add_child(shape)
	var eh: Node = load("res://addons/combat/health.gd").new()
	eh.name = "Health"
	eh.team = "rival"
	eh.max_health = 1000.0
	eh.health = 1000.0
	eh.armor = 0.0
	enemy.add_child(eh)
	enemy.add_to_group("targets")
	for i in 10:
		await physics_frame
	enemy.global_position = main._player.global_position + Vector3(0, 0, 2)
	enemy.velocity = Vector3.ZERO
	for i in 10:
		await physics_frame
	enemy.global_position = main._player.global_position + Vector3(0, 0, 2)
	main._player.set_physics_process(false)
	enemy.set_physics_process(false)
	var before: float = eh.health
	# Facing at the hit moment: main lerps facing toward
	# camera during the setup frames above.
	main._player.facing_yaw = 0.0
	main._on_body_damaged(5.0, {"from": enemy}, main._player)
	# Capture the pending lock synchronously: the ICD
	# stamps only when the counter connects at contact
	# frame, so no ICD exists yet at swing start.
	var pending_until := float(main.get_meta(
		"atlas_retaliate_pending_until", 0.0))
	var icd_at_swing := float(main.get_meta(
		"atlas_retaliate_until", 0.0))
	for i in 30:
		await physics_frame
	var dealt: float = before - eh.health
	check("back attacker triggers retaliation", dealt > 0.0, dealt)
	check("retaliation is 3x sword damage plus bleed ticks",
		dealt >= float(sword.damage) * 3.0,
		[dealt, sword.damage])
	check("retaliation applies max bleed stacks",
		int(enemy.get_meta("bleed_stacks", 0)) == 5,
		enemy.get_meta("bleed_stacks", 0))
	check("retaliation icd stamps on connect",
		pending_until > 0.0 and icd_at_swing == 0.0
		and float(main.get_meta(
			"atlas_retaliate_until", 0.0))
			>= pending_until - 0.01
		and float(main.get_meta(
			"atlas_retaliate_pending_until", 0.0)) == 0.0,
		[pending_until, icd_at_swing,
			main.get_meta("atlas_retaliate_until", 0.0)])
	check("retaliation fresh scale not stale",
		dealt < float(sword.damage) * 10.0,
		[dealt, sword.damage])
	# ICD: second hit inside 5s does not proc. Pin the stamp
	# a full ICD out so game time spent in the bleed frames
	# above cannot expire it before the gate is exercised.
	main.set_meta("atlas_retaliate_until",
		GameClock.now() + 5.0)
	main._player_attacker._wait = 0.0
	before = eh.health
	main._player.facing_yaw = 0.0
	main._on_body_damaged(5.0, {"from": enemy}, main._player)
	for i in 30:
		await physics_frame
	check("retaliation blocked inside 5s icd", before - eh.health < float(sword.damage) * 3.0,
		[before, eh.health])
	# After ICD expires it procs again.
	main.set_meta("atlas_retaliate_until", 0.0)
	main.set_meta("atlas_retaliate_pending_until", 0.0)
	main._player_attacker._wait = 0.0
	before = eh.health
	main._player.facing_yaw = 0.0
	main._on_body_damaged(5.0, {"from": enemy}, main._player)
	for i in 30:
		await physics_frame
	check("retaliation procs after icd", before - eh.health >= float(sword.damage) * 3.0, [before, eh.health])
	# Front attack never procs, even with ICD ready.
	var se: Node = enemy.get_node_or_null("StatusEffects")
	if se:
		enemy.remove_child(se)
		se.free()
	enemy.set_meta("bleed_stacks", 0)
	enemy.global_position = main._player.global_position + Vector3(0, 0, -2)
	# Camera away, body facing the attacker: front by
	# body geometry, never procs.
	main._cam_yaw = PI
	main._player.facing_yaw = 0.0
	main.set_meta("atlas_retaliate_until", 0.0)
	main.set_meta("atlas_retaliate_pending_until", 0.0)
	main._player_attacker._wait = 0.0
	before = eh.health
	main._player.facing_yaw = 0.0
	main._on_body_damaged(5.0, {"from": enemy}, main._player)
	for i in 30:
		await physics_frame
	check("front attack does not trigger retaliation",
		before - eh.health < 1.0, [before, eh.health])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
