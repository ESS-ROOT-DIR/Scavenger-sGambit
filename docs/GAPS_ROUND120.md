# Round one hundred twenty: quest display pays whole, rewards worth tracking

Baseline `605af46`, parent pushing.
Micheal 2026-12-22: make sure display and actual
values match in case he clicks those buttons, and
adjust so quests are worth tracking down, higher
rewards than ordinary earnings.

## Audit

Display lied. Quest rows promised 200 gold and a
5000 gold final gift, but `_pay_quest_reward`
halved gold on pay: claims actually paid 100 and
2500. Lifetime quest gold was 2700 against 5400
advertised. Gems and shards paid as shown. The
neighbor pin even expected 200 paid, so it was red
against the tree before this round.

Rewards were also small against sinks: 200 gold
does not cover the first plot (500), 25 gems is
one can or rod, 40 shards is a fraction of the
cheapest class step.

## Landed

- Quest gold pays whole, exempt from gold halving
  like ads and gold nodes. Displayed reward is the
  paid reward, one number. Ordinary gold earnings
  still halve in `earn_gold`.
- Rewards raised, shaping for Micheal's feel:
  Wood 500 gold, Stone 500 gold, Herbs 100 Soul
  Shards, Iron Ore 50 gems, Ironwood 150 Soul
  Shards, Mithril 100 gems, Heartwood 250 Soul
  Shards, Gold 150 gems. Final gift unchanged
  5000 gold + 250 gems + 500 Soul Shards, now
  actually paid whole.
- Lifetime quest totals: 6000 gold, 550 gems,
  1000 Soul Shards.
- `docs/MINI_QUESTS.md` table and law aligned.
- Neighbor pin moved 200 to 500, same count.

## Proof

- Pin `tests/test_overnight_round120_1219.gd`
  5/5, red-first 4 FAIL: raised table, display
  equals payout every quest, final gift whole,
  lifetime totals, ordinary gold still halved.
- Neighbor mini quests 14/14.
- Eyes viewed `docs/shots/mini_quests_panel.png`
  recaptured: 500 gold, 100 Soul Shards, 50 gems,
  150 Soul Shards rows read clean.
- Suite 561/561 exact, boot clean, controls
  1 green + 6 red.
- INDEX 1,643 files, triplicated md5-identical.

Phone verdict owed: quest claim pays the number
on the row, and the raised rewards feel worth
tracking down on the new-game currency run.
