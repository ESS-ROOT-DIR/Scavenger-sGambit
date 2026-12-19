extends SceneTree
## Micheal 2026-12-18: no projectiles aimed at or used for
## farming anything; Artemis target snap poor; arms move but
## no swing indicator farming grasses/vegetation; grasses
## spawn double or drops (spawn, exact 4x original).
const ResourceNode := preload("res://game/resource_node.gd")
const Attacker := preload("res://addons/combat/attacker.gd")
const Projectile := preload("res://addons/combat/projectile.gd")
const Health := preload("res://addons/combat/health.gd")
const Brain := preload("res://addons/ai/brain.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func make_node(kind: String, pos: Vector3) -> Node3D:
	var node: Node3D = ResourceNode.new()
	node.setup(kind, load("res://data/items/herb.tres"), 3)
	node.position = pos
	root.add_child(node)
	return node

func _init() -> void:
	await process_frame
	var bow: Resource = load("res://data/weapons/bow.tres")
	var fists: Resource = load("res://data/weapons/fists.tres")
	var axe: Resource = load("res://data/weapons/axe.tres")

	# Every resource kind: projectile hit does zero, melee
	# positive control still damages.
	for kind in ["tree", "rock", "iron", "gold", "herb"]:
		var node := make_node(kind, Vector3(0, 0, -5))
		await process_frame
		var hp: float = node.health_node.health
		var dealt: float = node.health_node.take_hit(
			{"damage": 100.0, "kind": "pierce", "mode": "projectile",
			"team": "player", "weapon": bow})
		check(kind + " projectile farms nothing",
			dealt == 0.0 and node.health_node.health == hp,
			[dealt, node.health_node.health, hp])
		var melee_dealt: float = node.health_node.take_hit(
			{"damage": 10.0, "kind": "chop", "mode": "melee",
			"team": "player", "weapon": axe})
		check(kind + " melee still farms", melee_dealt > 0.0
			and node.health_node.health < hp, melee_dealt)
		node.queue_free()
	await process_frame

	# Real projectile passes through a tree, hits foe behind,
	# tree untouched.
	var shooter := CharacterBody3D.new()
	shooter.position = Vector3(0, 1.2, 0)
	root.add_child(shooter)
	var tree := make_node("tree", Vector3(0, 0, -5))
	var foe := CharacterBody3D.new()
	foe.position = Vector3(0, 0, -10)
	var foe_shape := CollisionShape3D.new()
	var foe_capsule := CapsuleShape3D.new()
	foe_capsule.radius = 0.35
	foe_capsule.height = 1.7
	foe_shape.shape = foe_capsule
	foe_shape.position.y = 0.85
	foe.add_child(foe_shape)
	var foe_health: Node = Health.new()
	foe_health.name = "Health"
	foe_health.max_health = 100.0
	foe_health.team = "enemy"
	foe.add_child(foe_health)
	root.add_child(foe)
	await physics_frame
	var tree_hp: float = tree.health_node.health
	var shot: Node3D = Projectile.new()
	shot.setup(bow, Vector3(0, 0.02, -1).normalized(), shooter, "player", 1.0)
	root.add_child(shot)
	shot.global_position = Vector3(0, 1.2, 0)
	for i in 60:
		await physics_frame
		if foe_health.health < 100.0:
			break
	check("projectile passes resource hits foe behind",
		foe_health.health < 100.0, foe_health.health)
	check("resource untouched by passing projectile",
		tree.health_node.health == tree_hp, tree.health_node.health)
	tree.queue_free()
	foe.queue_free()
	shooter.queue_free()
	await process_frame

	# Attacker.aim: projectile never aims at resource, melee
	# positive control does.
	var body := CharacterBody3D.new()
	body.position = Vector3(20, 1.2, 0)
	root.add_child(body)
	var attacker: Node3D = Attacker.new()
	attacker.position.y = 1.2
	body.add_child(attacker)
	var herb := make_node("herb", Vector3(20, 0, -2))
	await physics_frame
	attacker.weapon = bow
	var proj_aim: Vector3 = attacker.aim(Vector3(1, 0, 0), bow)
	check("projectile aim ignores grasses",
		proj_aim.x > 0.9, proj_aim)
	attacker.weapon = fists
	var melee_aim: Vector3 = attacker.aim(Vector3(1, 0, 0), fists)
	check("melee aim still finds grasses", melee_aim.z < -0.5, melee_aim)

	# Brain tool pick: bow in hand, grasses target, picks
	# melee hand tool, never the bow.
	var brain_body: Node3D = load("res://game/player.gd").new()
	root.add_child(brain_body)
	var abilities: Resource = load("res://data/abilities/archer.tres").duplicate()
	abilities.weapons.clear()
	abilities.weapons.append(fists)
	abilities.weapons.append(bow)
	brain_body.set("abilities", abilities)
	var brain_attacker: Node3D = Attacker.new()
	brain_attacker.weapon = bow
	brain_body.add_child(brain_attacker)
	var brain: Node = Brain.new()
	brain_body.add_child(brain)
	brain._pick_tool(herb, brain_attacker)
	check("brain farms grasses with melee not bow",
		str(brain_attacker.weapon.title) == "Fists",
		brain_attacker.weapon.title)
	herb.queue_free()
	body.queue_free()
	brain_body.queue_free()
	await process_frame

	# Swing indicator: farm swing forced, full interval,
	# even stab tool; cooldown does not eat the swing.
	var swing_body := CharacterBody3D.new()
	swing_body.position = Vector3(-20, 0, 0)
	root.add_child(swing_body)
	var swing_attacker: Node3D = Attacker.new()
	swing_attacker.position.y = 1.2
	swing_attacker.weapon = axe
	swing_body.add_child(swing_attacker)
	await process_frame
	var arcs_before := 0
	for child in root.get_children():
		if child.get_script() != null and str(child.get_script().resource_path).ends_with("melee_arc.gd"):
			arcs_before += 1
	check("axe farm swing fires inside weapon cooldown",
		swing_attacker.attack_farm(Vector3(0, 0, -1), 0.35,
			Vector3(-20, 1.0, -1)))
	# Farm interval governs, never resets (371 damage in
	# seconds, Micheal 2026-12-19): an immediate second
	# farm swing is refused, one 0.35s later in real farm
	# time fires even though weapon cooldown is 0.6.
	check("immediate second farm swing refused",
		not swing_attacker.attack_farm(Vector3(0, 0, -1), 0.35,
			Vector3(-20, 1.0, -1)))
	# Count before the first arc expires: one indicator
	# shown, the refused swing added none.
	var arcs_mid := 0
	for child in root.get_children():
		if child.get_script() != null and str(child.get_script().resource_path).ends_with("melee_arc.gd"):
			arcs_mid += 1
	for i in 24:
		await physics_frame
	check("second axe farm swing not eaten by cooldown",
		swing_attacker.attack_farm(Vector3(0, 0, -1), 0.35,
			Vector3(-20, 1.0, -1)))
	var arcs: Array = []
	for child in root.get_children():
		if child.get_script() != null and str(child.get_script().resource_path).ends_with("melee_arc.gd"):
			arcs.append(child)
	check("farm swing indicators shown",
		arcs_mid >= arcs_before + 1 and not arcs.is_empty(),
		[arcs_before, arcs_mid, arcs.size()])
	if not arcs.is_empty():
		check("indicator lasts full farm interval",
			is_equal_approx(float(arcs[-1].life), 0.35), arcs[-1].life)
		check("indicator at vegetation height",
			is_equal_approx(arcs[-1].global_position.y, 1.0),
			arcs[-1].global_position)
	var dagger: Resource = load("res://data/weapons/dagger.tres") \
		if ResourceLoader.exists("res://data/weapons/dagger.tres") else fists
	var stab_arc: Node3D = swing_attacker.show_swing_indicator(
		dagger, Vector3(0, 0, -1), 0.35, Vector3(-20, 0.55, -1))
	check("stab tool farm indicator forced", stab_arc != null
		and is_equal_approx(stab_arc.global_position.y, 0.55))
	check("projectile swing indicator refused",
		swing_attacker.show_swing_indicator(bow, Vector3(0, 0, -1), 0.35) == null)
	swing_body.queue_free()
	await process_frame

	# Main: grasses spawn exact, drops per yield, instant
	# farm indicator, camera-forward projectile snap.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("archer")
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	main._transition_stage = -1
	main._started = true
	main._revealed = true
	var herbs := 0
	for node in main._nodes:
		if node.kind == "herb":
			herbs += 1
	check("grasses spawn exact 4x first pass",
		herbs > 0 and herbs % 4 == 0
		and (main._nodes.size() - 110) * 4 == herbs * 3,
		"total %d herbs %d" % [main._nodes.size(), herbs])
	check("non-grasses spawn untouched",
		(main._nodes.size() - herbs) + herbs / 4 == 110,
		"total %d herbs %d" % [main._nodes.size(), herbs])
	# Drops: per yield tier+1 grasses (2/3/4), spawn is the
	# multiplier, not a doubled drop table.
	for tier in [1, 2, 3]:
		main._bag.counts.clear()
		main._bag.items.clear()
		main._bag.max_slots = 0
		var fake := make_node("herb", Vector3(40, 0, 40))
		fake.set_meta("tier", tier)
		main._grant_node_yields(fake, main._player, 1)
		check("grasses drop per yield tier %d" % tier,
			main._bag.count("herb") == tier + 1,
			main._bag.count("herb"))
		fake.queue_free()
	await process_frame
	# Instant Artemis grasses: indicator arc appears.
	var grass: Node3D = null
	for node in main._nodes:
		if node.kind == "herb":
			grass = node
			break
	main._player.global_position = grass.global_position + Vector3(0, 0.5, 1.5)
	main._farm_cooldown = 0.0
	var main_arcs_before := 0
	for child in root.get_children():
		if child.get_script() != null and str(child.get_script().resource_path).ends_with("melee_arc.gd"):
			main_arcs_before += 1
	main._auto_farm()
	var main_arcs := 0
	for child in root.get_children():
		if child.get_script() != null and str(child.get_script().resource_path).ends_with("melee_arc.gd"):
			main_arcs += 1
	check("instant grasses swing indicator shown",
		main_arcs > main_arcs_before, [main_arcs_before, main_arcs])
	# Camera-forward snap: facing run direction away, camera
	# toward rival at 40deg, bow aim still snaps to rival.
	main._bag.counts.clear()
	main._bag.items.clear()
	main._bag.max_slots = 0
	for id in ["wood", "herb", "stone"]:
		main._bag.add(main._items[id], 10)
	main._auto_craft_tick()
	main._auto_craft_tick()
	check("artemis bow for snap", str(main._best_weapon().title) == "Bow",
		main._best_weapon().title)
	for rival in main._rivals:
		rival.global_position = Vector3(50, 2, 50)
	for creature in main._creatures:
		creature.global_position = Vector3(-50, 2, -50)
	var target_rival: Node3D = main._rivals[0]
	main._player.global_position = Vector3(0, 2, 0)
	var ang := deg_to_rad(40.0)
	target_rival.global_position = Vector3(sin(ang), 0, -cos(ang)) * 12.0 \
		+ Vector3(0, 2, 0)
	main._cam_yaw = 0.0
	main._player.facing_yaw = PI  # running away, facing +z
	var aim: Vector3 = main._player_aim(main._best_weapon(),
		Vector3(0, 0, -1))
	check("bow snaps 40deg camera target while facing away",
		aim.x > 0.4 and aim.z < -0.7, aim)
	check("snap facing turns to target",
		absf(angle_difference(main._player.facing_yaw, -ang)) < 0.05,
		main._player.facing_yaw)
	check("sticky snap target stored",
		main._aim_snap_target == target_rival)
	print("FAILURES ", failures)
	quit(1 if failures else 0)
