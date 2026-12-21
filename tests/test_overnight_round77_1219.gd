extends SceneTree
## Round seventy-seven (Micheal 2026-12-21 11:52 EST):
## "all Rivals drop from same height when spawning?
## that might be the stuck in map issue" plus only
## Zephyr climber / Lilith half scale building.
## Audit: death respawn drops every rival 3.1 m over
## ground, but act reveal cancelled the drop and
## flush-placed at ground + 0.2, brain live, settling
## still set. Climbers: rival climb speed ignored the
## rules (both 3.0), the brain auto-climb gate was
## dead (gym body name check), and the roof-lip eject
## ray reached 3.3 m over the feet, dropping climbers
## halfway up a building into a grab-climb-eject loop.
const Rival := preload("res://game/rival.gd")
const ClimbRules := preload("res://game/climb_rules.gd")

var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _box(at: Vector3, size: Vector3,
		climbable: bool) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	if climbable:
		body.add_to_group("climbable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	root.add_child(body)
	return body

func _init() -> void:
	# Climb speeds: Zephyr full, Lilith half, both sides.
	var zephyr: float = ClimbRules.rule_for(
		"climber")["climb_speed"]
	var lilith: float = ClimbRules.rule_for(
		"phantom")["climb_speed"]
	check("lilith half zephyr climb speed",
		absf(lilith * 2.0 - zephyr) < 0.01,
		"%s vs %s" % [lilith, zephyr])
	_box(Vector3(0, -0.5, 0), Vector3(40, 1, 40), false)
	var vex: Node3D = Rival.new()
	vex.setup("Vex", Color.WHITE, "climber", 0)
	root.add_child(vex)
	var nyx: Node3D = Rival.new()
	nyx.setup("Nyx", Color.WHITE, "phantom", 0)
	root.add_child(nyx)
	check("rival climb speeds read rules",
		absf(vex.feel.climb_speed - zephyr) < 0.01
		and absf(nyx.feel.climb_speed - lilith) < 0.01,
		"%s %s" % [vex.feel.climb_speed,
			nyx.feel.climb_speed])
	# Feet/head hitbox: capsule bottom at the origin
	# (feet), top at 1.7 (head), mask terrain only so
	# no body stands on another body's head.
	var shape_node: CollisionShape3D = null
	for child in vex.get_children():
		if child is CollisionShape3D:
			shape_node = child
	var capsule := shape_node.shape as CapsuleShape3D
	check("feet hitbox bottom at origin",
		absf(shape_node.position.y
			- capsule.height * 0.5) < 0.01
		and absf(capsule.height - 1.7) < 0.01,
		"%s %s" % [shape_node.position.y, capsule.height])
	check("no head standing body mask",
		vex.collision_mask == 1 and nyx.collision_mask == 1,
		"%s %s" % [vex.collision_mask, nyx.collision_mask])
	# Brain auto-climb gate: plain half building ok,
	# lipped building refused, tall building refused.
	var wall := _box(Vector3(0, 1.5, -1),
		Vector3(6, 3, 2), true)
	await process_frame
	vex.global_position = Vector3(0, 0.2, 0.42)
	vex.brain.enabled = true
	await physics_frame
	check("brain auto-climb plain wall ok",
		vex._auto_climb_ok(Vector3(0, 0, -1)))
	var lip := _box(Vector3(0, 3.15, -0.6),
		Vector3(6, 0.3, 2.8), true)
	await physics_frame
	check("brain auto-climb lipped wall refused",
		not vex._auto_climb_ok(Vector3(0, 0, -1)))
	lip.free()
	wall.free()
	var tall := _box(Vector3(0, 3, -1),
		Vector3(6, 6, 2), true)
	await physics_frame
	check("brain auto-climb tall wall refused",
		not vex._auto_climb_ok(Vector3(0, 0, -1)))
	tall.free()
	vex.free()
	nyx.free()
	# Spawn drop: reveal keeps the same raised drop as
	# death respawn, brain waits for landing.
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.class_relics = {}
	main._meta.difficulty = 3
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	main.build_act(0)
	main._started = true
	main._panel.visible = false
	main._panel_id = ""
	main._revealed = false
	main._reveal_act()
	var drop_ok := true
	var brain_wait_ok := true
	for r in main._rivals:
		var dy: float = r.global_position.y \
			- main._terrain.height_at(
				r.global_position.x, r.global_position.z)
		if absf(dy - (0.1 + Rival.SPAWN_DROP_HEIGHT)) > 0.05:
			drop_ok = false
		if r.brain.enabled or not bool(
				r.get_meta("respawn_settling", false)):
			brain_wait_ok = false
	check("reveal drop same height all rivals", drop_ok)
	check("reveal brain waits settling", brain_wait_ok)
	paused = false
	for f in 240:
		await physics_frame
	var landed_ok := true
	for r in main._rivals:
		if bool(r.get_meta("respawn_settling", false)) \
				or not r.brain.enabled:
			landed_ok = false
	check("rivals land and brains wake", landed_ok)
	check("spawn drop raised", Rival.SPAWN_DROP_HEIGHT >= 6.0,
		Rival.SPAWN_DROP_HEIGHT)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
