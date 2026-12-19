extends SceneTree
## Seed split QoL: the match/run seed is its own saved
## field. Picking a run seed never rewrites world_seed
## (weekly friendships/nemesis cycle + prestige gift seed),
## and a legacy save without run_seed still loads.
const Meta := preload("res://game/meta.gd")
const RunConfig := preload("res://game/run_config.gd")
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var meta = Meta.new()
	meta.apply_parsed({"world_seed": 424242, "run_seed": 123456}, 777)
	check(int(meta.get("run_seed") if meta.get("run_seed") != null else -1) == 123456,
		"run_seed loads from save")
	check(meta.world_seed == 424242,
		"world_seed untouched by run_seed load")
	var saved: Dictionary = meta.to_dict()
	check(int(saved.get("run_seed", 0)) == 123456,
		"run_seed serializes")
	check(int(saved.get("world_seed", 0)) == 424242,
		"world_seed serializes separately")
	# Changing the run seed (matches screen pick) leaves
	# the world/weekly seed exactly where it was.
	meta.set("run_seed", 999999)
	check(meta.world_seed == 424242,
		"run seed pick never rewrites world seed")
	# Legacy save: no run_seed key, loads as 0 (main falls
	# back to world_seed), world seed intact.
	var legacy = Meta.new()
	legacy.apply_parsed({"world_seed": 555555}, 777)
	check(int(legacy.get("run_seed") if legacy.get("run_seed") != null else -1) == 0,
		"legacy save run_seed defaults zero")
	check(legacy.world_seed == 555555,
		"legacy world seed intact")
	# Shareable code round-trips the run seed players copy.
	var code := RunConfig.seed_code(123456)
	check(RunConfig.parse_seed_code(code) == 123456,
		"seed code round-trips run seed")
	check(RunConfig.parse_seed_code("!!bad!") == -1,
		"bad seed code refused")
	check(RunConfig.parse_seed_input("123456") == 123456,
		"decimal seed input parses")
	check(RunConfig.parse_seed_input(code) == 123456,
		"code seed input parses same seed")
	check(RunConfig.parse_seed_input(" 42 ") == -1,
		"out of range seed input refused")
	check(RunConfig.parse_seed_input("hello!") == -1,
		"junk seed input refused")
	# New Game wipe clears both seeds.
	meta.wipe(31337, false)
	check(int(meta.get("run_seed") if meta.get("run_seed") != null else -1) == 0,
		"wipe clears run seed")
	print("failures: ", failures)
	quit(1 if failures else 0)
