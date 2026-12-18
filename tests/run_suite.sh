#!/usr/bin/env bash
# Runner truth gate: one runner for local and CI, so the gate
# Micheal's machine proves is the gate CI enforces.
#
# A run is green only when ALL of these hold:
#   exit code 0 (timeout is its own red, never ignored)
#   PASS count exactly equals tests/suite_floor.txt
#     (below = silent skip, above = stale floor; raise the
#      floor in the same landing that adds checks)
#   FAIL count 0
#   SCRIPT ERROR / Parse Error count 0
#   engine ERROR count 0 outside the exit-leak allowlist
#   summary line "failures: 0" present exactly once
#     (proof the suite reached its end)
#
# Usage:
#   GODOT=/path/to/godot bash tests/run_suite.sh
#   GODOT=/path/to/godot bash tests/run_suite.sh --self-test
#   GODOT=/path/to/godot bash tests/run_suite.sh --pin tests/test_x.gd
#
# --self-test runs the positive controls in
# tests/truth_fixtures/: one truthful green and six ways a
# run can lie (fail, script error, forged PASS, silent skip,
# error noise, hang). The gate must call every lie red.
# A gate that has never been seen to fail proves nothing.
set -u
cd "$(dirname "$0")/.." || exit 2
GODOT="${GODOT:-godot}"
FLOOR="$(tr -d '[:space:]' < tests/suite_floor.txt)"

# Exit-leak noise from the dummy renderer / ObjectDB at
# shutdown. Everything else with ERROR: is a real defect
# until proven otherwise and named here on purpose.
ALLOW_ERROR='RID allocations of type|resources still in use at exit|Pages in use exist at exit|ObjectDB instances were leaked'

# verdict <log> <exit_code> <expected_passes> [pin] ; echoes
# reasons, returns 0 only for a truthful green. Pin mode
# accepts the summary spellings pins actually use; scaffold
# mode demands exactly "failures: 0" once.
verdict() {
	local log="$1" code="$2" expected="$3" mode="${4:-strict}" red=0
	local passes failures script_errors parse_errors errors summaries
	passes=$(grep -cE '^PASS ' "$log" || true)
	failures=$(grep -cE '^FAIL ' "$log" || true)
	script_errors=$(grep -c 'SCRIPT ERROR' "$log" || true)
	parse_errors=$(grep -c 'Parse Error' "$log" || true)
	errors=$(grep -E '^ERROR:' "$log" | grep -cvE "$ALLOW_ERROR" || true)
	if [ "$mode" = pin ]; then
		summaries=$(grep -cE 'failures:? 0$| 0 FAIL$' "$log" || true)
	else
		summaries=$(grep -cE '^failures: 0$' "$log" || true)
	fi
	echo "  exit=$code passes=$passes/$expected failures=$failures script_errors=$script_errors parse_errors=$parse_errors errors=$errors summary=$summaries"
	if [ "$code" -eq 124 ]; then echo "  RED timeout: run wedged"; red=1;
	elif [ "$code" -ne 0 ]; then echo "  RED exit code $code"; red=1; fi
	if [ "$passes" -ne "$expected" ]; then
		echo "  RED executed count $passes != exact floor $expected"; red=1; fi
	if [ "$failures" -ne 0 ]; then echo "  RED $failures FAIL lines"; red=1; fi
	if [ "$script_errors" -ne 0 ]; then echo "  RED script errors"; red=1; fi
	if [ "$parse_errors" -ne 0 ]; then echo "  RED parse errors"; red=1; fi
	if [ "$errors" -ne 0 ]; then echo "  RED non-allowlisted engine errors"; red=1; fi
	if [ "$summaries" -ne 1 ]; then
		echo "  RED clean summary x$summaries, want exactly 1"; red=1; fi
	return $red
}

# run_script <script> <timeout_s> <log> ; echoes exit code.
run_script() {
	local script="$1" limit="$2" log="$3"
	XDG_DATA_HOME="$(mktemp -d)" timeout "$limit" "$GODOT" \
		--headless --fixed-fps 60 -s "$script" >"$log" 2>&1
	echo $?
}

self_test() {
	local bad=0 name script want code log
	# name:fixture:want_green(1/0) ; every fixture claims 2.
	for spec in \
		"good:good:1" \
		"deliberate-fail:deliberate_fail:0" \
		"deliberate-error:deliberate_error:0" \
		"forged-pass:forged_pass:0" \
		"silent-skip:silent_skip:0" \
		"error-noise:error_noise:0" \
		"hang:hang:0"
	do
		name="${spec%%:*}"; rest="${spec#*:}"
		script="${rest%%:*}"; want="${rest##*:}"
		log="$(mktemp)"
		code=$(run_script "tests/truth_fixtures/$script.gd" 15 "$log")
		echo "control $name (want $([ "$want" = 1 ] && echo green || echo RED)):"
		if verdict "$log" "$code" 2; then got=1; else got=0; fi
		if [ "$got" -ne "$want" ]; then
			echo "  CONTROL FAILED: gate called $name $([ "$got" = 1 ] && echo green || echo red)"
			bad=1
		else
			echo "  control ok"
		fi
		rm -f "$log"
	done
	if [ "$bad" -ne 0 ]; then
		echo "runner truth gate SELF-TEST FAILED"
		return 1
	fi
	echo "runner truth gate self-test: 1 green + 6 red controls all called right"
	return 0
}

case "${1:-}" in
	--self-test)
		self_test ;;
	--pin)
		# One pin file, same truth rules, its own PASS count
		# is reported but only failures/errors/exit gate it:
		# pins print their own totals, there is no floor file
		# per pin yet (named gap in docs/TESTING.md).
		log="$(mktemp)"
		code=$(run_script "${2:?pin path required}" 180 "$log")
		cat "$log"
		passes=$(grep -cE '^PASS ' "$log" || true)
		echo "pin $2:"
		verdict "$log" "$code" "$passes" pin ;;
	"")
		self_test || exit 1
		log="$(mktemp)"
		code=$(run_script tests/test_scaffold.gd 180 "$log")
		echo "scaffold suite (exact floor $FLOOR):"
		if ! verdict "$log" "$code" "$FLOOR"; then
			grep -E '^FAIL |SCRIPT ERROR|Parse Error' "$log" || true
			grep -E '^ERROR:' "$log" | grep -vE "$ALLOW_ERROR" | head -20 || true
			tail -15 "$log"
			echo "scaffold suite RED"
			exit 1
		fi
		blog="$(mktemp)"
		XDG_DATA_HOME="$(mktemp -d)" timeout 60 "$GODOT" --headless \
			--fixed-fps 60 --quit-after 180 -- --seed=ABC234 --act=2 \
			>"$blog" 2>&1
		bcode=$?
		berrors=$(grep -E '^ERROR:' "$blog" | grep -cvE "$ALLOW_ERROR" || true)
		echo "boot main scene: exit=$bcode errors=$berrors"
		if [ "$bcode" -ne 0 ] || [ "$berrors" -ne 0 ] \
			|| grep -qE 'SCRIPT ERROR|Parse Error' "$blog"; then
			cat "$blog"
			echo "boot RED"
			exit 1
		fi
		echo "suite GREEN: $FLOOR PASS exact, boot clean" ;;
	*)
		echo "unknown arg: $1" >&2; exit 2 ;;
esac
