extends SceneTree
## Iris center claimed invisible under map dot (Micheal
## 2026-12-19): dead rival trickle XP leveled her, the
## level heal raised health above zero with brain,
## physics, collision still off and the death pose sunk,
## so she blocked the center and drew a minimap dot with
## no standing body, and never respawned. Dead rivals
## gain no XP, heals never revive a corpse, and any
## alive-but-death-handled body is restored whole.
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	var iris: Node3D = main._rivals[0]
	check("iris is atlas rival", iris.rival_name == "Iris",
		iris.rival_name)
	# Iris dies holding the center, one XP from level 2.
	iris.global_position = Vector3(0, iris.global_position.y, 0)
	iris.set_meta("level", 1)
	iris.set_meta("xp", main._npc_xp_per_level() - 1.0)
	iris.health_node.health = 0.0
	main._on_rival_died(iris)
	check("dead iris does not block center",
		not ("Iris" in main._center_blockers()),
		main._center_blockers())
	# Trickle XP ticks while dead: no level, no revive.
	for i in 10:
		main._tick_rivals(0.5)
	check("dead rival gains no xp or level",
		int(iris.get_meta("level", 1)) == 1
		and iris.health_node.health <= 0.0
		and not iris.alive,
		[iris.get_meta("level"), iris.health_node.health])
	check("corpse still never blocks center",
		not ("Iris" in main._center_blockers()),
		main._center_blockers())
	# Positive control: a living rival does trickle level.
	var mara: Node3D = main._rivals[1]
	mara.set_meta("level", 1)
	mara.set_meta("xp", main._npc_xp_per_level() - 1.0)
	var mara_hp: float = mara.health_node.health
	main._tick_rivals(0.5)
	check("living rival trickle levels control",
		int(mara.get_meta("level", 1)) == 2
		and mara.health_node.health > mara_hp,
		[mara.get_meta("level"), mara.health_node.health])
	# Any heal path that raises a corpse above zero must
	# restore the whole body next tick, never a sunk
	# invisible blocker.
	iris.health_node.health = 30.0
	main._tick_rivals(0.1)
	var shape_on := false
	for child in iris.get_children():
		if child is CollisionShape3D and not child.disabled:
			shape_on = true
	check("revived body restored whole",
		iris.alive and iris.visible and shape_on
		and iris.is_physics_processing()
		and iris.brain.enabled
		and not bool(iris.get_meta("death_handled", false)),
		[iris.alive, iris.visible, shape_on,
			iris.is_physics_processing(), iris.brain.enabled])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
