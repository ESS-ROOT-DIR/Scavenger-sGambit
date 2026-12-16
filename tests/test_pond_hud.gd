extends SceneTree
## Pond HUD prompt pins, positive controls included.
## Run: godot --headless --fixed-fps 60 -s tests/test_pond_hud.gd

const PondContext := preload("res://game/pond_context.gd")
const Gear := preload("res://game/fishing_gear.gd")
const Bait := preload("res://game/fishing_bait.gd")
const PondHud := preload("res://game/pond_hud.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var water: Dictionary = PondHud.hud_state("water", 1, 3, 5,
		"twig", "worm")
	check("positive control: water prompt actually fills",
		water.prompt.begins_with("Use: fill watering can")
		and water.use_action == "fill_can"
		and water.interact_action == "fill_can"
		and water.use_label == "Fill can", water)
	var dock: Dictionary = PondHud.hud_state("dock", 3, 3, 5,
		"twig", "worm")
	check("positive control: dock prompt actually fishes",
		dock.prompt.begins_with("Use: fish")
		and dock.use_action == "fish_press"
		and dock.use_label == "Cast"
		and not dock.blocked, dock)
	var empty: Dictionary = PondHud.hud_state("dock", 3, 3, 0,
		"twig", "koi_lure")
	check("positive control: zero-bait dock is a blocked prompt",
		empty.blocked and empty.use_action == "none"
		and empty.prompt.begins_with("No Koi Lure"), empty)
	var full: Dictionary = PondHud.hud_state("water", 3, 3, 5,
		"twig", "worm")
	check("full can in water prompts plainly, no action",
		full.blocked and full.use_action == "none"
		and full.prompt.begins_with("Watering can full"), full)
	check("shore prompt comes from pond_context, away is silent",
		PondHud.hud_state("shore", 0, 3, 5, "twig",
			"worm").prompt == PondContext.prompt_for("shore")
		and PondHud.hud_state("away", 0, 3, 5, "twig",
			"worm").prompt == "")
	var sweep: Dictionary = PondHud.hud_state("dock", 3, 3, 4,
		"reed", "bread", "sweeping")
	var waiting: Dictionary = PondHud.hud_state("dock", 3, 3, 4,
		"reed", "bread", "waiting")
	var bite: Dictionary = PondHud.hud_state("water", 3, 3, 4,
		"reed", "bread", "bite")
	check("positive control: mid-cast prompts are timing taps",
		sweep.prompt == "Tap Use at the centre"
		and sweep.use_label == "Lock cast"
		and waiting.prompt == "Waiting for a bite..."
		and bite.prompt == "Bite! Tap Use!"
		and bite.use_label == "Hook!"
		and bite.use_action == "fish_press"
		and bite.interact_action == "fish_cancel", [sweep, bite])
	# Negative bait impossible in every row.
	var clean := true
	for context in ["dock", "water", "shore", "away"]:
		for state in ["idle", "sweeping", "waiting", "bite"]:
			var row: Dictionary = PondHud.hud_state(context, -2, 3,
				-7, "twig", "worm", state)
			if row.bait_display < 0 or row.can_display < 0:
				clean = false
			if context == "water" and state == "idle" \
					and row.use_action == "fish_press":
				clean = false
	check("negative bait impossible in every context and state", clean)
	check("gear line is single-sourced from gear and bait tables",
		dock.gear_line == "%s · %s x5" % [
			str(Gear.RODS["twig"]["title"]),
			str(Bait.BAITS["worm"]["title"])], dock.gear_line)
	check("unknown gear falls back plainly in the gear line",
		PondHud.hud_state("dock", 0, 3, 1, "ghost",
			"ghost").gear_line.begins_with("Twig Rod"))

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
