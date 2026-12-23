extends SceneTree
## Plot stage visuals pins. Standalone until schema wires it in.
## Run: godot --headless --fixed-fps 60 -s tests/test_plot_stage_visuals.gd

const Plots := preload("res://game/plot_stage_visuals.gd")
const FarmVisuals := preload("res://game/farm_visuals.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _named(root: Node, part_name: String) -> int:
	var n := 1 if str(root.get_meta("part", "")) == part_name else 0
	for child in root.get_children():
		n += _named(child, part_name)
	return n

func _init() -> void:
	var host := Node3D.new()
	root.add_child(host)
	# The action ladder (2026-12-23 order): tend bare
	# prepares, plant seeds, water starts the clock,
	# growing tend cuts, harvest clears bare.
	var stage := "empty"
	stage = Plots.advance(stage, "tend")
	var prepared_ok := stage == "prepared"
	stage = Plots.advance(stage, "plant")
	check("tend prepares then plant seeds",
		prepared_ok and stage == "seeded", stage)
	stage = Plots.advance(stage, "water")
	check("water advances seeded", stage == "watered", stage)
	stage = Plots.advance(stage, "tend")
	check("tend advances to half", stage == "half", stage)
	stage = Plots.advance(stage, "tend")
	check("tend at half holds half, cuts clock", stage == "half", stage)
	# Clock starts at half: elapsed time plus 20% per tend cut,
	# five cuts finish it on the spot.
	var half_plot := {"state": "half", "half_at": 1000, "tend_cuts": 0}
	check("clock starts at zero at half",
		Plots.clock_progress(half_plot, 1000) == 0.0)
	check("clock runs on real time",
		absf(Plots.clock_progress(half_plot, 1000 + 43200) - 0.5) < 0.001)
	half_plot["tend_cuts"] = 2
	check("each tend cuts 20 percent",
		absf(Plots.clock_progress(half_plot, 1000) - 0.4) < 0.001)
	half_plot["tend_cuts"] = 5
	check("five tends finish the clock",
		Plots.clock_progress(half_plot, 1000) == 1.0)
	stage = "full"
	stage = Plots.advance(stage, "harvest")
	check("harvest clears to empty", stage == "empty", stage)
	check("wrong actions hold plainly",
		Plots.advance("empty", "harvest") == "empty"
		and Plots.advance("empty", "plant") == "empty"
		and Plots.advance("seeded", "harvest") == "seeded"
		and Plots.advance("full", "tend") == "full"
		and Plots.advance("bogus", "tend") == "prepared")
	# Legacy meta mapping, timers off then on.
	check("legacy states map timers off",
		Plots.stage_for({"state": "empty"}) == "empty"
		and Plots.stage_for({"state": "tilled"}) == "prepared"
		and Plots.stage_for({"state": "growing"}) == "seeded"
		and Plots.stage_for({"state": "growing", "watered": true}) == "watered"
		and Plots.stage_for({"state": "ready"}) == "full")
	check("timers on later splits by progress",
		Plots.stage_for({"state": "growing", "planted_at": 0}, 1800, true, 3600) == "half"
		and Plots.stage_for({"state": "growing", "planted_at": 0}, 3600, true, 3600) == "full")
	# Visuals: each stage distinct, empty looks empty.
	var counts := {}
	var refs_by_stage := {}
	for s in Plots.STAGES:
		var refs := Plots.build(host, s)
		refs_by_stage[s] = refs
		counts[s] = FarmVisuals.count_meshes(refs["root"])
	check("empty looks empty: bed and soil only",
		_named(refs_by_stage["empty"]["root"], "Seed") == 0
		and _named(refs_by_stage["empty"]["root"], "Canopy") == 0
		and _named(refs_by_stage["empty"]["root"], "SoilRow") == 0
		and counts["empty"] == 5, counts)
	check("seeded shows seeds in rows",
		_named(refs_by_stage["seeded"]["root"], "Seed") == 12
		and _named(refs_by_stage["seeded"]["root"], "Droplet") == 0)
	check("watered shows droplets and first sprouts",
		_named(refs_by_stage["watered"]["root"], "Droplet") == 12
		and _named(refs_by_stage["watered"]["root"], "HerbLeaf") == 12)
	check("half grown plant, no buds yet",
		_named(refs_by_stage["half"]["root"], "HerbHeart") == 5
		and _named(refs_by_stage["half"]["root"], "HerbFlower") == 0
		and _named(refs_by_stage["half"]["root"], "Canopy") == 0
		and _named(refs_by_stage["half"]["root"], "ReadyRing") == 0)
	check("full grown buds and ready ring",
		_named(refs_by_stage["full"]["root"], "HerbFlower") == 15
		and _named(refs_by_stage["full"]["root"], "ReadyRing") == 1)
	check("stages grow in mesh count",
		counts["empty"] < counts["seeded"]
		and counts["seeded"] < counts["watered"]
		and counts["half"] < counts["full"], counts)
	check("per plot mesh budget", counts["full"] < 60, counts)
	# Harvest clears visually: rebuilt empty matches fresh empty.
	var cleared := Plots.build(host, Plots.advance("full", "harvest"))
	check("harvested plot visually empty again",
		FarmVisuals.count_meshes(cleared["root"]) == counts["empty"]
		and _named(cleared["root"], "Canopy") == 0)
	# Full bobs, others hold still.
	var full_refs: Dictionary = refs_by_stage["full"]
	Plots.animate(full_refs, 0.5)
	check("full grown bobs",
		absf((full_refs["crop"] as Node3D).position.y - 0.34) > 0.005)
	Plots.animate(refs_by_stage["empty"], 0.5)
	check("animate empty safe", true)
	var unknown := Plots.build(host, "bogus")
	check("unknown stage falls back empty plainly",
		unknown["stage"] == "empty"
		and FarmVisuals.count_meshes(unknown["root"]) == counts["empty"])
	host.queue_free()
	# Crop time only: no bar, H:MM label counts down.
	var holder := Node3D.new()
	root.add_child(holder)
	var bar := Plots.build_timer_bar(holder, Vector3.ZERO)
	Plots.set_timer_bar(bar, 0.0)
	check("no crop bar meshes, label only",
		bar["root"].get_child_count() == 1
		and bar["label"].font_size == 40)
	check("bar label 24:00 at start", bar["label"].text == "24:00 left",
		bar["label"].text)
	Plots.set_timer_bar(bar, 0.5)
	check("time label smaller text",
		bar["label"].pixel_size < 0.0055,
		bar["label"].pixel_size)
	check("bar label 12:00 at half", bar["label"].text == "12:00 left",
		bar["label"].text)
	Plots.set_timer_bar(bar, 0.8)
	check("bar label counts minutes", bar["label"].text == "4:48 left",
		bar["label"].text)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
