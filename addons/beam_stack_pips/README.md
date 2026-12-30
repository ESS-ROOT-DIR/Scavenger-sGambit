# beam_stack_pips

A stack-count readout with no words: a row of pooled glowing
orbs over a target, one lit per stack.

- Caller calls `show_stacks(at, stacks)` every tick while the
  effect runs; pips self-hide `hold_seconds` (default 0.3)
  after the last call, so decay reads as pips going out.
- Bounded: `max_pips` meshes (default 5), built once.
- Caller config via vars before entering the tree or
  `configure(opts)` any time: `max_pips`, `hold_seconds`,
  `spacing`, `pip_radius`, `color`, `emission_energy`.
  Junk values keep the current setting; junk set
  directly on the vars sanitizes on build (cap
  bounded 1..64, bad hold falls back to the
  default, geometry stays positive). A non-finite
  target feed is ignored, last honest row holds.
- `lit_count()` and `clear()` for readout and teardown.
- Pausable by default so a pause does not hide pips while
  stacks stay frozen; override `process_mode` if unwanted.

Install: copy the folder, one preload + one instance.
Tested by `tests/test_beam_stack_pips.gd`.

Junk is inert, never a script error: huge spacing/
radius/hold/emission/target clamp finite, NAN color
channels read shipped, a NAN hold self-hides, and
lit count never exceeds the built row.

Round 139: beam pips junk values are inert
(Variant entry points, configure keys
normalize, junk stacks
read dark, Vector2/int targets land).

Round 178: beam pips junk second pass is inert
(string/container config, stacks, and delta
land, array/dict/wrapped color and target
shapes land, string color keeps current).
