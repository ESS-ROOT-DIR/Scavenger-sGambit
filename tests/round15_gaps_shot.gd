extends SceneTree
## Round fifteen eyes-on: pause panel open over a live
## match with a bow shot and melee arc frozen mid-flight
## beside it. Before this round both parented to the
## ALWAYS main scene and kept flying/hitting in pause.
## Phone aspect.
## xvfb-run godot --resolution 1280x720 -s tests/round15_gaps_shot.gd
const Projectile := preload(
	"res://addons/combat/projectile.gd")
const MeleeArc := preload(
	"res://addons/combat/melee_arc.gd")

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)

func _init() -> void:
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("archer")
	finish_transition(main)
	for i in 12:
		await physics_frame
	var player: Node3D = main._player
	var facing := -player.global_transform.basis.z
	facing.y = 0.0
	facing = facing.normalized()
	var side := Vector3(-facing.z, 0, facing.x)
	var bow: Resource = load("res://data/weapons/bow.tres")
	var sword: Resource = load(
		"res://data/weapons/greatsword.tres")
	var shot: Node3D = Projectile.new()
	shot.setup(bow, facing, player, "player")
	main.add_child(shot)
	shot.global_position = player.global_position \
		+ Vector3(0, 1.6, 0) + facing * 1.6 + side * 3.6
	var arc: Node3D = MeleeArc.new()
	arc.setup(sword, facing, 1.0, 2.0, 0.85)
	main.add_child(arc)
	arc.global_position = player.global_position \
		+ Vector3(0, 0.4, 0) + facing * 0.6 - side * 5.6
	await physics_frame
	main._show_pause_panel()
	# tree.paused flips on main's next process tick;
	# capture after the flip so the measure is pause only.
	await process_frame
	await process_frame
	var frozen_at: Vector3 = shot.global_position
	await create_timer(1.5).timeout
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		"res://docs/shots/round15_gaps.png")
	print("ROUND15 SHOT panel=", main._panel_id,
		" shot_moved_in_pause=",
		shot.global_position.distance_to(frozen_at),
		" arc_left=", arc._left)
	quit(0)
