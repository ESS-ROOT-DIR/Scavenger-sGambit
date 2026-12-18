# Scavenger's Gambit schema

> Historical contract, 2026-12-14 vertical slice. Kept as
> history, not current truth: classes, roster, relic law, act
> clocks, and progression have all been superseded. Current
> truth: README.md, INDEX.md, docs/RELICS.md,
> docs/RIVAL_ROSTER.md, docs/PANTHEON_CHARACTER_SHEETS.md.
> Where this file disagrees with them, they win.

Design contract for the vertical slice, reconciled against the Hero3D
toolbox it is built from. Where the first draft of this schema and the
toolbox disagreed, the toolbox measurement wins and the difference is
noted.

## Terrain and nav

One slope contract, owned by the heightmap module, read by nav and the
controller alike. Classes are gradient magnitude (rise over run):

- Walkable: gradient at or under 0.45 (about 24 degrees).
- Climbable: gradient at or under 0.90 (about 42 degrees).
- Blocked: steeper than that.

Structure walls are a separate climb system: near-vertical faces in the
climbable group. A class that "scales cliffs" needs slope traversal in
the motor and climb edges in nav before that promise is true; until
then, climb means structure walls.

Nav must be height-aware: walk, climb, and blocked cells from the same
height function that builds the mesh and collision, plus fall cost so
the Brain does not chase prey off a ledge. Fall damage threshold is
8 m, negated by dashing at landing. No stamina system in the slice;
movement stays snappy.

Elevation bands (basin, meadow slope, ridge, cliff crest) steer
placement: mithril prefers ridges, shrine altars prefer plateaus,
ranged fighters gain from high ground, crests break line of sight.

## Time and acts

Four acts, one clock each. The last phase holds until the act ends.

| Act | Biome | Clock | Threat |
| --- | --- | --- | --- |
| 1 Overgrown Meadow | meadow | day 240 s, dusk 60 s, night 60 s | low |
| 2 Sunken Ruin | ruin | day 60 s, dusk 180 s, night 90 s | medium |
| 3 Ash Wastes | wastes | dusk 60 s, night 240 s | high |
| 4 Apex Sanctum | sanctum | eclipse 300 s | boss |

Phase bias for the Brain (farm / craft / fight multipliers, sight):

- Day: 1.4 / 1.3 / 0.6, sight 1.0. Wildlife active.
- Dusk: 0.8 / 1.0 / 1.2, sight 0.85. Shrines and chests unlock.
- Night: 0.3 / 0.6 / 1.8, sight 0.7. Bloodlust: rivals hunt.
- Eclipse: 0 / 0 / 2.5, sight 0.75. Boss act.

Crafting is a must-have policy in the Brain, not a utility score, so
the craft multiplier lands as craft-priority pressure, not a third
score. Phase bias must be proven on the Brain scorecard: day farms
more, night hunts more, measured, not assumed.

Act biomes ruin, wastes, and sanctum do not exist in procgen or the
heightmap yet (forest, desert, snow, meadow ship). They are build
items, not data edits, and eclipse needs a lighting state.

Stage exit banks Soul Shards. The cursed obelisk is an opt-in elite
wave at double reward.

## Symmetric eco-race

Every humanoid starts with fists, an empty bag, and the ability to
mine, craft, and loot corpses. Resources: wood, stone, iron, mithril,
herbs, beast parts. Kills drop crafted weapons and the bag, so a
stealth backstab (dagger 6x, bow 4x) steals the whole eco-race lead.

The act 4 boss runs the full Brain utility: self-heal, weapon swap,
summon minions, high-ground control.

## Classes and shrines

All classes start unarmed. Differentiation is abilities and passives:

- Vanguard: Roundhouse Kick, bonus armor. Holds ridge choke points.
- Shadow: can climb, stealth bonus, move speed. Flanks along contours.
- Arcanist: faster cooldowns, status damage once crafted. Zones from
  elevated ledges.

Shrine draft: three seeded choices on clearing a guarded ruin,
surviving a night, or clearing a stage. Relics are skill resources in
a `shrine` or `cursed_shrine` pool, granted free by the shrine, never
bought with points, so an auto-spending Brain cannot brick its build
on a trade-off. Every relic pairs a meaningful upside with a real
constraint, and negative effects must apply safely at any health.

## Progression and rivalry

Meta currency is Soul Shards. Unlocks are horizontal: starting
classes, blueprint recipes, shrine relics, heat mutators 1 to 5
(example: Armed and Dangerous, enemies craft at double speed; Eternal
Dusk, shrunken stealth sight for all; Apex Predators, critters upgrade
to bears or poison bats).

A 6-character seed code drives terrain, resource nodes, spawns, and
shrine pools, and derives each act seed deterministically. A recorded
run becomes a Ghost Phantom rival on the same seed. Phantom recording
is versioned input/state capture, separate from live net snapshots.

## Build order

1. Slope contract locked, height-aware nav, fall cost in pathing.
2. Act clock into lighting, biome, Brain bias, and sight, proven on
   the scorecard.
3. Relic loading, shrine draft, safe grants, first relic pool.
4. Three fists-only classes.
5. Seed code, phantom recording, Soul Shards, heat mutators.
