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
#   GODOT=/path/to/godot bash tests/run_suite.sh --all-pins [jobs]
#   bash tests/run_suite.sh --compliance [catalog_addons_dir]
#
# Compliance gate round154: default run self-checks
# docs/COMPLIANCE_MANIFEST.json against addons/ and the
# debt ratchet in tests/compliance_debt.txt (may only
# fall). --compliance with a catalog dir also runs the
# vendored checker at --debt-threshold=<ratchet>.
#
# --all-pins gates every pin in tests/pin_manifest.tsv
# (kind=pin) at its exact expected PASS count and timeout.
# The manifest lists every tests/*.gd exactly once: suite
# (gated by the default run), pin (gated here), shot and
# probe (display/perf tools, listed so nothing is silently
# ungated, never run headless). A new test file without a
# manifest row fails the scaffold coverage check.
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
	if [ "$mode" = pin ] && [ "$passes" -eq 0 ]; then
		# Summary-only pins print "name: N PASS, 0 FAIL"
		# with no PASS lines; the summary count is the
		# exact count the manifest gates.
		passes=$(grep -oE '[0-9]+ PASS' "$log" | tail -1 \
			| grep -oE '^[0-9]+' || true)
		passes="${passes:-0}"
	fi
	if [ "$mode" = pin ]; then
		# A summary FAIL count is red even when the pin
		# printed no FAIL lines.
		local summary_fails
		summary_fails=$(grep -oE '[0-9]+ FAIL$' "$log" \
			| tail -1 | grep -oE '^[0-9]+' || true)
		if [ -n "$summary_fails" ] && [ "$summary_fails" -gt 0 ]; then
			failures=$((failures + summary_fails))
		fi
	fi
	script_errors=$(grep -c 'SCRIPT ERROR' "$log" || true)
	parse_errors=$(grep -c 'Parse Error' "$log" || true)
	errors=$(grep -E '^ERROR:' "$log" | grep -cvE "$ALLOW_ERROR" || true)
	if [ "$mode" = pin ]; then
		summaries=$(grep -cE 'failures:? 0$|FAILURES:? 0$| 0 FAIL$' "$log" || true)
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
# The XDG dir is removed after every run: leaking one per
# run filled /tmp to 100% twice (2026-12-18).
run_script() {
	local script="$1" limit="$2" log="$3" xdg code
	xdg="$(mktemp -d)"
	XDG_DATA_HOME="$xdg" timeout "$limit" "$GODOT" \
		--headless --fixed-fps 60 -s "$script" >"$log" 2>&1
	code=$?
	rm -rf "$xdg"
	echo $code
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

# manifest_row <path> ; echoes "kind timeout expected".
manifest_row() {
	awk -F'\t' -v p="$1" '$1 == p {print $2, $3, $4}' \
		tests/pin_manifest.tsv
}

# all_pins <jobs> ; gate every kind=pin row at its exact
# expected PASS count. Reds print their FAIL/error lines.
all_pins() {
	local jobs="${1:-2}" work total=0 green=0 red=0 running=0
	local path kind limit expected note name
	work="$(mktemp -d)"
	while IFS="$(printf '\t')" read -r path kind limit expected note; do
		case "$path" in ''|'#'*) continue ;; esac
		[ "$kind" = pin ] || continue
		total=$((total + 1))
		name="$(basename "$path")"
		(
			code=$(run_script "$path" "$limit" "$work/$name.log")
			echo "$code" >"$work/$name.code"
			echo "$expected" >"$work/$name.expected"
			echo "$path" >"$work/$name.path"
		) &
		running=$((running + 1))
		if [ "$running" -ge "$jobs" ]; then
			wait -n || true
			running=$((running - 1))
		fi
	done < tests/pin_manifest.tsv
	wait
	for codefile in "$work"/*.code; do
		name="$(basename "$codefile" .code)"
		path="$(cat "$work/$name.path")"
		expected="$(cat "$work/$name.expected")"
		if verdict "$work/$name.log" "$(cat "$codefile")" \
				"$expected" pin >"$work/$name.verdict"; then
			green=$((green + 1))
		else
			red=$((red + 1))
			echo "RED pin $path"
			cat "$work/$name.verdict"
			grep -E '^FAIL |SCRIPT ERROR|Parse Error' \
				"$work/$name.log" | head -10 || true
			grep -E '^ERROR:' "$work/$name.log" \
				| grep -vE "$ALLOW_ERROR" | head -5 || true
		fi
	done
	rm -rf "$work"
	echo "all-pins: $green/$total green, $red red"
	[ "$red" -eq 0 ] && [ "$total" -gt 0 ]
}

case "${1:-}" in
	--compliance)
		if [ -n "${2:-}" ]; then
			python3 tests/compliance_gate.py --catalog "$2"
		else
			python3 tests/compliance_gate.py
		fi ;;
	--self-test)
		self_test ;;
	--all-pins)
		all_pins "${2:-2}" ;;
	--pin)
		# One pin file, same truth rules. Expected PASS
		# count and timeout come from the manifest when
		# the pin is listed; unlisted pins gate on
		# failures/errors/exit only and say so.
		pin="${2:?pin path required}"
		row="$(manifest_row "$pin")"
		if [ -n "$row" ]; then
			limit="$(echo "$row" | cut -d' ' -f2)"
			expected="$(echo "$row" | cut -d' ' -f3)"
		else
			echo "pin $pin not in manifest: no exact count gate"
			limit=180
			expected=""
		fi
		log="$(mktemp)"
		code=$(run_script "$pin" "$limit" "$log")
		cat "$log"
		if [ -z "$expected" ]; then
			expected=$(grep -cE '^PASS ' "$log" || true)
		fi
		echo "pin $pin:"
		verdict "$log" "$code" "$expected" pin ;;
	"")
		python3 tests/compliance_gate.py || exit 1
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
		bxdg="$(mktemp -d)"
		XDG_DATA_HOME="$bxdg" timeout 60 "$GODOT" --headless \
			--fixed-fps 60 --quit-after 180 -- --seed=ABC234 --act=2 \
			>"$blog" 2>&1
		bcode=$?
		rm -rf "$bxdg"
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
