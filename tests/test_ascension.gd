extends SceneTree
## Ascension pins, standalone. Tier 0 pinned against shipped
## numbers in meta.gd/main.gd/run_config.gd (read-only).
## Run: godot --headless -s tests/test_ascension.gd

const Ascension := preload("res://game/ascension.gd")
const Meta := preload("res://game/meta.gd")
const RunConfig := preload("res://game/run_config.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var t0 := Ascension.tier_table(0)
	check("tier 0 is identity",
		t0["enemy_hp_mult"] == 1.0 and t0["enemy_damage_mult"] == 1.0
		and t0["rival_eco_mult"] == 1.0 and t0["reward_mult"] == 1.0
		and t0["rival_sight_mult"] == 1.0)
	check("tier 0 aggression and tech rush match main.gd base",
		t0["rival_aggression"] == 0.75 and t0["tech_rush_sec"] == 60.0)
	var brain0 := Ascension.rival_brain_base(0)
	check("tier 0 rival brain base matches main.gd 55/25/25",
		brain0["u_farm"] == 55.0 and brain0["u_fight"] == 25.0
		and brain0["sight"] == 25.0 and brain0["tech_rush"] == 1.6)
	# Combined at tier 0 equals meta difficulty table exactly.
	var identity := true
	for d in 4:
		var c := Ascension.combined(d, 0)
		identity = identity \
			and absf(c["enemy_hp_mult"] - Meta.enemy_hp_mult(d)) < 0.001 \
			and absf(c["enemy_damage_mult"]
				- Meta.enemy_damage_mult(d)) < 0.001 \
			and absf(c["reward_mult"] - Meta.reward_mult(d)) < 0.001
	check("combined tier 0 equals meta difficulty table", identity)
	check("run_config phase table untouched reference",
		RunConfig.mult("day", "farm") == 1.4
		and RunConfig.mult("eclipse", "fight") == 2.5)
	# Positive controls: higher tier scales both ways.
	var t5 := Ascension.tier_table(5)
	check("tier 5 scales enemy and eco up",
		t5["enemy_hp_mult"] > 1.5 and t5["enemy_damage_mult"] > 1.3
		and t5["rival_eco_mult"] == 1.5, t5)
	check("tier 5 scales rewards up with pressure",
		t5["reward_mult"] == 1.75 and t5["shard_mult"] == 1.75)
	check("aggression rises to 0.95 at max tier, never past 1",
		absf(Ascension.tier_table(10)["rival_aggression"] - 0.95) < 0.001)
	check("tier clamps past max",
		Ascension.tier_table(99)["tier"] == Ascension.MAX_TIER
		and Ascension.tier_table(-3)["tier"] == 0)
	var mono := true
	for t in range(1, Ascension.MAX_TIER + 1):
		mono = mono and Ascension.tier_table(t)["enemy_hp_mult"] \
			> Ascension.tier_table(t - 1)["enemy_hp_mult"] \
			and Ascension.tier_table(t)["reward_mult"] \
			> Ascension.tier_table(t - 1)["reward_mult"]
	check("every tier strictly harder and richer", mono)
	# Unlock gating.
	check("no Hell victory, no ascension",
		Ascension.max_unlocked({}) == 0
		and Ascension.next_gate_text({}).contains("Hell"))
	var hell := {"hell_victories": 1, "prestige_tier": 0,
		"ascension_wins": {}}
	check("Hell victory opens ascension 1",
		Ascension.max_unlocked(hell) == 1)
	hell["ascension_wins"] = {"1": 1, "2": 1, "3": 1}
	check("prestige caps the climb at 2 without prestige",
		Ascension.max_unlocked(hell) == 2, Ascension.max_unlocked(hell))
	hell["prestige_tier"] = 2
	check("prestige raises cap, wins open tiers",
		Ascension.max_unlocked(hell) == 4)
	check("tier_unlocked reads the gate",
		Ascension.tier_unlocked(hell, 4)
		and not Ascension.tier_unlocked(hell, 5))
	# Serialize / clean / record.
	var state := {"ascension": 3, "ascension_wins": {"1": 2}}
	Ascension.record_win(state, 3)
	check("record_win increments tier wins",
		state["ascension_wins"]["3"] == 1)
	var parsed: Variant = JSON.parse_string(
		JSON.stringify(Ascension.serialize(state)))
	check("state survives JSON round trip",
		Ascension.clean(parsed)["ascension"] == 3
		and Ascension.clean(parsed)["ascension_wins"]["1"] == 2)
	var dirty := Ascension.clean({"ascension": 99,
		"ascension_wins": {"0": 5, "11": 5, "2": -1, "3": 2}})
	check("clean clamps tier and drops bad wins",
		dirty["ascension"] == Ascension.MAX_TIER
		and dirty["ascension_wins"] == {"3": 2}, dirty)
	check("clean of non-dict is tier 0 state",
		Ascension.clean(null)["ascension"] == 0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
