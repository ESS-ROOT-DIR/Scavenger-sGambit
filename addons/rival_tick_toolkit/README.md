# Rival Tick Toolkit

The per-frame rival update, moved verbatim from main.gd:
passive XP leveling with the auto-level table (HP, damage,
speed, and crit deltas land with the level), mobility
reapply, map-bound clamp, respawn timer (champion, nemesis,
and downed ally never respawn), Brain bias and portal drive
from act-constant caches, phase multipliers, center
preference from the 1-minute mark, predator hunt on a
wounded player, class speed and kite kits with the Artemis
rabbit bond, phase-invulnerable and stealth timers,
class-ability dispatch on its cooldown, label and weapon
refresh, then team synergy.

Install: one preload line in the caller.

```gdscript
const RivalTickToolkit := preload("res://addons/rival_tick_toolkit/rival_tick_toolkit.gd")
```

Use: `RivalTickToolkit.tick(delta, state, hooks)` from the
caller's rival tick. State carries `elapsed` / `act` /
`phase` / `run_serial` / `health` / `max_health` and
`rival_relics` (reassigned between acts, so it rides state,
never the cached hooks); the caller syncs it around the
call. Rival and spawn arrays arrive by reference in hooks;
the caller only clears and appends them. Policy (auto-level
table, Brain bias, phase multipliers, portal drive, rabbit
bond) arrives as hooks from game data, so the addon never
reaches into it. Cache the hooks and state dictionaries;
the per-frame tick must not allocate them. Missing hooks
render inert. No autoload, no reach into main or game data.
Remove the preload and the caller's thin dispatch to
uninstall; rivals stop leveling, respawning, and thinking.

Pin: `tests/test_rival_tick_toolkit.gd`.
