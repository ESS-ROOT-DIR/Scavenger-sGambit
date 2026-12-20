# Final character testing readiness

Micheal, 2026-12-19: build the entire expected list, ducks in a row,
everything in place and wired, so he can do full final testing for
each character. He will reset new game quite a bit, testing gold
made, gems made, and everything. Up to date before he starts.

Sources of truth for the build:
- Expected passives and inherent talents list, Character Sheets chat
  2026-12-19, summarized in memory 2026-12-19.
- docs/PASSIVE_LEVELS_PROPOSAL.md, levels 2/4/6/7/8/9/10 named
  passives, strength-only law.
- docs/PANTHEON_CHARACTER_SHEETS.md, corrected where later rulings
  supersede it.

## Wiring audit, every character

For each of Atlas, Artemis, Zephyr, Vulcan, Merlin, Vesta, Lilith,
Wukong, Hyperion, verify in code and with a behavior pin, not a
string check:
- Inherent talents all live: instant farming lines (Atlas rock not
  gold, Artemis and Vesta Grasses, Merlin vegetation not Grasses no
  trees, Wukong trees), aggro exceptions, starting gear, base armor,
  crit, retaliation, dodge, lifesteal, bubble, charm, starfall.
- Dash at level 3, jump at level 5, normal dash and jump before.
- Passive levels 2/4/6/7/8/9/10 named, click detail with guts,
  strength-only, rival parity where the kit is symmetric.
- Weapon tiers consume lower, armor lines correct (Vulcan iron to
  mithril, Hyperion leather to iron, Wukong born leather).
- Team synergy inherent per class.

## New game reset cleanliness

He resets repeatedly. Every reset must be a true fresh start:
- Gold, gems, shards, unbanked shards at starting values.
- Relics all classes, legacy, and kept cleared.
- Unlocks, victories, difficulty gates back to start state.
- Farm, storage, plots, food, elixirs, recipes, fish, seeds cleared
  to new-game state, no leftovers from the last character test.
- Class stats and lifetime counters behave as designed for a fresh
  game, no stale carryover inflating gold or gem counts.
- Save, quit, relaunch after reset shows the same fresh state.

## Economy counters he will test

- Gold made and gems made count exactly what was earned, per act
  and total, no double counting on act transition, death, victory,
  or relaunch.
- Shards bank instantly, never lost on death.
- Scoreboard player damage rivals only, bleed death counts as
  player kill.

## Delivery

- One thing at a time, work, tell, push always-pipe, next.
- Suite exact, INDEX rebuilt, hash reported to Micheal with a plain
  pull-and-test account: what is wired, what is still shaping.
- Nothing closes on tree alone. His phone runs close it, one
  character at a time.

## Landed headless 2026-12-19

- Player XP Normal 35x / Hard 45x / Hell 55x / Nightmare
  65x, HUD and level-up path reading the same table.
- Artemis Bow/Ironwood Bow attack speed -20%, rabbit
  scaling on top, Repeater Crossbow unaffected, player
  and rival parity.
- Atlas bleed double base from level 1 through the tree,
  cap 5 inherent / 10 at L4 / 20 at L9, retaliation
  applies current max with one slow stack, 5s ICD.
- Behavior pin `tests/test_final_character_rulings_1219.gd`
  covers XP thresholds, bow/repeater/rabbits, bleed cap
  and double DPS, passive table completeness, economy
  earn/spend exactness, New Game reset cleanliness, and
  reset save/reload. Phone verdict still owed.
- Atlas deflect talent: 25% shaping chance to deflect a
  projectile and reflect its full incoming damage to the
  shooter; melee never deflects, reflected hits cannot
  chain. Player and rival Atlas parity.
- Rival base attack speed -20% all archetypes, player
  untouched. Artemis traps visible armed, ensnaring
  animation on trigger, one-time use, visual cleanup on
  trigger/expiry/reset. Backpedal joystick spin half rate.
