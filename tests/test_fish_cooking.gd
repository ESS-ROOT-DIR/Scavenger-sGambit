extends SceneTree
## Fish cooking and meal buff pins, positive controls included.
## Separate from test_scaffold.gd on purpose: schema owns that file.
## Run: godot --headless --fixed-fps 60 -s tests/test_fish_cooking.gd

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")
const FishLog := preload("res://game/fish_log.gd")
const Cooking := preload("res://game/fish_cooking.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_single_source()
	_test_koi_never_cooks()
	_test_cooking()
	_test_eating()
	_test_rows()
	_test_serialize_clean()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

## Meal numbers live in fish_log and nowhere else.
func _test_single_source() -> void:
	var values_match := true
	for fish_id in Fishing.ORDER:
		if Cooking.meal_value(fish_id) != FishLog.meal_value(fish_id):
			values_match = false
	check("cooking meal values equal fish_log for every species",
		values_match)
	var recipe_ids: Array = Cooking.RECIPES.keys()
	recipe_ids.sort()
	var cookable: Array = []
	for fish_id in Fishing.ORDER:
		if FishLog.meal_value(fish_id) > 0:
			cookable.append(fish_id)
	cookable.sort()
	check("recipes cover exactly the species fish_log converts",
		recipe_ids == cookable, recipe_ids)
	var tiers_match := true
	for fish_id in Cooking.RECIPES:
		if Cooking.recipe_tier(fish_id) != FishLog.meal_value(fish_id):
			tiers_match = false
	check("recipe tier is the fish_log meal value", tiers_match)
	var stock := {"minnow": 2, "carp": 1, "eel": 1, "catfish": 1,
		"ember_koi": 3}
	var kitchen = Cooking.new()
	var quoted := 0
	for fish_id in Cooking.RECIPES:
		quoted += int(kitchen.quote_cook(stock, fish_id, 99)["meals_gained"])
	check("cooking quotes sum to fish_log convert_stock",
		quoted == FishLog.convert_stock(stock)["meals"],
		[quoted, FishLog.convert_stock(stock)])
	var kinds_ok := true
	for fish_id in Cooking.RECIPES:
		if str(Cooking.RECIPES[fish_id]["buff_kind"]) not in Cooking.BUFF_KINDS:
			kinds_ok = false
	check("every recipe buff kind is a known kind", kinds_ok)

func _test_koi_never_cooks() -> void:
	var kitchen = Cooking.new()
	var quote: Dictionary = kitchen.quote_cook({"ember_koi": 5},
		"ember_koi", 5)
	check("koi quote refuses by name, trophy rule",
		not quote.ok and quote.reason == "koi_never_cooks"
		and quote.meals_gained == 0, quote)
	check("koi has no recipe at any tier",
		not Cooking.recipe_ok("ember_koi")
		and Gear.KOI_TIER_ORDER.all(
			func(tier): return not Cooking.recipe_ok(tier)))
	check("koi cannot be eaten from the pantry either",
		not kitchen.eat("ember_koi").ok
		and kitchen.eat("ember_koi").reason == "koi_never_cooks")
	check("confirming a forged koi quote stocks nothing",
		not kitchen.confirm_cook({"ok": true, "recipe_id": "ember_koi",
			"meals_gained": 3}).ok and kitchen.pantry_total() == 0)

func _test_cooking() -> void:
	var kitchen = Cooking.new()
	var quote: Dictionary = kitchen.quote_cook({"catfish": 2}, "catfish", 2)
	check("positive control: catfish quote cooks at fish_log value",
		quote.ok and quote.fish_spent == 2
		and quote.meals_gained == 2 * FishLog.meal_value("catfish"),
		quote)
	check("quote alone stocks no meals", kitchen.pantry_total() == 0)
	var confirmed: Dictionary = kitchen.confirm_cook(quote)
	check("positive control: confirm stocks the pantry",
		confirmed.ok and kitchen.pantry_count("catfish") == 6
		and kitchen.cooked_total == 6, confirmed)
	check("quote caps at fish actually in stock",
		kitchen.quote_cook({"perch": 1}, "perch", 9).fish_spent == 1)
	check("no fish, no quote",
		not kitchen.quote_cook({}, "perch").ok
		and kitchen.quote_cook({}, "perch").reason == "no_fish")
	check("unknown species has no recipe",
		kitchen.quote_cook({"ghost": 3}, "ghost").reason
			== "unknown_recipe")

func _test_eating() -> void:
	var kitchen = Cooking.new()
	check("eating from an empty pantry refuses",
		not kitchen.eat("perch").ok
		and kitchen.eat("perch").reason == "pantry_empty")
	kitchen.confirm_cook(kitchen.quote_cook({"perch": 1}, "perch"))
	kitchen.confirm_cook(kitchen.quote_cook({"eel": 1}, "eel"))
	var ate: Dictionary = kitchen.eat("perch")
	check("positive control: eating applies the recipe buff outcome",
		ate.ok and ate.buff.kind == "damage"
		and ate.buff.strength_pct
			== int(Cooking.RECIPES["perch"]["strength_pct"])
		and ate.buff.heal_pct == 20 and ate.buff.acts_left == 1
		and kitchen.has_buff(), ate)
	var ate2: Dictionary = kitchen.eat("eel")
	check("one buff at a time: eating replaces, and says what it replaced",
		ate2.ok and ate2.buff.kind == "haste"
		and ate2.replaced.recipe_id == "perch"
		and kitchen.active_buff.recipe_id == "eel", ate2)
	check("pantry decrements per meal eaten",
		kitchen.pantry_count("perch") == 0
		and kitchen.pantry_count("eel") == 1
		and kitchen.eaten_total == 2)
	var cleared: Dictionary = kitchen.clear_buff()
	check("act end clears the buff and reports what expired",
		cleared.had_buff and cleared.expired.recipe_id == "eel"
		and not kitchen.has_buff(), cleared)
	check("clearing with no buff is a quiet no-op",
		not kitchen.clear_buff().had_buff)

func _test_rows() -> void:
	var kitchen = Cooking.new()
	kitchen.confirm_cook(kitchen.quote_cook({"carp": 1}, "carp"))
	var rows: Array = kitchen.recipe_rows({"carp": 2, "ember_koi": 1})
	var ids: Array = []
	for row in rows:
		ids.append(row.id)
	check("kitchen rows follow pond order, koi included as trophy",
		ids == Fishing.ORDER, ids)
	var carp_row: Dictionary = rows[Fishing.ORDER.find("carp")]
	var koi_row: Dictionary = rows[Fishing.ORDER.find("ember_koi")]
	check("cookable row carries stock, pantry, and buff summary",
		carp_row.cookable and carp_row.can_cook
		and carp_row.fish_stock == 2 and carp_row.pantry == 2
		and carp_row.buff_kind == "heal"
		and carp_row.meal_value == FishLog.meal_value("carp"), carp_row)
	check("koi row is present but never cookable",
		not koi_row.cookable and koi_row.reason == "koi_never_cooks"
		and koi_row.meal_value == 0, koi_row)

func _test_serialize_clean() -> void:
	var kitchen = Cooking.new()
	kitchen.confirm_cook(kitchen.quote_cook({"catfish": 1}, "catfish"))
	kitchen.eat("catfish")
	var restored = Cooking.new()
	restored.apply_parsed(kitchen.serialize())
	check("serialize roundtrips pantry, buff, and totals",
		restored.pantry_count("catfish") == 2
		and restored.active_buff.recipe_id == "catfish"
		and restored.active_buff.kind == "damage"
		and restored.cooked_total == 3 and restored.eaten_total == 1,
		kitchen.serialize())
	var dirty = Cooking.new()
	dirty.apply_parsed({"pantry": {"perch": 2.9, "ember_koi": 5,
			"ghost": 3, "eel": -1},
		"active_buff": {"recipe_id": "perch", "acts_left": 99,
			"strength_pct": 9999},
		"cooked_total": -4, "eaten_total": "many"})
	check("clean drops koi, unknown, and negative pantry entries",
		dirty.pantry_count("perch") == 2 and dirty.pantry_total() == 2,
		dirty.serialize())
	check("clean rebuilds buff strength from the recipe, not the save",
		dirty.active_buff.strength_pct
			== int(Cooking.RECIPES["perch"]["strength_pct"])
		and dirty.active_buff.acts_left == 1, dirty.serialize())
	check("clean drops tampered totals",
		dirty.cooked_total == 0 and dirty.eaten_total == 0)
	var blank = Cooking.new()
	blank.apply_parsed("not a dictionary")
	check("non-dictionary save cleans to an empty kitchen",
		blank.pantry_total() == 0 and not blank.has_buff())
