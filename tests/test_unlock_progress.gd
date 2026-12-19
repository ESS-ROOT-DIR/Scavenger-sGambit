extends SceneTree
## Unlock progress pins, standalone.
## Run: godot --headless -s tests/test_unlock_progress.gd

const Progress := preload("res://game/unlock_progress.gd")
const ArchetypeUnlocks := preload("res://game/archetype_unlocks.gd")
const DifficultyGates := preload("res://game/difficulty_gates.gd")
const HeroLevelGates := preload("res://game/hero_level_gates.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _row(view: Dictionary, id: String) -> Dictionary:
	for r in view["archetypes"]:
		if r["id"] == id:
			return r
	return {}

func _meta(wins: Array, shards: int) -> Dictionary:
	return {"victories_by_tier": wins, "classes_won": [],
		"best_act": 0, "shards": shards, "hero_level": 5,
		"owned": []}

func _init() -> void:
	var fresh := Progress.view(_meta([0, 0, 0, 0], 0))
	check("Zephyr 240 shards purchasable in Normal, nearest",
		not _row(fresh, "climber")["can_unlock"]
		and _row(Progress.view(_meta([0, 0, 0, 0], 240)),
			"climber")["can_unlock"]
		and _row(fresh, "climber")["cost"] == 240
		and fresh["nearest_unlock"] == "climber"
		and _row(fresh, "climber")["nearest"])
	check("Wukong locked before Nightmare clear, reason plain",
		not _row(fresh, "monk")["can_unlock"]
		and str(_row(fresh, "monk")["missing"]).contains("Nightmare"))
	var nightmare := Progress.view(_meta([1, 1, 1, 1], 800))
	check("Wukong open after Nightmare clear with shards",
		_row(nightmare, "monk")["can_unlock"]
		and _row(nightmare, "monk")["missing"] == "")
	var hell_only := Progress.view(_meta([1, 1, 1, 0], 9999))
	check("Wukong still locked after Hell only, shards no mask",
		not _row(hell_only, "monk")["can_unlock"]
		and str(_row(hell_only, "monk")["missing"])
			.contains("Nightmare"))
	# Nearest changes when a difficulty clears.
	var before := Progress.view(_meta([1, 0, 0, 0], 400))
	before["archetypes"] = before["archetypes"]
	var owned_climber := _meta([1, 0, 0, 0], 400)
	owned_climber["owned"] = ["climber"]
	var after_hard := _meta([1, 1, 0, 0], 400)
	after_hard["owned"] = ["climber"]
	check("nearest goal opens when Hard clears",
		Progress.view(owned_climber)["nearest_unlock"] == "bomber"
		and str(_row(Progress.view(owned_climber),
			"bomber")["missing"]).contains("Hard")
		and _row(Progress.view(after_hard),
			"bomber")["can_unlock"])
	# Single-source pins against the three tables.
	var single := true
	for row in fresh["archetypes"]:
		single = single and int(row["cost"]) \
			== ArchetypeUnlocks.cost_of(str(row["id"]))
	check("archetype costs pinned to archetype_unlocks", single)
	check("difficulty walk pinned to difficulty_gates",
		fresh["difficulties"].size() == DifficultyGates.TIERS.size()
		and fresh["next_difficulty_gate"]
			== DifficultyGates.gate_text(_meta([0, 0, 0, 0], 0)))
	check("skill gates pinned to hero_level_gates",
		fresh["skills_open"] == HeroLevelGates.open_at(5)
		and fresh["next_skill_gate"] == HeroLevelGates.next_gate(5)
		and fresh["next_skill_gate"]["level"] == 7)
	check("missing shards exact words",
		str(_row(Progress.view(_meta([1, 1, 0, 0], 100)),
			"bomber")["missing"]) == "Need 250 more shards.")
	check("next goal line actionable",
		Progress.next_goal_line(_meta([0, 0, 0, 0], 0))
			.contains("Zephyr")
		and Progress.next_goal_line(_meta([0, 0, 0, 0], 0))
			.contains("240"))
	var all_owned := _meta([1, 1, 1, 1], 0)
	all_owned["classes_won"] = ["mage"]
	all_owned["owned"] = ["climber", "bomber", "mage", "healer",
		"phantom", "monk", "starfall"]
	check("everything owned, no nearest",
		Progress.view(all_owned)["nearest_unlock"] == "")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
