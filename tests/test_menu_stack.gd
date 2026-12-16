extends SceneTree
## Pins for the pure modal menu stack.
## Positive controls included: back actually pops one panel,
## hotbar visibility actually flips, buttons stay throughout.
## Run: godot --headless --fixed-fps 60 -s tests/test_menu_stack.gd

const MenuStack := preload("res://game/menu_stack.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var menus = MenuStack.new()
	var vis: Dictionary = menus.visibility()
	check("empty stack: hotbar and buttons visible, unpaused",
		vis.hotbar_visible and vis.buttons_visible and not vis.paused
		and not vis.modal and vis.top == "", vis)

	# Open Pause, then Bag inside it: modal rule flips hotbar off,
	# buttons stay, world pauses.
	var out: Dictionary = menus.open("pause", 5)
	check("open pause", out.ok and out.action == "opened"
		and menus.top_id() == "pause", out)
	vis = menus.visibility()
	check("hotbar hides, buttons stay, paused",
		not vis.hotbar_visible and vis.buttons_visible and vis.paused
		and vis.modal, vis)
	menus.open("bag", 9)
	check("bag stacks over pause",
		menus.stack_ids() == ["pause", "bag"] and menus.depth() == 2,
		menus.stack_ids())

	# Positive control: back pops exactly one, landing on Pause
	# with its focus preserved; second back empties and the
	# hotbar flips back visible.
	menus.back()
	check("back pops bag to pause", menus.top_id() == "pause"
		and menus.depth() == 1, menus.stack_ids())
	menus.set_focus(2)
	menus.open("craft", 4)
	menus.back()
	check("pause focus preserved across child panel",
		menus.top_id() == "pause" and menus.focus() == 2, menus.focus())
	out = menus.back()
	vis = menus.visibility()
	check("back to empty flips hotbar visible",
		out.ok and out.action == "closed" and vis.hotbar_visible
		and vis.buttons_visible and not vis.paused, vis)
	out = menus.back()
	check("back on empty is clean no-op",
		not out.ok and out.reason == "empty_stack", out)

	# No duplicates: reopening a buried panel pops back to it.
	menus.open("pause", 5)
	menus.open("bag", 9)
	menus.open("skills", 6)
	out = menus.open("bag")
	check("open buried panel pops to it, no duplicate",
		out.ok and out.action == "popped_to"
		and menus.stack_ids() == ["pause", "bag"], menus.stack_ids())
	out = menus.open("bag")
	check("open top panel is already_open no-op",
		out.ok and out.action == "already_open" and menus.depth() == 2, out)

	# Toggle rule: same button closes its own panel, buried
	# toggle pops to it, closed toggle opens it.
	out = menus.toggle("bag")
	check("toggle top closes it", out.ok and menus.top_id() == "pause", out)
	out = menus.toggle("shards", 8)
	check("toggle closed opens it", out.ok and menus.top_id() == "shards", out)
	menus.open("craft", 4)
	out = menus.toggle("pause")
	check("toggle buried pops to it",
		out.ok and menus.stack_ids() == ["pause"], menus.stack_ids())

	# Close named and close-all.
	menus.open("bag", 9)
	menus.open("craft", 4)
	out = menus.close("bag")
	check("close named drops it and above",
		out.ok and menus.stack_ids() == ["pause"], menus.stack_ids())
	out = menus.close("bag")
	check("close not-open fails clean", not out.ok and out.reason == "not_open", out)
	menus.open("skills", 6)
	out = menus.close_all()
	check("close_all empties and unpauses",
		out.ok and menus.depth() == 0 and menus.visibility().hotbar_visible
		and not menus.visibility().paused, out)
	out = menus.open("spaceship")
	check("open unknown rejected", not out.ok
		and out.reason == "unknown_panel" and menus.depth() == 0, out)

	# Locked panels refuse back and panels over them; explicit
	# close still works for the scene flow.
	menus.open("summary", 1)
	out = menus.back()
	check("locked top refuses back", not out.ok
		and out.reason == "locked_top" and menus.top_id() == "summary", out)
	out = menus.open("craft", 4)
	check("locked top refuses panel over it", not out.ok
		and out.reason == "locked_top" and menus.depth() == 1, out)
	out = menus.close("summary")
	check("locked panel closes explicitly", out.ok and menus.depth() == 0, out)

	# Focus movement within item count, ESDF/WASD/arrows, wraps.
	menus.open("craft", 4)
	check("focus starts at top", menus.focus() == 0)
	menus.move(Vector2i(0, 1))
	check("focus moves down", menus.focus() == 1)
	check("move_key ESDF down", menus.move_key("d") and menus.focus() == 2)
	check("move_key WASD up fallback", menus.move_key("w") and menus.focus() == 1)
	check("move_key arrow down", menus.move_key("down") and menus.focus() == 2)
	menus.move(Vector2i(0, 1))
	menus.move(Vector2i(0, 1))
	check("focus wraps bottom to top", menus.focus() == 0, menus.focus())
	menus.move(Vector2i(0, -1))
	check("focus wraps top to bottom", menus.focus() == 3, menus.focus())
	check("move_key non-move rejected", not menus.move_key("q"))
	menus.set_item_count("craft", 2)
	check("shrinking item count clamps focus", menus.focus() == 1, menus.focus())
	check("set_item_count unknown panel false",
		not menus.set_item_count("bag", 3))

	# Custom panel spec can override the modal defaults.
	menus.close_all()
	menus.register_panel("toast", {"title": "Toast",
		"hides_hotbar": false, "pauses": false})
	menus.open("toast", 0)
	vis = menus.visibility()
	check("custom panel keeps hotbar and world running",
		vis.hotbar_visible and vis.buttons_visible and not vis.paused, vis)
	menus.close_all()

	# Serialize round trip and sanitizing load.
	menus.open("pause", 5)
	menus.set_focus(3)
	menus.open("bag", 9)
	var saved: Dictionary = menus.to_dict()
	var restored = MenuStack.new()
	restored.from_dict(saved)
	check("round trip restores stack and focus",
		restored.stack_ids() == ["pause", "bag"], saved)
	restored.back()
	check("round trip preserves pause focus", restored.focus() == 3,
		restored.focus())
	restored.from_dict({"stack": [
		{"id": "pause", "item_count": 5, "focus": 99},
		{"id": "pause", "item_count": 5, "focus": 1},
		{"id": "junk", "item_count": 1, "focus": 0},
		{"id": "craft", "item_count": 4, "focus": 2},
	]})
	check("load sanitizes dupes unknown focus",
		restored.stack_ids() == ["pause", "craft"], restored.stack_ids())
	restored.back()
	check("load clamps focus to item count", restored.focus() == 4,
		restored.focus())
	restored.from_dict(null)
	check("load malformed empties stack", restored.depth() == 0)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
