# Testing: runner truth gate

One runner, local and CI, so the gate proven on the bench is
the gate CI enforces:

```
GODOT=/path/to/godot bash tests/run_suite.sh
GODOT=/path/to/godot bash tests/run_suite.sh --self-test
GODOT=/path/to/godot bash tests/run_suite.sh --pin tests/test_x.gd
GODOT=/path/to/godot bash tests/run_suite.sh --all-pins [jobs]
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
- The runner removes its XDG temp dir after every run.
  Leaking one per run filled /tmp to 100% twice.

## Positive controls

`--self-test` runs `tests/truth_fixtures/` before the suite,
every time, in CI too: one truthful green plus deliberate
fail, script-error section abort, forged PASS lines with a
nonzero exit, silent skip, engine error noise, and a hang
that prints a clean summary before wedging. The gate must
call the green green and every lie red. A check that only
ever passes is not a check.

## All pins gated: the manifest

`tests/pin_manifest.tsv` lists every `tests/*.gd` exactly
once with a kind:

- `suite`: the scaffold, gated by the default run at the
  exact floor.
- `pin`: gated headless by `--all-pins` at its exact
  expected PASS count and per-pin timeout. Summary-only
  pins (`name: N PASS, 0 FAIL`) gate on the summary count;
  a summary FAIL count is red even with no FAIL lines.
- `shot`: display screenshot tool, run by hand under xvfb,
  never headless.
- `probe`: perf/audit tool with no pass/fail contract.

A new test file without a manifest row fails the scaffold
coverage check (`test_pin_manifest.gd`) in the same landing,
so nothing is silently ungated. Expected counts are exact:
raise in the landing that adds checks, never lower to green
a red. Timeouts are a generous multiple of measured sweep
time; a timeout is a wedge, not a slow pass.

CI runs the scaffold gate on every push and `--all-pins 4`
nightly and on manual dispatch: hundreds of Godot runs is
too many Actions minutes for every push, and the coverage
check still fails fast on an unlisted pin.

First full sweep (2026-12-18): 427 pins run headless, 148
red by the first verdict logic, 98 still red under the
exact logic. Fixes landed in the same slice: stale pins
retargeted to where behavior lives now (toolkit addons,
9 cartridges, no floating word labels), summary/error-noise
pins normalized, hang pins un-wedged, and product bugs the
pins caught (heightmap build_step error spam after finish,
brick/paddle bounce velocity units, Merlin blink phase
overwritten every frame, silent dodge feedback). Timing
pins (nav lag, countdown tick, retaliation ICD) measure
wall time and can flake under CPU contention; rerun quiet
before calling them red.

## Behavior pins, text pins, and the ratchet (SG8-22)

A pin proves behavior by exercising it: instantiate the
scene or module, drive the real call, assert the observable
result. Reading shipped source as text and asserting a
substring is not proof of wiring or behavior. It passed for
months on `VfxPool` while main preloaded the script and
never instantiated it (fixed 2026-12-18: main bursts/rings
now land in the pool, proven in the real scene).

Text assertions are legitimate only when text is the
contract: docs alignment, export presets, absence of dev
tools, addon isolation (no reach into `res://game`), and
the manifest itself. Even then, pair them with a positive
control so a blind read cannot pass as a clean zero.

`tests/string_pin_budget.txt` is a ratchet over the total
text-assertion patterns (`.contains(` plus `in *_text`) in
`tests/test_*.gd`, counted by
`test_burst_apose_string_ratchet.gd` and the scaffold.
New pins add behavior checks, not text checks. Converting
a text pin to behavior lowers the budget in the same
landing. The budget never rises to green a red; if a slice
truly needs a new text-contract assertion, it converts at
least as many elsewhere in the same landing.
