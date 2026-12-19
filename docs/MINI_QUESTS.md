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
| Wood | 250 | 200 gold |
| Stone | 200 | 200 gold |
| Grasses | 400 | 40 Soul Shards |
| Iron Ore | 120 | 25 gems |
| Ironwood | 60 | 60 Soul Shards |
| Mithril | 30 | 50 gems |
| Heartwood | 20 | 100 Soul Shards |
| Gold | 25 | 75 gems |
| Final gift (unnamed) | all claimed | 5000 gold + 250 gems + 500 Soul Shards |

Quotas, rewards, and the final gift name/amounts are
shaping for Micheal's hands. Creature drops (hide, meat)
are not quest materials yet; node materials only.
