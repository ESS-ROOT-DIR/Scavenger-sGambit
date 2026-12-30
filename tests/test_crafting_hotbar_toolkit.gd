extends SceneTree
## Crafting/hotbar panels toolkit pin. Micheal
## 2026-12-19: Bag only materials found this run, never
## recipes. Fixture bag in, lines and panel render out:
## proper names, zero omission, recipe outputs and farm
## stock never list, Backpack tally and relic label, Bag
## material rows only, empty and missing-hook safety,
## main dispatch only.
const ToolkitScript := preload(
	"res://addons/crafting_hotbar_toolkit/crafting_hotbar_toolkit.gd")
var Toolkit: Variant = ToolkitScript.new()

var failures := 0
var used: Array = []
var rows: Array = []

class FakeBag:
	extends RefCounted
	var items := {}
	func count(id: String) -> int:
		return int(items.get(id, 0))

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func panel_button(text: String, enabled: bool,
		action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.pressed.connect(action)
	rows.append([text, enabled])
	return button

func texts(box: Node) -> Array:
	var out: Array = []
	for child in box.get_children():
		if child is Label or child is Button:
			out.append(str(child.text))
	return out

func _init() -> void:
	# Bag lines: this run's raw materials only. Recipe
	# outputs (bandage, cooked meat, reagent uses) and
	# farm stock never list, zeros omitted.
	var bag := FakeBag.new()
	bag.items = {"wood": 3, "stone": 0, "herb": 5,
		"bandage": 2, "cooked_meat": 1, "mithril": 1,
		"cooked_venison": 2, "fang_amulet": 1}
	var lines: Array = Toolkit.bag_lines(bag)
	check("bag lines materials only names zeros omitted",
		lines == ["Pine Wood x3", "Mithril x1",
			"Herbs x5"], lines)
	check("bag lines empty and null bag safe",
		Toolkit.bag_lines(FakeBag.new()).is_empty()
		and Toolkit.bag_lines(null).is_empty())
	# Backpack (craft) panel: tally label, relic label only
	# when owned, Empty when no lines.
	var box := VBoxContainer.new()
	root.add_child(box)
	Toolkit.build_craft_panel(box, lines, "Atlas",
		["Blood Pact", "Dash Nova"])
	check("craft panel tally and relics",
		texts(box) == ["\n".join(PackedStringArray(lines)),
			"Atlas Relics: Blood Pact, Dash Nova"],
		texts(box))
	var bare := VBoxContainer.new()
	root.add_child(bare)
	Toolkit.build_craft_panel(bare, [], "Atlas", [])
	check("craft panel empty no relic label",
		texts(bare) == ["Empty"], texts(bare))
	# Bag panel: material rows only, all disabled. No
	# relics, no recipe outputs, no use rows.
	var bag_box := VBoxContainer.new()
	root.add_child(bag_box)
	rows.clear()
	Toolkit.build_bag_panel(lines, panel_button)
	check("bag panel material rows only",
		rows == [["Pine Wood x3", false],
			["Mithril x1", false],
			["Herbs x5", false]], rows)
	# Empty bag reads Empty, nothing else.
	var live_box := VBoxContainer.new()
	root.add_child(live_box)
	var factory := func(text: String, enabled: bool,
			action: Callable) -> Button:
		var button := panel_button(text, enabled, action)
		live_box.add_child(button)
		return button
	Toolkit.build_bag_panel([], factory)
	check("bag panel empty row only",
		texts(live_box) == ["Empty"], texts(live_box))
	check("bag panel no enabled rows",
		live_box.get_children().all(
			func(c): return c is Button and c.disabled))
	# Missing factory safe: nothing renders, no error.
	var dead := VBoxContainer.new()
	root.add_child(dead)
	Toolkit.build_bag_panel(lines, Callable())
	check("bag panel missing hooks safe",
		dead.get_child_count() == 0)
	# Main dispatch only: no panel render mass left.
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("main dispatches, addon owns panels",
		"_crafting_hotbar.bag_lines(_bag" in main_text
		and "_crafting_hotbar.build_craft_panel(_panel_box"
			in main_text
		and "_crafting_hotbar.build_bag_panel("
			in main_text
		and "BAG_ITEM_NAMES" not in main_text)
	print("failures: ", failures)
	quit(1 if failures else 0)
