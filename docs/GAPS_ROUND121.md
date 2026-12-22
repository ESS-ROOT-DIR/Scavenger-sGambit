# Round one hundred twenty-one: Pip guard event-true, killing blow stuns nobody

Baseline `605af46` plus round one hundred twenty
in tree, parent pushing.
Micheal 2026-12-22 14:58 EST: "I think Hyperion
stuns himself when he kills a rival."

## Mechanism

Pip, not Hyperion. Rival Pip guard was hp
polling in `_tick_rival_companions`: it compared
owner hp against `prev_hp` and stunned
`last_attacker`. `prev_hp` froze while the owner
was dead, hidden, or stealthed, and while Pip was
on its 10s ICD, because the tick gate continued
before the update. `last_attacker` never expired.
So a later hp drop with no fresh hit from the
killer (DoT tick, stat recompute, respawn life)
stunned the stale killer. Red pin reproduced it
exact: owner hp dropped 10 with Sol as stale
`last_attacker`, Sol stunned 2.0.

Player side had the mirror hole: Pip guard in
`_on_player_damaged` stunned the hitter even on
the killing blow. Red pin: player dead, attacker
stunned 2.0.

## Landed

- `_pip_guard(body, hit)` in `game/main.gd`,
  called from `_on_body_damaged` on amount > 0:
  live rival owner, not stealthed, not arena
  bystander, attacker valid and not the owner,
  companion kind pet, ICD on the entry clock.
  Stuns that hit's attacker, nobody else.
- Hp polling branch deleted. No `prev_hp` read,
  no stale `last_attacker` stun.
- Player Pip parity: guard only while player
  health > 0 after the hit. Killing blow stuns
  nobody either side.
- Intended guard unchanged: a live Pip owner
  taking a real non-lethal hit still stuns the
  attacker 2s, ICD 10, both sides.

## Proof

- Pin `tests/test_overnight_round121_1219.gd`
  5/5 through truth gate, red-first 3 FAIL:
  stale hp drop stunned Sol 2.0, live hit had no
  immediate guard, player killing blow stunned
  attacker. Manifest row added.
- Neighbor Hyperion flash pin 8/8.
- Suite 561/561 exact, boot clean, controls
  1 green + 6 red.
- INDEX rebuilt, triplicated md5-identical
  (count in parent report).

Phone verdict owed: kill a Pip owner's rival and
keep moving; take a non-lethal hit from a Pip
owner's attacker seat and feel the guard still
land.
