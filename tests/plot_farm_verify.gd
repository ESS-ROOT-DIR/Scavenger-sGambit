extends SceneTree
## Farm plot wiring verify: drive the real farm buttons through
## empty -> seeded -> watered -> half -> full -> harvest empty,
## then screenshot the five stages in the farm field.
## xvfb-run godot --resolution 1600x900 -s tests/plot_farm_verify.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 45:
		await process_frame
	# Legacy stuck crop normalizes and can move again.
	farm.meta.farm_plots[1] = {"state": "growing", "planted_at": 1}
	farm._refresh_crops()
	check("legacy growing reads seeded",
		farm.crop_stage[1] == "seeded", farm.crop_stage[1])
	# Drive plot 0 through the whole ladder with real buttons.
	farm.meta.farm_plots[0] = {"state": "empty", "planted_at": 0}
	farm.meta.seeds = 5
	farm.meta.water_can = 9
	farm._refresh_crops()
	farm.player.position = farm.plot_pos[0] + Vector3(0, 0.5, 0.3)
	check("starts empty, looks empty", farm.crop_stage[0] == "empty")
	farm.selected = 0
	farm._on_button("Use")
	print("DEBUG player ", farm.player.position, " plot ", farm.plot_pos[0], " nearest ", farm._nearest_plot(), " status ", farm.status.text)
	check("plant -> seeded instant",
		farm.meta.farm_plots[0].state == "seeded"
		and farm.crop_stage[0] == "seeded", farm.meta.farm_plots[0])
	farm.selected = 1
	farm._on_button("Use")
	check("water -> watered instant",
		farm.meta.farm_plots[0].state == "watered"
		and farm.crop_stage[0] == "watered", farm.meta.farm_plots[0])
	farm._on_button("Interact")
	check("tend -> half instant",
		farm.meta.farm_plots[0].state == "half"
		and farm.crop_stage[0] == "half", farm.meta.farm_plots[0])
	farm._on_button("Interact")
	check("tend -> full instant, harvestable",
		farm.meta.farm_plots[0].state == "full"
		and farm.crop_stage[0] == "full", farm.meta.farm_plots[0])
	var herbs_before: int = farm.meta.farm_herbs
	farm._on_button("Interact")
	check("harvest clears to empty",
		farm.meta.farm_plots[0].state == "empty"
		and farm.crop_stage[0] == "empty"
		and farm.meta.farm_herbs == herbs_before + 2,
		farm.meta.farm_plots[0])
	# Screenshot: five stages side by side in the real field.
	var stages := ["empty", "seeded", "watered", "half", "full"]
	for i in stages.size():
		farm.meta.farm_plots[i] = {"state": stages[i], "planted_at": 0}
	farm._refresh_crops()
	for i in 30:
		await process_frame
	var center: Vector3 = farm.plot_pos[4]
	farm.player.position = center + Vector3(0, 0.5, 6.0)
	farm.cam_yaw = 0.0
	farm.cam_dist = 9.0
	for i in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://tests/shots/plot_farm_stages.png")
	print("PLOT FARM SHOT saved ", img.get_size())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
