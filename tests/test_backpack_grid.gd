extends SceneTree
## Pins for the pure backpack grid UI state over bag_state.
## Positive controls included: focus actually moves and wraps,
## assign actually lands on the hotbar state.
## Run: godot --headless --fixed-fps 60 -s tests/test_backpack_grid.gd

const BagState := preload("res://game/bag_state.gd")
const BackpackGrid := preload("res://game/backpack_grid.gd")
const FarmHotbarState := preload("res://game/farm_hotbar_state.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var bag = BagState.new()
	bag.from_meta_stock({"seeds": 9, "farm_herbs": 14, "bait": 10,
		"meals": 2, "potions": 1, "embers": 3,
		"fish_stock": {"minnow": 4, "ember_koi": 1}})
	var grid = BackpackGrid.new()
	grid.set_bag(bag)
	grid.set_viewport(Vector2(1280, 720))

	# Layout math: landscape 6 columns, portrait 4, panel centered
	# inside the viewport, cells inside the panel and disjoint.
	var lay: Dictionary = grid.layout()
	check("landscape layout 6 cols 2 rows",
		lay.columns == 6 and lay.rows == 2 and grid.entries().size() == 9, lay)
	var panel: Rect2 = lay.panel_rect
	check("panel inside viewport centered",
		panel.position.x >= 0 and panel.position.y >= 0
		and panel.end.x <= 1280 and panel.end.y <= 720
		and absf(panel.get_center().x - 640) < 1.0, panel)
	var r0 := grid.cell_rect(0)
	var r1 := grid.cell_rect(1)
	var r6 := grid.cell_rect(6)
	check("cell rects disjoint and gridded",
		not r0.intersects(r1) and r1.position.x > r0.position.x
		and r6.position.y > r0.position.y and r6.position.x == r0.position.x
		and panel.encloses(r0) and panel.encloses(grid.cell_rect(8)),
		[r0, r1, r6])
	var portrait: Dictionary = BackpackGrid.layout_for(Vector2(720, 1280), 9)
	check("portrait layout 4 cols 3 rows",
		portrait.columns == 4 and portrait.rows == 3, portrait)
	var tiny: Dictionary = BackpackGrid.layout_for(Vector2(800, 360), 13)
	check("short viewport scrolls rows",
		tiny.visible_rows < tiny.rows and tiny.panel_rect.end.y <= 360, tiny)

	# Focus movement positive controls: moves, wraps both ways,
	# column wrap over a partial last row clamps to the last cell.
	check("focus starts on seed", grid.focused_id() == "seed")
	grid.move(Vector2i(1, 0))
	check("focus moves right to water", grid.focused_id() == "water")
	grid.move(Vector2i(-1, 0))
	grid.move(Vector2i(-1, 0))
	check("focus wraps left to last", grid.focus_index == 8
		and grid.focused_id() == "ember_koi", grid.focus_index)
	grid.move(Vector2i(1, 0))
	check("focus wraps right to first", grid.focus_index == 0)
	grid.move(Vector2i(0, 1))
	check("focus moves down a row", grid.focus_index == 6
		and grid.focused_id() == "ember", grid.focus_index)
	grid.move(Vector2i(0, 1))
	check("focus wraps up column", grid.focus_index == 0)
	grid.tap_cell(5)
	grid.move(Vector2i(0, 1))
	check("partial last row clamps", grid.focus_index == 8, grid.focus_index)
	check("tap_cell rejects bad index", grid.tap_cell(99) == -1)

	# ESDF primary, WASD fallback, arrows.
	check("key directions ESDF",
		BackpackGrid.key_direction("e") == Vector2i(0, -1)
		and BackpackGrid.key_direction("s") == Vector2i(-1, 0)
		and BackpackGrid.key_direction("d") == Vector2i(0, 1)
		and BackpackGrid.key_direction("f") == Vector2i(1, 0))
	check("key directions WASD fallback and arrows",
		BackpackGrid.key_direction("w") == Vector2i(0, -1)
		and BackpackGrid.key_direction("a") == Vector2i(-1, 0)
		and BackpackGrid.key_direction("right") == Vector2i(1, 0)
		and BackpackGrid.key_direction("q") == Vector2i.ZERO)
	grid.tap_cell(0)
	check("move_key actually moves", grid.move_key("f")
		and grid.focused_id() == "water" and not grid.move_key("q"))

	# Touch hit test: center of a cell hits it, panel header misses.
	var center := grid.cell_rect(3).get_center()
	check("tap_at hits cell", grid.tap_at(center) == 3
		and grid.focused_id() == "potion")
	check("tap_at header misses",
		grid.tap_at(panel.position + Vector2(20, 20)) == -1)

	# Sort/filter/search state feeds bag entries, focus follows id.
	grid.set_sort("count_desc")
	check("sort state feeds entries", grid.entries()[0]["id"] == "herb"
		and grid.focused_id() == "potion", grid.focused_id())
	check("bad sort rejected", not grid.set_sort("random") and grid.sort == "count_desc")
	grid.cycle_sort()
	check("cycle_sort advances", grid.sort == "count_asc")
	grid.set_sort("catalog")
	grid.set_category("fish")
	check("category filter feeds entries, focus clamps in",
		grid.entries().size() == 2 and grid.focus_index < 2
		and grid.focused_id() in ["minnow", "ember_koi"],
		grid.focused_id())
	grid.set_category("")
	grid.set_query("koi")
	check("search feeds entries", grid.entries().size() == 1
		and grid.focused_id() == "ember_koi")
	grid.set_query("")
	grid.set_include_empty(true)
	check("include_empty shows full catalog", grid.entries().size() == 13)
	grid.set_include_empty(false)

	# Assign mode positive control: press, move slot, confirm, and
	# the outcome lands on a real farm_hotbar_state.
	grid.tap_cell(3)  # potion in catalog order
	var out: Dictionary = grid.press_focused()
	check("press assignable enters assign mode",
		out.ok and grid.assign_active and grid.assign_item == "potion", out)
	grid.move(Vector2i(1, 0))
	grid.move(Vector2i(1, 0))
	check("assign mode move picks slot", grid.assign_slot == 2)
	grid.move(Vector2i(1, 0))
	check("assign slot wraps", grid.assign_slot == 0)
	grid.move(Vector2i(-1, 0))
	out = grid.confirm_assign()
	var bar = FarmHotbarState.new()
	var applied: Dictionary = bar.assign(out.slot, out.item)
	check("assign actually lands on hotbar",
		out.ok and out.action == "assign_hotbar" and applied.ok
		and bar.slots[2] == "potion" and not grid.assign_active,
		[out, bar.slots])
	out = grid.confirm_assign()
	check("confirm outside assign mode fails clean",
		not out.ok and out.reason == "not_assigning", out)
	grid.tap_cell(4)  # herb, not assignable
	out = grid.press_focused()
	check("press stock item explains, no assign mode",
		not out.ok and out.reason == "not_assignable"
		and not grid.assign_active and out.feedback != "", out)
	grid.tap_cell(0)
	grid.press_focused()
	grid.cancel_assign()
	check("cancel exits assign mode", not grid.assign_active)
	out = grid.quick_assign(1)
	check("quick_assign outcome", out.ok and out.item == "seed" and out.slot == 1, out)

	# Scroll: small viewport keeps focused row visible.
	grid.set_viewport(Vector2(800, 360))
	grid.set_include_empty(true)
	grid.tap_cell(12)
	var lay2: Dictionary = grid.layout()
	check("scroll follows focus",
		grid.scroll_row > 0
		and grid.cell_rect(12).end.y <= lay2.panel_rect.end.y + 0.5,
		[grid.scroll_row, grid.cell_rect(12), lay2.panel_rect])
	grid.set_include_empty(false)
	grid.set_viewport(Vector2(1280, 720))

	# View state serialize round trip.
	grid.set_sort("name")
	grid.set_category("fish")
	var saved: Dictionary = grid.to_dict()
	var restored = BackpackGrid.new()
	restored.set_bag(bag)
	restored.from_dict(saved)
	check("view state round trips", restored.sort == "name"
		and restored.category == "fish", saved)
	restored.from_dict({"sort": "junk", "category": "junk"})
	check("view state load sanitizes",
		restored.sort == "catalog" and restored.category == "")

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
