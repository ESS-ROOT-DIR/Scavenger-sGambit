extends SceneTree
## Pins for the pure farm bag state and its hotbar handoff.
## Run: godot --headless --fixed-fps 60 -s tests/test_bag_state.gd

const BagState := preload("res://game/bag_state.gd")
const FarmHotbarState := preload("res://game/farm_hotbar_state.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _ids(entries: Array) -> Array:
	var out: Array = []
	for entry in entries:
		out.append(entry["id"])
	return out

func _init() -> void:
	var bag = BagState.new()
	check("water tool owned, stock empty",
		bag.count("water") == 1 and bag.total_items() == 0 and bag.stacks_used() == 0)
	check("default capacity", bag.capacity_stacks == 24 and bag.space_left_stacks() == 24)

	# Meta sync both ways, ids aligned with farm_hotbar_state.
	bag.from_meta_stock({"seeds": 9, "farm_herbs": 14, "bait": 10,
		"meals": 2, "potions": 1, "embers": 3,
		"fish_stock": {"minnow": 4, "ember_koi": 1, "junkfish": 9}})
	check("from_meta_stock maps fields",
		bag.count("seed") == 9 and bag.count("herb") == 14 and bag.count("bait") == 10
		and bag.count("meal") == 2 and bag.count("potion") == 1
		and bag.count("ember") == 3 and bag.count("minnow") == 4
		and bag.count("ember_koi") == 1 and bag.count("junkfish") == 0, bag.counts)
	var stock: Dictionary = bag.to_meta_stock()
	check("to_meta_stock round trips shape",
		stock.seeds == 9 and stock.farm_herbs == 14 and stock.meals == 2
		and stock.fish_stock == {"minnow": 4, "ember_koi": 1}, stock)
	bag.from_meta_stock({"seeds": -5})
	check("partial sync clamps and keeps rest",
		bag.count("seed") == 0 and bag.count("herb") == 14, bag.counts)
	bag.from_meta_stock({"seeds": 9})

	# Stack and capacity rules: partial add reports leftover.
	check("stack counting", bag.stacks_for("meal", 20) == 1
		and bag.stacks_for("meal", 21) == 2 and bag.stacks_for("seed", 0) == 0)
	var small = BagState.new()
	small.capacity_stacks = 1
	var out: Dictionary = small.add("meal", 25)
	check("add takes what fits, reports leftover",
		out.added == 20 and out.leftover == 5 and not out.ok
		and out.reason == "bag_full" and small.count("meal") == 20, out)
	out = small.add("seed", 1)
	check("full bag adds nothing new", out.added == 0 and out.leftover == 1
		and small.count("seed") == 0, out)
	check("can_add respects capacity", not small.can_add("seed", 1)
		and small.can_add("water", 1))
	out = small.add("spaceship", 3)
	check("add unknown rejected", not out.ok and out.reason == "unknown_item"
		and out.leftover == 3, out)
	out = small.add("water", 5)
	check("tool does not stack up", out.ok and small.count("water") == 1
		and small.stacks_used() == 1, out)
	out = small.remove("meal", 21)
	check("remove too many removes nothing", not out.ok
		and out.reason == "not_enough" and small.count("meal") == 20, out)
	out = small.remove("meal", 20)
	check("remove exact empties stack", out.ok and small.count("meal") == 0
		and small.stacks_used() == 0, out)

	# Views: catalog order, filters, sorts, search, empty cells.
	check("entries catalog order stocked only",
		_ids(bag.entries()) == ["seed", "water", "meal", "potion", "herb",
			"bait", "ember", "minnow", "ember_koi"], _ids(bag.entries()))
	check("entries filter category",
		_ids(bag.entries("catalog", "fish")) == ["minnow", "ember_koi"])
	check("entries include empty",
		bag.entries("catalog", "fish", true).size() == 6)
	check("entries search label and id",
		_ids(bag.entries("catalog", "", true, "koi")) == ["ember_koi"]
		and _ids(bag.entries("catalog", "", false, "herb")) == ["herb"])
	var by_count := bag.entries("count_desc")
	check("entries sort count_desc", by_count[0]["id"] == "herb"
		and by_count[1]["id"] == "bait", _ids(by_count))
	var by_name := _ids(bag.entries("name"))
	check("entries sort name", by_name[0] == "bait" and by_name[-1] == "water", by_name)
	var entry: Dictionary = bag.entries()[0]
	check("entry carries grid data", entry.id == "seed" and entry.label == "Seed"
		and entry.count == 9 and entry.max_stack == 99 and entry.assignable, entry)

	# Assign-to-hotbar outcomes feed farm_hotbar_state directly.
	var bar = FarmHotbarState.new()
	out = bag.assign_to_hotbar("potion", 2)
	check("assign outcome shape", out.ok and out.action == "assign_hotbar"
		and out.item == "potion" and out.slot == 2, out)
	var applied: Dictionary = bar.assign(out.slot, out.item)
	check("outcome applies to hotbar state", applied.ok
		and bar.slots == ["seed", "water", "potion"], bar.slots)
	out = bag.assign_to_hotbar("herb")
	check("stock item not assignable", not out.ok
		and out.reason == "not_assignable" and out.feedback != "", out)
	out = bag.assign_to_hotbar("seed", 7)
	check("assign bad slot rejected", not out.ok and out.reason == "bad_slot", out)
	bag.remove("meal", 2)
	out = bag.assign_to_hotbar("meal", 0)
	check("zero-count consumable assigns with warning", out.ok
		and out.feedback.contains("out"), out)
	out = bag.assign_to_hotbar("water", 1)
	check("tool assigns without stock check", out.ok, out)

	# Serialize round trip and sanitizing load.
	var saved: Dictionary = bag.to_dict()
	var restored = BagState.new()
	restored.from_dict(saved)
	check("round trip restores bag", restored.counts == bag.counts
		and restored.capacity_stacks == bag.capacity_stacks, saved)
	restored.from_dict({"capacity_stacks": 2,
		"counts": {"seed": 500, "junk": 9, "meal": -1, "water": 0}})
	check("load sanitizes, keeps over-capacity stock, water owned",
		restored.count("seed") == 500 and restored.count("meal") == 0
		and restored.count("water") == 1 and restored.capacity_stacks == 2
		and restored.stacks_used() > restored.capacity_stacks, restored.to_dict())
	check("over capacity add reports leftover",
		restored.add("bait", 1).leftover == 1)
	restored.from_dict(null)
	check("load malformed restores defaults",
		restored.capacity_stacks == 24 and restored.total_items() == 0
		and restored.count("water") == 1, restored.to_dict())

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
