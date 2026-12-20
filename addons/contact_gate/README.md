# Contact Gate

Per-foe hit interval for continuous contact damage,
added 2026-12-19 (overnight round eighteen).
Orbital blades hit every frame with no ICD, so DPS
scaled with the frame-cap setting; fire and
sanctuary zones dealt delta damage that Health
floored to 1 per frame, stacking per overlapping
zone. `advance(gate, delta)` ticks caller-owned
cooldowns down, `try_hit(gate, key, interval)`
admits one hit per interval per key. Player autos,
rival relic procs, and main's class zones share it.
No autoload; install is one preload line.
