# Gaps, Round Eighteen: Frame Rate Is Not a Stat

Overnight round eighteen, 2026-12-19. Method: three
read-only audits (gameplay wiring, save/economy/
clocks/stats, UI/presentation/farm) against live
callers after round seventeen, every acted claim
verified firsthand. Genuine gaps fixed here; Micheal
calls named, not guessed. Nothing closes on tree
alone; phone verdicts owed. Not pushed by this round.

## Fixed this round

- Orbital blades hit per frame, no ICD. Player and
  rival blades called proc_hit every tick a foe was
  within 2m, so contact DPS scaled with the frame-cap
  setting (30/60/Max): about 180 raw DPS at 30fps,
  360 at 60, more uncapped, Health's min-1 floor
  included. New modular `addons/contact_gate/`:
  per-foe interval, caller-owned gate, delta-advanced
  so pause freezes it. Blades now hit one foe every
  0.25s (6 damage, 24 DPS at full contact, shaping
  for Micheal's hands), player and rival alike.
- Fire and sanctuary zones paid per frame. Delta
  damage (6/8 DPS written) floored to 1 per frame in
  Health: 30-60 DPS by frame cap, and overlapping
  fire zones (rocket trail spawns one every 0.15s)
  each paid independently. Zones tick through the
  same contact gate in half-second ticks at the
  written DPS, keyed foe+kind, so overlap shares one
  tick and never stacks.
- Slipstream's headline was dead on three classes.
  "Dash recharges 20% faster" rode `dash_cooldown`,
  which the nimble/gear exclusion zeroes for Atlas,
  Artemis, and Lilith, and the plain pre-L3 dash
  ignored it for everyone. Own key
  `slipstream_dash_cd`, applied like Windstep: every
  class, normal dash included. Rival dash scale folds
  the same key. Move speed and sidestep parts already
  worked.
- Charmed creatures and turrets attacked friends.
  Charmed nearest-rival and the turret foe branch had
  no disposition gate: friendly and nemesis-ally
  rivals were valid targets, direct take_hit bypassing
  team labels. One `_player_side_foe` seam now serves
  player, turret, and charmed targeting.
- Fresh runs kept duration-left cooldowns. Reset
  cleared deadline metas but not `_trap_cooldown` or
  `monk_stomp_cooldown`: die with trap or Fists of
  Fury cooling, start the next run still cooling.
  Both zero in the same reset block.
- UI color scheme setting did nothing. The row was
  visible (Default/High contrast/Warm/Cool), stored
  and persisted, read by nothing. Hidden like its
  dead siblings until a reader applies it; a visible
  High contrast promise nothing keeps is worse than
  no row.
- Random seed hid in pause settings. The match
  settings extra row reseeded the RNG and overwrote
  `run_seed` mid-match from pause, so the summary
  would report a seed the run was not played on.
  Row removed; Matches owns seed.
- Body separation ran behind the pause panel.
  Boundary clamp and separation push execute in
  `_process` (main is ALWAYS) before the pause
  return, moving bodies while frozen. Both gated on
  the menu-paused check already computed there.

## Audited, left for Micheal's call or next rounds

- Rival-vs-rival weapon combat blocked by the shared
  "rival" team label: brains acquire each other,
  weapon layers reject same-team hits, only procs
  land. Real theatre, but fixing it changes the
  ecosystem's damage economy; named as its own slice
  with disposition-aware gating, not folded in here.
- Weekly gates read stale `season_week` in-match
  (long pause across the boundary can double-grant
  premium/upgrade); roost bats bypass rival-kill
  decay (uncapped creature shard faucet, cap value
  is shaping); unknown relic/class ids in save
  containers (slot theft, null-row panel crashes);
  stats save timing, overkill recording, per-tick
  rounding erasing bleed/HoT from lifetime stats.
  All verified genuine, next-round candidates in
  that order.
- Team-synergy threat selection (boar/wolf kinds,
  friendly peel vs neutral/nemesis ally), peel
  cooldown burned on no-op, rival stat parity drops
  (dodge/secondary/lifesteal), big bomb fuse surviving
  act transition, shadow-step cooldown before target
  check.
- Safe-area misses (buff chips, hotbar bottom, farm
  corners, hub flush edges, arcade d-pad clip),
  fat-finger rows under 44px, scrollbar gutters and
  passive detail reflow, meal row truncation, farm
  shop shard balance hidden, ready-light leftovers.
- Unchanged Micheal calls: pierce, tier-4 fish,
  bundle/store guard, act_biomes, Epic Cook Set,
  Endless eat-anytime placement, pest remedy,
  prestige Friday gate, synergy ad triple, icon
  weight, string-ratchet blind spot.

Pin: tests/test_overnight_round18_1219.gd, 17 checks
with positive controls (gate opens after interval,
turret still targets enemy, separation pushes
unpaused, frame cap row visible). Red first: gate
absent, Slipstream mult unchanged 3.0 to 3.0.
Neighbors: settings surface 11/11, pause bypass
13/13, rival proc dispatch 17/17, mithril relic pool
12/12 (pin updated truthfully to the new key, same
count), artemis trap 25/25, wukong kick 24/24,
settings fix 19/19. Eyes: docs/shots/round18_gaps.png,
blades around Atlas, rival in frame with HP bar,
phone aspect; first stagings failed eyes (rival
behind house, then brain walked it off) and were
restaged pinned per frame.
