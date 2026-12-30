# countdown_ring

Animated countdown ring. Pure draw Control, no input,
no clock of its own: it cannot lie about the timer
because the caller feeds the real one.

- Add `CountdownRingToolkit` sized square (or full-rect).
- Feed `set_left(seconds_left, total_seconds)` every
  tick; the arc drains exactly with left/total.
- A gem rides the arc head; small gems mark each whole
  second for totals up to `MAX_TICK_SECONDS` (120).
- Recolor via the palette vars (`gold`, `gem`, `disc`
  and light partners); defaults are the shipped look.
- Fraction clamps to 0..1; junk totals floor safely.
- Endpoints land exact (empty is empty, full is
  full); NaN/inf-total feeds are ignored, so the
  last honest arc holds instead of snapping.

Install: copy the folder, one preload line.
Tested by `tests/test_countdown_ring.gd`.

Junk is inert, never a script error: NAN palette
channels read shipped and clamp, and a poisoned
fraction/total self-heals so honest feeds land.

Round 138: countdown ring junk values are inert
(Variant set_left, bool/string feeds hold the
arc, junk palette/state repair to shipped,
named colors honor, huge totals cap).

Round 177: countdown ring junk second pass
is inert (string/container feeds land,
array/dict/wrapped palette shapes land,
bool/junk feeds hold the last honest arc).
