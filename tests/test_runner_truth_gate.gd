extends SceneTree
## Runner truth gate pin: the gate must be able to fail.
## Positive controls live in tests/truth_fixtures/ and are
## exercised for real by `tests/run_suite.sh --self-test`
## (CI runs it before the suite). This pin holds the wiring:
## one runner, exact floor single source, no swallowed exit
## codes in CI, controls present, error noise gated.

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var runner := FileAccess.get_file_as_string(
		"res://tests/run_suite.sh")
	check("runner exists", runner.length() > 0)
	check("exact floor not at-least",
		'"$passes" -ne "$expected"' in runner
		and '-lt "$FLOOR"' not in runner)
	check("exit code and timeout gated",
		'"$code" -eq 124' in runner
		and '"$code" -ne 0' in runner)
	check("summary exactly once",
		'"$summaries" -ne 1' in runner)
	check("script parse fail gated",
		"SCRIPT ERROR" in runner
		and "Parse Error" in runner
		and "'^FAIL '" in runner)
	check("engine error noise gated allowlist named",
		"ALLOW_ERROR" in runner
		and "non-allowlisted" in runner)
	var floor_text := FileAccess.get_file_as_string(
		"res://tests/suite_floor.txt").strip_edges()
	check("floor single source int",
		floor_text.is_valid_int() and int(floor_text) > 0,
		floor_text)
	var ci := FileAccess.get_file_as_string(
		"res://.github/workflows/tests.yml")
	check("ci runs same runner self-test first",
		"tests/run_suite.sh" in ci)
	check("ci swallows no exit code",
		"|| true" not in ci)
	check("ci carries no second floor copy",
		floor_text not in ci)
	for fixture in ["good", "deliberate_fail",
			"deliberate_error", "forged_pass",
			"silent_skip", "error_noise", "hang"]:
		check("control fixture " + fixture,
			FileAccess.file_exists(
				"res://tests/truth_fixtures/"
				+ fixture + ".gd"))
	var main_text := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("summon owner meta guarded no error noise",
		'get_meta("summon_owner", null)' not in main_text
		and 'has_meta("summon_owner")' in main_text)
	var presets := FileAccess.get_file_as_string(
		"res://export_presets.cfg")
	check("fixtures never ship tests excluded",
		"tests/*" in presets)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
