# Gaps round nineteen (2026-12-19 night)

Three read-only audits (gameplay wiring, save/economy/
clocks/stats, UI/presentation/farm/accessibility), every
acted claim verified firsthand against live callers.
Pin first: tests/test_overnight_round19_1219.gd red at
18 FAIL / 6 PASS controls, green at 24/24 after fixes.
Baseline suite untouched first: 561 exact, controls
1 green + 6 red, boot clean.

## Fixed

- Weekly boundary in-match: retain-upgrade offer, nemesis
  premium upgrade, and nemesis reward now key off
  Meta.week_key_now(), a non-mutating forward-only week
  read. A match crossing the week boundary no longer
  spends last week's slot or double-grants. Mail gift,
  weekly friend pick, archetype buy, and farm bucket/hoe
  apply the weekly season at press, so sitting in a panel
  across the boundary cannot spend stale shards or claim
  a second legendary/friend.
- Unknown ids cannot brick a save: load whitelists kept
  relics, drafted relics, class relics, adorned armor,
  relic affixes, and loadout to known classes/relics/
  consumables. purge_removed_relics also purges unknown
  ids everywhere, record_class_relic refuses unknown ids,
  and swap/retain row builds filter to known relics.
- Nemesis main-ability upgrade persists: Meta.
  main_ability_mult saved, load-clamped, reset on New
  Game wipe. Stacking cap/decay is Micheal's shaping call.
- Fractional stats carry: class and rival damage/healing
  rows accumulate sub-unit remainders (carry keys), so
  bleed/HoT ticks land in lifetime totals instead of
  truncating to zero forever.
- Overkill records actual: Health clamps emitted/returned
  damage to remaining HP after soak. A 200 hit on 3 HP
  records 3; lifesteal on the return value is actual too.
- Team synergy threats: boar and wolf count as creatures,
  own-side summons are not threats, neutral and
  nemesis-ally rivals are not threats to the player side,
  a neutral mauling a hostile ally still counts. Peel
  fires only with a threat inside its radius, so ally
  cooldowns no longer burn on empty air. Hit-threat team
  label follows actor side.
- Rival parity stat block: secondary_damage_scale,
  deadeye_back, elusive_bonus, lifesteal_bonus now flow
  through RivalGlue.stat_block and apply: rival dodge
  (Zephyr 25 / Lilith 30 inherent + Elusive, cap 45,
  others 60), climber back_damage_mult 0.5, secondary
  weapon scale, class back bonus (climber +1.0, phantom
  +1.5) plus deadeye, Lilith base lifesteal 15%/30% vs
  bats plus bonus on hits and bleed ticks.
- Shadow step searches for a foe before burning its 45s
  cooldown. No range cap added; range is balance.
- Bomb fuses die with their act: player and rival big
  bombs capture run serial + act + run-over state and
  abort across transitions; rival ring uses bomb_radius.
- Pending orbital hit lands on the stored tracer target
  when still a valid foe in range, not first foe in list.
- Turret and summon foe lists spare own-team summons,
  friendly rivals, and the nemesis ally. Trap targeting
  is disposition-aware; neutral-owner traps root nobody
  (the old boolean rooted friends).
- Pause settings: cooldown-display row saves and applies
  live; duplicate Texture row removed, Quality owns it.
  Camera distance slider and save clamp aligned to the
  live 6-30 range.
- Safe area: insets cached, polled once a second so a
  180-degree sensor-landscape flip moves buff chips,
  gem box, hotbar, and touch controls with the notch.
- Arcade d-pad arms stay on screen at zero insets
  (2.46r center).
- Main panel scrollbar always shown with a reserved
  gutter margin; rows never run under the bar or reflow
  mid-tap. Eyes: docs/shots/round19_gaps.png, Atlas L10
  skills panel, first shot caught text under the bar,
  restaged after the gutter fix.
- Fat targets: farm shop rows floor 48, farm ad rows
  324x44, farm status Home/edit/Save 44, hub secondary
  and back rows 48, creator swatches 44px in a wrapping
  grid, hub no longer shrinks swatches to 24.
- Farm shop header shows shard balance beside gold and
  embers. Meal/eat rows split on both dash forms in the
  RowBar styler; right column ellipsizes instead of
  squeezing the item name.

## Named, not guessed (Micheal calls / own slices)

- Rival-vs-rival weapon combat theatre: brains acquire
  each other but the shared "rival" team label makes
  weapons skip same-team, so only procs/kit/bleed land.
  Fixing changes the ecosystem damage economy. Own slice.
- Roost-bat faucet cap value; bomber prey auto-kill rate;
  rivals acquiring turrets; neutral synergy policy;
  main-ability stacking cap; loot word popups vs the
  no-floating-words law; quest claim gold border vs green
  ready-light; rain visible all day vs mechanical shower
  window; camera minimum distance feel; creator swatch
  and arcade button size feel.
- Kit-hardcoded rival auto keys still dead (scatter_volley,
  sanctuary_grace, blink_phase, grapple_slam,
  landing_slam_bonus, nightmare_veil, veil_strike,
  trap_cooldown, heal_mult/bandage_mult, slam_stun) and
  in-act rival level-up applying only HP/damage/speed/
  crit. Next parity slice.
- Recipe ad bank (recipe_double_ready), stats save timing
  dirty flag, hub FatScrollbar, safe-area farm/hub/matches/
  arcade surfaces, write-only meta fields. Parked with
  evidence in the audit notes.

## Phone verdicts owed

Weekly boundary upgrade/premium not double; unknown-relic
save loads and swap/retain opens; nemesis main-ability
survives relaunch; bleed/HoT lifetime stats move;
overkill numbers actual; synergy peel friend/neutral/boar
and cooldown only on hit; rival dodge/secondary/back/
lifesteal feel; bomb fuse across portal/death; shadow
step with no foe; turret/summon/trap disposition; pending
orbital target; safe-area notch/flip/buff/hotbar/arcade;
fat rows and creator swatches; scrollbar no reflow; meal
rows readable; settings camera/cooldown/quality; farm
shop shard balance.

Nothing closes on tree alone: LANDED-HEADLESS until
Micheal's phone retest.
