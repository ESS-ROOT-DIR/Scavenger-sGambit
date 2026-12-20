extends SceneTree
## Weekly reset farm protection through live meta apply, standalone.
const Meta := preload("res://game/meta.gd")
const SeasonClock := preload("res://game/season_clock.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	SeasonClock.set_spring_start(int(Time.get_unix_time_from_system()) - 8 * 86400)
	var meta = Meta.new()
	meta.world_seed = 4242
	meta.shards = 500
	meta.unbanked_shards = 40
	meta.gold = 900
	meta.gems = 12
	meta.fish_log = {"koi": 2}
	meta.food_stock = {"stew": 3}
	meta.unlocks = ["class_climber"]
	meta.farm_plots = [{"state": "half"}]
	meta.farm_storage = {"herb": 5}
	meta.farm_herbs = 9
	meta.season_week = "old_week"
	meta.rival_state = {"Vex": {"disposition": "friendly", "friendship": 850}}
	meta._apply_weekly_season()
	check("shards gone", meta.shards == 0 and meta.unbanked_shards == 0)
	check("gold gems survive", meta.gold == 900 and meta.gems == 12)
	check("fish log food unlocks survive",
		int(meta.fish_log.koi) == 2 and int(meta.food_stock.stew) == 3
		and meta.unlocks.has("class_climber")
		and str(meta.farm_plots[0].state) == "half" and int(meta.farm_storage.herb) == 5 and meta.farm_herbs == 9)
	var kinds := {}
	var zeroed := true
	for rival_name in meta.rival_state:
		kinds[str(meta.rival_state[rival_name].disposition)] = int(kinds.get(str(meta.rival_state[rival_name].disposition), 0)) + 1
		if int(meta.rival_state[rival_name].friendship) != 0: zeroed = false
	# Pre-prestige Mirror law: no named nemesis disposition,
	# the seventh enemy slot is the Mirror's archetype.
	check("dispositions reroll 1 2 7 mirror zeroed", zeroed
		and kinds.get("friendly", 0) == 1 and kinds.get("neutral", 0) == 2
		and kinds.get("enemy", 0) == 7 and kinds.get("nemesis", 0) == 0, kinds)
	# Wiped-item positive control.
	var bad_gold := 0
	check("wiped item control differs", bad_gold != meta.gold)
	# Idempotent same week.
	meta.shards = 77
	meta._apply_weekly_season()
	check("same week no rewipe", meta.shards == 77)
	SeasonClock.set_spring_start(0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
