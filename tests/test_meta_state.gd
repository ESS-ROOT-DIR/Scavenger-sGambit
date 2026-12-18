extends SceneTree
## Meta state umbrella pins, standalone.
## Run: godot --headless -s tests/test_meta_state.gd

const MetaState := preload("res://game/meta_state.gd")
const Gambit := preload("res://game/gambit.gd")
const RivalFarms := preload("res://game/rival_farms.gd")
const SeasonProgress := preload("res://game/season_progress.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var bundle := MetaState.fresh(4242)
	Gambit.earn(bundle["gambit"], 80, "act")
	bundle["prestige_record"]["victories"] = 3
	bundle["heirlooms"]["farm_storage"]["dagger"] = 5
	bundle["heirlooms"]["heirlooms"] = ["dagger"]
	bundle["ascension"] = {"ascension": 2, "ascension_wins": {"1": 1}}
	SeasonProgress.record(bundle["season_progress"],
		SeasonProgress.entry_for({}, 1700000000).get("week", 0) * 0
		+ 1700000000, "acts_cleared", 3)
	var saved := MetaState.serialize(bundle)
	var parsed: Variant = JSON.parse_string(JSON.stringify(saved))
	var back := MetaState.clean(parsed)
	check("round-trip preserves module states",
		back["gambit"]["unbanked"] == 80
		and back["prestige_record"]["victories"] == 3
		and back["heirlooms"]["farm_storage"]["dagger"] == 5
		and back["ascension"]["ascension"] == 2, back)
	check("round-trip stable second pass",
		MetaState.serialize(back) == MetaState.serialize(
			MetaState.clean(JSON.parse_string(
				JSON.stringify(MetaState.serialize(back))))))
	check("version stamped", back["version"] == MetaState.VERSION)
	# Locked seed dispositions restored, tampering rejected.
	var locked := RivalFarms.dispositions(4242, 0)
	var tampered: Dictionary = JSON.parse_string(JSON.stringify(saved))
	for name in tampered["rival_farms"]:
		tampered["rival_farms"][name]["disposition"] = "friendly"
		tampered["rival_farms"][name]["friendship"] = 999999
	var healed := MetaState.clean(tampered)
	var restored := true
	for name in locked:
		restored = restored and str(
			healed["rival_farms"][name]["disposition"]) == locked[name]
	check("locked-seed dispositions restored over tamper", restored)
	var capped := true
	for name in healed["rival_farms"]:
		capped = capped and int(
			healed["rival_farms"][name].get("friendship", 0)) <= 1000
	check("tampered friendship clamped to caps", capped)
	# Tamper clamping across modules (positive control).
	var dirty := {"version": 1, "world_seed": 4242,
		"gambit": {"unbanked": -500, "banked": 10, "remainder": 7.5},
		"prestige_record": {"victories": -3,
			"victories_by_difficulty": [1, -1, 999, 0, 5],
			"classes_won": ["shield", "shield"]},
		"ascension": {"ascension": 99,
			"ascension_wins": {"0": 5, "2": 1}},
		"heirlooms": {"farm_storage": {"dagger": 2, "junk": 9},
			"heirlooms": ["dagger", "junk"]},
		"junk_key": {"evil": true}}
	var cleaned := MetaState.clean(dirty)
	check("tampered save actually clamped",
		cleaned["gambit"]["unbanked"] == 0
		and cleaned["gambit"]["remainder"] < 1.0
		and cleaned["prestige_record"]["victories"] == 0
		and cleaned["ascension"]["ascension"] == 10
		and cleaned["heirlooms"]["farm_storage"] == {"dagger": 2}
		and not cleaned.has("junk_key"), cleaned)
	# Migration stub: v0 loose dict upgrades, garbage freshens.
	var v0 := MetaState.clean({"world_seed": 99,
		"gambit": {"unbanked": 5}})
	check("v0 save migrates into bundle",
		v0["version"] == MetaState.VERSION
		and v0["gambit"]["unbanked"] == 5
		and v0["rival_farms"].size() == 10)
	check("garbage clean is fresh bundle",
		MetaState.clean(null)["version"] == MetaState.VERSION
		and MetaState.clean("nope")["gambit"]["unbanked"] == 0)
	# Prestige count drives disposition reroll through umbrella.
	var prestiged := MetaState.fresh(4242)
	prestiged["prestige_gate"]["prestige_count"] = 1
	prestiged["prestige_gate"]["first_prestige_at"] = 1700000000
	prestiged["prestige_gate"]["last_prestige_at"] = 1700000000
	var pback := MetaState.clean(JSON.parse_string(
		JSON.stringify(MetaState.serialize(prestiged))))
	var expected := RivalFarms.dispositions(4242, 1)
	var matches := true
	for name in expected:
		matches = matches and str(
			pback["rival_farms"][name]["disposition"]) == expected[name]
	check("prestige reroll dispositions via umbrella", matches)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
