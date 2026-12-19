extends SceneTree
## Weekly season reset pins, standalone.
## Run: godot --headless -s tests/test_weekly_season_reset.gd

const Reset := preload("res://game/weekly_season_reset.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _meta() -> Dictionary:
	return {"world_seed": 12345, "shards": 999,
		"rival_state": {"Vex": {"disposition": "friendly", "friendship": 900}}, "unbanked_shards": 50,
		"unlocks": ["class_climber", "class_monk"],
		"difficulty_unlocked_max": 3, "best_act": 4,
		"farm_plots": [{"crop": "herb", "stage": 2}],
		"heirlooms": {"dagger": 5},
		"owned_cartridges": {"pond_hopper": 2},
		"fish_log": {"ember_koi": 3}, "gold": 500, "gems": 7,
		"drafted_relics": ["blood_pact", "glass_cannon",
			"feather_step"]}

func _init() -> void:
	var same := Reset.apply(_meta(), "season_12", "season_12")
	check("same week actually no-ops",
		not same["due"] and same["meta"]["shards"] == 999)
	var due := Reset.apply(_meta(), "season_12", "season_13")
	check("due week zeroes shards, rerolls dispositions",
		due["due"] and due["meta"]["shards"] == 0
		and due["meta"]["unbanked_shards"] == 0
		and due["meta"]["rival_state"].size() == 10
		and due["meta"]["season_week"] == "season_13", due)
	var fresh_ok := true
	for name in due["meta"]["rival_state"]:
		if int(due["meta"]["rival_state"][name]["friendship"]) != 0:
			fresh_ok = false
	check("friendships actually zeroed", fresh_ok)
	var first := Reset.apply(_meta(), "", "season_0")
	check("first launch initializes, no reset",
		not first["due"] and first["meta"]["shards"] == 999
		and first["meta"]["season_week"] == "season_0")
	var offline := Reset.apply(_meta(), "season_12", "season_20")
	check("offline multiweek fires once at current cycle",
		offline["due"] and offline["cycle"] == 20
		and offline["meta"]["shards"] == 0)
	var before := _meta()
	var after: Dictionary = due["meta"]
	var protected_ok := true
	for key in ["unlocks", "difficulty_unlocked_max", "best_act",
			"farm_plots", "heirlooms", "owned_cartridges",
			"fish_log", "gold", "gems"]:
		if JSON.stringify(after[key]) != JSON.stringify(before[key]):
			protected_ok = false
	check("protected fields byte-identical", protected_ok)
	check("kept relic count exactly 1 with roll data",
		due["kept_relic"]["count"] == 1
		and due["kept_relic"]["id"] in before["drafted_relics"]
		and due["kept_relic"].has("upgraded"))
	check("friend/ability chances pending, not granted",
		due["pending"]["friend_present"]
		and due["pending"]["ability_upgrade"]
		and not after.has("friend_present_granted"))
	var again := Reset.apply(after, "season_13", "season_13")
	check("idempotent second apply same week no-op",
		not again["due"] and again["meta"]["shards"] == 0)
	check("deterministic same seed same kept relic",
		Reset.apply(_meta(), "season_12", "season_13")["kept_relic"]
		== due["kept_relic"])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
