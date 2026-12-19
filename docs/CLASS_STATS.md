# Class lifetime stats audit

Micheal 2026-12-19: track shards and premium earned by
class, and what else do we need to track?

Premium is gems. One source: `game/class_stats.gd` KEYS,
persisted in meta `class_stats`, shown on Classes cards.
Main records at the same point the wallet or scoreboard
moves, actual paid amounts after multipliers and caps.

## Tracked per class now

| Stat | Recorded where |
|---|---|
| damage | `_score_damage`, rivals only, animals never |
| damage_taken | `_score_damage`, rival source only, animals never |
| healing | `_heal_player`, actual HP restored |
| kills / deaths | rival kill / player death, once each |
| runs | `_start_run` |
| victories | Act 4 victory settle in `_end_run` |
| acts_cleared | `_complete_act` |
| farmed | node yields granted to the player |
| gold_earned | `_earn_gold_class`: chest, gold nodes, premium node payout, act sell, gold home |
| shards_earned | `_earn_shards`, actual added after featured/endless/prestige/reagent multipliers and caps |
| premium_earned | `_earn_premium_class`: chest jewels and conversions, gem drops, nemesis repeat gems |

Legacy saves fill new keys at zero on load. New Game wipe
clears all of it.

## Deliberately not attributed

Ad and store grants (extras shards/premium, bundle) name
no class, so they never land on a class card. Class
earned means earned playing that class.

## Still open candidates

- Crafted count: the run `_stats["crafted"]` counter is
  dead, nothing increments it. Needs a craft hook before
  a lifetime version means anything.
- Time played and best level reached per class.
- Chests opened, extracts, nemesis kills per class.
- Economy spent per class (forge, rerolls): earn side is
  in, spend side is a design call.
