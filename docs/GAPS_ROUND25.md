# Gaps round twenty-five (2026-12-20 overnight)

Three read-only audits (gameplay wiring,
save/economy/clocks, UI/presentation), every acted
claim verified firsthand. Baseline suite untouched
first: 561 exact, controls 1 green + 6 red, boot
clean. Pin first: tests/test_overnight_round25_1219.gd
red 14 FAIL / controls green, green 27/27 after.
Eyes: docs/shots/round25_gaps.png (hub Classes only,
Quests closed behind it no longer), .import pair.

## Fixed

- Summoned bats leaked through pause: main is
  PROCESS_MODE_ALWAYS and _spawn_summon never set
  pausable, so Vampiric Swarm bats kept fighting
  behind the pause panel. Pausable like roost bats.
- Weekly legendary burned unpaid: betrayals lower
  the friendship cap (600 at two betrayals) below
  the grant gate (800), so due fired, claimed
  marked, grant refused, and mail still said "This
  is yours now". Claim marks and mails only after
  the grant lands.
- Pond RNG reseeded from the world seed on every
  farm entry: identical first cast forever, a
  repeatable koi loop for one worm. Seed mixes the
  lifetime cast count; same state still reproduces.
- Gem drops died unpaid at act cleanup while XP
  orbs credited. Gems credit the same way, premium
  class attribution included.
- Plot timestamps were not future-clamped: a
  clock-forward save froze the 24h growth clock at
  banked progress. planted_at/half_at/growth_anchor/
  rain_credited_unix clamp to load-now in SaveClean.
- Bait cap ate paid bait: buy charged full price
  for five and landed two at 997 stock. Buy refuses
  when the full count cannot land; bread/grub craft
  refuse before spending ingredients; ready-lights
  go dark at cap.
- Hub panels: closing Your Scavenger resurrected
  every hidden panel (blind visible=true on all
  children); now snapshot-restore. Classes/Quests/
  Gem Store stacked behind each other with no
  exclusion; opening one closes and raises over
  the rest.
- Keyboard panel keys were open-only: the paused
  early-return sat before craft/bag/skills/store
  toggles. They read above it now, forced-choice
  gate unchanged.
- Held touch leaked through panel close: press-and-
  hold Attack inside the menu fired on the first
  unpaused frame. Resume and panel Close release
  held touch.
- Rival Atlas never retaliated: the rival branch
  gated monk only. Back attacks only, 3x, max
  current bleed stacks by level, one slow stack,
  5s ICD, player numbers and law.
- Rival dodge level-delta recomputed from inherent
  + auto and dropped relic/affix elusive on
  level-up. Incremental like armor now.
- Farm ignored settings: quality hardcoded ultra
  every entry, look drag hardcoded double the match
  base and deaf to the slider. Farm reads the same
  settings resource; drag is match base x sensitivity
  (feel change at sensitivity 1: half the old farm
  drag, Micheal's hands judge).
- Fan of Knives hit prey: fawn/stag joined
  rat/rabbit in the exclusion, DETAIL "only real
  threats".
- Neighbor pin staging repaired truthfully, same
  count: test_atlas_retaliation 12/12 (loading cover
  down, revealed, player pausable, herb in bag;
  rot from the pause-gate and transition-freeze
  rounds, not this round's code).

Neighbors green: pin manifest 9/9, damage reaction
28/28, pause bypass 13/13, round twenty-four 28/28,
round twenty-three 26/26, classes page 12/12,
fishing gear 34/34, gift grants 12/12, weekly
friend 9/9, weekly reset 6/6, atlas retaliation
12/12 after staging repair.

## Named, not guessed (Micheal calls / own slices)

- Wukong carried-wood scaling: DETAIL promise, no
  reader; points formula was a guestimate, his
  hands set it. Merlin nova staff-feed/beam-stack
  magnitude unwritten. Monk corridor damage and
  FoF stun DETAIL vs live; rival kick/FoF diverge.
- Rival kit cooldown outliers (grapple/blink/kick/
  FoF/blink-out) vs toolkit parity contract: could
  be deliberate rival pacing, his word.
- Team Synergy bypasses class level gates (beta
  shaping). Neutral rivals auto-targeted by player
  systems. Rival speed/stealth-speed deltas. Rival
  beam classes fire projectiles, no beam mechanics.
- Farm Use PC / Rewards float over the bag panel.
  Controls panels uncapped 2x UiScale, bottom
  clipped 12px. Ad ready-lights stale while a
  surface sits open. Settings Reset exempts the
  cooldown-display row.
- Watering charge spent at start, walk-away loses
  it. Farm day-turn while standing skips daily
  mail/prestige gift. Ad meal toast overstates when
  banked. DETAIL text arithmetic mismatches
  (trap cooldown total, deadeye x4, Lilith
  lifesteal totals, Zephyr slam, eclipse floor,
  class-select descs).
- Unchanged earlier calls stand: skyhook
  rival-side, starfall barrage, Vesta Princess
  ascent/charm gate, rival kit shared clock,
  sanctuary kill-Grace, scatter cone, eat-anytime,
  Epic Cook Set, arena timeout, pierce, tier-4
  fish, bundle/store guard, act_biomes, pest
  remedy, prestige Friday, synergy ad triple, icon
  weight, string ratchet, Iron Skin 900, Merlin
  vegetation, Artemis L10 trap reset, Hyperion L8
  return-pass, Zephyr L4 razor wind, Android Back
  panels, third consumable slot, fish_affixes.

## Phone verdicts owed

Pause with swarm bats out: nothing fights behind
the panel. Weekly friend betrayed twice then maxed:
no false legendary mail, week not burned. Fishing
leave/re-enter: first cast differs. Portal with gem
drops out: gems bank. Bait buy/bake at near-full
stock refuses, wallet intact. Hub: open Quests,
Classes, Gem Store in any order, one panel stands;
Your Scavenger Back resurrects nothing. Keyboard
C/bag/skills open and close. Hold attack in pause,
resume: no swing. Rival Iris back-hit counters 3x
with bleed, front hit nothing, ICD 5s. Farm camera
drag feel at your sensitivity; quality tier sticks.
Zephyr fan spares fawn/stag.

Nothing closes on tree alone: LANDED-HEADLESS until
Micheal's phone retest.
