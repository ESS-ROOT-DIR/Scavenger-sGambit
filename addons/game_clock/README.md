# Game Clock Toolkit

The one clock gameplay cooldowns read:
`GameClock.now() + seconds` for every deadline,
`GameClock.tick(delta)` from the match while live
and unpaused. Pause freezes the clock, so class
jump cooldowns, phase, charm, retaliation ICD,
synergy ally windows, talk bubbles, orbit phase,
and the consumable GCD all wait out the pause
instead of expiring on wall time.

Monotonic per session, never rewound; a fresh run
clears its cooldown metas. Real-world clocks stay
real on purpose: crops, meals, elixirs, ads,
weekly reset, transition build budget, haptics
throttle, cartridge blink.

Install: one preload line per caller, no autoload.
