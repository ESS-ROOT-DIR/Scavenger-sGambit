# Scavenger's Gambit index

Godot 4.8. Head `6258fbd`, 2026-12-15. Machine index
`INDEX.json`: 198 files, 666 functions. Suite floor 282 PASS.
Query before grepping: `repo_index.py find INDEX.json <term>`.

Symmetric eco-race roguelite, third person. You and seven
rivals start with fists, farm, craft, skill up, draft relics,
race four acts: day, dusk, night, eclipse. Soul Shards persist.

## Scenes (`game/`)

- `title.tscn` / `title.gd`: title art, Continue, New Game,
  Settings, Gem Store. No match loaded behind it.
- `hub.tscn` / `hub.gd`: player panel, Play Matches,
  Homestead Farm, Gem Store, Collection, Main Menu.
- `farm.tscn` / `farm.gd`: separate walkable farm. 3x3 plot,
  seeds, harvest returns 0-3 seeds, bag, pond, bridge,
  mailbox, weather. Known open at head: bridge placement and
  shape, stepping out of water without walking on it, rocks
  reading as bricks. Parked by Micheal, not fixed.
- `main.tscn` / `main.gd`: match composition root. Run loop,
  acts, phases, HUD, hotbar, Brain wiring, structures,
  creatures, orbitals, proc relics, shrine draft.
- Support: `run_config.gd` (acts, slope 0.45 walk / 0.90
  climb, seed codes), `player.gd`, `rival.gd`, `creature.gd`,
  `resource_node.gd`, `meta.gd`, `rival_state.gd`,
  `farm_rules.gd`, `farm_visuals.gd`, `farm_weather.gd`,
  `fishing.gd`, `fishing_session.gd`, `mailbox.gd`,
  `minimap.gd`, `store_guard.gd`, `touch_controls.gd`.

## Match

- Six classes, fists start: Shield and Archer free; Climber,
  Bomber, Mage, Monk shard unlocks.
- Seven rivals on full Brain, roster 1 friend / 1 neutral /
  4 enemies / 1 nemesis. Retaliate on hit attempted.
- 16 relics, shrine draft, epic weapons, heirlooms,
  difficulty tiers, store guard. Relics drafted, never bought.
- ESDF primary, WASD fallback.

## Modules (`addons/`, vendored, see `VENDORED.md`)

`ai`, `anim`, `audio`, `combat`, `crafting`, `draft`,
`economy`, `heightmap`, `hero_controller`, `inventory`,
`nav`, `procgen`, `quest` (interactables only), `skills`,
`skins`, `ui`. Vendor only what is used. Public repo:
Hero3D music stays out, new songs for this game.

## Data and docs

- `data/`: 19 skills, 16 relics, 13 weapons, 13 recipes,
  9 items, 12 ability sets, sfx presets.
- `docs/`: `SCHEMA.md`, `HEIRLOOMS.md`, `RIVAL_FARMS.md`,
  `STORE_CHARTER.md`.
- `assets/`: title art, icons.

## Tests

- `tests/test_scaffold.gd`: main headless suite, floor 282.
- `tests/test_interaction.gd`: interactable pins, 13 PASS
  standalone at landing.
- `.github/workflows/tests.yml`: headless import, suite, boot.
  Floor is exact measured PASS count. Raise after measuring,
  never lower to gloss red. Actions exhausted 2026-12-15,
  so recent heads are local-suite verified, not CI verified.

## Rules that bite

- Code moves through the phone pipe for this repo: tar to the
  phone clone, commit and push there. Check `project.godot`
  divergence before overwriting, title scene lives in it now.
- Everyone starts with fists. Slope contract is gradient
  0.45 walk, 0.90 climb. Structure walls climb separately.
- Rebuild `INDEX.json` after big landings and keep this file
  in step in the same landing.
- A green suite is not eyes on the phone. Playtest report
  closes a bug, not a headless number.
