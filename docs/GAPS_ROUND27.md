# Gaps round twenty-seven (2026-12-20 overnight)

Three read-only audits (gameplay wiring,
save/economy/clocks, UI/presentation), every acted
claim verified firsthand. Baseline suite untouched
first: 561 exact, controls 1 green + 6 red, boot
clean. Pin first: tests/test_overnight_round27_1219.gd
red 17 FAIL / controls green, green 27/27 after.
Eyes: docs/shots/round27_gaps.png (relic swap
readable both ways, incoming wraps, outgoing rows
show descriptions), .import pair.

## Fixed

- Slow system, the named own slice. Rival/creature
  slows multiplied live velocity per physics tick
  while the motor accelerated back toward full
  speed, so depth depended on acceleration and tick
  order. New modular addons/slow_toolkit/: apply()
  stamps the whole slot (left/amount/decay/kind),
  a weaker slow that does not outlast a stronger
  live one is refused (no unfreezing a freeze),
  clear() empties the slot at expiry. Every writer
  routes through it; slow_kind "cold" is finally
  written by both frost novas, so wolf-cloak cold
  resist reads something. Main ticks the slot into
  the motor's new slow_mult target-speed fold,
  player parity; charmed creature direct velocity
  respects it too. Neighbor artemis trap pin updated
  truthfully to slow_mult, same count 25/25.
- Crit Explosion re-procced from its own chain
  hits, both sides: explosion hits crit, became new
  blast centers, branched inside one take_hit.
  Chain gate plus amount gate player side, chain
  gate in rival hit_plan, matching every sibling.
- Rival Vesta sanctuary burn read foe.health_node,
  which the player does not have: script error, no
  burn, tick aborted. health_of resolves it; gate
  key carries the owner so overlapping sanctuaries
  both burn.
- Dash relics skipped normal L1-2 dash and Skyhook
  dash while rivals procced at any level. Proc
  block extracted to _dash_relic_procs(), called on
  every consumed dash; refused dash procs nothing.
- Derived save gates: tampered last_class
  auto-started locked Hyperion at boot, tampered
  difficulty paid Nightmare above the win ceiling.
  Both re-derive at load; bundle Hyperion and
  earned Nightmare preserved.
- buy_unlock ignored feat tiers (caller-enforced
  only): Shrine buyable with no Hell win through
  any future caller. Meta enforces, bundle bypass
  stands.
- Eat-lowest described the best item and ate the
  grey. _worst_item mirrors _best_item; the button
  now advertises what it consumes.
- Relic swap choice was blind both ways: outgoing
  description dropped by swap_text, incoming
  description clipped by the unwrapped panel head.
  Both readable now (eyes shot).
- Legendary forge rows never refreshed after the
  spend: forged row stayed lit, siblings kept
  pre-spend affordability. Same origin-preserving
  rebuild as _buy_unlock.
- Farm bag/mail and hub classes/quests rebuilds
  queue_freed without removing: one frame of two
  visible panels/columns on every craft press.
  remove_child first, main parity.

Neighbors green: damage reaction 28/28, rival proc
dispatch 17/17, rival class dispatch 18/18, team
synergy 21/21, pause bypass 13/13, round 26 21/21,
archetype unlocks 14/14, cc visuals 8/8, artemis
trap 25/25, pin manifest 9/9.

## Named, not guessed (Micheal calls / own slices)

- Weekly reset rerolls rivals mid-arena on first
  earn/buy after the boundary: shard wipe must be
  immediate, rival reroll must defer to hub/farm.
  Own slice, persisted pending flag.
- Ready-lights stale across time boundaries (hub
  rewards past cooldown/midnight, store rows lit
  with last week's shards). Display effective
  shards without firing the reset in-match.
- Bait cap eats drops while toast says paid;
  unknown-id leaks in bait/rods/koi/rival fish.
- Farm overlays stack around the bag panel
  (Rewards buried-but-tappable, Use PC on top);
  shard-shop/mailbox scroll loss; farm RowBar
  ellipsizes the exact deal on eat/drink rows.
- Friendly ally holes: teammate hunts player's
  summoned bats, synergy peel hits charmed beast;
  summoned bats never get damaged wiring; rival
  grapple slam / Fan of Bats omit weapon (bleed
  dead); rival Glass Cannon ambush flag never set;
  rival bandage ignores relic heal_mult penalties;
  rival Atlas ICD reads player's Swift Boots.
- Bundle consumables vs New Game re-land; future
  season_week freeze length; quest claim toast.
- Unchanged earlier calls stand: rival-vs-rival
  theatre, bag-cap overflow, heart-gift waste,
  eat-replaces-buff, non-match safe area,
  pond-shore label, shadow step range, kill credit
  summon last-hit, skyhook rival-side, starfall
  barrage, Vesta Princess ascent, arena timeout,
  pierce, tier-4 fish, bundle/store guard,
  act_biomes, pest remedy, prestige Friday,
  synergy ad triple, icon weight, string ratchet,
  Iron Skin 900, Merlin vegetation, Android Back.

## Phone verdicts owed

Vines/rope/frost on rivals: slow depth reads true
and steady, freeze not broken by a weaker slow.
Wolf cloak: rival Merlin frost bites less. Crit
Explosion in a pack: one blast, no chain storm.
Enemy Vesta sanctuary burns you standing in it.
Dash Aegis/Nova/Trail at level 1 and on Skyhook.
Swap screen readable both ways. Forge row flips to
forged in place. Eat-lowest label matches the item
eaten. Craft presses: no double-panel flicker.

Nothing closes on tree alone: LANDED-HEADLESS until
Micheal's phone retest.
