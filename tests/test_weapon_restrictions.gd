extends SceneTree
## Weapon restriction pins, standalone.
## Run: godot --headless -s tests/test_weapon_restrictions.gd

const Rules := preload("res://game/weapon_restrictions.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	check("tank no dagger bow, yes sword greatsword",
		not Rules.can_use("shield", "dagger")
		and not Rules.can_use("shield", "bow")
		and Rules.can_use("shield", "sword")
		and Rules.can_use("shield", "greatsword"))
	check("monk fists and tools only",
		Rules.can_use("monk", "fists")
		and Rules.can_use("monk", "axe")
		and not Rules.can_use("monk", "sword"))
	check("epics class locked",
		Rules.can_use("mage", "arc_staff")
		and not Rules.can_use("archer", "arc_staff")
		and Rules.can_use("archer", "repeater_crossbow")
		and Rules.can_use("bomber", "turret")
		and not Rules.can_use("healer", "turret"))
	check("tools universal, reason human",
		Rules.can_use("phantom", "pickaxe")
		and Rules.reason("shield", "dagger").contains("cannot"))
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("craft gate wired",
		main_text.contains("WeaponRestrictions.can_use"))
	check("tank dash cooldown slower 1.8x",
		main_text.contains('1.8 if _class_id == "shield"'))
	# Iris Atlas shooting Vex (2026-12-19): rival Brain
	# recipe list must obey the same class law, or the
	# Brain crafts off-priority weapons it can afford.
	var all_recipes: Array = []
	for id in ["bow", "dagger", "arc_staff", "sword",
			"greatsword", "axe", "bandage", "cooked_meat",
			"repeater_crossbow", "rope"]:
		all_recipes.append(load(
			"res://data/recipes/%s.tres" % id))
	var shield_ids: Array = []
	for r in Rules.rival_recipes("shield", all_recipes):
		shield_ids.append(str(r.id))
	check("iris atlas rival recipes no bow dagger staff",
		"bow" not in shield_ids and "dagger" not in shield_ids
		and "arc_staff" not in shield_ids
		and "repeater_crossbow" not in shield_ids
		and "sword" in shield_ids and "greatsword" in shield_ids
		and "axe" in shield_ids and "bandage" in shield_ids
		and "cooked_meat" in shield_ids, shield_ids)
	var archer_ids: Array = []
	for r in Rules.rival_recipes("archer", all_recipes):
		archer_ids.append(str(r.id))
	check("mara archer rival recipes keep bow repeater",
		"bow" in archer_ids
		and "repeater_crossbow" in archer_ids
		and "sword" not in archer_ids, archer_ids)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
