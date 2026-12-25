# game_clock

Pause-frozen game clock: the one clock gameplay cooldowns and
deadlines read. It advances only when the game ticks it, live
and unpaused, so pausing pauses every cooldown with it instead
of letting wall time expire them through the pause panel.

- `GameClockToolkit.now()` current game time, seconds.
- `GameClockToolkit.tick(delta)` advance; call only while live
  and unpaused. Bad deltas move nothing.
- `deadline(seconds)`, `remaining(until)`, `ready(until)` for
  cooldown deadlines in game time. A NaN duration fails
  closed as an infinite deadline, never instantly ready;
  `remaining(NAN)` is inf, agreeing with `ready(NAN)` false.
  A tick that would overflow `now()` to inf moves nothing.
- Monotonic per session, never rewound; a fresh run clears its
  cooldown state instead of rewinding time.
- Real-world clocks stay real by caller choice: anything that
  must run while paused reads wall time instead.

Install: copy the folder, one preload line per caller, no
autoload. Tested by `tests/test_game_clock.gd`.
