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

Godot 4.8 project, playable terrain slice: deterministic heightmap
acts with chaos profiles (ridges, valleys, warp, rock spires) behind
a walkable-path gate, spawn ring, shrine pad, resource scatter,
procedural textures on everything, touch joystick and thumb buttons
(Attack, Jump, Dash, Craft, Use) plus keyboard, act clock with
Day/Dusk/Night/Eclipse lighting, and 6-character seed codes. The eco-race is live in first form: class select
(Vanguard/Shadow/Arcanist, all fists), auto-farm by walking up to
trees/rocks/iron/herbs, bag, crafting panel, skills with XP levels,
shrine relic draft, seven named rivals farming and crafting from
their own bags and hunting at night, bow auto-shoot on held Attack,
Soul Shard meta progression saved between runs, and a full run
loop: survive the act clock, portal at the shrine, relic draft,
next act, Apex Champion gating the final portal, death and victory
summaries with shard tally, new-seed or retry-seed restart.
Rivals run a utility Brain (candidate scoring, phase bias, dwell,
gearing gate, retaliation, heal/flee) with scorecard tests. Feel:
damage and yield popups, synthesized hit/craft/portal beeps,
camera shake, styled panels. Skins ported: player and seven rival
bodies with weapon visuals in hand. Wildlife: bats dive at dusk,
rats graze and bite triple when cornered, beasts charge, shrine
turrets shoot rivals and beasts. Weapon hotbar tap-to-equip plus Q
cycle. Panels anchored and scrolling on screen. Damage text and
name labels scale with camera zoom. Third person by design. Full Brain ported: rivals, beasts, bats,
rats and turrets run the 2,578-line utility Brain on motor,
Health, Attacker, Inventory and Crafting bodies, with limb
animation, retaliation, gearing, kiting, serpentine, dash
defense and heal policy. Toolbox structures stand on pads, six
seeded per act from sixteen kinds. Sound bank and synth presets
wired. INDEX.json is the repo index, rebuilt after landings. Modules vendored from the Hero3D toolbox are listed in
`VENDORED.md`. See `docs/SCHEMA.md` for the design contract.

Run it: open the repo root in Godot 4.8 and play, or headless:

```text
godot --headless --import
godot --headless --fixed-fps 60 -s tests/test_scaffold.gd
godot -- --seed=ABC234 --act=2
```

Controls: left stick moves, right drag looks, pinch zooms, thumb
buttons attack/jump/dash/craft/use. Keyboard: WASD, Space, Shift, F,
C, E, right-drag orbit, wheel zoom, keys 1-4 jump acts.

## Build order

1. One slope contract, then height-aware nav with walk, climb, and
   blocked cells plus fall cost.
2. Act clock wired into lighting, biome selection, Brain phase bias,
   and sight, with scorecard proof.
3. Shrine draft: load relics, roll three seeded choices, grant safely.
4. Fists-only starting classes: Vanguard, Shadow, Arcanist.
5. Run seed derivation and display, Ghost Phantom recording, then
   Soul Shards and meta unlocks.
