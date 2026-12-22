# Round one hundred two: docs prices, gates, relic cap

Baseline edf4f53. README, INDEX_HUMAN, and RELICS
audited against code constants and current rulings.
No gameplay change.

## Stale law found

- Difficulty was still a fat slider with unlabeled
  middle stops. Current law is four difficulty
  buttons with gold padlocks, no rival count shown.
- Relics were still five held with one retained on
  Act Four victory, the rest lost, joining at Act 2.
  Current law: earn the relic, keep the relic, only
  five owned per class, all earned stay on the
  character inside the active cap 1/2/3/4 by
  difficulty beaten, fifth slot Endless day 21.
  Chests never reroll a player's kit.
- Prestige still opened on beating Act Four on
  Nightmare. Current law: beating Act Four unlocks
  the next difficulty at once, nemesis is free loot
  on a 4:30 reverse timer, only the Nightmare
  Nemesis kill opens prestige and Endless.
- Endless still looped the acts. Current law is one
  act, all rivals and animals, morning ladder day 6
  turrets, day 11 second brought meal, day 16
  fireworks, day 21 fifth relic slot, day 26
  cosmetics and materials, keep everything.
- Attack slow still read 15% except Atlas. Current
  law x0.80 everyone, Atlas included.
- Class and shard shop prices and feat gates were
  absent from the human index. Tables landed from
  meta UNLOCKS and archetype_unlocks: Zephyr 340
  no feat, Vulcan 550 and Merlin 910 beat Normal,
  Vesta 1320 and Lilith 1990 beat Hard, Wukong 2360
  and Hyperion 3000 beat Hell; Supply Cache 360 and
  Iron Skin 900 no feat, Swift Boots 800 and
  Survivalist 1000 beat Normal, Armory 1200 and
  Companion Forge 2000 beat Hard, Shrine Mastery
  5000 beat Hell.
- Nemesis relic ladder and bubble source pools
  named in the human index and RELICS.

## Proof

Pin test_overnight_round102_1219.gd 6/6, red-first
6 FAIL. It reads code constants for every price and
the relic cap progression, so a price or cap change
without a doc change fails the pin same landing.
Manifest row added. Suite and INDEX results in the
landing report.

Phone verdict owed: none, docs only.
