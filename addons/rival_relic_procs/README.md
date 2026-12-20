# Rival Relic Procs Toolkit

Plans plus dispatch for what a rival's drafted relics
do, at player-parity numbers: timed autos
(Stormcaller Crown, Auto Nova/Volley/Big Shot/Mortar/
Mend/Snare/Lance, Cyclone Sigil, Gravity Vortex), hit
procs (Blood Pact, Static Core, Crit Explosion,
Stormglass/Deadeye slows, Tempest Heart, Crit Cascade),
dash procs (Dash Nova/Aegis/Trail, Blink Strike), kill
procs (Feather Step, Bloodrush, Crimson Aegis,
Vampiric Swarm), Orbiting Blade Storm, Overcharge
proc rate, and the auto-level clocks that share
proc ids or shapes: starfall volley/bigshot and
mage nova armed by passive alone (deduped against
drafted relics, mage proc rate x1.4), climber Fan
of Knives, bomber fire trail zones, and the Revive
Grace decision for healer L10.

Install: one preload line in the caller. Owned relic
ids in, plan dictionaries out for the pure layer
(`tick_timers`, `hit_plan`, `dash_plan`, `kill_plan`);
the dispatch layer (`tick_all`, `fire_timed`,
`tick_orbitals`, `on_dashed`, `hit_procs`, `kill`,
`proc_hit`, `foes_in`, `owned_for`) applies the plans
on rival bodies. The caller owns bodies and match
state and passes its world in as a hooks dictionary:
`foe_candidates(rival)`, `disposition(rival)`,
`add_zone(zone)`, `auto_effect(arch, level, key)`,
`stealthed(body)`,
`burst(at, color, amount, speed)`, `ring(at, color,
radius)`, `make_blade()`, `parent`, `orbit_speed` /
`orbit_radius` / `orbit_height`, `ground(dest)`, and
`spawn_summon(at, team, owner)`. Missing hooks render
inert. No autoload, no reach into main or game data.
Remove the preload and the caller's thin dispatch to
uninstall; rivals fall back to stat-only relics.
