# Scavenger's Gambit: the one page index

For Micheal. Plain version, rewritten 2026-12-18, updated 2026-12-22
against the shipped tree and current rulings. Machine index:
`INDEX.json` (query it before grepping; counts move every
landing, trust the JSON over any number written here).
Suite floor is the exact measured PASS count in
`tests/suite_floor.txt`; the runner gate
(`tests/run_suite.sh`) proves it can fail before it is
trusted to pass. A green suite is not eyes on the phone:
your playtest report closes a bug, not a headless number.

## What the game is

A symmetric eco-race roguelite in third person. You are a
mortal scavenger wearing a god's mantle; the god never
shows up, you do, wearing them. Rival scavengers drop
into the same map on the same rules: they farm, craft,
gear up, heal, fight, draft relics, and drop what they
built. Difficulty is four difficulty buttons: Normal,
Hard, Hell, Nightmare, gold padlocks on the gated tiers,
no rival count shown because the roster is the surprise:
3/5/7/9 rivals. Graded down 2026-12-19: Normal x0.85,
Hell = old Hard, Nightmare = old Hell. Start levels ride
the tier: 1/2/3/5.

A run crosses four acts at 4:30 each: day, dusk, night,
eclipse. Between acts you draft relics behind the
loading cover; the countdown and hot-load wait for your
OK. Death ends the run and costs the carried loadout;
earned relics are never deleted. Beating Act Four unlocks the next difficulty
at once, before the Extract or Face Nemesis choice; the
nemesis after it is free loot if you win, on a 4:30
reverse timer, and only the Nightmare Nemesis kill opens prestige
and Endless. Endless is one act, all nine rivals and all
animals from day one, center relic and shrine, morning
ladder: day 6 turrets, day 11 second brought meal,
day 16 fireworks, day 21 fifth relic slot, day 26
cosmetics and materials. Leave or die, keep everything.
Between runs you live at the farm homestead: crops,
fishing, cooking, mail, weather, and the house PC.

## The screens

Separate scenes, no panel over a live match.

- Title: Continue, New Game, Settings. Music loops.
- Hub: Play and Classes up top; live farm panel
  bottom-right with Farm, Your Scavenger, and the
  farm-name edit pencil inside it; Quests, Gem Store,
  Back bottom-left. Classes shows lifetime damage
  done/taken and kills (rivals only), healing, deaths,
  gold/shards/premium earned, and owned relics (five max
  shown), owned classes only. Mini quests: one-time
  collect quotas claimed for gold, gems, or shards, then
  one unnamed final gift.
- Matches: Acts or Endless, four difficulty buttons with
  gold padlocks, class, companion if unlocked, seed. No
  rival count shown. No dev tools ship.
- Match: the run itself. Round action buttons with
  cooldowns, square hotbar, no word labels on abilities.
  Pause opens only Resume, Settings, Main Menu. Game
  and music pause; abilities, auto-craft, and gameplay
  timers wait out the menu. Android back pauses instead
  of quitting.
- Farm: walkable homestead, ESDF/WASD like matches.
  Plots, pond, house, mailbox, shop, Rewards, PC.
  Rain and thunder ride the SFX bus; lite rain and
  storm are different weather, heat lightning warns.
- Settings: Music/SFX volume, frame cap 30/60/Max,
  quality, camera, sensitivity, reduce motion, rebinds.
  Close returns where you came from.

## The nine classes

Fists are the default weapon for every class, with two
inherent exceptions: Artemis starts with her stone
dagger, Hyperion with his iron chakram. Tools come out
as needed and go straight back to the weapon. Armor is
always equipped when owned and never highlights; it
softens damage, never erases it. Each upgrade eats the
step before it. Levels 1-10: auto-level boosts apply
for player and rivals, auto-leveling only with no skill
choices to spend (Micheal 2026-12-19), class dash at
level 3, class jump at level 5. The passive table is
wired (game/auto_levels.gd NAMES/TABLE/DETAIL/EFFECTS);
the Skills panel shows named rows, tap for detail.
Atlas L10 Bulwark is his own 50 bubble, refills after
10s clean; Heroic Leap bubbles the ally for 20.
Attacking slows movement to x0.80 for everyone, Atlas
included. Retaliation is on hit attempted, not damage
dealt. Bubble sources each keep their own pool and cap;
only the shared ceiling stands: shield plus overheal
caps at half max HP total.

