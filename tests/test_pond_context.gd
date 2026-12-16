extends SceneTree
## Pond context pins: position is the interface (Micheal 2026-12-16).
## Run: godot --headless --fixed-fps 60 -s tests/test_pond_context.gd

const FarmLayout := preload("res://game/farm_layout.gd")
const PondContext := preload("res://game/pond_context.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var layout: Dictionary = FarmLayout.build(12345, 9)
	var pier: Dictionary = layout["pier"]
	var landing: Vector2 = pier["landing"]
	var dir: Vector2 = pier["dir"]
	var dock_end := landing + dir * float(pier["length"]) * 0.8
	var pond := FarmLayout.POND_AT
	var water_y := FarmLayout.WATER_Y

	var on_dock := Vector3(dock_end.x, FarmLayout.PIER_TOP, dock_end.y)
	var in_water := Vector3(pond.x, water_y - 0.2, pond.y + 2.0)
	var on_shore := Vector3(pond.x + float(layout["water_r"]) + 1.0,
		0.0, pond.y)
	var far_away := Vector3(0, 0, 0)

	check("positive control: dock end reads as dock, over the water",
		PondContext.context_at(on_dock, layout) == "dock",
		PondContext.context_at(on_dock, layout))
	check("positive control: wading in the pond reads as water",
		PondContext.context_at(in_water, layout) == "water",
		PondContext.context_at(in_water, layout))
	check("shore and away read plainly",
		PondContext.context_at(on_shore, layout) == "shore"
		and PondContext.context_at(far_away, layout) == "away")
	check("standing dry above the pond disc is not in the water",
		PondContext.context_at(Vector3(pond.x, 2.0, pond.y),
			layout) != "water")

	check("positive control: in water, either button fills the can",
		PondContext.action_for("water", "Use").action == "fill_can"
		and PondContext.action_for("water",
			"Interact").action == "fill_can")
	check("positive control: on the dock, Use fishes",
		PondContext.action_for("dock", "Use").action == "fish_press")
	check("in water never fishes, dock never fills",
		PondContext.action_for("water", "Use").action != "fish_press"
		and PondContext.action_for("dock", "Use").action != "fill_can"
		and PondContext.action_for("dock",
			"Interact").action == "none")
	check("shore does neither and says why",
		PondContext.action_for("shore", "Use").action == "none"
		and PondContext.action_for("shore", "Use").has("hint")
		and PondContext.action_for("away", "Use").action == "none")
	check("mid-cast buttons stay fishing wherever you drift",
		PondContext.action_for("water", "Use", true).action
			== "fish_press"
		and PondContext.action_for("away", "Interact",
			true).action == "fish_cancel")
	check("prompts name the one thing each place does",
		PondContext.prompt_for("water") == "Use: fill watering can"
		and PondContext.prompt_for("water", true) == "Can full"
		and PondContext.prompt_for("dock") == "Use: fish"
		and PondContext.prompt_for("away") == "")

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
