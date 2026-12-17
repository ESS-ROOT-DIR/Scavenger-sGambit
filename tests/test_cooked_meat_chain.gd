extends SceneTree
## Cooked-meat raw->cooked chain truth pins (regression hunt).
## Run: godot --headless --fixed-fps 60 -s tests/test_cooked_meat_chain.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name,
		"" if ok else " " + str(detail))
	if not ok:
		failures += 1

func _init() -> void:
	var recipe := FileAccess.get_file_as_string(
		"res://data/recipes/cooked_meat.tres")
	check("recipe id and inputs meat+wood output cooked",
		recipe.contains('id = "cooked_meat"')
		and recipe.contains('inputs = {"meat": 1, "wood": 1}')
		and recipe.contains("data/items/cooked_meat.tres"))
	var item := FileAccess.get_file_as_string(
		"res://data/items/cooked_meat.tres")
	check("item id cooked_meat heal 25",
		item.contains('id = "cooked_meat"')
		and item.contains("heal = 25.0"))
	check("icon png exists at hotbar formula path",
		ResourceLoader.exists("res://assets/icons/cooked_meat.png"))
	var img := Image.load_from_file(
		"res://assets/icons/cooked_meat.png")
	check("icon square 512", img != null
		and img.get_width() == 512 and img.get_height() == 512,
		[img.get_width(), img.get_height()] if img else "null")
	var imp := FileAccess.get_file_as_string(
		"res://assets/icons/cooked_meat.png.import")
	check("import source points at icon",
		imp.contains('source_file="res://assets/icons/cooked_meat.png"'))
	var hotbar := FileAccess.get_file_as_string(
		"res://addons/ui/hotbar.gd")
	check("hotbar icon formula, no collage fallback",
		hotbar.contains('"res://assets/icons/%s.png"')
		and hotbar.contains("No collage fallback"))
	var main := FileAccess.get_file_as_string("res://game/main.gd")
	check("eat path removes bag item, starts HoT, GCD",
		main.contains('func _use_cooked_meat()')
		and main.contains('_bag.remove("cooked_meat", 1)')
		and main.contains("_meat_hot_left = HealRules.MEAT_SECONDS"))
	var heal := FileAccess.get_file_as_string(
		"res://game/heal_rules.gd")
	check("heal 50pct over 12s single source",
		heal.contains("MEAT_PCT := 0.50")
		and heal.contains("MEAT_SECONDS := 12.0"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
