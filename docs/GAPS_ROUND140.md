# Round 140: Quests and Rivals prestige locks, painted

Micheal 2026-12-22 18:52 EST, correcting round 139: the
emoji lock was shitty, Quests got a quest icon instead of
a lock, and both buttons lock until prestige, wired as
such.

- Both hub buttons carry the painted gold padlock
  medallion (`assets/icons/lock.png`, same icon and
  right-side placement as the difficulty buttons) while
  locked. No emoji anywhere on either button or gate
  heading. Locks come off at prestige; plain labels.
- Gate is the first prestige gate exact: Nightmare
  Nemesis kill (`nightmare_nemesis_wins >= 1`), not tier
  arithmetic.
- Quests panel now gates like Rivals: shared
  `_fill_locked_panel` body (painted lock, title, plain
  reason, Close), no quest rows, claims, or final gift
  leak pre prestige. Quests ready-light stays dim while
  locked even if a claim is waiting. Gate panel shrinks
  to content height; full board size restores at prestige.
- Round 139 pin moved to current law, same 6 count.

Proof: pin `test_overnight_round140_1219.gd` 8/8,
red-first 5 FAIL. Neighbor round 139 6/6. Eyes:
`docs/shots/round140_hub_locks.png`,
`docs/shots/round140_quests_gate.png` (both locks read
painted gold on the buttons, gate panel clean).

Phone verdict owed: locks read sexy at phone size, both
gates explain, prestige opens both boards.
