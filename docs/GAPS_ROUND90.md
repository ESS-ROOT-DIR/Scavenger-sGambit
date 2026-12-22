# Round ninety: Vulcan starting HP 120

Baseline round eighty-nine, parent pushing.
Micheal 2026-12-21 20:58 EST:
"Vulcan starting HP 120."

## Audit

Starting HP means level 1 before passives,
relics, Iron Skin, gear affixes, or difficulty
scaling. Every live surface read:

- Player Vulcan started at 65: base 100, class
  adjustment -35 in `_recompute_stats`.
- Class select text said "Con: -35 HP."
- Bram, the rival Vulcan, started at 55 in
  `rival_roster.gd`, ten under the player body.
  Nemesis arena and Endless secret nemesis read
  this same roster base before their multipliers.
- Character sheet said 65 HP.
- Stale test text pinned the old -35 adjustment
  and transition comment.

No other live Vulcan HP number was found.
Historical round docs keep their old numbers as
history. Raider Bomber creature HP 40 is a
different body, untouched.

## Landed

- Player Vulcan class adjustment is +20:
  starting HP exactly 120, full at start.
- Class text now says "+20 HP" and no longer
  calls HP a con.
- Bram base HP is 110, preserving the
  established rival offset of ten under the
  player body before difficulty, level, relic,
  nemesis, and Endless scaling. Interpretation
  named: Micheal named Vulcan starting HP, not
  Bram parity, so the rival offset stands.
- Character sheet says 120 HP.
- Bomber bundle pin and transition reveal
  comment moved to current law.

Passives still add on top as before: Vulcan
+40 HP at the fourth passive row and +40 with
regen at the ninth, soft-capped with other flat
HP bonuses by the shared formula.

## Proof

- Pin `tests/test_overnight_round90_1219.gd`
  7/7, red-first with 4 FAIL: player 65, class
  text -35, Bram 55, sheet 65. Atlas 140 and
  Merlin 70 controls green before and after.
- Manifest row added, expected 7.
- Neighbors green: bomber bundle 1/1, passive
  table 17/17, rival roster prestige 29/29,
  transition reveal 27/27, round eighty-nine
  7/7.
- Suite 561/561 exact, boot clean, controls
  1 green + 6 red. First suite run caught the
  new pin adding four string-pins over the 772
  ratchet; those checks became exact data
  comparisons and the ratchet held.
- INDEX 1,558 files, triplicated md5
  `c86c2dbdb2b5b925f9ac1a56d75cff07`.

Phone verdict owed: Vulcan starts a run at
120/120 and Bram feels right at 110 base.
