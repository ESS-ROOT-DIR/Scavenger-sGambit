extends SceneTree
## Round one hundred forty-six (Micheal
## 2026-12-23 08:01 EST): change farming order.
## Bare dirt -> Tend first (fertilizer check)
## -> plant -> water; active rain at planting
## auto-waters; timer starts when watered;
## then tend with hoe as normal. Ready-to-plant
## plot gets its own look after the first tend.
const PlotStages := preload("res://game/plot_stage_visuals.gd")
const SaveClean := preload("res://addons/save_clean/save_clean.gd")

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func parts_of(root: Node) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.has_meta("part"):
			out.append(str(n.get_meta("part")))
		for c in n.get_children():
			stack.append(c)
	return out

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	# Pure ladder first.
	check("ladder tend plant water tend harvest",
		PlotStages.advance("empty", "tend") == "prepared"
		and PlotStages.advance("prepared", "plant") == "seeded"
		and PlotStages.advance("seeded", "water") == "watered"
		and PlotStages.advance("watered", "tend") == "half"
		and PlotStages.advance("half", "tend") == "half"
		and PlotStages.advance("full", "harvest") == "empty"
		and PlotStages.advance("empty", "plant") == "empty",
		PlotStages.ADVANCE)
	check("prepared stage and tilled legacy map",
		PlotStages.stage_for({"state": "prepared"}) == "prepared"
		and PlotStages.stage_for({"state": "tilled"}) == "prepared"
		and "prepared" in PlotStages.STAGES)
	# Ready-to-plant look: furrows, no seeds; bare
	# has neither; seeded carries seed dots.
	var host := Node3D.new()
	root.add_child(host)
	var bare := parts_of(PlotStages.build(host, "empty")["root"])
	var ready := parts_of(PlotStages.build(host, "prepared")["root"])
	var seeded := parts_of(PlotStages.build(host, "seeded")["root"])
	var watered := parts_of(PlotStages.build(host, "watered")["root"])
	check("ready look furrows no seeds bare plain",
		"Furrow" in ready and not ("Seed" in ready)
		and not ("Furrow" in bare) and not ("SoilRow" in bare)
		and "Seed" in seeded and "Droplet" in watered,
		[bare, ready, seeded, watered])

	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.has_sprinkler = false
	farm.meta.has_epic_hoe = false
	farm.meta.hoe_tier = 0
	farm.meta.fertilizer = 1
	farm.meta.seeds = 5
	farm.meta.seed_stock = {"herb": 5}
	farm.hand_seed = "herb"
	farm.meta.water_can = 3
	# Dry sky for the manual sequence.
	var guard := 0
	while farm._raining_now() and guard < 400:
		farm.meta.season_start_unix -= 3600
		guard += 1
	farm.meta.farm_plots[0] = {"state": "empty", "planted_at": 0}
	farm._refresh_crops()
	farm.player.position = farm.plot_pos[0] + Vector3(0, 0.5, 0.3)
	check("bare plot label tend", farm._action_label() == "TEND",
		farm._action_label())
	farm._on_button("Action")
	check("bare action tends not plants",
		farm.tend_plot == 0
		and int(farm.meta.seed_stock["herb"]) == 5
		and farm.meta.farm_plots[0].state == "empty",
		[farm.tend_plot, farm.meta.farm_plots[0]])
	farm._update_tend(farm.tend_seconds() + 1.0)
	var plot: Dictionary = farm.meta.farm_plots[0]
	check("prepare tend fertilizer rides first tend",
		plot.state == "prepared"
		and bool(plot.get("fertilized", false))
		and farm.meta.fertilizer == 0
		and farm.fert_nodes[0] != null,
		[farm.meta.fertilizer, plot])
	check("prepared label plant",
		farm._action_label() == "PLANT", farm._action_label())
	farm._on_button("Action")
	plot = farm.meta.farm_plots[0]
	var now := int(Time.get_unix_time_from_system())
	check("plant dry seeded fertilizer carries no timer",
		plot.state == "seeded"
		and bool(plot.get("fertilized", false))
		and int(farm.meta.seed_stock["herb"]) == 4
		and int(plot.get("half_at", 0)) == 0
		and PlotStages.clock_progress(plot, now + 86400) == 0.0
		and farm.timer_bars[0].is_empty(),
		plot)
	check("seeded label water",
		farm._action_label() == "WATER", farm._action_label())
	farm._on_button("Action")
	farm._update_water(farm.meta.water_seconds() + 1.0)
	plot = farm.meta.farm_plots[0]
	check("manual water starts timer",
		plot.state == "watered" and bool(plot.get("watered", false))
		and int(plot.get("half_at", 0)) > 0
		and int(plot.get("grow_span", 0))
			== PlotStages.HALF_GROW_SECONDS
		and not farm.timer_bars[0].is_empty()
		and absf(PlotStages.clock_progress(plot,
			int(plot["half_at"])) - 0.2) < 0.001,
		plot)
	farm._on_button("Action")
	farm._update_tend(farm.tend_seconds() + 1.0)
	plot = farm.meta.farm_plots[0]
	check("growing tend cuts clock as normal",
		plot.state == "half"
		and int(plot.get("tend_cuts", 0)) == 1
		and absf(PlotStages.clock_progress(plot,
			int(plot["half_at"])) - 0.4) < 0.001,
		plot)
	# No fertilizer: prepare still works, nothing invented.
	farm.meta.farm_plots[0] = {"state": "empty", "planted_at": 0}
	farm._refresh_crops()
	farm._on_button("Action")
	farm._update_tend(farm.tend_seconds() + 1.0)
	plot = farm.meta.farm_plots[0]
	check("prepare without fertilizer plain",
		plot.state == "prepared"
		and not bool(plot.get("fertilized", false))
		and farm.meta.fertilizer == 0, plot)
	# Active rain at planting: instant water, timer
	# starts, can untouched.
	guard = 0
	while not farm._raining_now() and guard < 400:
		farm.meta.season_start_unix -= 3600
		guard += 1
	var can_before: int = farm.meta.water_can
	farm._on_button("Action")
	plot = farm.meta.farm_plots[0]
	check("rain at plant instant waters timer runs",
		farm._raining_now() and plot.state == "watered"
		and int(plot.get("half_at", 0)) > 0
		and farm.meta.water_can == can_before,
		[farm._raining_now(), plot])
	# Rain beginning after planting waters the dry
	# seeded plot and starts its timer then.
	now = int(Time.get_unix_time_from_system())
	farm.meta.farm_plots[0] = {"state": "seeded",
		"seed_kind": "herb", "watered": false,
		"planted_at": now - 60}
	farm._refresh_crops()
	farm._apply_weather_to_plots(now)
	plot = farm.meta.farm_plots[0]
	check("rain after plant waters starts timer",
		plot.state == "watered"
		and int(plot.get("half_at", 0)) == now, plot)
	# Save/load intermediate states survive cleaning.
	var cleaned: Array = SaveClean.plots([
		{"state": "prepared", "fertilized": true},
		{"state": "seeded", "seed_kind": "herb",
			"planted_at": now},
		{"state": "watered", "seed_kind": "herb",
			"watered": true, "half_at": now,
			"grow_span": PlotStages.HALF_GROW_SECONDS},
	], 16)
	check("save load intermediate states",
		cleaned.size() == 3
		and PlotStages.stage_for(cleaned[0]) == "prepared"
		and bool(cleaned[0].get("fertilized", false))
		and PlotStages.stage_for(cleaned[1]) == "seeded"
		and PlotStages.stage_for(cleaned[2]) == "watered"
		and int(cleaned[2].get("half_at", 0)) == now,
		cleaned)
	# Legacy migration: old watered plot (tend used
	# to start the clock) gets its timer on entry;
	# seeded and bare keep their place in line.
	while farm.meta.farm_plots.size() < 3:
		farm.meta.farm_plots.append(
			{"state": "empty", "planted_at": 0})
	farm.meta.farm_plots[0] = {"state": "watered",
		"seed_kind": "herb", "watered": true}
	farm.meta.farm_plots[1] = {"state": "seeded",
		"seed_kind": "herb", "watered": false,
		"planted_at": now}
	farm.meta.farm_plots[2] = {"state": "empty", "planted_at": 0}
	farm._migrate_plot_states(now)
	check("legacy watered migrates timer seeded bare hold",
		farm.meta.farm_plots[0].state == "watered"
		and int(farm.meta.farm_plots[0].get("half_at", 0)) == now
		and farm.meta.farm_plots[1].state == "seeded"
		and farm.meta.farm_plots[2].state == "empty",
		[farm.meta.farm_plots[0], farm.meta.farm_plots[1],
			farm.meta.farm_plots[2]])
	# Harvest clears fertilizer so the next bare
	# tend checks the bag fresh, no free carry.
	farm.meta.farm_plots[0] = {"state": "full",
		"seed_kind": "herb", "watered": true,
		"fertilized": true, "half_at": now - 90000}
	farm._refresh_crops()
	farm.player.position = farm.plot_pos[0] + Vector3(0, 0.5, 0.3)
	farm._on_button("Action")
	plot = farm.meta.farm_plots[0]
	check("harvest clears fertilizer bare again",
		plot.state == "empty"
		and not bool(plot.get("fertilized", false)), plot)
	# Sprinkler legendary keeps just-plant: auto
	# tender prepares and waters, 12h clock.
	farm.meta.has_sprinkler = true
	farm.meta.fertilizer = 1
	farm._on_button("Action")
	plot = farm.meta.farm_plots[0]
	check("sprinkler just plant twelve hour clock",
		plot.state == "half"
		and int(plot.get("grow_span", 0))
			== PlotStages.HALF_GROW_SECONDS / 2
		and bool(plot.get("fertilized", false))
		and farm.meta.fertilizer == 0, plot)
	farm.meta.has_sprinkler = false
	print("passes: ", passes)
	print("failures: ", failures)
	quit(1 if failures else 0)
