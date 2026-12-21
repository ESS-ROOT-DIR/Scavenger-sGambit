# Round eighty-eight: Endless built

Baseline `0610f81`. Micheal 2026-12-21 15:29-15:51
EST: single act, all animals, all rivals, center
relic shrine heal, shard shop, gem sinks, turrets
day 6, second meal day 11, fun day 16, fifth relic
day 21, cosmetics day 26, leave/death keep, safe
zone attack drops, nemesis respawn chance 20%
random skin no tell.

## Built

- New modular toolkit `addons/endless_mode/` (rules,
  ladder, prices, spawn plan, safe zone, nemesis
  roll) plus README. One preload line in main.
- One act on the Act Four map profile. No transitions,
  no Act Four victory, no nemesis arena. Day clock
  4:30 like an act. Day end opens the center relic;
  enemy in the purple circle blocks; claim drafts a
  relic, then morning rolls on the same map.
- All nine rivals whatever the difficulty dial says
  (stats still read the dial, shaping). All animals
  from day one: rabbit, rat, bat, beast, stag, fawn,
  boar, wolf pack. Dead animals restock each morning.
  Rivals draft a relic and restock tier-2 supply
  cache each morning. Scaling: old loop table, one
  loop per five days, cap 10.
- Morning ladder, permanent: day 6 three shrine
  turrets every Endless run, day 11 second brought
  meal, day 16 shrine fireworks (cool, near-useless,
  also on secret-nemesis kill), day 21 fifth relic
  slot, day 26 onward cosmetics/materials once per
  week (first unowned farm decoration, else wolf fur
  and embers).
- Center shrine shop, opened at the center only in
  Endless: Leave Endless keep everything, shrine
  heal (free with Shrine Mastery, else 25 gems),
  turret repair 20, turret rebuild 40 rising +20 per
  rebuild in the run, relic reroll 30, respawn delay
  +15s 35, safe-zone expand 60s 30, companion revive
  25, bandage 15 shards, cooked meat 25 shards, then
  the permanent shard store rows. Ready light green
  exactly when buyable.
- Safe zone: green ring radius 10m at the shrine.
  Hard protection inside; attacking from inside
  drops it 10s. Turret fire never drops it. Rivals
  focus turrets while the player is protected.
  Existing bleed/poison brought in still ticks
  (shaping).
- Turrets: three at radius 7.5m once unlocked.
  Rivals can kill them; player-side damage is
  refused in Health. Turrets never start a neutral
  fight (autos law). Dead turret rebuilds at shop.
- Leave at center or die: keep everything either
  way. Materials convert home, loadout and heirloom
  progress keep, no death settlement.
- Rival respawn: random creator skin every time.
  20% an enemy slot secretly returns as the nemesis:
  same person, same disposition, same minimap color,
  no announcement. HP x1.6, damage x1.3, relics
  topped to five for that life only, companion
  guaranteed. Death by the player pays +25 shards
  and +5 gems and only then says what it was.
  Friendly/neutral slots never roll (shaping).
- Companion down (shaping, gives the revive sink a
  state): a hit dropping the player under 20% in
  Endless downs the companion until shrine revive
  or morning.

## Proof

- Pin `tests/test_overnight_round88_1219.gd`: red
  first (turret guard and reskin missing), then
  13 PASS exact. Manifest rows for pin and shot.
- Eyes: `docs/shots/round88_endless_center.png`
  (Endless Day 1 HUD, safe ring, turrets, 9 rivals,
  42 creatures) and `round88_endless_shop.png`
  (rows readable, ready-lights correct). Eyes caught
  the safe ring standing as a giant hoop overhead
  (torus rotation), then buried under slopes; fixed
  flat at waist height.
- Suite GREEN 561 PASS exact, floor 561, boot
  clean, truth-gate controls 1 green + 6 red.
  Neighbors round87 pins 7/7 and 12/12.
- INDEX 1,552 files, triplicated md5-identical
  (285017e25f00f3c4eb1494e73bd4d9af).

## Named shaping, Micheal's feel calls

- Gem/shard prices, safe radius 10/14, drop 10s,
  turret ring 7.5m, nemesis x1.6/x1.3 and loot,
  companion-down threshold, fireworks as the day-16
  fun, cosmetic choice order, difficulty dial still
  governing rival stats while roster is all nine.
- Hub/class shard shop untouched. In-match store
  outside Endless untouched.
