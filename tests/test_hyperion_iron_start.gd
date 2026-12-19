extends SceneTree
## Hyperion (Micheal 2026-12-18): starts chain with iron
## chakram inherent at match start, upgraded from there.
## Dash previous medallion, jump spin, attack chakram donut.
## Base damage halved; donut diameter + hit detection 3 fold.
const Projectile := preload("res://addons/combat/projectile.gd")
const Health := preload("res://addons/combat/health.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func make_body(pos: Vector3, team: String) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	body.add_child(shape)
	var health: Node = Health.new()
	health.name = "Health"
	health.max_health = 1000.0
	health.team = team
	body.add_child(health)
	root.add_child(body)
	return body

func _init() -> void:
	# Halved base damage scaling, every chakram tier.
	for pair in [["stone_chakram", 4.0], ["iron_chakram", 6.0],
			["mithril_chakram", 9.0], ["chakram", 6.5]]:
		var w: Resource = load("res://data/weapons/%s.tres" % pair[0])
		check(pair[0] + " damage halved", float(w.damage) == float(pair[1]),
			w.damage)
	# Icons: dash previous, jump spin, attack donut, distinct.
	var tc: Control = load("res://game/touch_controls.gd").new()
	tc.skill_class = "starfall"
	tc.dash_class_unlocked = true
	tc.jump_class_unlocked = true
	check("dash previous skill medallion",
		tc.icon_for("dash").resource_path.ends_with("skill_starfall.png"),
		tc.icon_for("dash").resource_path)
	check("jump spin cone kept",
		tc.icon_for("jump").resource_path.ends_with("jump_starfall.png"),
		tc.icon_for("jump").resource_path)
	check("attack chakram donut",
		tc.icon_for("attack").resource_path.ends_with("chakram.png"),
		tc.icon_for("attack").resource_path)
	check("dash jump attack distinct",
		tc.icon_for("dash") != tc.icon_for("jump")
		and tc.icon_for("attack") != tc.icon_for("dash")
		and tc.icon_for("attack") != tc.icon_for("jump"))
	tc.free()
	# Iron chakram inherent at match start, no fists, no stone.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run("starfall")
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	main._transition_stage = -1
	main._started = true
	if "armory" not in main._meta.unlocks:
		main._meta.unlocks.append("armory")
	check("hyperion best iron chakram",
		str(main._best_weapon().title) == "Iron Chakram",
		main._best_weapon().title)
	check("hyperion equipped iron chakram",
		str(main._equipped.title) == "Iron Chakram", main._equipped.title)
	check("hyperion attacker iron chakram",
		str(main._player_attacker.weapon.title) == "Iron Chakram",
		main._player_attacker.weapon.title)
	check("hyperion slot1 iron chakram",
		main._hotbar.slot_item(0) == "iron_chakram",
		main._hotbar.slot_item(0))
	check("hyperion no fists no stone carried",
		not main._abilities.weapons.any(func(w):
			return str(w.title) in ["Fists", "Stone Chakram"]),
		str(main._abilities.weapons.map(func(w): return str(w.title))))
	# Upgraded from there: auto-craft goes straight to mithril,
	# consumes the inherent iron, stone never crafted.
	main._bag.counts.clear()
	main._bag.items.clear()
	main._bag.max_slots = 0
	main._bag.add(main._items["mithril"], 1)
	main._bag.add(main._items["iron_ore"], 1)
	main._bag.add(main._items["stone"], 10)
	main._auto_craft_tick()
	main._farming = false
	main._sync_equipped_weapon()
	check("mithril crafted from iron start",
		str(main._best_weapon().title) == "Mithril Chakram",
		main._best_weapon().title)
	check("iron consumed stone never crafted",
		not main._abilities.weapons.any(func(w):
			return str(w.title) in ["Iron Chakram", "Stone Chakram", "Fists"]),
		str(main._abilities.weapons.map(func(w): return str(w.title))))
	check("mithril damage halved base", float(main._best_weapon().damage) == 9.0,
		main._best_weapon().damage)
	# Starting weapon never comes back above the start tier.
	main._apply_starting_weapon()
	check("iron not regranted over mithril",
		str(main._best_weapon().title) == "Mithril Chakram"
		and not main._abilities.weapons.any(func(w):
			return str(w.title) == "Iron Chakram"))
	# Other classes never carry his chakram; fists return.
	main._class_id = "shield"
	main._apply_starting_weapon()
	check("shield fists back no chakram",
		not main._abilities.weapons.any(func(w):
			return "Chakram" in str(w.title))
		and main._abilities.weapons.any(func(w):
			return str(w.title) == "Fists"))
	main.queue_free()
	await process_frame
	# Donut 3 fold: mesh radii, tolerance, wide hit, control miss.
	check("donut diameter 3 fold",
		is_equal_approx(Projectile.CHAKRAM_OUTER_RADIUS * 2.0, 0.44 * 3.0)
		and is_equal_approx(Projectile.CHAKRAM_INNER_RADIUS, 0.13 * 3.0))
	check("hit tolerance 3 fold",
		is_equal_approx(Projectile.CHAKRAM_TOLERANCE,
			Projectile.DAMAGE_TOLERANCE * 3.0))
	var player := make_body(Vector3(0, 0, 0), "player")
	var wide := make_body(Vector3(1.2, 0, -8), "enemy")
	wide.rotation.y = PI  # face the shooter: no back-attack x4
	var control := make_body(Vector3(30.0 + 2.2, 0, -8), "enemy")
	await physics_frame
	var weapon: Resource = load("res://data/weapons/iron_chakram.tres").duplicate()
	weapon.damage_variance = 0.0
	var shot: Node3D = Projectile.new()
	shot.setup(weapon, Vector3(0, 0, -1), player, "player", 1.0)
	root.add_child(shot)
	shot.global_position = Vector3(0, 1.2, 0)
	await process_frame
	var ring: TorusMesh = shot._spin_node.mesh
	check("donut mesh radii 3 fold",
		is_equal_approx(ring.inner_radius, 0.39)
		and is_equal_approx(ring.outer_radius, 0.66),
		[ring.inner_radius, ring.outer_radius])
	for i in 90:
		await physics_frame
		if shot._return_pass:
			break
	check("wide donut hits 1.2m off line (old 0.5 missed)",
		wide.get_node("Health").health < 1000.0,
		wide.get_node("Health").health)
	check("halved iron damage dealt 6",
		is_equal_approx(1000.0 - wide.get_node("Health").health, 6.0),
		wide.get_node("Health").health)
	var player2 := make_body(Vector3(30, 0, 0), "player")
	var shot2: Node3D = Projectile.new()
	shot2.setup(weapon, Vector3(0, 0, -1), player2, "player", 1.0)
	root.add_child(shot2)
	shot2.global_position = Vector3(30, 1.2, 0)
	for i in 90:
		await physics_frame
		if shot2._return_pass:
			break
	check("control 2.2m off line still misses",
		control.get_node("Health").health == 1000.0,
		control.get_node("Health").health)
	print("FAILURES ", failures)
	quit(1 if failures else 0)
