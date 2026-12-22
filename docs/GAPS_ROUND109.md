# Gaps round one hundred nine

Baseline 8773c4e. Claude four-fixes patch, reconciled
with round 108 (hearts home, gift field source, radio
and Victrola kept). Patch file itself stayed on the
phone stash; fixes landed from his written spec.

- Second field first legendary gift, taking Home PC's
  spot. PC stays in the house. Ladder: gift field,
  epic rod, epic hoe, frying pan, sprinkler, radio,
  Victrola.
- Rival visits share/trade/raid once per real day,
  midnight UTC (RivalFarms.visit_day). Farm stock still
  grows on farm days. Old saves carry a tiny farm-day
  stamp, so every rival is visitable right away.
- Neutral trade free, button reads Free trade.
- Cash/ads: no change. Release gate already hides both
  while unwired, pin confirms.
- Claude flagged test_start_plots: real bug. Absent
  gift_field_v defaulted to current version, skipping
  the pre-v3 one-plot migration. Default now 0, old
  saves migrate once. Manifest count 25 to 27 measured.
- test_scaffold shard icon failure did not reproduce:
  561/561 green here. test_endless_gifts_heal_order
  legendary assertion moved home_pc to gift_field,
  40/40.

Pin test_overnight_round109_1219 11/11 red-first.
Phone verdict owed: max weekly friend, gift field
shows, plot 9 buyable; Free trade button; visit
refusal until real midnight.
