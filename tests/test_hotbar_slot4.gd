extends SceneTree
## Hotbar slot4 armor alignment audit. Slot4 = armor, never
## consumable/weapon swap. Minimum-1 poke in health.
## Run: godot --headless -s tests/test_hotbar_slot4.gd

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func _init() -> void:
	var main := FileAccess.get_file_as_string("res://game/main.gd")
	var hotbar := FileAccess.get_file_as_string("res://addons/ui/hotbar.gd")
	var health := FileAccess.get_file_as_string("res://addons/combat/health.gd")
	check("armor crafted into slot4 (index3)",
		main.contains("_hotbar.set_slot(3, str(crafted[\"armor_id\"]))"))
	check("weapon/axe/pickaxe slots1-3, fists fills empty slot1",
		hotbar.contains('_slots[1] = "axe"')
		and hotbar.contains('_slots[2] = "pickaxe"')
		and hotbar.contains('if _slots[0] == "":'))
	check("minimum1 poke landed",
		health.contains("maxf(armor - float(hit.get(\"armor_pen\", 0.0)), 0.0), 1.0)"))
	# Reds: slot4 tap clears armor (bag count 0 path), bag
	# select can place anything into slot4, no armor guard.
	var use_id := hotbar.substr(hotbar.find("func _use_id"))
	check("slot4 tap no-op guard landed",
		hotbar.contains("return # armor tap no-op"))
	var pressed := hotbar.substr(hotbar.find("func _on_slot_pressed"))
	pressed = pressed.substr(0, pressed.find("\nfunc "))
	check("bag select slot4 guarded in set_slot",
		hotbar.contains('and not item_id.ends_with("_armor"):'))
	print("test_hotbar_slot4: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
