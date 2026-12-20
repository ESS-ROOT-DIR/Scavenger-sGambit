extends SceneTree
## Overnight round fourteen (2026-12-19): dead
## _show_farm panel removed (78 lines, free-herb
## button, duplicate furnace/grill/loadout paths, no
## caller), duplicate crop art removed from
## farm_visuals (198 lines, stale 1h grow clock vs
## the 24h law; plot_stage_visuals sole owner),
## farm_rules parked in dormant quarantine,
## FrostCrystals pause-thaw + per-cast node leak,
## beam pips / dust timer pause residue, export
## leaks (boot mp4 source, plugin stubs, readmes).
## Positive controls paired with every removal.
const PlotStages := preload(
	"res://game/plot_stage_visuals.gd")
const FarmVisuals := preload(
	"res://game/farm_visuals.gd")
const FarmRules := preload("res://game/farm_rules.gd")
const FrostCrystals := preload(
	"res://addons/anim/frost_crystals.gd")
const BeamStackPips := preload(
	"res://addons/beam_stack_pips/beam_stack_pips.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("dead farm panel gone, live farm entry stays",
		main_text.find("_show" + "_farm") < 0
		and main_text.find("Go to Farm (walk around)") >= 0
		and main_text.find("func _enter_farm") >= 0)
	var visuals_text := FileAccess.get_file_as_string(
		"res://game/farm_visuals.gd")
	check("duplicate crop builder gone from farm visuals",
		visuals_text.find("build" + "_crop") < 0
		and visuals_text.find("HERB" + "_GROW") < 0
		and visuals_text.find("func build_structures") >= 0)
	# Live crop owner still builds every stage/kind.
	var host := Node3D.new()
	root.add_child(host)
	var empty_refs := PlotStages.build(host, "empty")
	var full_refs := PlotStages.build(host, "full",
		Vector3.ZERO, "gold_wheat")
	check("control: live full crop richer than empty",
		full_refs["crop"] != null
		and FarmVisuals.count_meshes(full_refs["root"])
			> FarmVisuals.count_meshes(empty_refs["root"]) + 5)
	check("crop clock 24h, sprinkler 12h, stale span fixed",
		PlotStages.HALF_GROW_SECONDS == 86400
		and PlotStages.normalized_grow_span(
			{"sprinkler_clock": true}) == 43200
		and PlotStages.normalized_grow_span(
			{"grow_span": 96 * 3600}) == 86400)
	var built := FarmVisuals.build_structures(host,
		{"furnace_built": false})
	check("control: farm structures still placed",
		built["placed_kinds"] == ["hut", "forge", "dock"],
		built["placed_kinds"])
	host.queue_free()

	# farm_rules parked, not trashed: registry + every
	# export preset exclude it, tick math still proven.
	var registry := FileAccess.get_file_as_string(
		"res://docs/DORMANT_QUARANTINE.md")
	var presets := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	check("farm rules parked in registry and all presets",
		registry.find("game/farm_rules.gd") >= 0
		and presets.count("game/farm_rules.gd*") == 3)
	check("control: parked farm rules tick still works",
		FarmRules.tick(100000 + 7200, 100000, 0,
			FarmRules.BASE_CAP_SEC) == [2, 0])
	check("export leaks excluded in all presets",
		presets.count("assets/boot/*.mp4") == 3
		and presets.count("addons/*/plugin.gd*") == 3
		and presets.count("addons/*/README.md") == 3)

	# Frost: pausable under ALWAYS main, feet shatter on
	# tick, node frees itself instead of leaking per cast.
	var frost = FrostCrystals.new()
	root.add_child(frost)
	await process_frame
	check("frost crystals pausable, not pause-thawing",
		frost.process_mode == Node.PROCESS_MODE_PAUSABLE)
	var foe := Node3D.new()
	root.add_child(foe)
	frost.erupt(Vector3.ZERO)
	frost.attach_feet(foe, 1.0)
	check("control: frost feet attached, erupt built",
		frost.feet_count() == 1 and frost.get_child_count() > 0,
		[frost.feet_count(), frost.get_child_count()])
	frost.tick(1.1)
	check("frost feet shatter after duration",
		frost.feet_count() == 0)
	for child in frost.get_children():
		child.free()
	frost.tick(0.016)
	check("frost node frees itself, no per-cast leak",
		frost.is_queued_for_deletion())
	foe.queue_free()

	# Beam pips pausable; lit behavior unchanged.
	var pips: Node3D = BeamStackPips.new()
	root.add_child(pips)
	await process_frame
	pips.show_stacks(Vector3(0, 2.2, 0), 3)
	check("beam pips pausable and still lit",
		pips.process_mode == Node.PROCESS_MODE_PAUSABLE
		and pips.lit_count() == 3,
		[pips.process_mode, pips.lit_count()])
	pips.queue_free()

	# Dust timer pause residue.
	var signatures := FileAccess.get_file_as_string(
		"res://addons/anim/class_signatures.gd")
	check("slam dust timer pausable",
		signatures.find("create_timer(0.9, false)") >= 0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
