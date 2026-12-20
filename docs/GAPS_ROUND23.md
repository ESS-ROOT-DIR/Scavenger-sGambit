# Gaps round twenty-three (2026-12-19 night)

Three read-only audits (gameplay wiring,
save/economy/clocks, UI/presentation), every acted
claim verified firsthand. Baseline suite untouched
first: 561 exact, controls 1 green + 6 red, boot
clean. Pin first: tests/test_overnight_round23_1219.gd
red 11 FAIL / controls green, green 26/26 after.

## Fixed

- P0 Hyperion shard buy never owned: starfall
  unlock_id was "", buy granted "class_starfall",
  rows() never read it as owned. Paid 3000 shards,
  class stayed LOCKED, buy button stayed live for
  another 3000, forever. unlock_id is
  "class_starfall" now (cost_override 3000 stands);
  legacy saves holding it read owned.
- Temporary shield grants raised the regen
  ceiling permanently: Dash Aegis +12 shield_max
  every dash, Crimson Aegis per kill, Auto Mend,
  rival twins, sanctuary overheal. Cap was max
  health, nothing ever lowered it, ceiling survived
  runs and class swaps. Health gained modular
  grant_bubble (stacks to max health, never raises
  shield_max) and top_up_bubble (cap top-up, never
  shrinks, never raises ceiling); add_shield stays
  the inherent ceiling (Bulwark, Merlin). All proc
  callers converted, player and rival. Fresh run
  clears shield and shield_max.
- Vesta hearth self bubble was a permanent 50
  regen ceiling and cut a bigger bubble (Hyperion
  stack) down to 50. Top-up 50, no regen, no
  shrink, matching rival hearth and ally grant.
- Merlin charmed beasts: charm loop ran for both
  beam classes; charm is Vesta L4. Gated healer.
- Zephyr landing slam had no level gate: L1 fall
  of 1.3m slammed 3x weapon + bleed, DETAIL puts
  it at L5. Gated level 5.
- Herb harvest double-counted: yield credited
  crop_stock and farm_herbs, recipes counted the
  sum, brew/meal spent farm_herbs alone. Single
  home farm_herbs; legacy crop herb folds into
  farm_herbs on load so the wallet survives.
- Weekly legendary unreachable if hearts maxed
  before choosing: claim ran only inside a
  successful mail, further mail refuses
  already_maxed before the check, choose never
  checked. Claim now fires on choose and on the
  already-maxed refusal. Once only.
- Crafting at the 999 consumable cap ate
  ingredients and toasted success for zero items.
  Meta.consumable_full checked before deduction
  at brew, meal, and recipe craft; refusal says
  bag full, spends nothing.
- Sell table omitted ironwood, mithril,
  heartwood, cloth: premium materials converted
  to 0 gold on victory and rode barehanded into
  the next act. Tiers ironwood 2, mithril 3,
  heartwood 3, cloth 1.
- Hotbar readout slots secretly equipped tools:
  tap axe/pickaxe set attacker.weapon while held
  art stayed best weapon. Main slots are readouts,
  press is a no-op (always-best law). Keys 5-9/0
  indexed past the 4 slots (script error); bounded.
  Hidden hotbar took number keys behind pause;
  key_input_allowed gates on visibility.
- Cooldown-display settings row never bound:
  showed default style, a pick saved fresh config
  and wiped saved colors. Both callers bind the
  loaded config now.
- Hub Soul Shard count built once, never
  refreshed: weekly reset, quest claims, ad
  extras left it stale. Rides the 1s tick.
- Matches Shard Shop rows truncated both ends:
  exact deal unreadable at phone width. Rows wrap
  at font 20, lock gutter reserved. Eyes:
  docs/shots/round23_gaps.png, first staging caught
  lock icon over wrapped text, restaged clean.

Neighbors green: rival proc dispatch 17/17,
player autos 11/11, round twenty-two 22/22, round
twenty-one 25/25, archetype unlocks 14/14, hotbar
slot4 5/5, weekly friend 9/9, unlock acquire
10/10. Stale neighbor expectations updated
truthfully same counts: player-autos fan_left
(rival meta since round 21), archetype costs skip
cost_override id with no UNLOCKS entry, hotbar
slot4 guard string now the readout law.

## Named, not guessed (Micheal calls / own slices)

- Transition player freeze: bleed/poison tick
  and can kill under the loading cover while
  rivals freeze; dash buffer and grapple/bash
  timers fire mid-transition. Own slice.
- Vulcan rocket-dash +30% speed dead (physics
  overwrites velocity); charmed beast in player
  foe/aim lists; aim snap locks friendly teammate.
- DETAIL promises no reader: Artemis L10 trap
  reset on trapped kill, Zephyr L4 razor wind,
  Hyperion L8 return-pass damage. Hearth heal
  ignores heal_mult (DETAIL promises it drinks).
- Rival Hyperion blink crosses structures;
  player cannot.
- Farm PC terminal prompt/help under mock
  keyboard, 27px rows, long lists unreachable.
  Toast covered by panels / gated off on results.
  Third consumable slot dead "+". Android Back
  ignores open panels on hub/farm/matches/title.
  Aggregate ready-lights missing (farm Rewards,
  Gem Store, Shard Shop, mailbox).
- Daily mail/prestige gift/digest only roll on
  farm entry; standing across a day turn skips.
  Unknown ids in crop/seed/cartridge/fish-affix
  stocks; starter_first_seen future clamp.
- Unchanged: skyhook rival-side, starfall barrage
  gating, Vesta Princess ascent rival, rival kit
  shared clock, sanctuary kill-Grace/heal_mult,
  scatter cone, eat-anytime, Epic Cook Set, arena
  timeout, weekly upgrade offer-week, fishing
  fragment, safe-area, rain window, pierce,
  tier-4 fish, bundle/store guard, act_biomes,
  pest remedy, prestige Friday, synergy ad triple,
  icon weight, string ratchet, Iron Skin 900,
  Merlin vegetation.

## Phone verdicts owed

Hyperion buy once, owned, playable, never
re-sold; Dash/Crimson Aegis bubble no longer
refills forever after damage; hearth bubble 50
and never cuts a bigger bubble; fresh run no
leftover bubble; Merlin beam no charmed escort;
Zephyr L1 ledge hop no slam, L5 slam lands;
herb harvest counts once in bag and recipes;
max hearts then choose pays legendary once;
craft at cap refuses, ingredients intact; mithril
haul pays gold home; hotbar tap axe does nothing,
keys 5-0 nothing, pause keys nothing; cooldown
style reopen shows saved pick, colors survive;
hub shard count moves on quest claim and weekly
reset; shard shop rows readable whole.

Nothing closes on tree alone: LANDED-HEADLESS until
Micheal's phone retest.
