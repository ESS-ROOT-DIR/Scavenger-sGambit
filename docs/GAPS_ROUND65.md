# Round sixty-five: cauldron elixirs only, basic meal legacy, auto disposition

Baseline round sixty-four cooking in the same tree.
Micheal 2026-12-21 07:33, 07:36, 07:39, 07:40 EST.
No push, no pipe; parent pipes and reports hash.

## Cauldron (07:33)

Micheal: glow grub recipe doesn't belong in cauldron,
only elixirs. Grasses not needed for elixirs. All
elixirs need embers scaled 1-4 common to legendary,
real proper ingredients scaled by act drops: Act 2
uncommon, Act 3 rare, Act 4 legendary.

- Glow Grub bait row moved cauldron to grill. Cauldron
  rows are five elixirs only. Station counts now
  grill 7 / oven 6 / cauldron 5; round 61 and 63
  balance pins moved with the law, named.
- Storm Tea and Shadow Broth converted food to elixir
  (60 min), so nothing non-elixir brews.
- Ember ladder single-sourced in farm_recipes:
  common 1, uncommon 2, rare 3, legendary 4. The old
  flat 10 is gone. Menu rows name tier and embers.
- No grasses (herb) in any elixir, battle included.
- Ingredients by act, shaping named:
  - Battle Elixir, common, 1 ember: 2 berry, 1 spice
    (Act 1 tree spice). Was 3 grasses + 10 embers.
  - Storm Tea Elixir, uncommon, 2 embers: 2 swift
    mint, 1 mushroom. Mushroom is the Act 2 ironwood
    drop; it was in the drop table but never wired
    home. Ironwood depletion now rolls it (and spice)
    into crop stock, save-clean allowlist carries it.
  - Shadow Broth Elixir, rare, 3 embers: 2 shadow
    cap, 1 swift mint, 1 spice.
  - Fire Elixir, rare, 3 embers: 2 ember pepper
    (Act 3), 1 shadow cap, 1 spice.
  - Frost Ward Elixir, legendary, 4 embers: 2 frost
    mint (Act 4), 2 shadow cap, 1 spice.
- Tier act gates named in data (ELIXIR_TIER_ACT
  1/2/3/4); ingredient availability is the gate, no
  extra lock UI.
- Eyes: docs/shots/round65_cauldron.png inspected.
  Five elixir rows, tier and embers read, frost grey
  without frost mint, no glow grub row.

## Basic Meal legacy stock (07:36)

Micheal: 3 grilled fish ingredients owned, can't make.

Mechanism: pre-chain grilled dinners lived in
meta.meals. The oven gate spends crop_stock
grilled_fish_grey only, so owned legacy grilled fish
read as zero at the Basic Meal row. Reproduced red
in the pin, then fixed: load folds meals into
grilled_fish_grey, one home, same shape as the old
herb fold. Scene check pins the real oven row:
ready-light green with stock owned, press crafts,
spend exact (3 grilled grey, 1 gold wheat, 1 grass).

## Auto disposition (07:39, 07:40)

Micheal: Orby attacking neutral rivals. Autos,
companions, relics, Auto-Cracker never start neutral;
enemies, creatures, bats fair; provoked neutral only
after Micheal's hit; friendly never.

Mechanism: the player foe list spares friendly only,
so neutral counted as a foe for every auto reading it.

- Player autos toolkit filters its foe list through
  auto_may_hit for every auto: Fan of Knives, orbital
  shot, orbital contact, timed relic autos. Enemy and
  nemesis rivals plus creatures (bats included) fair;
  neutral only when provoked; friendly never, even
  provoked.
- Provocation narrowed: only Micheal's own direct hit
  provokes a neutral. Chain/relic hits, companions,
  summons, and charmed beasts never start it. This
  supersedes the round forty-six any-player-side rule
  for starting a fight; full defense after his hit is
  unchanged.
- Auto-Cracker already refused neutral and friendly;
  it now also fires on a provoked neutral, friendly
  still never. Creatures including bats and rats
  unchanged.
- Player aim and direct attacks untouched: Micheal can
  still hit a neutral himself, which is what provokes.

## Orby talk (07:44)

Cooldown 4s to 30s shaping, big reactions only:
near death and danger close stay; routine gold and
kill chatter cut.

## Proof

- Pin tests/test_overnight_round65_1219.gd 32/32,
  red first (missing ladder, legacy fold FAIL
  reproduced before the fold).
- Neighbors green: round 63, round 61, cooking
  stations, round 36. Neighbor pins moved with the
  law, named above; round 36 fire stock and round 63
  Orby string updated.
- Suite and INDEX: see parent report; floor 561.
- Phone verdicts owed: cauldron rows and ember costs
  at phone size, glow grub on grill, Basic Meal with
  legacy grilled stock after pull, Orby and autos
  sparing neutrals until Micheal hits one, friendly
  never targeted.

## Companions trio, Vulcan death bomb, Skills clamp
Micheal 2026-12-21 07:47-07:58 EST, shaping named
where he gave no number.

- Trio final: Orby damage, Pip cute pet, Wisp heal
  sprite. Loot gremlin dropped by trio-final word.
- Choice at Act 1 start: sexy trio cards on the
  archetype page, only when Companion Forge owned,
  pick popped purple, persisted companion_choice.
  Eyes docs/shots/round65_companions.png, Pip popped.
- Orby shoots 20% faster: period 0.8s, blades 1.0s.
  Only Orby deals companion damage, shot and contact.
- Pip: attacker stunned 2s, ICD 10, no damage.
  Attacker already hit owner, disposition settled.
- Wisp: owner below 70%, heal 5 + bubble 10 capped
  at 50% shield law, CD 20, no damage.
- Voices synthesized, no samples, restrained 30s,
  big reactions only, own scripts: only Orby beep
  boops, Pip chirps and growls, Wisp chimes.
- Autos and companions hold while owner stealthed.
- Vulcan death drops the same big bomb, same 5s
  fuse countdown, double damage falloff 120 to 30,
  no instant explode. Dash bomb shared drop 1x.
  Supersedes instant 50/100 death explosion.
- Skills panel off right mechanism: unwrapped relic
  line min-width shoved centered panel right. Relic
  line wraps and clips, panel grows both ways.
  Rect proof 540..1060 in 1600 wide. Shot harness
  countdown cover blocks panel eyes, named.
- String ratchet: round65 pin string checks
  converted to find comparisons, budget untouched.

- Merlin melee knockback (08:02): melee attacker
  shoved 8m, internal CD 5s shaping, both sides.
- Vesta (08:03-08:04): skin loved, portrait eyes
  enlarged, white dress brown hair, in-game white
  green brown. Regular jump until L5, ascension
  invulnerable 5s, gold bubble target below her.
- Vesta ascension cancel (08:07): jump again while
  ascended drops instant, invulnerable ends.
