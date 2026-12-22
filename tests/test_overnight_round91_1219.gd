extends SceneTree
## Round ninety-one (Micheal 2026-12-21 21:06 EST):
## "he's still jumping backwards" and the dash
## "was a rocket boost, not boots".
##
## Rounds seventy-five and eighty-nine captured
## character facing at the press, but their pins
## set facing by hand. Actual phone input turns
## facing_yaw toward the stick wish every frame,
## backpedal included, so by press time facing
## itself has rotated backward and the jump and
## rocket boost faithfully travel the turned
## facing. This pin drives the real stick through
## main._process before pressing anything.

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _run() -> void:
	await process_frame
	var main: Node3D = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.build_act(0)
	await process_frame
	main._start_run("bomber")
	main._transition_stage = -1
	main._transition_left = 0.0
	main._transition_queue.clear()
	main._started = true
	main._revealed = true
	main._run_over = false
	main._panel.visible = false
	main._panel_id = ""
	paused = false
	for r in main._rivals:
		if r.brain: r.brain.enabled = false
	for i in 10:
		await physics_frame

	# Kiting: camera and character face -z, stick
	# pulled straight down-screen for half a second
	# of real frames. Movement is backward; facing
	# must stay on the enemy.
	main._level = 1
	main._cam_yaw = 0.0
	main._player.facing_yaw = 0.0
	main._player.velocity = Vector3.ZERO
	main._touch.stick = Vector2(0, 1)
	for i in 30:
		main._process(1.0 / 60.0)
	check("backpedal stick moves backward",
		main._player.move_input.y < -0.9,
		main._player.move_input)
	# Round ninety-two: kiting facing law reverted
	# (standing straight, not kiting); facing turns
	# to the wish again. Round ninety-five: the
	# jump press itself adds no horizontal velocity;
	# the stick steers the arc from the next frame.
	check("backpedal turns character to wish",
		absf(angle_difference(
			main._player.facing_yaw, PI)) < 0.05,
		main._player.facing_yaw)
	main._on_jump()
	check("regular jump press adds no horizontal",
		absf(main._player.velocity.x) < 0.05
			and absf(main._player.velocity.z) < 0.05
			and main._player.velocity.y > 1.0,
		main._player.velocity)

	# Rocket boost, same kiting input at dash level.
	main._level = 3
	main._cam_yaw = 0.0
	main._player.facing_yaw = 0.0
	main._player.velocity = Vector3.ZERO
	main._player._dash_cooldown = 0.0
	main._player.jump_arc_active = false
	main._player.leap_active = false
	main._touch.stick = Vector2(0, 1)
	for i in 30:
		main._process(1.0 / 60.0)
	main._on_dash()
	check("rocket boost dash travels facing",
		main._player._dash_dir.dot(
			main._player.facing) > 0.9,
		[main._player._dash_dir,
			main._player.facing])
	check("rocket boost leap travels facing",
		Vector3(main._player._leap_velocity.x, 0,
			main._player._leap_velocity.z)
			.normalized().dot(
				main._player.facing) > 0.9,
		[main._player._leap_velocity,
			main._player.facing])

	# Strafe turns facing to the wish again
	# (round ninety-two revert). Forward stick
	# still turns the character to run. Leap/dash
	# travel lock (round ninety-eight) cleared:
	# the rocket arc above has landed.
	main._player.leap_active = false
	main._player._dash_left = 0.0
	main._player.dashing = false
	main._cam_yaw = 0.0
	main._player.facing_yaw = 0.0
	main._touch.stick = Vector2(1, 0)
	for i in 30:
		main._process(1.0 / 60.0)
	check("strafe turns character to wish",
		main._player.facing_yaw < -1.0,
		main._player.facing_yaw)
	main._cam_yaw = 0.0
	main._player.facing_yaw = PI / 2.0
	main._touch.stick = Vector2(0, -1)
	for i in 30:
		main._process(1.0 / 60.0)
	check("forward stick turns character to run",
		absf(angle_difference(
			main._player.facing_yaw, 0.0)) < 0.05,
		main._player.facing_yaw)
	main._touch.stick = Vector2.ZERO

	# Dash art is the rocket boost itself, never
	# boots and never a bomb; jump stays big bomb.
	var touch: Control = main._touch
	touch.skill_class = "bomber"
	touch.dash_class_unlocked = true
	touch.jump_class_unlocked = true
	var dash_icon: Texture2D = touch.icon_for("dash")
	var jump_icon: Texture2D = touch.icon_for("jump")
	check("vulcan dash icon is rocket boost art",
		dash_icon.resource_path.ends_with(
			"dash_rocket_boost.png"),
		dash_icon.resource_path)
	check("vulcan dash and jump icons distinct",
		dash_icon.resource_path
			!= jump_icon.resource_path
			and jump_icon.resource_path.ends_with(
				"big_bomb.png"),
		[dash_icon.resource_path,
			jump_icon.resource_path])

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _init() -> void:
	_run()
