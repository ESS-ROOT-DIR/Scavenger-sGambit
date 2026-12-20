# Gaps round twenty-six (2026-12-20 overnight)

Three read-only audits (gameplay wiring,
save/economy/clocks, UI/presentation), every acted
claim verified firsthand. Baseline suite untouched
first: 561 exact, controls 1 green + 6 red, boot
clean. Pin first: tests/test_overnight_round26_1219.gd
red before fixes, green 21/21 after.
Eyes: docs/shots/round26_gaps.png (relic draft fully
revealed, cards readable), .import pair.

## Fixed

- Bundle Hyperion stripped by New Game: wipe cleared
  unlocks but kept bundle_owned, ownership derives
  from unlocks, reapply refused already-owned. Paid
  entitlement gone, title promise broken. Wipe now
  re-lands class_starfall/starfall when bundle owned;
  shard unlocks still clear.
- Vulcan death boom: explicit player hit double-hit
  through enemy disposition and hit through friendly/
  neutral; worse, the foe loop read foe.health_node,
  which the player body does not have, so an enemy
  boom script-errored on the player. Foe list is the
  whole policy now, health_of reads the Health child,
  team label follows source side.
- Shadow step stun never disabled the brain: every
  other stun site pairs them, this one did not, so
  the foe fought back through the opener window.
- Hyperion flash stunned allies: nemesis ally fell
  into the stun branch unhealed, creature loop had
  no foe gate (summoned bats, charmed beast, turret
  all stunned). Both read foe policy now.
- Rival summoned bats hunted every rival except the
  owner, peers included. Summon foe list is the
  owner's foe list exactly.
- Fishing saved the whole meta every frame: pond
  tick none/reeling outcomes fell through to
  save_meta, rotating .bak ~60x/sec during a bite
  wait. State-changing events only persist.
- Ad boost can ran dry: sold as full/infinite can,
  watering still decremented and refused at zero.
  Boost watering spends nothing, never refused.
- Rain earlier today watered plots planted after
  the shower: seeded check used the day-so-far
  window. Rain overlap since planted_at now.
- Matches shard shop resurrected after Back: buy
  handler awaited 0.8s then rebuilt unconditionally.
  Screen-generation token; refusal (weekly boundary)
  refreshes instead of sitting lit and silent.
- Match panel scroll carried across panels: reused
  ScrollContainer kept offset into the next panel.
  Reset on panel change, kept on same-panel refresh.
- Relic cards tappable while invisible: choose
  force-ticked the reveal and picked unseen.
  Refused until all revealed; Reduce Motion now
  reaches the draft reveal and damps farm lightning
  flash to quarter strength.
- Rebind capture stayed armed invisibly after a tab
  switch: prompt gone, next key rebound silently.
  Capture clears on open.
- Safe area mixed physical and canvas pixels:
  DisplayServer safe rect compared raw against the
  stretch viewport, so right/bottom insets clamped
  to zero on every phone and left/top over-shifted.
  insets_from_display converts by window ratio, main
  and touch both read it; boot force-apply so hotbar
  and pause get insets without waiting for a flip.
- Blink Strike crit pin leaked: dash pinned
  crit_chance 1.0 even with no teleport, beam ticks
  crit forever, retaliation spent it free. One-shot
  force_crit flag, armed only on teleport, spent by
  beam tick or fired swing, kept on refused swing.
- Rival Fan of Knives hit fawn/stag (player twin
  fixed round 25). Rival Atlas bubble refill 15s,
  player 10s; DETAIL says 10 both sides.
- crop_progression revived by the quarantine rule:
  meta save-clean whitelists call crop_kinds() live
  since round 24, but registry and export excludes
  still parked it, so an export would have broken
  the meta preload. Registry row and excludes out,
  59 modules. Neighbor pins updated truthfully:
  registry count 59 (three pins), herb single-home
  fold, loadout potion/meal whitelist, cartridge
  formation_strike id, safe-area signature string.

Neighbors green: round 25 27/27, round 24 28/28,
safe area cluster 62/62, rival procs safe dormant
19/19, ad economy 26/26, fishing gear 34/34,
archetype unlocks 14/14, damage reaction toolkit
28/28, team synergy 21/21, rival dispatch 18/18,
pin manifest 9/9, gap fixes 18/18, round 16 23/23.

## Named, not guessed (Micheal calls / own slices)

- Rival-vs-rival weapon theatre: team label coarser
  than foe policy, weapon hits same-team filtered,
  charmed beast friendly fire. Ecosystem damage
  economy changes; own slice, his word.
- Slow system: rival/creature slows multiply live
  velocity per render frame (frame-rate dependent),
  shared slow slot stale amount/decay/truncation,
  cold-resist meta nobody writes. Own slice.
- Bag cap eats yields/loot silently with full
  popup/quest/stat credit. Overflow disposition
  (drop/convert/stay) is his; silent loss is not.
- Heart gift partial waste silent; eat/drink
  replacing active buff clock silent. Warn/confirm/
  stack shape is his.
- Hub/farm/matches safe area: match conversion
  landed; non-match scenes still edge-flush.
- Farm Action label vs press priority mismatch on
  pond shore; shore hint-vs-fallthrough is his.
- Farm craft / hub quest rebuilds throw away
  scroll; ready-light lit at consumable cap;
  sub-44 popup rows; hub class-card truncation.
- Shadow step range unlimited (rival band 3-12m);
  kill credit denies summon/turret last-hit;
  inherent autos have no rival twin.
- Unchanged earlier calls stand: skyhook
  rival-side, starfall barrage, Vesta Princess
  ascent/charm gate, rival kit shared clock,
  sanctuary kill-Grace, scatter cone, eat-anytime,
  Epic Cook Set, arena timeout, pierce, tier-4
  fish, bundle/store guard, act_biomes, pest
  remedy, prestige Friday, synergy ad triple, icon
  weight, string ratchet, Iron Skin 900, Merlin
  vegetation, Wukong wood formula, Android Back
  panels, third consumable slot, fish_affixes.

## Phone verdicts owed

Bundle owner New Game: Hyperion still owned. Enemy
Vulcan death point-blank: one boom hit; friendly
Vulcan death: none. Shadow step: foe stands stunned.
Flash with swarm bats out: bats keep fighting;
nemesis ally healed, not stunned. Enemy swarm bats
hunt you, not their owner's peers. Fishing bite wait:
no lag churn. Boost watering: can never empties.
Afternoon planting after morning rain: stays dry.
Shard shop buy then Back fast: shop stays gone.
Store scroll, close, Skills opens at top. Relic
draft: early tap chooses nothing, cards readable.
Rebind tab switch: no silent rebind. Notch right:
HUD/hotbar/pause inside safe area; flip moves them.
Merlin blink strike dash then beam: one crit tick.
Zephyr fan spares fawn/stag. Rival Atlas bubble
refills after 10s clean.

Nothing closes on tree alone: LANDED-HEADLESS until
Micheal's phone retest.