- Farm: seeded plots water with the can; rain shower auto-waters while player is
  active in farm, not standing, no can. Pier visual
  removed, bobber deep red/white only while fishing,
  tending hoe swing arc strengthened.
- Zephyr L7 Skyhook wired: grapple targets enemy in facing
  cone to 18m and pulls Zephyr to the enemy, never
  reverse; wall grapple remains with no target.
- Chest unlock: depleting timer bar, lid rattle/crack
  animation, flies open. Zephyr jump medallion twin
  chevrons read double jump; L7 dash is Skyhook grapple.
- Atlas L1 bubble 20 own shield. Zephyr base HP 70.
  Zephyr jump never monk uppercut/heroic leap; start
  relics only kept relic, none on fresh save.
- Food/elixir/meal rarity affixes: grey 0, green 1,
  rare 2, legendary 3, Diablo basic lineup, folded into
  effect damage/heal/haste.
- Starter farm: herb seeds 5, swift mint 3, berries 2,
  bread bait 3, herbs 2. Wheat bought in seed shop;
  rare wheat/endless later shaping.
- Endless rivals random creator skins per loop, no
  visual cue. Melee rival near player not hurting 2s:
  Sims gibberish talk bubbles, ! ?? paranoia, varied
  6-14s cooldown, bubble 2s.
- Relic clear: live enemy/nemesis rivals inside the purple circle only block; one purple ring visual, nothing else.

## Apex removal and gambit reward, Micheal 2026-12-19

- Remove Apex Champion entirely. Act 4 progresses from Act 3
  like every other act, no converted boss body, no champion
  portal gate, objective text updated.
- The gambit stays. Its reward is not keeping relics, retaining
  one at victory already does that. Gambit success turns a
  grey/common relic uncommon by adding one affix. Player picks
  the relic, affix rolls with luck, repeatable by grinding.
  Same ladder as food: grey, green one affix, rare two, on up.
- First nemesis until prestige: mirror of the player's current
  farm character. Loophole story: every run leaves a you behind,
  the gambit makes you fight the one who stayed. After prestige,
  weekly rival nemesis takes over.
- Mirror nemesis: player farm skin, archetype of rival who did
  most damage to / killed player most this run per scoreboard.
  Fallback: class player did most damage with.

## Landed headless 2026-12-19 (phone verdict owed)

- Apex Champion removed: Act 4 rivals plain, portal on clock,
  relic draft, gambit grey-to-uncommon pick (player picks relic,
  then green defense affix), Extract vs Face Nemesis, retain one.
- Gear affixes (game/gear_affixes.gd), different from food
  affixes: grey plain, green/uncommon defense pick, purple
  offense, legendary exactly one build-changing synergy affix.
  Luck/grind odds shaping: grey 55 / green 27 / purple 13 /
  legendary 5, luck shifts up to 20 off grey.
- Mirror nemesis until prestige: farm skin, worst-enemy
  archetype by scoreboard damage/kills, fallback class player
  did most damage with. Weekly named nemesis after prestige;
  no named nemesis disposition before prestige.
- Act gating (game/act_gating.gd): Act 1 no beasts, iron,
  ironwood, gold, chests. Act 3 deer, rats, poison; boar exactly four Act 4 only,
  rat poison bite + Rat Poison drop. Wolves in packs (3-5) and
  wild bats roost every act (floor five, +5 nemesis stage,
  Micheal 2026-12-19 endgame fix); wolves are the nemesis-only
  pack. Kill-roost vengeful bats remain the separate universal law.
- Wolf fur banks from nemesis-stage wolves. Permanent legendary
  armor + weapon per owned class at the Armory, costs shaping:
  armor 3 fur / 25 jewels / 1500 gold / 300 shards, weapon
  2 fur / 25 / 1500 / 300. One legendary synergy affix each,
  effects folded through _effect. New Game wipes fur, gear,
  relic affixes.
