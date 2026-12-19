# Damage Reaction Toolkit

Everything that happens after a body takes damage, moved
verbatim from main.gd: scoreboard first, the status-tick
early out (bleed/poison ticks break stealth only, and
Fan-of-Bats bleed never breaks the stealth it entered),
stealth breaks on damage dealt or taken (relic and fan
hits exempt), seasonal aggro, player retaliation (Atlas
back-attack only at 3x fresh damage scale with max bleed
and one slow stack, 8s ICD stamped only when the counter
connects so a range whiff never burns it, body facing
never camera, friendly attackers never countered,
Wukong any facing even mid-cooldown, Widowmaker dagger
at 2x; every counter carries the retaliation flag and
narrows to the attacker alone), rival monk retaliation,
phantom lifesteal (15%/30% vs bats, fan doubled to
30%/60%), Blood Pact, Wukong melee slow, knockback with
the Gatebreaker greatsword doubling, hit feedback
(blood, flinch, flash, squash, popup, sound), and the
player relic hit procs: Static Core / Arc Staff chain
(4 bounces, 5 with Storm Ledger, plus leveled extra
targets, 8 down to 5 damage), Crit Explosion 16,
Stormglass slow, Crit Cascade dash refresh, Deadeye
slow, Tempest Heart every fifth hit. Rival relic hit
procs dispatch back out as a hook; their plans live in
the rival_relic_procs addon.

Install: one preload line in the caller.

```gdscript
const DamageReactionToolkit := preload("res://addons/damage_reaction_toolkit/damage_reaction_toolkit.gd")
```

Use: `DamageReactionToolkit.react(amount, hit, body,
state, hooks)` from the damaged-signal handler. State
carries `started` / `run_over` / `class_id` /
`facing_yaw` (player body facing); the caller syncs it
around the call. Hooks carry fresh `damage_scale` and
`is_friendly` so retaliation never rides a stale swing
scale or counters a friend. The caller is the
`host` hook: `atlas_retaliate_until`,
`atlas_retaliate_pending_until`, and `tempest_hits`
meta stay on it, exactly where they lived before the
extraction. Rival and creature arrays arrive by
reference; player and player attacker arrive as
callables so the cached hooks never go stale. Cache the
hooks and state dictionaries; damage events must not
allocate them. Missing hooks render inert. No autoload,
no reach into main or game data. Remove the preload and
the caller's thin dispatch to uninstall; damage lands
with no reaction.

Pin: `tests/test_damage_reaction_toolkit.gd`.
