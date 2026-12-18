extends SceneTree
## Weekly season reset truth, standalone.
const Reset := preload("res://game/weekly_season_reset.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _meta() -> Dictionary:
	return {"world_seed": 4242, "shards": 500, "unbanked_shards": 40,
		"gold": 900, "gems": 12, "unlocks": ["class_climber"],
		"farm_plots": [{"state": "half"}], "heirlooms": {"dagger": 3},
		"owned_cartridges": {"pond_hopper": 1}, "fish_log": {"koi": 2},
		"rival_state": {"Vex": {"disposition": "friendly", "friendship": 850}},
		"drafted_relics": ["blood_pact", "glass_cannon"]}
func _protected_ok(before: Dictionary, after: Dictionary) -> bool:
	for key in ["gold", "gems", "unlocks", "farm_plots", "heirlooms",
			"owned_cartridges", "fish_log"]:
		if JSON.stringify(after.get(key)) != JSON.stringify(before.get(key)):
			return false
	return true
func _init() -> void:
	var before := _meta()
	var due := Reset.apply(before, "season_3", "season_4")
	var after: Dictionary = due.meta
	check("shards clear only currency", after.shards == 0 and after.unbanked_shards == 0)
	check("everything else accumulates", _protected_ok(before, after))
	var fresh := true
	var kinds := {}
	for name in after.rival_state:
		if int(after.rival_state[name].friendship) != 0:
			fresh = false
		kinds[str(after.rival_state[name].disposition)] = int(kinds.get(str(after.rival_state[name].disposition), 0)) + 1
	check("friendships reroll zeroed", fresh)
	check("split 1 2 6 1 after reroll",
		kinds.get("friendly", 0) == 1 and kinds.get("neutral", 0) == 2
		and kinds.get("enemy", 0) == 6 and kinds.get("nemesis", 0) == 1, kinds)
	check("one relic kept with upgrade roll",
		int(due.kept_relic.count) == 1 and due.kept_relic.has("upgraded")
		and str(due.kept_relic.id) in before.drafted_relics)
	# Wipe-too-much positive control: clearing gold must fail.
	var bad := after.duplicate(true)
	bad["gold"] = 0
	check("wipe too much control fails protected", not _protected_ok(before, bad))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
