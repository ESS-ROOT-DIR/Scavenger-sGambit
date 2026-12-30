# AI

One brain drives a body by pressing the same controls a player does:
`move_input`, facing, jump, dash, crouch, and the `Attacker` child's
swings. Abilities apply to it exactly as they apply to hands. No
`class_name` and no autoload: preload `brain.gd` and add it as a child
named `Brain` of a motor body. `plugin.gd`/`plugin.cfg` are an empty
editor plugin shell; nothing registers in the editor.

- Exports: `behaviour` (`"hunt"`, `"flee"`, `"idle"`, `"gather"`) and
  `sight` (25 m). Everything else is plain fields the game sets:
  `enabled`, `owns_input` (false on the hero, so disabling leaves the
  player's input alone), `kite_scale`, `aggression` and
  `aggression_vs_player`, `engage_range`, `defend_radius`,
  `pickup_range`, `auto_gather`, `gather_types`, `recipes`,
  `craft_priority`, `must_have`, `heal_policy` (strongest first,
  `{id, below}` health fractions), `farm_interrupt`, team lists
  (`no_roll_teams`, `spared_teams`, `chase_dash_teams`),
  `level_provider`, dash chances, `secondary_cooldown_scale`, and
  `heal_mult_finder` (junk, non-finite, or negative reads neutral 1.0;
  zero is a real answer).
  The brain knows no item, team, or foe names; policy is data.
- World access is Callables the game wires: `target_finder` or
  `target_candidates` (raw facts the brain scores with its `w_*`
  weights), `resource_finder` or `resource_candidates`,
  `pickup_finder`, and `sees_finder` (unwired means range alone
  decides sight). Steering is direct, with jump/climb/crouch probes;
  a `Navigator` sibling, when present and `use_nav` is true, supplies
  steer points around walls. Target scans run at `think_interval`
  (0.1 s), staggered per body.
- Fight or farm is utility scoring: `u_fight`, `u_farm` (40 by
  default, farm-first by design), and `u_caution` bend the call, and
  hard rules enter as bonuses too large to tune away: point-blank
  threat, damage taken, a fight already joined, near loot, a heal in
  reach, low health. On top sits a farm-first hard gate: while
  something is farmable, the body is untouched, and the foe is beyond
  point blank (3 m), a spared-team or gearing body does not start a
  fight, except to finish a foe at low health inside 10 m.
- Gearing: while the `must_have` item is missing or the body is
  unarmed (natural weapons only) and something is farmable, threat
  alone does not start a fight; point blank or damage taken does.
  Crafting walks `craft_priority` for what the body lacks, saving
  ingredients for unbuilt gear before stacking consumables, behind an
  exact signature gate (bag, weapons, secondary, recipes, named skill
  gates) so an unchanged bag costs no recipe walk. A tool gate keeps
  bare fists off chop/mine nodes while other work exists, at a 25
  penalty rather than a wall so the eco-race can start. No projectile
  farms anything: tool choice excludes projectile weapons for every
  resource, herbs included, and farm swings go through
  `Attacker.attack_farm` at the effective-cooldown interval so rival
  attack-speed law governs farm cleave too.
- Retaliation: damage is recorded per attacker over a 4 s window.
  The hardest recent attacker inside `engage_range` becomes the
  target and outbids farming, unless health is low with a heal in
  reach (run for the heart) or the body is unarmed and hurt
  (break off and escape, unless cornered point blank). A love tap
  does not pull the brain off a harder fight.
- Aggression override and deadline ramp: `Brain.aggression_allows(cached, value, threshold)`
  lets max aggression override a cached false roll (the gate reads it,
  not the raw cache), and `Brain.deadline_weight(time_left, drive, knots)`
  is a piecewise-linear utility ramp through caller `[seconds, weight]`
  knots: zero before the first knot, capped at the last, scaled by drive.
  Shipped portal utility rides the same shape: `u_portal`, `portal_pos`,
  and `portal_radius` are caller data, `Brain.portal_weight(time_left,
  drive, start_seconds)` is the shipped ramp (45 at 60 s, 90 at 30 s,
  220 at 15 s, 360 at open), and the portal goal wins only by
  outscoring fight and farm. Tag-team focus is candidate data too: a
  candidate with `focus` true scores `w_focus` (30) on top of distance,
  so the friendly teammate's target outranks a nearer foe.
- Commitment: a chosen fight or farm goal holds for `commit_seconds`
  (4 s) so scores choose at dwell boundaries instead of flip-flopping
  every scan. Death, blacklist, break-off, gearing, or a much harder
  retaliation attacker breaks it; a target near death extends it.
  No-progress goals are blacklisted for 10 s, an idle watchdog clears
  targets after 1 s standing still, and last-seen search, reaction
  delay, intercept steering, kiting, serpentine, and defensive dash
  rolls are all in the same file.
- Cadence and caches: near bodies decide every frame; far bodies
  (`think_interval` past 0.2) decide on their think interval, staggered
  by home hash, with accumulated delta keeping progress and unstick
  timers honest. Crouch rays cache 0.15 s staggered the same way.
  Pickup and heal-pickup scans cache on the think interval. A dead
  body thinks nothing and drives nothing. Climbers get unstick
  timeouts when the motor will not take the wall the brain ray sees,
  melee reach is horizontal with vertical tolerance, and slope faces
  up to the motor max are walkable, not hop walls.
- Determinism seam: `reseed(world_seed, salt)` reseeds the brain's
  RNG from the world seed, body position, and salt, and resets its
  clock and combat memory. Timers read a delta-fed sim clock, never
  wall time. Without a reseed, a long-lived brain carries its random
  stream across worlds and the same seed plays differently.
- Debugging: set `trace_enabled` and read `trace_log` (plain lines,
  capped at 64) and `last_utilities`. `brain_trace.gd` is the
  structured ring buffer behind it (`note`, `to_array`, `text`),
  fed automatically while tracing is on.
- Signal `collected(id)` is declared but nothing in `brain.gd` emits
  it; do not wire farm XP to it. The gym pays farm XP through its own
  hooks instead.
- In the gym (`demo/gym.gd`): the hero gets a brain with
  `owns_input = false`, infinite sight and engage range,
  `u_farm = 70`, and `enabled = false` until the Auto button turns it
  on. Foes get theirs from the actor factory (sight from their
  abilities file, candidate weights with `w_current = 15` for
  stickiness), and mock peers get a hero-style brain whose intent
  travels the net pipe. `_brain_policy()` supplies the shared policy
  (bandage must-have, hide interrupt, heal ladder, player team
  lists), and `_reseed_brains()` reseeds every actor brain from the
  world seed on procedural worlds.

```gdscript
const Brain := preload("res://addons/ai/brain.gd")

var brain := Brain.new()
brain.name = "Brain"
brain.behaviour = "hunt"
brain.auto_gather = true
brain.gather_types = ["hide", "wood", "stone"]
brain.target_candidates = func(): return finders.foe_candidates_for(body)
brain.resource_finder = func(type_id): return nearest_resource(body, type_id)
brain.pickup_finder = func(): return finders.nearest_pickup(body)
body.add_child(brain)
```
