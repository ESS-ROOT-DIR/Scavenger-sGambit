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
		main.contains("_hotbar.set_slot(3, armor_id)"))
	check("weapons auto-place slots1-3 only",
		hotbar.contains("_place_first_free(wid, 0, 3)"))
	check("minimum1 poke landed",
		health.contains("amount = maxf(amount - armor, 1.0)"))
	# Reds: slot4 tap clears armor (bag count 0 path), bag
	# select can place anything into slot4, no armor guard.
	var use_id := hotbar.substr(hotbar.find("func _use_id"))
	check("RED slot4 tap can clear armor slot",
		use_id.contains("_slots[index] = \"\"")
		and not use_id.contains("armor"))
	var pressed := hotbar.substr(hotbar.find("func _on_slot_pressed"))
	pressed = pressed.substr(0, pressed.find("\nfunc "))
	check("RED bag select can place into slot4",
		pressed.contains("set_slot(index, _selected)")
		and not pressed.contains("index == 3"))
	print("test_hotbar_slot4: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
