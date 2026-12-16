extends SceneTree
## Run: godot --headless --fixed-fps 60 -s tests/test_2d_port.gd

var failures := 0
var gym: Node2D

func _initialize() -> void:
	_run()

func check(label: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + label + "  " + str(detail))
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func place(at: Vector2) -> void:
	gym.hero.position = at
	gym.hero.velocity = Vector2.ZERO
	await frames(40)

func _run() -> void:
	gym = load("res://game/arcade_gym_2d.tscn").instantiate()
	root.add_child(gym)
	await frames(60)
	# The input driver overwrites move_input every frame from the keyboard,
	# so the motor tests drive the motor directly and the input stays off.
	gym.input.set_physics_process(false)
	var hero = gym.hero
	check("lands on the floor", hero.is_on_floor())
	# Run speed: full stick right reaches the tuned speed.
	hero.move_input = Vector2(1, 0)
	await frames(30)
	check("run speed", absf(hero.velocity.x - 360.0) < 20.0, hero.velocity.x)
	hero.move_input = Vector2.ZERO
	# Jump height: a full jump peaks near 140 px above the floor.
	await place(Vector2(100, 400))
	var y: float = hero.position.y
	var best := 0.0
	hero.press_jump()
	for i in 60:
		await physics_frame
		best = maxf(best, y - hero.position.y)
	hero.release_jump()
	check("jump height", absf(best - 140.0) < 15.0, best)
	# Variable jump: a tap hops lower than a full hold.
	await place(Vector2(100, 400))
	y = hero.position.y
	hero.press_jump()
	await frames(6)
	hero.release_jump()
	var tap := 0.0
	for i in 60:
		await physics_frame
		tap = maxf(tap, y - hero.position.y)
	check("tap hop is lower", tap < best * 0.7 and tap > 20.0, tap)
	# Coyote: walk off the platform edge, jump just after leaving the floor.
	await place(Vector2(400, 380))
	hero.move_input = Vector2(1, 0)
	for i in 120:
		await physics_frame
		if not hero.is_on_floor():
			break
	var edge_y: float = hero.position.y
	hero.press_jump()
	await frames(10)
	check("coyote jump", hero.position.y < edge_y - 20.0, hero.position.y - edge_y)
	hero.move_input = Vector2.ZERO
	hero.release_jump()
	# Jump buffer: press jump just before landing, it jumps on landing.
	# place() waits for the landing, so drop the hero by hand instead.
	gym.hero.position = Vector2(100, 200)
	gym.hero.velocity = Vector2.ZERO
	await frames(25)
	hero.press_jump()
	var floor_y := 532.0
	var peak := floor_y
	for i in 40:
		await physics_frame
		peak = minf(peak, hero.position.y)
	check("jump buffer", peak < floor_y - 50.0, peak)
	hero.release_jump()
	# Camera: it follows the hero and looks ahead in the direction of travel.
	var cam_x: float = gym.camera.global_position.x
	hero.move_input = Vector2(1, 0)
	await frames(60)
	hero.move_input = Vector2.ZERO
	check("camera follows", gym.camera.global_position.x > cam_x, gym.camera.global_position.x - cam_x)
	check("camera looks ahead", gym.camera.global_position.x > hero.global_position.x, gym.camera.global_position.x - hero.global_position.x)
	# Room: five solids, a real bounds rect, and a parallax background.
	check("room has five solids", gym.room.solid_count() == 5, gym.room.solid_count())
	var bounds: Rect2 = gym.room.bounds()
	check("room bounds cover the floor", bounds.has_point(Vector2(100, 560)) and bounds.has_point(Vector2(1200, 560)), bounds)
	check("room has a parallax background", gym.room.find_child("ParallaxBackground", true, false) != null)
	# Touch input: the jump button jumps, and the move stick moves.
	await place(Vector2(100, 400))
	var jump_at: Vector2 = gym.input.buttons()["jump"][0]
	gym.input._press(0, jump_at)
	await frames(10)
	check("touch jump button jumps", hero.velocity.y < 0.0, hero.velocity.y)
	gym.input._lift(0)
	hero.move_input = Vector2.ZERO
	# A held jump from the button still rises after release of the touch.
	print("failures: %d" % failures)
	quit(failures)
