extends SceneTree
## Farm Action button: interact priority, jump when nothing near.
## Run: godot --headless --fixed-fps 60 -s tests/test_action_jump.gd
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 30:
		await process_frame
	check("shadow blob exists under player",
		farm.shadow_blob != null and farm.shadow_blob.visible)
	# Nothing near: far corner away from plots/pond/mailbox/PC.
	farm.player.position = Vector3(40.0, 2.0, 40.0)
	farm.player.velocity = Vector3.ZERO
	for i in 90:
		await physics_frame
	farm.player.velocity.y = 0.0
	farm._on_button("Action")
	check("positive control: Action jumps when nothing near",
		farm.player.velocity.y > 1.0, farm.player.velocity.y)
	# Near a plot: Action plants/interacts, does not jump.
	farm.player.position = farm.plot_pos[0] + Vector3(0, 0.5, 1.0)
	farm.player.velocity = Vector3.ZERO
	for i in 30:
		await physics_frame
	farm.player.velocity.y = 0.0
	var plot: Dictionary = farm.meta.farm_plots[0]
	plot.state = "full"
	plot["seed_kind"] = "herb"
	farm.meta.farm_plots[0] = plot
	farm._on_button("Action")
	check("interact priority: plot harvests, no jump",
		farm.player.velocity.y <= 0.1
		and str(farm.meta.farm_plots[0].state) == "empty",
		[farm.player.velocity.y, farm.meta.farm_plots[0].state])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
