# Round 130: match perf patch

Claude patch rook-match-perf.patch from the stash,
built on 51d4ea4, applied clean 2026-12-22.

- VfxPool burst writes particle amount only when it
  changes; writing amount can rebuild the buffer.
- Rival Orby tracers share one mesh and material
  instead of building both per shot.
- Companion beeps synthesize each distinct note once
  and replay from cache; stream shape unchanged.
- Matches cap phones at 60 fps to limit heat, prior
  cap restored on exit so the farm is unchanged.

One fix on apply: as written the cap forced 60 even
when the player's own frame setting was 30, raising
Micheal's cap in matches. Now only uncapped Max (or
above 60) is pulled down to 60; a 30/60 setting is
never raised, and exit restores only if the cap we
set is still in place. Beep playback also guards
inside-tree so an orphan call cannot error.

Pin tests/test_overnight_round130_1219.gd 7/7.
Manifest row added.

Phone verdict owed: match heat and frame feel at
his 30 setting unchanged, Max setting capped 60 in
match and restored on farm, Orby tracer and beeps
read and sound the same.
