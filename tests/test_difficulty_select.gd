extends SceneTree
## Difficulty select row pins, standalone.
## Run: godot --headless -s tests/test_difficulty_select.gd

const Select := preload("res://game/difficulty_select.gd")
const DifficultyGates := preload("res://game/difficulty_gates.gd")
const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
const SeasonClock := preload("res://game/season_clock.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var fresh := Select.rows({"victories_by_tier": [0, 0, 0, 0],
		"now": SeasonClock.ANCHOR})
	check("ladder order and fresh locks",
		fresh.size() == 4 and fresh[0]["open"]
		and fresh[1]["locked"] and fresh[3]["locked"]
		and str(fresh[1]["gate"]).contains("Normal"))
	check("Nightmare locked before Hell clear",
		Select.rows({"victories_by_tier": [1, 1, 0, 0]})[3]["locked"]
		and not Select.rows(
			{"victories_by_tier": [1, 1, 1, 0]})[3]["locked"])
	# Current gates: Vulcan/Merlin beat Normal, Vesta/
	# Lilith beat Hard, Wukong/Hyperion beat Hell.
	check("archetype pairs per Micheal ruling",
		Select.archetypes_for_tier(0) == ["bomber", "mage"]
		and Select.archetypes_for_tier(1) == ["healer", "phantom"]
		and Select.archetypes_for_tier(2) == ["monk", "starfall"]
		and Select.archetypes_for_tier(3).is_empty())
	check("Wukong row tied to Hell beating_opens",
		"Wukong archetype" in Select.rows(
			{"victories_by_tier": [1, 1, 0, 0]})[2]["beating_opens"])
	check("beating Normal opens Hard plus pair",
		Select.rows({"victories_by_tier": [0, 0, 0, 0]})[0][
			"beating_opens"] == ["Hard difficulty",
			"Vulcan archetype", "Merlin archetype"])
	# Recommendation advances after clears.
	check("recommendation advances after a clear",
		Select.recommended_tier({"victories_by_tier": [0, 0, 0, 0]})
			== 0
		and Select.recommended_tier(
			{"victories_by_tier": [1, 0, 0, 0]}) == 1
		and Select.recommended_tier(
			{"victories_by_tier": [1, 1, 0, 0]}) == 2
		and Select.recommended_tier(
			{"victories_by_tier": [1, 1, 1, 1]}) == 3)
	var rec_rows := Select.rows({"victories_by_tier": [1, 0, 0, 0]})
	check("exactly one recommended row, cleared marked",
		rec_rows.filter(func(r: Dictionary) -> bool:
			return r["recommended"]).size() == 1
		and rec_rows[1]["recommended"] and rec_rows[0]["cleared"])
	# Single-source pins.
	check("labels pinned to difficulty_gates scaling",
		str(fresh[3]["label"]).contains("x%.2f"
			% DifficultyGates.scaling(3)["reward_mult"]))
	check("season tag pinned to season_clock",
		fresh[0]["season"] == SeasonClock.season_of(SeasonClock.ANCHOR)
		and fresh[0]["featured_act"]
			== SeasonClock.featured_act(SeasonClock.ANCHOR)
		and str(fresh[0]["season_tag"]).contains("spring"))
	var winter := Select.rows({"victories_by_tier": [0, 0, 0, 0],
		"now": SeasonClock.ANCHOR + 3 * SeasonClock.WEEK_SEC})
	check("winter season tag features Act 4",
		winter[0]["season"] == "winter"
		and winter[0]["featured_act"] == 4)
	var special := Select.special_rows()
	check("special rows Zephyr 340 Normal Hyperion Hell 3000",
		special[0]["cost"] == 340
		and special[1]["cost"] == 3000
		and str(special[1]["note"]).contains("Hell"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
