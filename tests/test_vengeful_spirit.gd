extends SceneTree
## Micheal 2026-12-18: Vengeful Spirits relic removed
## permanently from all; player kill spawns a spirit that
## hunts the player, night bat hitbox, drops XP only.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func spirits(main: Node) -> Array:
	var out: Array = []
	for c in main._creatures:
		if is_instance_valid(c) and bool(c.get_meta("vengeful_spirit", false)):
			out.append(c)
	return out

func xp_total(main: Node) -> int:
	var total := int(main._xp)
	for orb in main._xp_orbs:
		total += int(orb["amount"])
	return total

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	# Relic gone from pool, synergy, data, collections.
	check("relic pool has no vengeful spirits",
		main._relics.all(func(r: Resource) -> bool: return r.id != "vengeful_spirits")
		and main._relics.size() == 15, main._relics.size())
	check("synergy tag removed",
		load("res://game/relic_synergy.gd").tag_of("vengeful_spirits") == "")
	check("relic data removed",
		not ResourceLoader.exists("res://data/relics/vengeful_spirits.tres"))
	main._meta.class_relics = {"shield": ["vengeful_spirits", "blood_pact"],
		"archer": ["vengeful_spirits"]}
	main._meta.drafted_relics = ["vengeful_spirits", "blood_pact"]
	main._meta.kept_relic = {"id": "vengeful_spirits", "upgraded": true}
	main._meta.purge_removed_relics()
	check("purged from all collections",
		"vengeful_spirits" not in main._meta.all_relic_ids()
		and main._meta.kept_relic.is_empty()
		and "blood_pact" in main._meta.class_relics["shield"],
		[main._meta.class_relics, main._meta.drafted_relics])
	main._meta.record_class_relic("shield", "vengeful_spirits")
	check("record refuses removed relic",
		"vengeful_spirits" not in main._meta.all_relic_ids())

	main._start_run("shield")
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	main._transition_stage = -1
	main._started = true
	main._revealed = true
	main.phase = "day"
	# Player creature kill spawns spirit, no relic owned.
	var rat: Node3D = null
	for c in main._creatures:
		if c.kind == "rat":
			rat = c
			break
	check("rat exists", rat != null)
	rat.global_position = main._player.global_position + Vector3(2, 0, 0)
	rat.health_node.health = 1.0
	rat.health_node.take_hit({"damage": 50.0, "kind": "slash",
		"mode": "melee", "team": "player", "from": main._player})
	await process_frame
	var spawned := spirits(main)
	check("player kill spawns vengeful spirit", spawned.size() == 1,
		spawned.size())
	if spawned.is_empty():
		print("FAILURES ", failures + 1)
		quit(1)
		return
	var spirit: Node3D = spawned[0]
	check("spirit is night bat body", spirit.kind == "bat"
		and spirit.health_node.team == "enemy")
	var shape: CollisionShape3D = null
	for child in spirit.get_children():
		if child is CollisionShape3D:
			shape = child
	var capsule := shape.shape as CapsuleShape3D if shape else null
	check("spirit exact bat hitbox", capsule != null
		and is_equal_approx(capsule.radius, 0.35)
		and is_equal_approx(capsule.height, 3.2)
		and is_equal_approx(shape.position.y, 1.6),
		[capsule.radius if capsule else -1,
		capsule.height if capsule else -1])
	check("spirit hunts player in day", spirit.brain.enabled
		and spirit.brain.target_finder.call() == main._player
		and not spirit.brain.auto_gather)
	var dist_before: float = spirit.global_position.distance_to(
		main._player.global_position)
	spirit.global_position = main._player.global_position + Vector3(10, 0.45, 0)
	dist_before = spirit.global_position.distance_to(main._player.global_position)
	for i in 90:
		await physics_frame
	var dist_after: float = spirit.global_position.distance_to(
		main._player.global_position)
	check("spirit closes on player", dist_after < dist_before - 1.0,
		[dist_before, dist_after])
	# Spirit death: XP only, no shards/meat/hide, no chain.
	var xp_before := xp_total(main)
	var shards_before: int = main._meta.shards
	var meat_before: int = main._bag.count("meat")
	var hide_before: int = main._bag.count("hide")
	spirit.health_node.health = 1.0
	spirit.health_node.take_hit({"damage": 50.0, "kind": "slash",
		"mode": "melee", "team": "player", "from": main._player})
	await process_frame
	check("spirit drops XP", xp_total(main) == xp_before + 12,
		[xp_before, xp_total(main)])
	check("spirit drops XP only", main._meta.shards == shards_before
		and main._bag.count("meat") == meat_before
		and main._bag.count("hide") == hide_before,
		[shards_before, main._meta.shards, meat_before,
		main._bag.count("meat")])
	check("spirit kill spawns no chained spirit",
		spirits(main).filter(func(c: Node3D) -> bool: return c.alive).is_empty(),
		spirits(main).size())
	# Rival kill also spawns.
	var rival: Node3D = main._rivals[0]
	rival.global_position = main._player.global_position + Vector3(3, 0, 0)
	rival.health_node.health = 1.0
	rival.health_node.take_hit({"damage": 50.0, "kind": "slash",
		"mode": "melee", "team": "player", "from": main._player})
	await process_frame
	check("rival kill spawns spirit",
		spirits(main).filter(func(c: Node3D) -> bool: return c.alive).size() == 1,
		spirits(main).size())
	print("FAILURES ", failures)
	quit(1 if failures else 0)
