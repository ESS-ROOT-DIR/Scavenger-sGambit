# Gaps round eighty-two (2026-12-21)

Baseline round eighty-one (parent pushing). No push
from this round; parent pipes and reports hash.

Micheal 13:30 EST: "yeah, lost because couldn't kill
nemesis. which brings me back to a bug. nemesis is
free loot if you win. beating act four unlocks next
difficulty. only divergence is you must beat nightmare
nemesis to prestige."

## Audit: the bug was real, both directions

Victory recorded only inside `_end_run(true)`. Extract
reached it, nemesis kill reached it, but arena death
and the round-eighty-one timeout settled
`_end_run(false)`: no victory, no difficulty unlock,
even though Act Four was already beaten. The unlock
was hostage to the bonus fight. Micheal's Hell clear
died exactly there.

The mirror leak: prestige read Nightmare victories, so
a Nightmare extract opened prestige with no nemesis
kill at all.

## Landed

- Act Four clear banks the victory at once
  (`_record_act4_victory` in `_complete_act`, once per
  run): victory count, difficulty ceiling, class won,
  class victory stat. Everything that reads victories
  rides along: relic active cap, class unlock gates,
  monk gate. Before Extract or Face Nemesis
  is even chosen, so closing the app on the offer
  keeps the unlock too.
- Nemesis is free loot if you win: premium choice
  first kill of the week, repeat shards and gems,
  unchanged. Arena death and timeout still settle as
  a loss for loadout and bring-home (round
  eighty-one timeout law stands); they no longer
  revoke the Act Four victory or the unlock.
- Extract and nemesis-kill settlement keep their
  shards, gambit, and bring-home; the once-per-run
  guard stops double-counting the victory.
- Offer panel says it plain: "Act Four beaten.
  Nemesis is free loot."
- Prestige divergence: new persisted
  `nightmare_nemesis_wins` in meta, recorded on the
  arena kill only at Nightmare difficulty.
  `Prestige.first_gate_met` and every tier read it;
  a Nightmare Act Four win alone is tier zero.
  Higher tiers still stack difficulty wins and class
  breadth on top of the one nemesis kill
  (interpretation, named). Hub prestige display now
  reads `meta.prestige_record()`, one truth, instead
  of a hand-built record that would have missed the
  nemesis count. Endless lock text names the
  Nightmare Nemesis.
- Named consequence: a save that prestiged by
  Nightmare extract under the old law reads tier
  zero until the Nightmare nemesis actually dies.
  Tier is computed, never stored, so it self-corrects
  on the kill. No grandfathering, the kill is the
  gate.
- Docs matched: `docs/RIVAL_ROSTER.md`,
  `docs/INDEX_HUMAN.md`. Stale prestige pins moved to
  the new law, same check counts:
  `test_rival_roster_prestige`, scaffold prestige
  block.

## Proof

Pin `tests/test_overnight_round82_1219.gd` 8/8,
red-first: before the fix Nightmare Act Four alone
read prestige tier 1, live Act Four clear on Hell
left victories at two and the ceiling at Hard,
extract recorded late, timeout kept nothing, and
`record_nemesis_kill` did not exist. Positive
controls green throughout: legend tier five, free
loot choices offered.

Neighbors green: round81 14/14, rival roster
prestige 29/29, prestige gate 20/20, prestige QoL
11/11, nemesis toolkit 15/15, nemesis act5 9/9.
Two unrelated neighbor reds named, untouched:
open_batch staff-tip origin and round5 fish-meal
button, one fail each, prestige checks inside both
green. The nemesis toolkit pin also carried two
pre-existing stale fixtures repaired to current law:
hardcoded season_10 against a season clock now at
season_2972, and the premium check reading a session
meta field instead of persisted main_ability_mult.

Suite 561/561 exact, boot clean, truth-gate controls
1 green + 6 red. INDEX 1,531 files triplicated,
md5 695822b90edf822a17ccf153c0caa1df. Manifest row
pin 8.

Phone verdicts owed: beat Act Four, face the nemesis,
die or time out, next difficulty still unlocked;
Nightmare extract does not prestige, Nightmare
nemesis kill does.
