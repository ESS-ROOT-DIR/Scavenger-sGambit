# Scavenger's Gambit index

Human map of the repo. Machine index is `INDEX.json` (158 files,
448 functions), rebuilt after every landing with the repo indexer.
Query it before grepping: `repo_index.py find INDEX.json <term>`.

## The game in one breath

Symmetric eco-race roguelite, third person, Godot 4.8. You and
seven named rivals start with fists on chaos heightmap terrain,
farm, craft, skill up, draft relics at the shrine, and race four
acts of day, dusk, night, eclipse. Portal at act end, Apex
Champion in act 4, Soul Shards persist between runs. Seed codes
share a run. Built from Hero3D toolbox modules, vendored whole,
provenance in `VENDORED.md`. Design contract in `docs/SCHEMA.md`.

## Game code (`game/`)

- `main.gd`: composition root. Run loop, acts, phases, lighting,
  HUD, panels, hotbar, popups, brain wiring and policy, aim,
  structures, creatures, sounds, orbitals, proc relics,
  draft reroll. The wires live here.
- `run_config.gd`: acts, phase table, slope contract (walk
  gradient 0.45, climb 0.90), seed derive and six-character codes.
- `player.gd`: manual body, camera-relative move, jump, dash,
  climb, skin turns with camera.
- `rival.gd`: rival on the full stack, motor, Health, Inventory,
  Crafting, Attacker, Brain, limb animation, weapon in hand.
- `creature.gd`: bat, rat, beast, turret on the same stack.
  Cornered rat bite triples, turret never targets the player.
- `resource_node.gd`: tree, rock, iron, herb as Health targets
  with kind multipliers. Walk up, auto-farm, respawn.
- `meta.gd`: Soul Shards, runs, best act, horizontal unlocks,
  saved in `user://meta.json`. Sinks: Supply Cache, Iron Skin,
  Swift Boots, Herbalist, The Armory (epic blueprints),
  Companion Forge (orbiting familiar), Shrine Mastery (reroll).
- `touch_controls.gd`: floating stick, look drag, pinch zoom,
  thumb buttons. Mouse works through touch emulation.
- `main.tscn`: one scene, everything else built in code.

## Toolbox modules (`addons/`, vendored from Hero3D)

- `ai/`: the Brain, 2,578-line utility scorer, plus trace.
  Retaliation, gearing, kiting, serpentine, heal policy.
- `hero_controller/`: motor, feel, jump logic, abilities.
  Climb, dash invulnerability, crouch.
- `combat/`: attacker with auto-aim and projectiles, health
  with armor, shield, overheal, crit and back-attack math,
  weapon resources.
- `anim/`: limb animation, walk and attack styles per weapon,
  including staff thrust, heavy cleave, spin throw, recoil.
- `skins/`: primitive bodies, weapon visuals, procedural
  textures with disk cache. Best tier default, maximum opt-in.
- `heightmap/`: deterministic terrain, pads, slope classes,
  mesh and collision from identical samples.
- `procgen/`: structure builder, sixteen kinds, six seeded
  per act on flattened pads, climbable walls.
- `skills/`: skill tree, pools tree, shrine, cursed shrine,
  free grant path for relics.
- `draft/`: seeded three-choice roller. Returns entries,
  unwrap `entry["item"]`.
- `inventory/`, `crafting/`: bag with stack slots, atomic
  crafting, weapon granted once per body.
- `audio/`: sound bank, synth presets, pooled manager.
  Music is new songs, not Hero3D tracks.

## Data (`data/`)

- `abilities/`: per-body tuning, player, seven rival skins,
  bat, beast, turret, critter.
- `weapons/`: fists, wooden sword, axe, pickaxe, dagger, bow,
  sword, claws, turret, plus epic arc staff, greatsword,
  chakram, repeater crossbow. One resource per weapon.
- `items/`, `recipes/`: wood, stone, iron, herb, rope, hide,
  bandage, meat; craft chain from wooden sword to sword,
  epic recipes gated behind The Armory unlock.
- `skills/`, `relics/`: nineteen skills, sixteen relics. Glass
  Cannon back attacks 1.5x, half health. Proc relics:
  Stormcaller's Crown, Orbiting Blades, Static Core,
  Vampiric Swarm.
- `sfx/`: synth sound presets as JSON.

## Tests and CI

- `tests/test_scaffold.gd`: headless suite, 185 checks at last
  landing. Run config, seeds, heightmap, skills, draft, brain
  stack, run loop, creatures, hotbar, panels, aim, latch.
- `.github/workflows/tests.yml`: Godot 4.8 headless import,
  suite, boot check. Floor is exact measured PASS count,
  raised only after measuring, never lowered to gloss red.

## Rules that bite

- Code moves through the phone pipe for this repo: tar to the
  phone clone, commit and push there, watch CI. Phone editor
  owns its `project.godot`, never overwrite it.
- Everyone starts with fists. Relics are drafted, never bought.
- Terrain slope contract is gradient 0.45 walk, 0.90 climb.
  Structure walls are a separate climb system.
- Public repo, private toolbox: vendor only modules used,
  record provenance and divergence in `VENDORED.md`.
- Rebuild `INDEX.json` after big landings, scrub the absolute
  path, keep this file in step.

## Current state 2026-12-15

- Six classes: Shield, Archer free; Climber 120, Bomber 150,
  Mage 180, Monk 300 shards. Monk Fists of Fury tool+weapon,
  tornado uppercut, roundhouse dash double length 50% faster.
- Difficulty Normal/Hard/Nightmare/Hell: shard rewards scale,
  rival HP scales, remainder carried, no per-event rounding.
- Store in pause and main menu. Homestead Farm slice: tend
  herbs, brew battle elixirs, drink in match. Farm leap next.
- Hero hotbar, fists slot 1, touch consumables, minimap,
  paused swipe look camera only, swipe signal pinned by suite.
- Sky, phase fog, farm particles and chop sound, iron scarce
  Act 1 (4%), tier resources late acts.
- Suite 185 PASS, CI floor 185. Starfall Arcanist and Healer
  designed, not yet playable. Phantom and music pending.
