# Player Autos/Orbitals Toolkit

Dispatch for the player's timed relic autos (Auto
Nova/Volley/Big Shot/Mortar/Mend/Snare/Lance, Cyclone
Sigil, Gravity Vortex), Stormcaller Crown, Orbiting
Blade Storm plus the companion familiar, and Zephyr's
Fan of Knives auto, at the exact shipped numbers:
proc rate (Overcharge doubles, mage 1.4x on timed
autos only), kept-relic behavior multipliers, stealth
hiding relic VFX but never the hits or sounds.

Install: one preload line in the caller.

```gdscript
const PlayerAutosToolkit := preload("res://addons/player_autos_toolkit/player_autos_toolkit.gd")
```

Use: `PlayerAutosToolkit.tick(player, state, hooks,
delta)` once per frame. The caller owns the player
body and match state: `state` carries the shared
`orbitals` / `pending_hits` arrays and `auto_timers`
dictionary by reference plus `orbital_shot`,
`orb_recoil`, `storm_timer`, and `shake` floats the
caller syncs back after the tick, and the
`companion` / `fan_unlocked` / `started` / `run_over`
/ `class_id` / `cam_yaw` / `max_health` /
`player_health` facts. `hooks` passes the world in:
`effect(name)`, `behavior(relic_id)` (scoped to that
relic only; level behavior never leaks build-wide),
`foe_candidates(player)`
(disposition gating stays the caller's call),
`stealthed()`, `set_suppress_relic_vfx(bool)`,
`burst(at, color, amount, speed)`, `ring(at, color,
radius)`, `make_blade()`, `make_familiar()`, `parent`,
`orbit_speed` / `orbit_radius` / `orbit_height`,
`heal_player(amount)`, `play(name)`, and
`play_at(name, at)`. Cache both dictionaries; the
per-frame tick must not allocate them. Missing hooks
render inert. No autoload, no reach into main or game
data. Remove the preload and the caller's thin
dispatch to uninstall; player autos and orbitals stop
firing.

Pin: `tests/test_player_autos_toolkit.gd`.
