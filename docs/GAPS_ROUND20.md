# Gaps round twenty (2026-12-19 night)

Three read-only audits (rival parity keys, save/economy/
clocks, UI/presentation), every acted claim verified
firsthand against live callers. Pin first:
tests/test_overnight_round20_1219.gd red before fixes,
green 19/19 after. Baseline suite untouched first:
561 exact, controls 1 green + 6 red, boot clean.

## Fixed

- Rival kit parity keys were dead: the dispatch never
  read slam_stun, blink_phase, trap_cooldown,
  scatter_volley, grapple_slam, landing_slam_bonus,
  sanctuary_grace, veil_strike, nightmare_veil, or
  frost_freeze, so rival passives past the stat block
  did nothing. All fold live through the auto_effect
  hook at player numbers: bash/leap stun 2s at L3,
  scatter 9m/24 at L5, trap cooldown 8.4s at L9,
  frost slow 4s, blink phase 2.0s at L7, grapple
  arrival slam weapon x(3+bonus) with bleed mult,
  hearth sanctuary zone owned by the rival (tick
  heals owner, burns owner's foes, player zone exact
  old numbers), fan of bats on stealth entry weapon
  x2 r8 and Nightmare x4 r12 with rats/rabbits
  spared, veil strike stealth damage derived per
  tick from stored base scale (premium scaling and
  respawn clears cannot strand or wipe it).
- In-act rival level-up applied only HP/damage/speed/
  crit; armor, shield bubble, elusive dodge, deadeye
  back, lifesteal, and crit_mult waited for next act.
  Delta hook applies them with the level, incremental
  so worn armor and health fraction stand. Rival
  Merlin also gets inherent base bubble 20 at spawn.
- Heal parity: rival bandage drinks heal_mult +
  bandage_mult + healer inherent live by level via
  brain heal_mult_finder; player bandage now actually
  includes bandage_mult (it only inflated the
  auto-heal estimate before).
- Weekly reset wiped rival Lifetime stats: kills,
  damage both ways, healing, carries, farm stock,
  met/discovered, gift count, and quest stage now
  carry across the reroll by name. Disposition,
  friendship, grudge/betrayals, and shards (including
  shards_banked) still reset, per the law.
- Recipe ad bank: the daily meal-boost claim banked
  meal and elixir but dropped the recipe third when
  no recipe was active. recipe_double_ready mirrors
  its siblings (decl/load/wipe/save), farm eat
  consumes it at x3 and says so.
- Stats save timing: damage/healing/farmed/collected
  funnels mark meta.stats_dirty, save_meta clears it,
  the 1s poll flushes at most every 10s. Hard-kill
  loss bounded to ~10s of lifetime stats. Berry pick
  saves like every neighboring farm mutation.
  save_meta checks the primary write and only mirrors
  .bak on success, so a failed write cannot overwrite
  the last good bak.
- Scrollbars: FatScrollbar.wrap (fat bar, always
  shown, 56 gutter inside) now covers farm bag/shop/
  craft/stations/mailbox and hub Classes/Quests/Gem
  Rewards. Eyes: docs/shots/round20_gaps.png, hub
  Classes, cards clear of the bar.
- Ad rows ready-light: farm dropdown, hub rewards,
  and results buttons light green exactly when the
  tap pays (Remove Ads claim with claims left) and
  disable at zero left today.
- Fat targets: settings Reduce motion check scales
  with the rest, summary end buttons back to 52,
  vessel starting-look buttons 44 tall.

## Named, not guessed (Micheal calls / own slices)

- Rival-vs-rival weapon theatre, roost cap, bomber
  prey rate, turret acquisition, neutral synergy
  policy, main-ability stacking (unchanged).
- Scatter plan band widening to 9m at L5 (dispatch
  radius is 9, trigger still inside 6); rival scatter
  radial vs player cone; trap/scatter shared kit clock.
- Sanctuary friendly Vesta zone healing the player;
  rival kill-Grace clock; hearth/sanctuary heal_mult
  scaling both sides; stealth-kill resets vanish
  promised in TABLE/DETAIL, implemented neither side.
- Remaining dead auto keys: skyhook, fan_of_knives,
  fire_trail, revive_grace, auto_volley/auto_nova/
  auto_bigshot rival-side. Non-archer relic move_speed
  overwritten per tick by class speed branches.
- Safe-area farm/hub/matches/arcade surfaces, creator
  ui_kit scrollbar, settings/bindings gutter, write-
  only meta strip list, bak previous-good rotation.
- Pierce, tier-4 fish, bundle/store guard, act_biomes,
  Epic Cook Set, Endless eat-anytime, pest remedy,
  prestige Friday, synergy ad triple, icon weight,
  string ratchet (unchanged).

## Phone verdicts owed

Rival Atlas bash/leap stun length, Mara scatter reach,
trap cadence, Merlin frost/phase, Vex grapple slam,
Vesta sanctuary zone healing her and burning you,
Nyx fan on veil/shadow step and stealth hit weight,
rival level-up armor/bubble/dodge mid-act, Vesta
bandage size, weekly boundary keeping Lifetime card
and rival farm, recipe ad bank eat order, farm/hub
scrollbar thumb and gutter, ad rows lit/dead states,
settings check row, starting looks tap size.

Nothing closes on tree alone: LANDED-HEADLESS until
Micheal's phone retest.
