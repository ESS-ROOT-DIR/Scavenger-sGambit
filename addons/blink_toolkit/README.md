# blink_toolkit

Blink destination truth for a short teleport. A phasing blinker
passes through structures; a solid blinker cannot cross them.
Structures are footprint circles (Vector2 ground anchor + radius).

- `BlinkToolkit.dest(can_phase, from, dir, distance, anchors)`
  returns the destination, or `from` unchanged when blocked.
- Blocked only when the destination lands inside a footprint or
  the segment crosses one with both ends outside. Landing beside
  a structure never cancels.
- Starting inside and blinking out is an escape, never a trap.
- `footprint_radius` is caller config (default 4.0m).
- Pure geometry, no scene tree. Callers own distance, map clamp,
  terrain height, and which blinkers phase.

Install: copy the folder, one preload line per caller.
Tested by `tests/test_blink_toolkit.gd`.

Junk is inert, never NAN: junk distance/dir/from/
target clean or stay, distance and radius clamp
finite, NAN/negative radius reads shipped 4.0
(zero still disables footprints), NAN/INF anchors
are skipped and a real anchor still blocks.

Round 138: blink junk values are inert (Variant
entry points, explicit-bool phase, bool is not
a distance/radius, Vector3/int/packed anchors
block, junk containers drop).

Round 177: blink junk second pass is inert
(string/container distance and radius land,
vector shapes and single/keyed/wrapped/entry
anchors land, bool is not a number, phase
explicit bool only).
