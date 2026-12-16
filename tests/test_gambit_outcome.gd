extends SceneTree
## Gambit outcome pins, standalone.
## Run: godot --headless -s tests/test_gambit_outcome.gd

const Gambit := preload("res://game/gambit.gd")
const Outcome := preload("res://game/gambit_outcome.gd")
const SeasonClock := preload("res://game/season_clock.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _state(unbanked: int) -> Dictionary:
	var state := Gambit.new_state()
	state["unbanked"] = unbanked
	return state

func _init() -> void:
	var extract := Outcome.settle(_state(137), "extract")
	check("extract actually banks full unbanked, ends, no victory",
		extract["bank_delta"] == 137
		and extract["unbanked_after"] == 0
		and extract["run_ends"]
		and not extract["counts_as_victory"], extract)
	var death := Outcome.settle(_state(137), "death")
	check("death keeps all shards, season only wipe",
		death["lost"] == 0 and death["bank_delta"] == 137
		and death["lost"] + death["bank_delta"] == 137, death)
	var push := Outcome.settle(_state(100), "push")
	check("push actually adds 25 percent, run continues",
		push["unbanked_after"] == 125 and push["bank_delta"] == 0
		and not push["run_ends"], push)
	var victory := Outcome.settle(_state(80), "victory")
	check("victory banks all and counts",
		victory["bank_delta"] == 80
		and victory["counts_as_victory"], victory)
	check("unknown kind settles nothing",
		Outcome.settle(_state(50), "bogus")["bank_delta"] == 0)
	# Season featured act pays x1.5, others x1.0.
	var unix := 1767225600  # 2026-01-01 UTC, winter
	var featured := SeasonClock.featured_act(unix)
	check("featured act earn x1.5, other act x1.0",
		Outcome.featured_earn(10, unix, featured) == 15.0
		and Outcome.featured_earn(10, unix,
			(featured + 1) % 4) == 10.0)
	check("settle does not mutate caller state",
		_state(60)["unbanked"] == 60)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
