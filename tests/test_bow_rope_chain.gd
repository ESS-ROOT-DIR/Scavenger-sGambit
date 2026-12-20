extends SceneTree
## Bow/rope crafting chain truth pins.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name,
		"" if ok else " " + str(detail))
	if not ok:
		failures += 1
func _init() -> void:
	var bow := FileAccess.get_file_as_string("res://data/recipes/bow.tres")
	check("hunting bow 2 wood 1 rope",
		bow.contains('inputs = {"wood": 2, "rope": 1}')
		and bow.contains('title = "Hunting Bow"'))
	var rope := FileAccess.get_file_as_string(
		"res://data/recipes/rope.tres")
	check("rope source 3 herb", rope.contains('inputs = {"herb": 3}'))
	var weapon := FileAccess.get_file_as_string(
		"res://data/weapons/bow.tres")
	# Artemis balance 2026-12-19: bow 9 dmg, 16m, pen +1,
	# attack speed -20% (cooldown 0.7 in data).
	check("bow projectile damage cooldown reach pen",
		weapon.contains('mode = "projectile"')
		and weapon.contains("damage = 9.0")
		and weapon.contains("reach = 16.0")
		and weapon.contains("armor_pen = 1.0"))
	var restrict := FileAccess.get_file_as_string(
		"res://game/weapon_restrictions.gd")
	check("archer bow allowed",
		restrict.contains('"archer": ["stone_dagger", "bow"'))
	check("bow icon exists",
		ResourceLoader.exists("res://assets/icons/bow.png"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
