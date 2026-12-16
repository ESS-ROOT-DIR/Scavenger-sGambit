extends SceneTree
## Starfall live-wiring pins, standalone.
## Run: godot --headless -s tests/test_starfall_wiring.gd

const Unlocks := preload("res://game/archetype_unlocks.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _state(wins: Array, classes: Array = []) -> Dictionary:
	return {"classes_won": classes, "best_act": 5,
		"victories_by_tier": wins}

func _init() -> void:
	var nightmare := _state([1, 1, 1, 1])
	var bought := Unlocks.buy(nightmare, 500, [], "starfall")
	check("Nightmare clear + 500 actually buys Starfall",
		bought["applied"] and bought["shards_after"] == 0, bought)
	check("499 shards actually refuses Starfall",
		not Unlocks.buy(nightmare, 499, [], "starfall")["applied"])
	check("Mage win alone does NOT unlock Starfall",
		not Unlocks.buy(_state([1, 0, 0, 0], ["mage"]), 9999, [],
			"starfall")["applied"])
	check("Hell clear does not unlock Starfall or Monk",
		not Unlocks.buy(_state([1, 1, 1, 0]), 9999, [],
			"starfall")["applied"]
		and not Unlocks.buy(_state([1, 1, 1, 0]), 9999, [],
			"monk")["applied"])
	check("Monk gate unchanged Nightmare + 300",
		Unlocks.buy(nightmare, 300, [], "monk")["applied"]
		and not Unlocks.buy(nightmare, 299, [], "monk")["applied"])
	# Live wiring: main.gd reads archetype_unlocks, no Mage feat
	# player-facing anywhere.
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("main wires archetype_unlocks rows and buy",
		main_text.contains("ArchetypeUnlocks.rows")
		and main_text.contains("ArchetypeUnlocks.buy"))
	check("no Mage feat player-facing in main",
		not main_text.contains("mage_victory")
		and not main_text.contains("win a run as Mage")
		and not main_text.contains("clear Act 3"))
	check("Starfall desc states Nightmare + 500",
		main_text.contains("Beat Nightmare + 500 shards"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
