# Team Synergy Toolkit

Dispatch for the inherent class synergies (Atlas shield
leap, Vesta heal, Artemis cover trap, Zephyr grapple peel,
Vulcan blast peel, Merlin frost peel, Lilith backstab peel,
Wukong roundhouse peel, Hyperion light peel), moved
verbatim from main.gd at the exact shipped numbers:
protected-ally window 12s, Atlas landing shield/slam
7.5m/18/stun 1, Vesta heal 20% + bubble, peel radii,
damage, stuns, slows, and knockbacks per class, decision
tick throttled to 4 Hz with cooldowns and the Atlas leap
timer running every call. The class-kit leap landing slam
(foes only, never a shield on the target) rides the same
leap timer here.

Install: one preload line in the caller.

```gdscript
const TeamSynergyToolkit := preload("res://addons/team_synergy_toolkit/team_synergy_toolkit.gd")
```

Use: `TeamSynergyToolkit.tick(delta, state, hooks)` once
per frame. Pure policy stays with the caller: which ally,
which action, and what cooldown arrive as hooks
(`synergy_for`, `ally_side`, `pick_ally`,
`is_friend_disposition`, `disposition`), along with the
world (`player` / `player_health` callables, shared
`rivals` / `creatures` arrays, `stealthed`, `ring`,
`burst`, `beam`, `ground`, `foe_candidates`) and the
numbers the caller owns (`atlas_shield`, `vesta_heal_frac`,
`vesta_bubble`, rope-trap slow/time/radius). `state`
carries `started` / `run_over` / `revealed` in and
`tick_left` in and out; the caller syncs the float. Cache
the hooks dictionary; the per-frame tick must not allocate
it. Missing hooks render inert. No autoload, no reach into
main or game data. Remove the preload and the caller's
thin dispatch to uninstall; synergies stop firing.

Pin: `tests/test_team_synergy_toolkit.gd`. Policy stays
pinned in `tests/test_team_synergy.gd`.
