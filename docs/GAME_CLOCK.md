# Game Clock

Gameplay cooldowns read the game clock, never wall
time (overnight round seven, 2026-12-19). Before
this, every deadline read `Time.get_ticks_msec`, so
pausing expired class jump cooldowns (leap, frost
nova, big bomb, shadow step, Hyperion flash),
Merlin phase, charm, stab window, rocket speed,
fire trail, dash buffer, Atlas retaliation ICD,
aggro, synergy ally windows, talk bubbles, beam
stack decay, orbit phase, and the consumable GCD
straight through the pause panel.

`addons/game_clock/game_clock.gd` is the one clock:
deadlines are `GameClock.now() + seconds`, and the
match ticks it beside `elapsed` only while live and
unpaused. Pause freezes it. It is monotonic for
the session and never rewound; a fresh run clears
its cooldown metas instead. Cooldowns also freeze
through act transitions and the relic panel, since
the match is not live then.

Real-world clocks stay real on purpose: crops,
tend/water tab-out completion, meals, elixirs, ads,
weekly reset, the transition build budget and 5s
countdown, haptics throttle, navigator repath
throttle (expiry in pause just allows one repath
on resume), and cartridge blink/pulse.

Pin: `tests/test_game_clock_pause_1219.gd`.
Eyes: `docs/shots/game_clock_pause.png`, leap arc
half after a real pause wait.
