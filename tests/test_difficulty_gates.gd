extends SceneTree
## Difficulty Diablo gate pins, standalone.
## Run: godot --headless -s tests/test_difficulty_gates.gd

const Gates := preload("res://game/difficulty_gates.gd")
const Meta := preload("res://game/meta.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	check("Diablo order Normal Hard Hell Nightmare",
		Gates.TIERS == ["Normal", "Hard", "Hell", "Nightmare"])
	var fresh := {"victories_by_tier": [0, 0, 0, 0]}
	check("fresh save Normal only",
		Gates.max_unlocked(fresh) == 0
		and Gates.unlocked(fresh, 0)
		and not Gates.unlocked(fresh, 1))
	check("gate text names the beat",
		Gates.gate_text(fresh) == "Hard unlocks: beat Normal.")
	var opened := Gates.record_victory(fresh, 0)
	check("beating Normal opens Hard",
		opened == 1 and Gates.max_unlocked(fresh) == 1)
	Gates.record_victory(fresh, 0)
	check("no skipping: Normal twice never opens Hell",
		Gates.max_unlocked(fresh) == 1)
	check("beating Hard opens Hell",
		Gates.record_victory(fresh, 1) == 2)
	check("beating Hell opens Nightmare",
		Gates.record_victory(fresh, 2) == 3
		and Gates.gate_text(fresh) == "All difficulties unlocked.")
	check("repeat victory opens nothing new",
		Gates.record_victory(fresh, 3) == -1)
	# Settings lock behavior.
	var rows := Gates.settings_rows({"victories_by_tier": [1, 0, 0, 0]}, 1)
	check("settings lists all tiers, locked marked",
		rows.size() == 4 and not rows[1]["locked"]
		and rows[2]["locked"] and rows[3]["locked"]
		and str(rows[2]["gate"]).contains("Hard"), rows)
	var refused := Gates.select({"victories_by_tier": [0, 0, 0, 0]}, 0, 3)
	check("locked selection refused, tier kept",
		not refused["applied"] and refused["tier"] == 0)
	check("unlocked selection applies",
		Gates.select({"victories_by_tier": [1, 1, 0, 0]}, 0, 2)["tier"]
			== 2)
	# Scaling: single-source enemy/reward, XP axis, farm untouched.
	var identity := true
	for t in 4:
		var s := Gates.scaling(t)
		identity = identity \
			and s["enemy_hp_mult"] == Meta.enemy_hp_mult(t) \
			and s["enemy_damage_mult"] == Meta.enemy_damage_mult(t) \
			and s["reward_mult"] == Meta.reward_mult(t) \
			and s["farm_mult"] == 1.0 and s["scope"] == "match"
	check("scaling single-sourced, farm never reflects", identity)
	check("tier 0 identity, Nightmare richest and hardest",
		Gates.scaling(0)["xp_mult"] == 1.0
		and Gates.scaling(3)["xp_mult"] == 2.5
		and Gates.scaling(3)["enemy_hp_mult"] > Gates.scaling(2)["enemy_hp_mult"]
		and Gates.scaling(3)["reward_mult"] > Gates.scaling(2)["reward_mult"])
	# Save index remap by name.
	check("old index remaps by name",
		Gates.old_to_new(0) == 0 and Gates.old_to_new(1) == 1
		and Gates.old_to_new(2) == 3 and Gates.old_to_new(3) == 2)
	# Serialize / clean.
	var parsed: Variant = JSON.parse_string(JSON.stringify(
		Gates.serialize({"victories_by_tier": [2, 1, 0, 0]})))
	check("record round-trips",
		Gates.clean(parsed)["victories_by_tier"] == [2, 1, 0, 0])
	check("dirty record clamped",
		Gates.clean({"victories_by_tier": [1, -5, 9, 0, 7]})["victories_by_tier"]
			== [1, 0, 9, 0]
		and Gates.clean(null)["victories_by_tier"] == [0, 0, 0, 0])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
