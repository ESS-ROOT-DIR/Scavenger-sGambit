# Scavenger's Gambit

A symmetric 3D survival roguelite. You are a mortal scavenger
wearing a god's mantle (see `docs/VESSEL.md`). You and rival
scavengers drop into the same map, race to mine, craft, and gear
up, and fight over the relic center before the act clock runs out.

Four acts, 4:30 each. Difficulty is a fat slider with Normal
and Nightmare labels at the ends only; the two middle stops
exist unlabeled and victory-gated, fielding 3/5/7/9 rivals
(see `docs/RIVAL_ROSTER.md`). The roster is the surprise.
Graded down 2026-12-19: Normal x0.85, Hell = old Hard,
Nightmare = old Hell. Between acts you draft relics. Act Four
success is the gambit: turn one grey relic uncommon with a
chosen affix, then retain one. Apex Champion is removed;
before first prestige the nemesis is the Mirror. Beat Act
Four on Nightmare to open prestige and Endless.

## Core invariants

- Fists are the default weapon for every class, with two inherent
  exceptions: Artemis starts with her stone dagger, Hyperion with
  his iron chakram. Tools (axe, pickaxe) come out as needed and go
  straight back. Armor is always equipped when owned and never
  highlights.
- Rival scavengers genuinely gather, craft, gear up, heal, and
  drop what they built, on the same rules as the player: same
  auto-level boosts, same relic pool and procs, same attack
  movement slow (Atlas excepted, both sides).
- Retaliation is on hit attempted, not damage dealt: god mode,
  dash i-frames, armor soak, and Elusive dodge all still answer.
- Relics are drafted, never bought. Five total, one retained from
  an Act Four victory, one upgrade per week (see `docs/RELICS.md`).
- Soul Shards are earned only, with one capped exception:
  starter pack / Remove Ads add +10 shards per reward claim
  within daily caps; mini-quest earn-gate claims also pay
  shards. Base ads and conversions grant none
  (see `docs/STORE_CHARTER.md`, `docs/MINI_QUESTS.md`).
- No dev tools ship. They were ripped out 2026-12-18; the restore
  path is a separate addon, documented in
  `addons/dev_tools/README.md`, excluded from exports and pinned
  absent by `tests/test_no_dev_tools.gd`.

## Status

Godot 4.8, landscape, phone-first. Title, hub, farm, and match
are separate scenes; no panel loads over a live match. Nine
classes (Atlas, Artemis, Zephyr, Vulcan, Merlin, Vesta, Lilith,
Wukong, Hyperion), levels 1-10, auto-leveling only; the
passive table is wired in `game/auto_levels.gd`
(NAMES/TABLE/DETAIL/EFFECTS) and the Skills panel shows named
rows, tap for detail. Team synergy between rival classes,
dispositions and friendship, scoreboard with rival stat
cards, homestead farm with weather, fishing, mailbox gifts,
and a farm-house PC with collectible cartridges. Hub: Play
and Classes up top, live farm panel bottom-right (Farm, Your
Scavenger, and the farm-name edit pencil inside it), Quests
bottom-left. Meals last 20 minutes, elixirs 60, both persist
through death and closed time; the daily ad triples the
clock. Act 1 has no beasts, iron, ironwood, gold, or chests;
wolves are nemesis-stage only; wild bats floor five every
act. Three seeded landmarks with lore per act, and seasonal
animals whose reagents craft into act-buff uses.

Match composition is modular: scoreboard, HUD/hotbar, crafting
panels, relic draft, rival glue, rival relic procs, nemesis,
pause, and held weapons live as toolkit addons under `addons/`,
data in, hooks out, no reach into main. Dormant modules are
quarantined, kept not trashed, and excluded from exports
(`docs/DORMANT_QUARANTINE.md`).

Play Store path: signed AAB release preset, target SDK 36,
runbook in `docs/PLAY_STORE.md`. Billing and ad SDKs are not
wired; cash and ad buttons are honest placeholders that grant
nothing until Micheal calls hide-for-v1 or wire. The $9.99 bundle
is tentative and conflicts with the Store Charter as written;
that call is Micheal's.

Run it: open the repo root in Godot 4.8 and play, or headless:

```text
godot --headless --import
GODOT=/path/to/godot bash tests/run_suite.sh
```

The runner is the truth gate; the exact PASS floor lives in
`tests/suite_floor.txt` (see `docs/TESTING.md`).

Controls: left stick moves, right drag looks, pinch zooms, round
thumb buttons attack/jump/dash, square hotbar equips. Keyboard
ESDF primary, WASD fallback. Android back pauses a match instead
of quitting.

Docs map: `INDEX.md` is the human index, `INDEX.json` the
machine index (query it before grepping). Design truth lives in
`docs/`: RELICS, RIVAL_ROSTER, TEAM_SYNERGY, VESSEL, HEIRLOOMS,
ENDLESS_GIFTS, AD_REWARDS, STORE_CHARTER, PLAY_STORE,
PANTHEON_CHARACTER_SHEETS, PASSIVE_LEVELS_PROPOSAL,
MINI_QUESTS, RUN_ECONOMY, INDEX_HUMAN, TESTING. `docs/SCHEMA.md` is the original
vertical-slice contract, kept as history; where it disagrees
with the docs above, the newer doc wins.
