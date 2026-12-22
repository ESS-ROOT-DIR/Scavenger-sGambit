# Scavenger's Gambit

A symmetric 3D survival roguelite. You are a mortal scavenger
wearing a god's mantle (see `docs/VESSEL.md`). You and rival
scavengers drop into the same map, race to mine, craft, and gear
up, and fight over the relic center before the act clock runs out.

Four acts, 4:30 each. Difficulty is four difficulty buttons,
Normal, Hard, Hell, and Nightmare, victory-gated and fielding
3/5/7/9 rivals; the count is never shown on the buttons
(see `docs/RIVAL_ROSTER.md`). The roster is the surprise.
Graded down 2026-12-19: Normal x0.85, Hell = old Hard,
Nightmare = old Hell. Between acts you draft relics. Act Four
success is the gambit: turn one grey relic uncommon with a
chosen affix. Apex Champion is removed; before first prestige
the nemesis is the Mirror. Beating Act Four unlocks the next
difficulty at once. The nemesis after it is free loot if you
win, on a 4:30 reverse timer; only the Nightmare Nemesis kill
opens prestige and Endless. Endless is one act: all rivals and
animals, center relic and shrine, day 6 turrets, day 11 second
brought meal, day 16 fireworks, fifth relic slot on day 21,
day 26 cosmetics and materials. Leave or die, keep everything.

## Core invariants

- Fists are the default weapon for every class, with two inherent
  exceptions: Artemis starts with her stone dagger, Hyperion with
  his iron chakram. Tools (axe, pickaxe) come out as needed and go
  straight back. Armor is always equipped when owned and never
  highlights.
- Rival scavengers genuinely gather, craft, gear up, heal, and
  drop what they built, on the same rules as the player: same
  auto-level boosts, same relic pool and procs, same attack
  movement slow x0.80, Atlas included, both sides. Last hit
  takes kill credit, DoT ticks included; rivals earn their own
  XP, shards, and loot.
- Retaliation is on hit attempted, not damage dealt: god mode,
  dash i-frames, armor soak, and Elusive dodge all still answer.
- Relics are drafted, never bought: earn the relic, keep the
  relic. Only five relics owned at a time per class, and all
  earned relics stay on the character always inside the active
  cap: 2 until beat Normal, 3 after Normal, 4 after Hard;
  Hell and Nightmare hold four,
  the fifth slot unlocks on Endless day 21.
  A sixth earn offers a player-chosen swap. Chests never reroll
  a player's kit. One upgrade per week (see `docs/RELICS.md`).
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
nothing in debug builds and are hidden in release builds.
The bundle is decided for v1: not sold, debug placeholder
only, because the $9.99 form conflicts with the Store
Charter. A future bundle is a new charter-compliant design
with Micheal's final call, landed with billing.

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

Docs map: `docs/INDEX_HUMAN.md` is the human index,
`INDEX.json` the machine index (query it before grepping;
`index.json` and `docs/INDEX.json` are identical copies).
Design truth lives in `docs/`: RELICS, RIVAL_ROSTER,
TEAM_SYNERGY, VESSEL, HEIRLOOMS, ENDLESS_DESIGN, ENDLESS_GIFTS,
AD_REWARDS, STORE_CHARTER, PLAY_STORE,
PANTHEON_CHARACTER_SHEETS, PASSIVE_LEVELS_PROPOSAL,
MINI_QUESTS, RUN_ECONOMY, INDEX_HUMAN, TESTING. `docs/SCHEMA.md` is the original
vertical-slice contract, kept as history; where it disagrees
with the docs above, the newer doc wins.
