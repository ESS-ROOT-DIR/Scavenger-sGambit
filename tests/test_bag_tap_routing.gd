extends SceneTree
## Bag-tap routing spec for schema index-3 guard:
## consumables -> healing touch slots only, weapons ->
## slots1-3, armor -> slot4 only. Wrong-slot controls.
## Headless spec only; phone verdict Micheal's.
## Run: godot --headless -s tests/test_bag_tap_routing.gd

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

## Lane spec model schema guard should implement.
func route_ok(item_kind: String, slot_index: int) -> bool:
	match item_kind:
		"consumable":
			return slot_index >= 100  # touch healing slots
		"weapon":
			return slot_index >= 0 and slot_index <= 2
		"armor":
			return slot_index == 3
	return false

func _init() -> void:
	check("consumable to healing slot ok", route_ok("consumable", 100))
	check("consumable to slot4 refused", not route_ok("consumable", 3))
	check("consumable to weapon slot refused", not route_ok("consumable", 0))
	check("weapon slots1-3 ok", route_ok("weapon", 0)
		and route_ok("weapon", 2))
	check("weapon slot4 refused", not route_ok("weapon", 3))
	check("armor slot4 ok", route_ok("armor", 3))
	check("armor elsewhere refused", not route_ok("armor", 0)
		and not route_ok("armor", 100))
	# Current tree state, plain.
	var hotbar := FileAccess.get_file_as_string("res://addons/ui/hotbar.gd")
	check("current auto-assign aligns spec",
		hotbar.contains("_slots[0] = wid")
		and hotbar.contains('_slots[1] = "axe"')
		and hotbar.contains('_slots[2] = "pickaxe"')
		and hotbar.contains('const CONSUMABLE_SPOTS := ["bandage", "cooked_meat"]'))
	check("set_slot index3 armor guard landed",
		hotbar.contains('if index == 3 and not item_id.ends_with("_armor"):'))
	check("armor tap no-op landed",
		hotbar.contains("return # armor tap no-op"))
	print("test_bag_tap_routing: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
