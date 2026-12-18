extends SceneTree
## Rival glue toolkit pin (modular chunk 5,
## 2026-12-18): extraction from main.gd, no behavior
## change. Fixture roster/totals in, spawn/configure
## blocks out: archetype lookup, roster staleness,
## start weapons, body color, fresh relic drafting
## through hooks, merged totals, stat block, mobility
## gates, portal drive splits, missing-hook safety,
## main dispatch only.
const Toolkit := preload(
	"res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")

var failures := 0
var draft_seen: Array = []

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001

func _init() -> void:
	var roster: Array = [
		{"name": "Iris", "archetype": "shield", "hp": 140.0},
		{"name": "Mara", "archetype": "archer", "hp": 80.0},
		{"name": "Vex", "archetype": "climber", "hp": 90.0},
	]
	# Archetype lookup: in range exact, out is grunt.
	check("archetype at roster and grunt fallback",
		Toolkit.archetype_at(roster, 1) == "archer"
		and Toolkit.archetype_at(roster, 3) == "grunt"
		and Toolkit.archetype_at(roster, -1) == "grunt"
		and Toolkit.archetype_at([], 0) == "grunt")
	# Staleness: same bodies fresh, size or archetype
	# mismatch stale.
	check("roster stale size and archetype",
		not Toolkit.roster_stale(
			["shield", "archer", "climber"], roster)
		and Toolkit.roster_stale(["shield", "archer"], roster)
		and Toolkit.roster_stale(
			["shield", "mage", "climber"], roster)
		and not Toolkit.roster_stale([], []))
	# Inherent start weapons and spawn tint.
	check("start weapons player parity",
		Toolkit.start_weapon("archer") == "stone_dagger"
		and Toolkit.start_weapon("starfall") == "iron_chakram"
		and Toolkit.start_weapon("shield") == ""
		and Toolkit.start_weapon("grunt") == "")
	check("body color slot tint",
		Toolkit.body_color(0)
			== Color.from_hsv(0.1, 0.65, 0.95)
		and Toolkit.body_color(8)
			== Color.from_hsv(0.9, 0.65, 0.95))
	# Fresh relics: hooks draft per slot, rest excludes
	# owned, archetype reaches the policy hook.
	draft_seen.clear()
	var fresh: Array = Toolkit.fresh_relics(
		["a", "b", "c", "d"], roster, 2,
		func(i: int) -> int: return 700 + i,
		func(rest: Array, owned: Array, archetype: String,
				rng: RandomNumberGenerator) -> String:
			draft_seen.append([rest.size(), archetype,
				rng.seed])
			return str(rest[0]) if not rest.is_empty() else "")
	check("fresh relics draft per slot no duplicates",
		fresh == [["a", "b"], ["a", "b"], ["a", "b"]], fresh)
	check("fresh relics hooks see rest archetype seed",
		draft_seen.size() == 6
		and draft_seen[0] == [4, "shield", 700]
		and draft_seen[1] == [3, "shield", 700]
		and draft_seen[2] == [4, "archer", 701],
		draft_seen)
	check("fresh relics zero count and missing hooks",
		Toolkit.fresh_relics(["a"], roster, 0,
			func(i: int) -> int: return i,
			func(rest: Array, owned: Array,
					archetype: String,
					rng: RandomNumberGenerator) -> String:
				return "a") == [[], [], []]
		and Toolkit.fresh_relics(["a"], roster, 2,
			Callable(), Callable()) == [[], [], []])
	# Merged totals: auto parity plus 10 HP per level,
	# inputs never mutated.
	var relic_totals := {"max_health": 5.0,
		"move_speed": 0.1}
	var auto := {"move_speed": 0.05, "damage": 0.2}
	var merged := Toolkit.merged_totals(relic_totals, auto, 5)
	check("merged totals auto parity level hp",
		near(float(merged["max_health"]), 45.0)
		and near(float(merged["move_speed"]), 0.15)
		and near(float(merged["damage"]), 0.2)
		and relic_totals == {"max_health": 5.0,
			"move_speed": 0.1}
		and auto == {"move_speed": 0.05, "damage": 0.2},
		merged)
	check("merged totals level one no bonus",
		near(float(Toolkit.merged_totals({}, {}, 1)
			["max_health"]), 0.0))
	# Stat block: exact body configuration math.
	var block := Toolkit.stat_block(100.0, 1.5, 1.2,
		{"max_health_pct": 0.1, "max_health": 45.0,
			"damage": 0.2, "move_speed": 0.15,
			"crit_chance": 0.05},
		{"move_speed": 0.05}, 0.1,
		{"dash_bonus": 0.3, "kite_scale": 1.1})
	check("stat block hp damage speed crit bias",
		near(float(block["max_health"]), 210.0)
		and near(float(block["damage_scale"]), 1.4)
		and near(float(block["speed_scale"]), 1.15)
		and near(float(block["relic_move_speed"]), 0.1)
		and near(float(block["auto_move_speed"]), 0.05)
		and near(float(block["crit_chance"]), 0.15)
		and near(float(block["dash_bonus"]), 0.3)
		and near(float(block["kite_scale"]), 1.1), block)
	check("stat block hp floor and empty bias",
		near(float(Toolkit.stat_block(1.0, 1.0, 1.0,
			{}, {}, 0.0, {})["max_health"]), 10.0)
		and near(float(Toolkit.stat_block(50.0, 1.0, 1.0,
			{}, {}, 0.0, {})["kite_scale"]), 1.0))
	# Mobility gates: normal until class dash, class
	# jump rule at 5, climb climber/phantom only.
	var cds := {"shield": 3.0, "archer": 8.0,
		"climber": 0.5, "mage": 1.0, "phantom": 30.0,
		"monk": 2.0}
	var shield1 := Toolkit.mobility("shield", 1, 3.0, 3, 5,
		cds, 0.15, 0.8)
	var archer5 := Toolkit.mobility("archer", 5, 3.0, 3, 5,
		cds, 0.15, 0.8)
	var mage5 := Toolkit.mobility("mage", 5, 3.0, 3, 5,
		cds, 0.15, 0.8)
	var mage2 := Toolkit.mobility("mage", 2, 3.0, 3, 5,
		cds, 0.15, 0.8)
	var climber5 := Toolkit.mobility("climber", 5, 3.0, 3, 5,
		cds, 0.15, 0.8)
	var phantom4 := Toolkit.mobility("phantom", 4, 3.0, 3, 5,
		cds, 0.15, 0.8)
	var monk3 := Toolkit.mobility("monk", 3, 3.0, 3, 5,
		cds, 0.15, 0.8)
	var grunt3 := Toolkit.mobility("grunt", 3, 3.0, 3, 5,
		cds, 0.15, 0.8)
	check("mobility normal dash then class dash",
		near(float(shield1["dash_cooldown"]), 3.0)
		and near(float(archer5["dash_cooldown"]), 8.0)
		and near(float(climber5["dash_cooldown"]), 0.5)
		and near(float(grunt3["dash_cooldown"]), 3.0))
	check("mobility jump climb gates",
		bool(shield1["can_jump"])
		and not bool(shield1["can_climb"])
		and not bool(archer5["can_jump"])
		and not bool(mage5["can_jump"])
		and bool(mage2["can_jump"])
		and bool(climber5["can_climb"])
		and not bool(phantom4["can_climb"])
		and bool(shield1["can_dash"]))
	check("mobility monk swing archer cadence only",
		near(float(monk3["cooldown_override"]), 0.15)
		and near(float(shield1["cooldown_override"]), 0.0)
		and near(float(archer5["base_cooldown_mult"]), 0.8)
		and near(float(shield1["base_cooldown_mult"]), 1.0))
	# Portal drive: splits scale with roster, labels
	# carry mult/start, seed stable, index clamped.
	for spec in [[3, 1, 1, 1], [5, 2, 2, 1],
			[7, 3, 2, 2], [9, 4, 2, 3]]:
		var counts := {"eager": 0, "normal": 0,
			"reluctant": 0}
		var mults_ok := true
		for i in int(spec[0]):
			var drive := Toolkit.portal_drive(
				int(spec[0]), i, 4242)
			counts[str(drive["label"])] += 1
			mults_ok = mults_ok \
				and near(float(drive["start"]), 60.0) \
				and near(float(drive["mult"]),
					1.35 if drive["label"] == "eager"
					else 0.12 if drive["label"] == "reluctant"
					else 1.0)
		check("portal drive mults start %d rivals"
			% int(spec[0]), mults_ok)
		check("portal drive split %d rivals" % int(spec[0]),
			counts["eager"] == int(spec[1])
			and counts["normal"] == int(spec[2])
			and counts["reluctant"] == int(spec[3]), counts)
	check("portal drive seed stable index clamped",
		Toolkit.portal_drive(9, 4, 99)
			== Toolkit.portal_drive(9, 4, 99)
		and Toolkit.portal_drive(3, 99, 99)
			== Toolkit.portal_drive(3, 2, 99)
		and Toolkit.portal_drive(0, 0, 99)["label"] != "")
	# Isolation: no preloads reaching into the game.
	var addon_text := FileAccess.get_file_as_string(
		"res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")
	check("addon isolated no game preloads",
		"preload(" not in addon_text
		and "res://game/" not in addon_text)
	# Main dispatch only: no spawn/configure mass left.
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("main dispatches, addon owns rival glue",
		"RivalGlueToolkit.fresh_relics(pool" in main_text
		and "RivalGlueToolkit.roster_stale(" in main_text
		and "RivalGlueToolkit.stat_block(base_hp" in main_text
		and "RivalGlueToolkit.mobility(archetype" in main_text
		and "RivalGlueToolkit.portal_drive(_rivals.size()"
			in main_text
		and "Color.from_hsv(float(i + 1)" not in main_text
		and "order.append(\"eager\")" not in main_text
		and "\"starfall\": \"iron_chakram\"" not in main_text)
	print("failures: ", failures)
	quit(1 if failures else 0)
