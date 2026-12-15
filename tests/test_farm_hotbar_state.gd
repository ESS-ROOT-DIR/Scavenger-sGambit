extends SceneTree
## Pins for the pure farm 3-slot hotbar state.
## Run: godot --headless --fixed-fps 60 -s tests/test_farm_hotbar_state.gd

const FarmHotbarState := preload("res://game/farm_hotbar_state.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var bar = FarmHotbarState.new()
	check("default bar is seed water meal",
		bar.slots == ["seed", "water", "meal"] and bar.selected == 0, bar.slots)
	check("counts start zero", bar.count("seed") == 0 and bar.count("meal") == 0)
	bar.set_counts({"seed": 9, "meal": 2, "potion": 1, "junk": 5, "water": -3})
	check("set_counts syncs and clamps",
		bar.count("seed") == 9 and bar.count("meal") == 2
		and bar.count("water") == 0 and bar.count("junk") == 0, bar.counts)
	bar.set_counts({"seed": 4})
	check("partial sync keeps other counts",
		bar.count("seed") == 4 and bar.count("meal") == 2, bar.counts)
	bar.set_counts({"seed": 9})

	# Select: tap selects, consumes nothing, bad index rejected.
	check("select moves", bar.select(2) and bar.selected_item() == "meal")
	check("select rejects bad index", not bar.select(3) and bar.selected == 2)
	check("select_next wraps", bar.select_next() == 0 and bar.select_prev() == 2)
	bar.select(0)

	# Seed use: plants on empty/tilled, consumes one, outcome is data.
	var out: Dictionary = bar.use({"target": "plot", "plot_state": "tilled"})
	check("seed plants tilled plot", out.ok and out.action == "plant"
		and out.consume == {"seed": 1} and out.count_after == 8
		and bar.count("seed") == 8, out)
	out = bar.use({"target": "plot", "plot_state": "growing"})
	check("seed on growing fails clean", not out.ok and out.reason == "plot_not_ready"
		and out.consume.is_empty() and bar.count("seed") == 8 and out.feedback != "", out)
	out = bar.use({"target": "self"})
	check("seed off plot fails clean", not out.ok and out.reason == "wrong_target"
		and bar.count("seed") == 8, out)

	# Water is a tool: works growing, never consumes, no stock needed.
	bar.select(1)
	out = bar.use({"target": "plot", "plot_state": "growing"})
	check("water works growing plot free", out.ok and out.action == "water"
		and out.consume.is_empty(), out)
	out = bar.use({"target": "plot", "plot_state": "tilled"})
	check("water on tilled fails clean", not out.ok and out.reason == "plot_not_ready", out)

	# Meal and potion are self consumables.
	bar.select(2)
	out = bar.use({"target": "self"})
	check("meal eats and consumes", out.ok and out.action == "eat_meal"
		and out.consume == {"meal": 1} and bar.count("meal") == 1, out)
	var assign_out: Dictionary = bar.assign(2, "potion")
	check("assign potion swaps meal out", assign_out.ok
		and bar.slots == ["seed", "water", "potion"], bar.slots)
	out = bar.use()
	check("potion drinks and consumes", out.ok and out.action == "drink_potion"
		and bar.count("potion") == 0, out)
	out = bar.use()
	check("out of stock fails, slot stays assigned", not out.ok
		and out.reason == "out_of_stock" and bar.selected_item() == "potion"
		and out.feedback != "", out)

	# Assign semantics: duplicate moves by swap, unknown rejected,
	# clear empties, empty use gives feedback and consumes nothing.
	bar.assign(0, "potion")
	check("assign duplicate swaps, no dupes", bar.slots == ["potion", "water", "seed"]
		and bar.slots.count("potion") == 1, bar.slots)
	assign_out = bar.assign(1, "spaceship")
	check("assign unknown rejected unchanged", not assign_out.ok
		and bar.slots[1] == "water", assign_out)
	bar.clear(1)
	bar.select(1)
	out = bar.use({"target": "plot", "plot_state": "tilled"})
	check("empty slot use fails with feedback", not out.ok
		and out.reason == "empty_slot" and out.consume.is_empty()
		and out.feedback != "", out)
	check("swap slots", bar.swap(0, 2) and bar.slots == ["seed", "", "potion"], bar.slots)
	check("swap rejects bad index", not bar.swap(0, 9))

	# Slot view for painting.
	bar.select(0)
	var view: Dictionary = bar.slot_view(0)
	check("slot_view carries paint data", view.item == "seed" and view.label == "Seed"
		and view.count == 8 and view.selected and not view.empty, view)
	check("slot_view empty slot", bar.slot_view(1).empty and bar.slot_view(9).is_empty())

	# Serialize round trip and sanitizing load.
	var saved: Dictionary = bar.to_dict()
	var restored = FarmHotbarState.new()
	restored.from_dict(saved)
	check("round trip restores bar", restored.slots == bar.slots
		and restored.selected == bar.selected
		and restored.count("seed") == 8, saved)
	restored.from_dict({"slots": ["meal", "meal", "junk"], "selected": 9,
		"counts": {"meal": -2, "seed": 3}})
	check("load sanitizes dupes unknown selected counts",
		restored.slots == ["meal", "", ""] and restored.selected == 2
		and restored.count("meal") == 0 and restored.count("seed") == 3,
		restored.to_dict())
	restored.from_dict(null)
	check("load malformed restores defaults",
		restored.slots == ["seed", "water", "meal"] and restored.selected == 0,
		restored.slots)
	restored.from_dict({"slots": ["potion"]})
	check("load short slots pads empty",
		restored.slots == ["potion", "", ""], restored.slots)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
