# Gaps round thirty-eight (2026-12-20)

Micheal rulings 05:41-06:06 EST, landed headless in VM.
No push from this worker; parent verifies phone HEAD
(round thirty-seven push completion) then pipes.

## Rival and class cards
- No this-run section, no lifetime/tracked wording.
  Plain table rows label/value, aligned columns:
  Disposition, Friendship hearts + n/1000, Kills,
  Deaths, Damage to you, Damage from you, Healing,
  Acts, Farmed, then farm stock rows.
- Classes card same table treatment, no Lifetime
  header, no last-run line.
- Recording law: only player<->rival actions record.
  Rival-on-rival and animals never. Rival self-heal
  no longer records; player<->rival healing records
  by actual HP restored. Rival death records only
  when the player dealt it.

## Rival farm stock
- Daily accrual by disposition (friendly 1.2,
  neutral 1.0, enemy 0.9, nemesis 1.5 shaping),
  personality specialty, friendship and gifts lift
  yield, perishables decay 10%/day, catch-up cap
  7 days, stock caps. Weekly reset carries stock;
  shards_banked still clears with shards.
- Interact once per rival per farm day: friendly
  Claim share (quarter, free), neutral Trade
  100 gold (quarter), enemy Raid farm (third,
  grudge +1), nemesis raid half, grudge +3.
  Goods credit real player stocks. Aggregate crops
  credit as berry, seeds as herb seed (named
  simplification).

## Creator
- Phantom mechanism: hub face portrait SubViewports
  shared the main World3D, portrait bodies at origin
  rendered inside the creator studio. Both portrait
  viewports now own their world; close removes the
  creator immediately before queue_free.
- Outfit color changes the entire outfit
  (primary + secondary + trim together).
- Accessory color separate: trims and capes, rides
  outfit.trim, persists in vessel data. Order by
  design: outfit sets trim too, accessory after
  overrides trim/cape only.

## New game bag empty
- Starter grant removed from Meta.wipe: no herbs,
  berries, bread bait, seeds, swift mint, worms.
  Fishing starter worms zero. Earned kits
  (Survivalist, supply cache) are separate.

## Farm plot quad pricing
- First buyable plot 500 gold + 50 Soul Shards +
  5 premium + 1 ember. Fifteenth and final
  20000 + 2000 + 200 + 40. Geometric ladder
  shaping between, other currencies proportional
  (shards gold/10, premium gold/100, embers
  gold/500 min 1). Refuse short any, ready-light
  only when all four affordable. Past eight plots
  still waits for gift field unlock.

## Rare resource spawns
- Rarer tiers center-weighted (iron power 1.7,
  gold/tier2 2.1, tier3 2.6 shaping), common
  spread wide. No spawns buried in structure
  footprints or within 8m of structure anchors.
  Guarantee conversions pick closest to center.

## Bleed across acts
- Bleed, poison, slow slot, trap/disengage slots,
  stun and ICD clear on every body at act
  transition. Nothing carries Act 1 into Act 2.

## Artemis rabbits and shop smoke
- Artemis resource farming swings cannot hurt
  rabbits, player and rival. Combat swings
  untouched.
- Purple swirly smoke confirmed on class unlock;
  same smoke now on the Shard Shop button on the
  previous page when anything inside is buyable
  and not owned, shard and difficulty/feat gates
  both respected.

## Rope trap and stacking slows
- Mechanism: player traps caught hostile
  disposition only, so a neutral Iris walked
  through un-CCd. Player trap now catches
  player-side foes (enemy and neutral), friend
  and nemesis ally still spared. This supersedes
  the 2026-12-19 neutral-spared form.
- Trap slow and disengage slow stack: separate
  slots, multiplicative, total capped at 95%
  slow shaping. Player and rival Artemis parity.
  CC coils read the trap slot.

## Bag relic description
- Relic rows in Backpack and Bag are tappable;
  tap opens description panel: title, synergy
  tag, effect including affix line, level when
  above 1, fat Back and Close.

## Proof
- Pin tests/test_overnight_round38_1219.gd 49/49.
- Neighbors green: rival card, fishing shop,
  round34, round36, round37, final character
  rulings, spawn spaces, artemis trap 25,
  cc visuals, rabbit stacks.
- Suite 561 PASS exact / floor 561 / 0 FAIL,
  truth controls 1 green + 6 red, boot clean.
- INDEX triplicated identical, 1365 files,
  4431 functions. Manifest 634 test files,
  each exactly once.
- Eyes: docs/shots/round38_rivals.png,
  round38_creator.png, round38_shop_smoke.png,
  round38_relic_detail.png (2400x1080).

## Stale neighbors named, not hidden
- test_start_plots.gd migration checks fail
  pre-existing stale (round thirty-six named it);
  new quad price checks in that file pass.
- test_overnight_round35_1219.gd one fail:
  Act 1 clean earned relic waits, superseded by
  round thirty-seven relics-always ruling.

## Shaping for Micheal feel
Rival farm yields/specialties/decay/caps,
share/trade/raid fractions, trade 100 gold,
plot ladder intermediates, rare spawn power
curves, trap+disengage 95% cap.

## Phone verdicts owed
Rival table readability and interact reach,
share/trade/raid feel and stock pace, creator
phantom gone, outfit whole color, accessory
trim/cape, new game bag empty, plot quad prices,
rare spawns nearer center none buried, bleed
cleared at act change, Artemis farm swings spare
rabbits, shop smoke lit only when buyable,
rope trap CCs Iris, trap+disengage stack feel,
bag relic description.
