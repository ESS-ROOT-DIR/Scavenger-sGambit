extends SceneTree
var f := 0
func ok(c: bool, n: String) -> void:
	print(("PASS " if c else "FAIL ") + n)
	if not c: f += 1
func _init() -> void:
	var main := FileAccess.get_file_as_string("res://game/main.gd")
	var bul := FileAccess.get_file_as_string("res://data/skills/bulwark.tres")
	var auto := FileAccess.get_file_as_string("res://game/auto_levels.gd")
	ok('return 20.0 if class_id == "mage" else 0.0' in auto, "mage latent 20 merlin only")
	ok('10.0 if _class_id == "shield" else 15.0' in main, "shield refill10 mage15")
	ok('"shield": 50.0' in bul, "bulwark 50")
	var H = load("res://addons/combat/health.gd")
	var h = H.new()
	root.add_child(h)
	h.max_health = 100; h.health = 100; h.add_shield(20)
	h.take_hit({"damage": 15.0, "kind": "blunt", "mode": "melee", "team": "wild"})
	ok(h.health == 100.0 and h.shield == 5.0, "absorb before hp")
	h.shield = 0
	h.armor = 99
	h.take_hit({"damage": 10.0, "kind": "blunt", "mode": "melee", "team": "wild"})
	ok(h.health == 99.0, "min1 poke after bubble")
	print("failures: ", f)
	quit(f)
