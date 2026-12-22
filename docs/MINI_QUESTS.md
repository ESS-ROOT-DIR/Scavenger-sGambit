# Mini quests

Micheal 2026-12-19: players love to click a button and get
stuff for free even though they were doing the thing anyway.
One-time collect quotas over the lifetime collected stats;
the earn gate is the quota itself, met by playing, then
claimed with one click in the hub Quests panel for gold,
gems, or Soul Shards. When every quota is claimed, one
large final gift, unnamed yet, unlocks.

## How it works

- `game/mini_quests.gd` is the one table: quest, material,
  quota, reward, plus the final gift.
- Lifetime `collected` per material persists in meta,
  recorded in main where node yields are granted, actual
  items collected (gold yields count as gold collected).
- `meta.claim_mini_quest(id)` refuses unknown, unmet, and
  already-claimed, paying nothing; a met quota pays once
  and saves at once, so relaunch cannot claim twice.
- `meta.claim_final_gift()` refuses until every quota is
  claimed, then pays once.
- Hub Quests button and each Claim button are lit exactly
  when a claim is waiting (ready-light rule).
- New Game wipe clears collected, claimed, and final gift.

## Quotas and rewards (shaping)

| Collect | Quota | Reward |
|---|---:|---|
| Wood | 250 | 500 gold |
| Stone | 200 | 500 gold |
| Herbs | 400 | 100 Soul Shards |
| Iron Ore | 120 | 50 gems |
| Ironwood | 60 | 150 Soul Shards |
| Mithril | 30 | 100 gems |
| Heartwood | 20 | 250 Soul Shards |
| Gold | 25 | 150 gems |
| Final gift (unnamed) | all claimed | 5000 gold + 250 gems + 500 Soul Shards |

Quotas, rewards, and the final gift name/amounts are
shaping for Micheal's hands. Round one hundred twenty
(2026-12-22): rewards raised worth tracking down,
higher than ordinary earnings, and quest gold pays
whole, exempt from gold halving like ads and gold
nodes, so the displayed reward is the paid reward.
Lifetime quest totals: 6000 gold, 550 gems,
1000 Soul Shards. Creature drops (hide, meat)
are not quest materials yet; node materials only.
