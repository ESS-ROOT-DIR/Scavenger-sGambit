# Scavenger's Gambit index

Godot 4.8, landscape, phone-first. Machine index `INDEX.json`
(root, lowercase, and docs copies md5-identical): 1,068 files,
3,687 functions at the 2026-12-18 doc-sweep landing; rebuilt
after every landing, so trust the JSON over this line. Suite
floor is the exact measured PASS count in
`.github/workflows/tests.yml` (449 at that landing). Query
before grepping: `repo_index.py find INDEX.json <term>`.

Symmetric eco-race roguelite, third person. You are a mortal
scavenger wearing a god's mantle. Four acts at 4:30 each,
difficulty sets the rival roster (Normal 3, Hard 5, Hell 7,
Nightmare 9), relics draft between acts, one retained from an
Act Four victory. Soul Shards persist, earned only.

## Scenes (`game/`)

- `title.tscn` / `title.gd`: title art, Continue, New Game,
  Settings. No match loaded behind it.
- `hub.tscn` / `hub.gd`: Play, Farm, Classes top right; Gem
  Store, Your Scavenger, Back bottom left.
- `farm.tscn` / `farm.gd`: separate walkable homestead. Plots,
  weather, fishing, mailbox, shop, Rewards, house PC with
  cartridges. ESDF/WASD walk like matches.
- `main.tscn` / `main.gd`: match composition root. Run loop,
  acts, phases, Brain wiring, creatures, dispatch into the
  toolkit addons. Still large; extraction continues one module
  at a time, no behavior change, phone verdict between chunks.
- Support modules in `game/` own their slices: `run_config.gd`
  (4:30 acts), `auto_levels.gd`, `rival_roster.gd`,
  `team_synergy.gd`, `vessel.gd`, `meta.gd`, `ad_rewards.gd`,
  `class_stats.gd`, and many more; the JSON index is the map.

## Match

- Nine classes: Atlas and Artemis free; Zephyr, Vulcan, Merlin,
  Vesta, Lilith, Wukong, Hyperion shard and difficulty gated.
  Fists default; Artemis stone dagger and Hyperion iron chakram
  are the inherent exceptions.
- Rivals on the full Brain, dispositions split 1 friendly /
  2 neutral / 6 enemy / 1 nemesis across the nine match names
  plus Orin the farm neighbour. Retaliate on hit attempted.
  Rival relic procs and auto-level boosts match the player's.
- 30 relics, five held, one retained, one upgrade per week.
  Drafted, never bought. See `docs/RELICS.md`.
- Round action buttons with cooldowns; square hotbar. No word
  labels on abilities. ESDF primary, WASD fallback.

## Modules (`addons/`)

Vendored Hero3D toolbox modules are listed in `VENDORED.md`;
vendor only what is used, Hero3D music stays out of this public
repo. Scavenger toolkit addons, one removable line each, data
in and hooks out: `scoreboard_toolkit`, `hud_toolkit`,
`crafting_hotbar_toolkit`, `relic_draft_toolkit`,
`rival_glue_toolkit`, `rival_relic_procs`, `nemesis_toolkit`,
`pause_toolkit`, `held_weapon`, `player_autos_toolkit`,
`rival_class_abilities`, `team_synergy_toolkit`,
`transition_toolkit`, `damage_reaction_toolkit`,
`rival_tick_toolkit`, `loot_chest_toolkit`,
`music_loop`,
`release_gate`. `dev_tools` is documentation
only: no dev code ships, and the pin proves it. Dormant modules
are quarantined and export-excluded, kept not trashed:
`docs/DORMANT_QUARANTINE.md`.

## Data and docs

- `data/`: skills, abilities, items, recipes, sfx presets.
- `docs/`: current truth is RELICS, RIVAL_ROSTER, TEAM_SYNERGY,
  VESSEL, HEIRLOOMS, ENDLESS_GIFTS, AD_REWARDS, STORE_CHARTER,
  PLAY_STORE, PANTHEON_CHARACTER_SHEETS, DORMANT_QUARANTINE.
  SCHEMA, ARCADE_PC, and BUBBLE_TRAPPERS are earlier contracts
  kept as history; newer docs win on disagreement.
- `assets/`: title art, painted icons, launcher icon.

## Tests

- `tests/test_scaffold.gd`: main headless suite; floor in
  `.github/workflows/tests.yml` is exact measured PASS. Raise
  after measuring, never lower to gloss red. Exit 0 can hide
  script errors; count PASS, FAIL, and SCRIPT ERROR.
- Neighbor pins per slice live beside it in `tests/`; a stale
  pin gets updated truthfully with the law it now asserts,
  never weakened to pass.
- `.github/workflows/release.yml`: manual signed-AAB release,
  secrets gated. See `docs/PLAY_STORE.md`.

## Rules that bite

- Code moves through the phone pipe for this repo: tar to the
  phone clone, commit and push there. Check `project.godot`
  divergence before overwriting; title scene lives in it.
- Every generated PNG ships with its `.import` pair, or class
  selection freezes on the phone.
- Rebuild `INDEX.json` after landings and keep this file in
  step in the same landing.
- A green suite is not eyes on the phone. Micheal's playtest
  report closes a bug, not a headless number.
