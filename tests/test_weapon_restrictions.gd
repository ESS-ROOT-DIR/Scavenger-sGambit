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
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
