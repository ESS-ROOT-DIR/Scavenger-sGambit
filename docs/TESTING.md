# Testing: runner truth gate

One runner, local and CI, so the gate proven on the bench is
the gate CI enforces:

```
GODOT=/path/to/godot bash tests/run_suite.sh
GODOT=/path/to/godot bash tests/run_suite.sh --self-test
GODOT=/path/to/godot bash tests/run_suite.sh --pin tests/test_x.gd
```

## Green means all of it

- Exit code 0. Timeout (124) is its own red, never ignored.
- PASS count exactly equals `tests/suite_floor.txt`. Below is
  a silent skip; above is a stale floor. Raise the floor in
  the same landing that adds checks; never lower it to make
  a red run green. The floor lives in that one file only.
- Zero FAIL, zero SCRIPT ERROR, zero Parse Error.
- Zero engine `ERROR:` lines outside the exit-leak allowlist
  in the runner. Error noise is a defect until proven
  otherwise and named in the allowlist on purpose. (First
  catch: `get_meta(key, null)` still errors in Godot; 476
  lines of it hid inside a green suite.)
- Summary `failures: 0` exactly once: proof the suite
  reached its end instead of dying mid-section.
- Main scene boots clean under the same error rules.

## Positive controls

`--self-test` runs `tests/truth_fixtures/` before the suite,
every time, in CI too: one truthful green plus deliberate
fail, script-error section abort, forged PASS lines with a
nonzero exit, silent skip, engine error noise, and a hang
that prints a clean summary before wedging. The gate must
call the green green and every lie red. A check that only
ever passes is not a check.

## Named gap

There are 400+ `tests/test_*.gd` pin files; only the
scaffold suite is gated in CI. Pins are run by hand with
`--pin` (same truth rules, no per-pin floor yet). Wiring
every pin into CI needs a per-pin manifest with timeouts
and display needs (shots/probes), and fixing whatever red
that surfaces. Until then, a green scaffold is not proof
every pin is green, and nobody should claim it is.
