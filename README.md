# Scavenger's Gambit

A symmetric 3D survival roguelite where every humanoid drops in unarmed
and races to mine, craft, and gear up before rival AI strips the map
first.

Survive Day, Dusk, and Night escalations across four acts. Steal freshly
forged weapons from stealth. Draft corrupted shrine relics that pair a
real upside with a real constraint. Share a 6-character seed and race a
Ghost Phantom of a recorded run.

## Core invariants

- Everyone starts with fists. No class starts with a crafted weapon.
- Rival humanoids genuinely gather, craft, gear up, heal, ambush, and
  drop what they built. No fake stat-padded spawns.
- Terrain, nav, and the controller share one slope contract, so the AI
  never targets ground it cannot traverse.
- Shrine relics change decisions or rules. Flat stat bumps do not make
  the pool.
- Meta progression is horizontal: classes, recipes, relics, and heat
  mutators. Skill and map knowledge decide runs.

## Status

Vertical-slice design. The rules core (act clock, phase table, slope
classes, skill pools) and the standalone heightmap module exist in the
Hero3D toolbox this game is built from. Wiring them into one run loop
is the current work. See `docs/SCHEMA.md` for the design contract and
build order.

## Build order

1. One slope contract, then height-aware nav with walk, climb, and
   blocked cells plus fall cost.
2. Act clock wired into lighting, biome selection, Brain phase bias,
   and sight, with scorecard proof.
3. Shrine draft: load relics, roll three seeded choices, grant safely.
4. Fists-only starting classes: Vanguard, Shadow, Arcanist.
5. Run seed derivation and display, Ghost Phantom recording, then
   Soul Shards and meta unlocks.
