# Scavenger's Gambit index

Godot 4.8, landscape, phone-first. Machine index `INDEX.json`
(root, lowercase, and docs copies md5-identical), rebuilt
after every landing; trust the JSON over any count written
here. Suite floor is the exact measured PASS count in
`tests/suite_floor.txt`; `tests/run_suite.sh` is the truth
gate and CI calls it. Query before grepping:
`repo_index.py find INDEX.json <term>`.

Symmetric eco-race roguelite, third person. You are a mortal
scavenger wearing a god's mantle. Four acts at 4:30 each.
Difficulty is four difficulty buttons with gold padlocks,
no rival count shown (roster 3/5/7/9), graded down
Normal x0.85 / Hell = old Hard / Nightmare = old Hell.
Relics draft between acts; earn the relic, keep the relic:
only five owned per class, all earned stay on the
character inside the active cap (1 until beat Normal,
2 after Normal, 3 after Hard, 4 after Hell, fifth slot
Endless day 21). Beating Act Four unlocks the next
difficulty at once; the nemesis is free loot on a 4:30
reverse timer, and only the Nightmare nemesis kill
opens prestige and Endless (one act, all rivals and
animals, keep everything). Soul Shards persist,
earned only except the capped starter/Remove Ads +10 per
reward claim and mini-quest earn-gate claims.

## Scenes (`game/`)

- `title.tscn` / `title.gd`: title art, Continue, New Game,
  Settings. No match loaded behind it.
- `hub.tscn` / `hub.gd`: Play and Classes up top; live farm
  panel bottom-right with Farm, Your Scavenger, and the
  farm-name edit pencil inside it; Quests, Gem Store, Back
  bottom-left. Farm rename edit lives on the home panel,
  not the farm panel.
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
  2 neutral / 6 enemy across the nine match names plus Orin
  the farm neighbour. Before first prestige the nemesis is
  the Mirror; after prestige, a weekly named nemesis. Apex
  Champion is removed. Retaliate on hit attempted. Rival
  relic procs and auto-level boosts match the player's.
  Class damage done/taken and kills count rivals only.
- 30 relics, five owned per class, keep the relic, cap
  ladder above. Chests never reroll a player's kit.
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
`music_loop`, `release_gate`, `fat_slider`,
`farm_status_panel`, `edge_smoke`, `stun_gate`,
`hoe_tend_anim`, `cooking_stations`, `farm_paths`,
`cc_visuals`, `armor_toolkit`, `game_clock`, `nav`,
`skyhook_toolkit`, `status_effects`, `blink_toolkit`,
`beam_stack_pips`, `save_clean`, `contact_gate`, `slow_toolkit`. `dev_tools` is documentation
only: no dev code ships, and the pin proves it. Dormant modules
are quarantined and export-excluded, kept not trashed:
`docs/DORMANT_QUARANTINE.md`.

## Data and docs

- `data/`: skills, abilities, items, recipes, sfx presets.
- `docs/`: current truth is RELICS, RIVAL_ROSTER, TEAM_SYNERGY,
  VESSEL, HEIRLOOMS, ENDLESS_GIFTS, AD_REWARDS, STORE_CHARTER,
  PLAY_STORE, PANTHEON_CHARACTER_SHEETS,
  PASSIVE_LEVELS_PROPOSAL, MINI_QUESTS, RUN_ECONOMY,
  INDEX_HUMAN, TESTING, DORMANT_QUARANTINE.
  SCHEMA, ARCADE_PC, and BUBBLE_TRAPPERS are earlier contracts
  kept as history; newer docs win on disagreement.
- `assets/`: title art, painted icons, launcher icon.

## Tests

- `tests/test_scaffold.gd`: main headless suite, gated by
  `tests/run_suite.sh` at the exact floor in
  `tests/suite_floor.txt`. Raise after measuring, never lower
  to gloss red. `--all-pins` gates every manifest pin at its
  exact count. Exit 0 can hide script errors; the runner
  counts PASS, FAIL, and SCRIPT ERROR.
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
