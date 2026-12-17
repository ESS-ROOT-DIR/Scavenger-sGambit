extends SceneTree
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	root.size = Vector2i(1280, 720)
	for pair in [["serpent", "res://game/serpent_trail_scene.gd"],
			["river", "res://game/river_crossing_scene.gd"],
			["paddle", "res://game/paddle_duel_scene.gd"]]:
		var scene = load(pair[1]).new()
		root.add_child(scene)
		scene.visible = true
		scene.start(99)
		var before: int = int(scene.state().get("tick", 0))
		for i in 30:
			await physics_frame
		var after: int = int(scene.state().get("tick", 0))
		check(pair[0] + " ticks", after > before,
			[before, after])
		scene.queue_free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