| Class | Weapon line | Armor line |
|---|---|---|
| Atlas | wooden sword, sword, greatsword | iron, mithril |
| Artemis | stone dagger into bow, ironwood bow, repeater | leather, iron |
| Zephyr | stone dagger, iron dagger, mithril daggers | cloth, leather |
| Vulcan | firecracker, bomb, cluster bomb | iron, mithril |
| Merlin | staff, arc staff, heartwood staff | cloth, leather |
| Vesta | acolyte staff, ironwood staff, heartwood staff | cloth, leather |
| Lilith | stone dagger, iron dagger, mithril daggers | cloth, leather |
| Wukong | fists, iron knuckles, mithril knuckles | born leather |
| Hyperion | iron chakram, mithril chakram | leather, iron |

Atlas and Artemis are free. The rest are shard priced
with a feat gate; shards alone never open a feat gate.
Locks show only while the gate is unmet; buyable rows
wear the green ready-light.

| Class | Price | Gate |
|---|---|---|
| Zephyr | 340 shards | no feat gate |
| Vulcan | 550 shards | beat Normal |
| Merlin | 910 shards | beat Normal |
| Vesta | 1320 shards | beat Hard |
| Lilith | 1990 shards | beat Hard |
| Wukong | 2360 shards | beat Hell |
| Hyperion | 3000 shards | beat Hell |

Shard shop unlocks, same lock and ready-light law:

| Unlock | Price | Gate |
|---|---|---|
| Supply Cache | 360 shards | no feat gate |
| Iron Skin | 900 shards | no feat gate |
| Swift Boots | 800 shards | beat Normal |
| Survivalist | 1000 shards | beat Normal |
| The Armory | 1200 shards | beat Hard |
| Companion Forge | 2000 shards | beat Hard |
| Shrine Mastery | 5000 shards | beat Hell |

Rival cards and the scoreboard show the person only,
never the class name; in a match there are HP bars, no
nametags.

## The core systems

- Crafting: trees, rocks, iron, mithril, gold, and
  herbs. Gold is scarce and pays 25 XP. Proper names
  in the bag, never a zero-count line. Act 1 has no
  beasts, iron, ironwood, gold, or chests; wolves are
  nemesis-stage only; wild bats floor five every act.
  Meals last 20 minutes, elixirs 60, both persist
  through death and closed time; the daily ad triples
  both clocks.
- Relics: 30 in the pool, drafted never bought. Earn
  the relic, keep the relic: saved at earn time, death
  and incomplete runs delete nothing, and all earned
  relics stay on the character always inside the active
  cap. Only five relics owned at a time per class; a
  sixth earn offers a player-chosen swap, and chests
  never reroll a player's kit. Active cap: 2 until beat
  Normal, 3 after Normal, 4 after Hard, Hell and
  Nightmare holding four;
  the fifth slot unlocks on Endless day 21. One upgrade
  per week across every class, levels 1-5 with behavior
  growth at Lv3 and Lv5, scoped to that relic only.
  Rivals start Act 1 with zero, draft one between acts
  to five, and their procs fire. The nemesis tops up to
  the difficulty ladder: Normal 1, Hard 2, Hell 3,
  Nightmare 4, Endless 5.
- Shards: Soul Shards bank the second you earn them and
  are earned only, with one capped exception: starter
  pack / Remove Ads add +10 shards per reward claim;
  mini-quest earn-gate claims also pay shards. Base ads
  and conversions grant none. Death cannot take banked
  shards.
- Weekly reset: friendships reroll, the named nemesis
  rerolls after prestige, and the shard bank clears,
  checked on load, on earn and spend, and on the farm
  clock, so a session sitting across the boundary
  resets then, not at next launch. Earned relics and gift
  stock survive. Everything else keeps accumulating.
