# Gaps round one hundred eleven

Baseline a1e836a. Claude daily-favors patch spec,
Micheal relayed 2026-12-22. Patch file stayed on the
phone; landed from his written spec, reconciled with
rounds 108/109 (hearts home on Rivals cards, visits
once per real day, neutral trade free).

- New pure module game/rival_favor.gd. Amounts at the
  top, shaping for Micheal's feel: +1 heart, +5 gems,
  seventh favor of the week +25 bonus (60 a full
  week). Ask rotates by real day, midnight UTC like
  rival visits: 10 herbs, 8 berries, 3 fish.
- Favor lives on the weekly friend's card only. The
  pick comes first; before it, the friendly card
  carries a disabled hint. Seven favors reach 7
  hearts pre-prestige, Endless gifts cover the last
  3 for the legendary.
- Goods spend real stocks: farm herbs, berry stock,
  cookable fish lowest first, koi never spent.
  Refusals spend nothing: not the weekly friend,
  done today, hearts maxed (goods kept, no daily
  goods-to-gems loop at max), short bag reads
  Need X (have Y) on the button.
- A favor that maxes hearts claims the legendary in
  the same breath, same as a heart gift.
- favor_count/favor_last_day ride the weekly_friend
  record: persist save/load, clear with the weekly
  reroll and New Game. Old saves read zero.
- Round 108 pin stale assertion moved to round 109
  free-trade law, same count. ENDLESS_GIFTS aligned,
  including its stale prestige line (Nightmare
  Nemesis, not Act Four).

Eyes: docs/shots/round111_favor_ready.png and
round111_favor_need.png viewed. Ready button lit
with ask, heart, gems; Need state grey with counts;
card layout holds, actions above the stat table.

Pin test_overnight_round111_1219 14/14, red-first
(module missing). Neighbors: endless gifts green,
round109 green, round108 14/14 after stale move,
rival farms 11/11.

Phone verdict owed: tap the favor on his weekly
friend, card layout and Need message on his phone,
amounts feel, missing-a-day bonus harshness (Claude
suggested fifth favor if harsh; seventh stands).
