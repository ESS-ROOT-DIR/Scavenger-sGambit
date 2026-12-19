extends SceneTree
var f := 0
func ok(c: bool, n: String) -> void:
	print(("PASS " if c else "FAIL ") + n)
	if not c: f += 1
func _init() -> void:
	var CW = load("res://game/class_weapons.gd")
	for cls in CW.LINES:
		ok(CW.LINES[cls].size() == 3, cls + " weapon 3 tiers")
		for wid in CW.LINES[cls]:
			ok(ResourceLoader.exists("res://data/recipes/%s.tres" % wid), wid + " recipe")
		ok(CW.ARMOR_LINES[cls].size() == 2, cls + " armor 2 tiers")
	print("failures: ", f)
	quit(f)
