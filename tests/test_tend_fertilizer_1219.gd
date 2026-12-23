extends SceneTree
## Micheal 2026-12-19: while in the farm, during the
## first or any tend, fertilizer in the bag is added
## then, never a separate interact step. Live farm:
## Action starts the tend, completion spends one bag,
## interruption spends nothing, once per plot.
const PlotStages := preload("res://game/plot_stage_visuals.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.has_sprinkler = false
	farm.meta.has_epic_hoe = false
	farm.meta.hoe_tier = 0
	farm.meta.fertilizer = 2
	farm.meta.farm_plots[0] = {"state": "watered",
		"seed_kind": "herb", "watered": true,
		"fertilized": false}
	farm._refresh_crops()
	farm.player.position = farm.plot_pos[0] + Vector3(0, 0.5, 0.3)
	farm._on_button("Action")
	check("action starts tend not separate fertilizer",
		farm.tend_plot == 0 and farm.meta.fertilizer == 2
		and not bool(farm.meta.farm_plots[0].get(
			"fertilized", false)),
		[farm.tend_plot, farm.meta.fertilizer,
			farm.meta.farm_plots[0]])
	# Walking away interrupts: no tend, no bag spent.
	farm.player.position += Vector3(4.0, 0, 0)
	farm._update_tend(0.1)
	check("interrupted tend spends no fertilizer",
		farm.tend_plot == -1 and farm.meta.fertilizer == 2
		and farm.meta.farm_plots[0].state == "watered",
		[farm.tend_plot, farm.meta.fertilizer,
			farm.meta.farm_plots[0]])
	# First tend completes: bag goes in with the tend.
	farm.player.position = farm.plot_pos[0] + Vector3(0, 0.5, 0.3)
	farm._on_button("Action")
	farm._update_tend(farm.tend_seconds() + 1.0)
	var plot: Dictionary = farm.meta.farm_plots[0]
	check("first tend adds fertilizer from bag",
		plot.state == "half" and bool(plot.get("fertilized", false))
		and farm.meta.fertilizer == 1,
		[farm.meta.fertilizer, plot])
	check("first tend message names fertilizer",
		"Fertilizer added from bag" in farm._last_say
		and "bags left 1" in farm._last_say, farm._last_say)
	check("fertilizer stones show after tend",
		farm.fert_nodes[0] != null
		and farm.fert_nodes[0].get_child_count() == 9)
	# Round 146 order: the clock started at watering,
	# so the first growing tend cuts too: fertilizer
	# 20% + tend cut 20% = forty percent standing.
	check("fertilized clock forty after first growing tend",
		absf(PlotStages.clock_progress(plot,
			int(plot.get("half_at", 0))) - 0.4) < 0.001,
		PlotStages.clock_progress(plot,
			int(plot.get("half_at", 0))))
	# Already fertilized: later tend spends no second bag.
	farm._on_button("Action")
	farm._update_tend(farm.tend_seconds() + 1.0)
	plot = farm.meta.farm_plots[0]
	check("later tend never double fertilizes",
		farm.meta.fertilizer == 1
		and int(plot.get("tend_cuts", 0)) == 2,
		[farm.meta.fertilizer, plot])
	# Any later tend on an unfertilized half plot adds it.
	var now := int(Time.get_unix_time_from_system())
	farm.meta.farm_plots[0] = {"state": "half",
		"seed_kind": "herb", "watered": true,
		"fertilized": false, "half_at": now,
		"grow_span": PlotStages.HALF_GROW_SECONDS,
		"tend_cuts": 0, "tend_cut_total": 0.0,
		"rain_cuts": 0, "rain_bonus": 0.0}
	farm._refresh_crops()
	farm._on_button("Action")
	farm._update_tend(farm.tend_seconds() + 1.0)
	plot = farm.meta.farm_plots[0]
	check("any later tend adds fertilizer",
		bool(plot.get("fertilized", false))
		and farm.meta.fertilizer == 0
		and int(plot.get("tend_cuts", 0)) == 1,
		[farm.meta.fertilizer, plot])
	check("tend cut and fertilizer stack forty percent",
		absf(PlotStages.clock_progress(plot, now) - 0.4) < 0.001,
		PlotStages.clock_progress(plot, now))
	# No bag in stock: tend still works, nothing invented.
	farm.meta.farm_plots[0] = {"state": "watered",
		"seed_kind": "herb", "watered": true,
		"fertilized": false}
	farm._refresh_crops()
	farm._on_button("Action")
	farm._update_tend(farm.tend_seconds() + 1.0)
	plot = farm.meta.farm_plots[0]
	check("no bag tend still halves unfertilized",
		plot.state == "half"
		and not bool(plot.get("fertilized", false))
		and farm.meta.fertilizer == 0,
		[farm.meta.fertilizer, plot])
	# Sprinkler auto tender is a tend: bag rides it too.
	farm.meta.has_sprinkler = true
	farm.meta.fertilizer = 1
	farm.meta.seeds = 5
	farm.meta.seed_stock = {"herb": 5}
	farm.hand_seed = "herb"
	farm.meta.farm_plots[0] = {"state": "empty", "planted_at": 0}
	farm._refresh_crops()
	farm._on_button("Action")
	plot = farm.meta.farm_plots[0]
	check("sprinkler auto tend adds fertilizer",
		plot.state == "half"
		and bool(plot.get("fertilized", false))
		and farm.meta.fertilizer == 0,
		[farm.meta.fertilizer, plot])
	farm.meta.has_sprinkler = false
	print("failures: ", failures)
	quit(1 if failures else 0)
