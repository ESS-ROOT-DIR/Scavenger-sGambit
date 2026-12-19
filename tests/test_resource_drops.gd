extends SceneTree
const D := preload("res://game/resource_drops.gd")
func _init() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 42
	var checks := [
		D.DROPS["gold"][0]["id"] == "heart_of_mountain",
		D.DROPS["gold"][0]["chance"] < D.DROPS["gold"][1]["chance"],
		D.cartridge_pick(["a", "b"], rng) in ["a", "b"],
		D.cartridge_pick([], rng) == "",
		D.GEM_PURPOSE == "Cosmetics, convenience, cartridge unlocks, farm decor. Never power, never shards.",
		D.gold_payout("gold", rng) >= 80,
	]
	var fails := checks.count(false)
	print("resource drops pin: %d PASS %d FAIL" % [checks.size()-fails, fails])
	quit(1 if fails else 0)
