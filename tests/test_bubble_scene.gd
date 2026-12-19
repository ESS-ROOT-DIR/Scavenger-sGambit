extends SceneTree
## Bubble Trappers flagship scene pins: staging, stepping,
## pause, particles, controls merge, game finished signal.
## Screenshot: tests/shot_bubble.gd under Xvfb.
## Run: godot --headless -s tests/test_bubble_scene.gd

var failures := 0
const DT := 1.0 / 60.0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func frame(dir := Vector2i.ZERO, a := false,
		b := false) -> Dictionary:
	return {"dir": dir, "axis": Vector2(dir), "a": a,
		"b": b, "a_pressed": a, "b_pressed": b,
		"start": false, "select": false,
		"start_pressed": false, "select_pressed": false,
		"pause": false, "pause_pressed": false}

func _init() -> void:
	var scene = load(
		"res://game/bubble_trappers_scene.tscn").instantiate()
	root.add_child(scene)
	# Let _ready run inside the tree; a manual _ready() in
	# _init leaves the SFX child off-tree, its _player null,
	# and game_over's tone assignment script-errors.
	await process_frame
	check("scene starts a live sim",
		scene.state()["players"].size() == 2
		and scene.state()["enemies"].size() >= 3)
	scene.demo_stage()
	check("demo stage: trapped chain + fruit + scores",
		scene.state()["bubbles"].size() == 3
		and scene.state()["fruits"].size() == 2
		and int(scene.state()["players"][0]["score"])
			== 2500)
	check("textures loaded incl round masks",
		scene._tex.has("brick")
		and scene._tex.has("scale_round")
		and scene._tex.has("fur_round"))
	var before_x: float = scene.state()["players"][0]["pos"].x
	for i in 30:
		scene.step([frame(Vector2i.RIGHT), frame()], DT)
	check("stepping moves P1 through the sim",
		scene.state()["players"][0]["pos"].x > before_x + 20.0,
		scene.state()["players"][0]["pos"])
	scene.toggle_pause()
	var paused_x: float = scene.state()["players"][0]["pos"].x
	scene.step([frame(Vector2i.RIGHT), frame()], DT)
	check("pause actually freezes the sim",
		scene.paused
		and scene.state()["players"][0]["pos"].x == paused_x)
	scene.toggle_pause()
	check("resume unpauses", not scene.paused)
	var merged: Dictionary = scene._merge(
		frame(Vector2i.RIGHT, true),
		{"dir": Vector2i.UP, "a": false, "b": true,
			"a_pressed": false, "b_pressed": true,
			"start": true, "start_pressed": true,
			"select": false, "select_pressed": false,
			"pause": false, "pause_pressed": false})
	check("keys+touch merge keeps every button",
		merged["dir"] == Vector2i(1, -1)
		and merged["a"] and merged["b"]
		and merged["start_pressed"])
	scene._spawn_burst(Vector2(100, 100), Color.WHITE, 12)
	check("particles spawn for pops",
		scene._particles.size() >= 12)
	var finished := [false]
	scene.game_finished.connect(
		func(_s: Dictionary) -> void: finished[0] = true)
	scene._handle_events([{"kind": "game_over"}])
	check("game over finishes and signals summary",
		scene.finished and finished[0])
	scene.queue_free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