- Dispositions: 1 friendly, 2 neutral, 6 enemy across
  the nine match names plus Orin. Before first prestige
  the nemesis is the Mirror (your farm skin, your worst
  enemy's mantle); Apex Champion is removed, and Act
  Four success is the gambit affix upgrade. Gifts by
  mail raise hearts; neutral is the nemesis threshold
  bar, handled with care. Team synergy: rival classes
  help their side, Vesta heals injured rivals, Atlas
  shield-leaps to a friend.
- Scoreboard: per act and total; damage done, damage
  taken, and kills count rivals only, never animals.
  Tap a rival row for their card. The last finished
  board is saved and shown on the Classes page.
- Cartridges: 9 playable mini games on the farm house
  PC: Bubble Trappers, Brick Paddle, Formation Strike,
  Rockfall Blaster, Stack Chef, Serpent Trail, River
  Crossing, Paddle Duel, and Pellet Maze. No Mario,
  ever. Best scores stick.
- Fishing: cast, set, reel, drag at the farm pond.
  Bait once, tension can snap the line, cook the catch.
- Weather and seasons: 1 game day is 2 real hours, a
  season is 84 game days, one real week. Rain waters
  plots. Snow is clumped squares, not white rain.
- Landmarks and lore: three seeded landmark structures
  per act between the structure ring and spawn ring,
  teal ground ring and floating gem, minimap diamonds,
  lore toast on approach once per act. Act 5 arena has
  none. Seasonal animals ride the live season: common
  counts scale and each season brings its signature
  (spring fawn, summer boar, autumn stag, winter wolf),
  gated by act: no beasts in Act 1, deer/boar/rats from
  Act 3, wolves nemesis-stage only.
  Kills drop reagents (venison, tusk, fang, and kin);
  Backpack crafts them into act-buff uses, Bag uses
  them, act-win sale clears what is left.
- Music: title, hub, and matches loop. Acts breathe 5
  seconds between repeats; Endless has its own track.
- Store: Gem Store only for cash. Starter Pack and
  Remove Ads are honest placeholders in debug builds,
  billing not wired, tapping grants nothing; release
  builds hide the unwired store/ad/sign-in surfaces
  entirely (addons/release_gate/). The bundle is decided
  for v1: not sold, debug placeholder only, because the
  $9.99 form conflicts with the Store Charter; a future
  bundle needs a charter-compliant design and Micheal's
  final call. Ad rewards are player-tapped, exact
  reward stated first, calm contexts only, hard daily
  ceilings, never cheat a watched reward.

## Controls

Touch: left stick moves, drag right side to look, pinch
to zoom, round thumb buttons for attack, jump, dash.
Tap the square hotbar to equip. Landscape both ways,
safe-area aware, notch included.

Keyboard: ESDF primary, WASD and arrows fallback. Space
jumps, Shift dashes, left mouse attacks, right drag
looks, wheel zooms, Esc or P pauses. Keys rebind in
Settings. Farm walks on the same schema.

## Where things live

Trust order, right way round: current code and current
docs over old docs, this page over stale summaries, and
Micheal's phone verdict over all of it.

- `README.md`: front door, core invariants, status.
- `INDEX.md`: repo index for builders. `INDEX.json`:
  machine index, query before grepping.
- `docs/`: RELICS, RIVAL_ROSTER, TEAM_SYNERGY, VESSEL,
  HEIRLOOMS, ENDLESS_GIFTS, AD_REWARDS, STORE_CHARTER,
  PASSIVE_LEVELS_PROPOSAL, MINI_QUESTS, RUN_ECONOMY,
  PLAY_STORE, PANTHEON_CHARACTER_SHEETS,
  DORMANT_QUARANTINE, TESTING. SCHEMA, ARCADE_PC, and
  BUBBLE_TRAPPERS are earlier contracts kept as history;
  where they disagree with the docs above, newer wins.
- `game/`: scenes and rules. `addons/`: toolkit modules,
  one removable preload line each, data in and hooks
  out: scoreboard, HUD, crafting, relic draft, rival
  glue, rival procs, player autos, nemesis, pause, held
  weapon, music loop, fat-finger sliders
  (addons/fat_slider/), cozy farm status panel
  (addons/farm_status_panel/), edge smoke, stun gate,
  hoe tend animation, cooking stations, farm paths,
  CC visuals. Dev tools are documentation only
  in `addons/dev_tools/`; no dev code ships and a pin
  proves it. Dormant modules are quarantined, kept not
  trashed, excluded from exports.
- `data/`: relics, recipes, weapons, items, skills.
  `tests/`: scaffold suite, per-slice pins, manifest.
- Audit papers live outside the repo in
  `~/workspace/scavenger-audit/`: FAILURE_LOG.md,
  diagnostic, chunk tracker. Nothing closes on tree
  alone; phone retest closes feel items.
- Saves write atomically, temp file then rename, with a
  `.bak` mirror for the meta save. A crash mid-write
  leaves the old save or the new one, not a torn one.

## Run it and test it

Open the repo root in Godot 4.8 and press play, or:

```text
godot --headless --import
GODOT=/path/to/godot bash tests/run_suite.sh
GODOT=/path/to/godot bash tests/run_suite.sh --pin tests/test_x.gd
```

Play Store path: signed AAB release preset, target SDK
36, runbook in `docs/PLAY_STORE.md`. No AAB has been
built from this tree yet; first CI release run is the
proof. Signing keys stay in Micheal's hands, never in
the repo.
