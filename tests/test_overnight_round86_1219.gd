extends SceneTree
## Round eighty-six (Micheal 2026-12-21 14:46 EST):
## "act 2 Lilith stuck in ground". A rival dead at
## the act boundary ports through the transition
## with her collision shape still disabled from the
## death disable; reveal restores layer/mask/process
## but never the shape, so she falls through Act 2
## terrain and the floor clamp yo-yos her under the
## map, brain driving. Respawn must restore a whole
## live body: shape on, motor state clean.
var failures := 0
func check(n: String, ok: bool,
		d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1

func shape_disabled(r: Node) -> bool:
	for child in r.get_children():
		if child is CollisionShape3D:
			return child.disabled
	return true

func _init() -> void:
	await process_frame
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 2
	main.run_seed = 4242
	main._reset_run(false)
	main._transition_stage = -1
	main.build_act(0)
	main._started = true
	main._panel.visible = false
	main._panel_id = ""
	main._revealed = false
	main._reveal_act()
	paused = false
	var lilith: Node = null
	var control: Node = null
	for r in main._rivals:
		if r.class_id == "phantom":
			lilith = r
		elif control == null:
			control = r
	lilith.set_meta("level", 5)
	main._apply_rival_mobility(lilith, "phantom", 5)
	main._player_health.max_health = 100000.0
	main._player_health.health = 100000.0
	for f in 120:
		await physics_frame
	# Dead at the Act 1 boundary, mid-climb and
	# crouched: the exact carryover shape.
	lilith.climbing = true
	lilith.set_crouch(true)
	lilith.health_node.health = 0.0
	main._on_rival_died(lilith)
	await physics_frame
	await physics_frame
	check("death disables shape control",
		shape_disabled(lilith) and not lilith.alive,
		[shape_disabled(lilith), lilith.alive])
	main._begin_act_transition(1)
	var waited := 0
	while not main._revealed and waited < 1800:
		await physics_frame
		waited += 1
	await physics_frame
	await physics_frame
	check("act2 reveal shape restored",
		not shape_disabled(lilith) and lilith.alive,
		[shape_disabled(lilith), lilith.alive])
	check("act2 reveal motor state clean",
		not lilith.climbing and not lilith.crouching
		and not lilith.dashing,
		[lilith.climbing, lilith.crouching,
			lilith.dashing])
	var max_pen := -9.0
	var pen_f := 0
	var dist := 0.0
	var last: Vector3 = lilith.global_position
	for f in 900:
		await physics_frame
		var pen: float = main._terrain.height_at(
			lilith.global_position.x,
			lilith.global_position.z) \
			- lilith.global_position.y
		max_pen = maxf(max_pen, pen)
		if pen > 0.3:
			pen_f += 1
		if f % 60 == 59:
			dist += Vector2(
				lilith.global_position.x - last.x,
				lilith.global_position.z - last.z).length()
			last = lilith.global_position
	check("act2 lilith never under terrain",
		max_pen < 0.3 and pen_f == 0,
		[max_pen, pen_f])
	check("act2 lilith lands brain live roams",
		lilith.brain.enabled and dist > 5.0
		and not bool(lilith.get_meta(
			"respawn_settling", false)),
		[lilith.brain.enabled, dist])
	check("alive rival shape control",
		not shape_disabled(control) and control.alive,
		[shape_disabled(control), control.alive])
	main.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
