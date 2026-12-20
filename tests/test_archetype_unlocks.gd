extends SceneTree
## Archetype unlock pins, standalone.
## Run: godot --headless -s tests/test_archetype_unlocks.gd

const Unlocks := preload("res://game/archetype_unlocks.gd")
const Meta := preload("res://game/meta.gd")
const DifficultyGates := preload("res://game/difficulty_gates.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _row(rows: Array, id: String) -> Dictionary:
	for r in rows:
		if r["id"] == id:
			return r
	return {}

func _init() -> void:
	# Costs pinned against meta UNLOCKS, not copied numbers.
	var costs_ok := true
	for id in Unlocks.ARCHETYPES:
		var unlock_id := str(Unlocks.ARCHETYPES[id]["unlock_id"])
		if unlock_id != "" and unlock_id in Meta.UNLOCKS:
			costs_ok = costs_ok and Unlocks.cost_of(id) \
				== int(Meta.UNLOCKS[unlock_id]["cost"])
	check("costs single-sourced from meta UNLOCKS", costs_ok)
	check("gate table prices as schema stated",
		Unlocks.cost_of("climber") == 340
		and Unlocks.cost_of("bomber") == 550
		and Unlocks.cost_of("mage") == 910
		and Unlocks.cost_of("healer") == 1320
		and Unlocks.cost_of("phantom") == 1990
		and Unlocks.cost_of("monk") == 2360
		and Unlocks.cost_of("starfall") == 3000)
	var fresh := Unlocks.clean(null)
	var rows := Unlocks.rows(fresh, 0, [])
	check("free classes open at zero shards zero feats",
		_row(rows, "shield")["owned"]
		and _row(rows, "archer")["owned"])
	check("locked rows carry human reasons",
		str(_row(rows, "monk")["reason"]).contains("Hell")
		and str(_row(rows, "starfall")["reason"]).contains("Hell")
		and str(_row(rows, "climber")["reason"]).contains("340"))
	# Positive control: shards alone do NOT open feat gates.
	var rich := Unlocks.rows(fresh, 99999, [])
	check("shards alone do not open feat gates",
		not _row(rich, "monk")["can_unlock"]
		and not _row(rich, "starfall")["can_unlock"]
		and not _row(rich, "phantom")["can_unlock"]
		and _row(rich, "climber")["can_unlock"])
	# Positive control: feat + shards actually unlocks.
	var veteran := {"classes_won": ["mage"], "best_act": 4,
		"victories_by_tier": [1, 1, 1, 1]}
	var vrows := Unlocks.rows(veteran, 2360, [])
	check("feat plus shards unlocks Monk, Starfall needs 3000",
		_row(vrows, "monk")["can_unlock"]
		and _row(vrows, "starfall")["feat_met"]
		and not _row(vrows, "starfall")["can_unlock"]
		and _row(Unlocks.rows(veteran, 3000, []),
			"starfall")["can_unlock"]
		and _row(vrows, "phantom")["feat_met"])
	var bought := Unlocks.buy(veteran, 2360, [], "monk")
	check("buy outcome deducts exactly",
		bought["applied"] and bought["shards_after"] == 0
		and bought["unlock_id"] == "class_monk")
	check("buy refused without feat, reason human",
		not Unlocks.buy(fresh, 99999, [], "monk")["applied"])
	check("buy refused when poor",
		not Unlocks.buy(veteran, 10, [], "monk")["applied"])
	check("no provisional feats remain after ruling",
		rows.all(func(r: Dictionary) -> bool:
			return not r["provisional_feat"]))
	check("difficulty ladder gates two per tier",
		not _row(Unlocks.rows(fresh, 9999, []), "bomber")["can_unlock"]
		and _row(Unlocks.rows({"classes_won": [], "best_act": 0,
			"victories_by_tier": [1, 1, 0, 0]}, 9999, []),
			"mage")["can_unlock"]
		and _row(Unlocks.rows({"classes_won": [], "best_act": 0,
			"victories_by_tier": [1, 1, 0, 0]}, 9999, []),
			"healer")["can_unlock"]
		and _row(Unlocks.rows({"classes_won": [], "best_act": 0,
			"victories_by_tier": [1, 1, 1, 0]}, 9999, []),
			"phantom")["can_unlock"]
		and _row(Unlocks.rows({"classes_won": [], "best_act": 0,
			"victories_by_tier": [1, 1, 1, 0]}, 9999, []),
			"monk")["can_unlock"])
	# Difficulty walk derived from difficulty_gates.
	var drows := Unlocks.difficulty_rows(
		{"victories_by_tier": [1, 1, 0, 0]}, 1)
	check("difficulty walk Normal Hard Hell Nightmare derived",
		drows.size() == 4
		and drows[2]["name"] == DifficultyGates.TIERS[2]
		and not drows[2]["locked"] and drows[3]["locked"], drows)
	# Tamper clamping.
	var dirty := Unlocks.clean({"classes_won": ["mage", "junk", "mage"],
		"best_act": 99, "victories_by_tier": [1, -2, 0, 0, 9]})
	check("feat state tamper clamped",
		dirty["classes_won"] == ["mage"] and dirty["best_act"] == 5
		and dirty["victories_by_tier"] == [1, 0, 0, 0], dirty)
	var parsed: Variant = JSON.parse_string(JSON.stringify(
		Unlocks.serialize(veteran)))
	check("feat state round-trips",
		Unlocks.clean(parsed)["classes_won"] == ["mage"])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
