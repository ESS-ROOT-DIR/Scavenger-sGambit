extends SceneTree
## Healing slots input truth: 3 slots, 1s GCD sweep, tap
## during GCD no double-heal and no consume, positive
## control double-tap caught. Also pins current main red.
## Run: godot --headless -s tests/test_heal_slots.gd
const HealSlots := preload("res://game/heal_slots.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func _init() -> void:
	var hs = HealSlots.new()
	check("3 slots load", hs.load_slot("potion") and hs.load_slot("meal")
		and hs.load_slot("potion"))
	check("4th slot refused", not hs.load_slot("meal"))
	var first: Dictionary = hs.try_use("potion", 1000)
	check("first use ok", first["ok"] and hs.slots.size() == 2)
	# Tap during GCD: refused, not consumed, no double-heal.
	var during: Dictionary = hs.try_use("meal", 1500)
	check("tap during GCD refused", not during["ok"]
		and during["reason"] == "gcd")
	check("refusal does not consume", hs.slots.size() == 2
		and hs.slots.has("meal"))
	var during2: Dictionary = hs.try_use("potion", 1999)
	check("second tap still GCD", not during2["ok"]
		and hs.slots.size() == 2)
	# Sweep fraction moves, ready at exactly 1s.
	check("gcd sweep half", is_equal_approx(hs.gcd_fraction(1500), 0.5))
	check("ready at 1s", hs.ready(2000))
	var after: Dictionary = hs.try_use("meal", 2000)
	check("use after GCD ok, meal also gated", after["ok"]
		and hs.slots.size() == 1)
	check("not loaded refused plainly",
		hs.try_use("meal", 5000)["reason"] == "not_loaded")

	# Positive control: double-tap same frame caught.
	var hs2 = HealSlots.new()
	hs2.load_slot("potion")
	hs2.load_slot("potion")
	var a: Dictionary = hs2.try_use("potion", 0)
	var b: Dictionary = hs2.try_use("potion", 0)
	check("double-tap caught, one heal", a["ok"] and not b["ok"]
		and hs2.slots.size() == 1)

	# Post-fix main (657342e): GCD gate before consume for
	# potion/meal loadout and bandage/meat bag use.
	var src := FileAccess.get_file_as_string("res://game/main.gd")
	var loadout := src.substr(src.find("func _use_loadout"))
	check("loadout GCD gate before remove",
		loadout.find("not _consumable_ready()")
		< loadout.find("_meta.loadout.remove_at(at)"))
	check("meal gated too", loadout.contains(
		'kind in ["potion", "meal"] and not _consumable_ready()'))
	for fn in ["_use_bandage", "_use_cooked_meat"]:
		var body := src.substr(src.find("func " + fn))
		check(fn + " GCD gate before bag remove",
			body.find("not _consumable_ready()")
			< body.find("_bag.remove("))

	print("test_heal_slots: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
