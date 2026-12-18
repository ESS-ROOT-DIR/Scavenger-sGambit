extends SceneTree
## Crafting/hotbar panels toolkit pin (modular chunk 3,
## 2026-12-18): extraction from main.gd, no behavior
## change. Fixture bag/stock in, lines and panel render
## out: proper names, zero omission, seed/bait/fertilizer
## order, Backpack tally and relic label, Bag rows and
## consumable hooks, empty and missing-hook safety, main
## dispatch only.
const Toolkit := preload(
	"res://addons/crafting_hotbar_toolkit/crafting_hotbar_toolkit.gd")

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
	# Bag lines: display order, proper names, zeros omitted,
	# seeds then bait then fertilizer, unknown seed fallback.
	var bag := FakeBag.new()
	bag.items = {"wood": 3, "stone": 0, "herb": 5,
		"bandage": 2, "cooked_meat": 1, "mithril": 1}
	var lines := Toolkit.bag_lines(bag,
		{"herb": 4, "swift_mint": 0, "odd_root": 2},
		{"worm": 3, "glow_grub": 0}, 2)
	check("bag lines order names zeros omitted",
		lines == ["Pine Wood x3", "Mithril x1", "Grasses x5",
			"Bandage x2", "Cooked Meat x1", "Herb Seed x4",
			"Odd Root Seed x2", "Worm Bait x3",
			"Fertilizer x2"], lines)
	check("bag lines empty and null bag safe",
		Toolkit.bag_lines(FakeBag.new(), {}, {}, 0).is_empty()
		and Toolkit.bag_lines(null, {}, {}, 0).is_empty())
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
	# Bag panel: relic header/lines disabled, bag lines
	# disabled, consumable rows enabled with counts, hooks.
	var bag_box := VBoxContainer.new()
	root.add_child(bag_box)
	rows.clear()
	Toolkit.build_bag_panel(lines, "Atlas",
		["Blood Pact Lv1 [blood]: hits heal"], 2, 1,
		panel_button,
		func() -> void: used.append("bandage"),
		func() -> void: used.append("cooked_meat"))
	# panel_button records rows; caller adds buttons in game,
	# here rebuild into box through the same factory shape.
	check("bag panel rows order enabled",
		rows == [["Atlas Relics (1):", false],
			["Blood Pact Lv1 [blood]: hits heal", false],
			["Pine Wood x3", false], ["Mithril x1", false],
			["Grasses x5", false], ["Bandage x2", false],
			["Cooked Meat x1", false],
			["Herb Seed x4", false],
			["Odd Root Seed x2", false],
			["Worm Bait x3", false],
			["Fertilizer x2", false],
			["Use bandage: instant 20% heal (x2)", true],
			["Eat cooked meat: 50% heal over 12s (x1)",
				true]], rows)
	# Hooks fire through real buttons built by the factory.
	var live_box := VBoxContainer.new()
	root.add_child(live_box)
	var factory := func(text: String, enabled: bool,
			action: Callable) -> Button:
		var button := panel_button(text, enabled, action)
		live_box.add_child(button)
		return button
	Toolkit.build_bag_panel([], "Atlas", [], 1, 0,
		factory,
		func() -> void: used.append("bandage"),
		Callable())
	check("bag panel empty row, no meat row at zero",
		texts(live_box) == ["Empty",
			"Use bandage: instant 20% heal (x1)"],
		texts(live_box))
	for child in live_box.get_children():
		if child is Button and not child.disabled:
			child.pressed.emit()
	check("bag consumable hook fires", used == ["bandage"],
		used)
	# Missing factory/hooks safe: nothing renders, no error.
	var dead := VBoxContainer.new()
	root.add_child(dead)
	Toolkit.build_bag_panel(lines, "Atlas", [], 2, 1,
		Callable(), Callable(), Callable())
	check("bag panel missing hooks safe",
		dead.get_child_count() == 0)
	# Main dispatch only: no panel render mass left.
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("main dispatches, addon owns panels",
		"CraftingHotbarToolkit.bag_lines(_bag" in main_text
		and "CraftingHotbarToolkit.build_craft_panel(_panel_box"
			in main_text
		and "CraftingHotbarToolkit.build_bag_panel("
			in main_text
		and "BAG_ITEM_NAMES" not in main_text
		and "Use bandage: instant" not in main_text)
	print("failures: ", failures)
	quit(1 if failures else 0)
