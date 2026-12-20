# Gaps round thirty-three

Baseline pushed 057cb2c, suite 561 exact. LANDED-HEADLESS
until pushed; phone verdict closes the item.

## Micheal exact

"Artemis always retaliates, but only from the front,
can't retaliate back hits." (2026-12-20)

## Landed

- Artemis inherent dagger melee retaliation is front arc
  only, player and rival. Back hits get no counter.
- Front arc defined from facing dot > 0.5, the same front
  gate generic retaliation already used. That is within
  60 degrees of facing. Side hits (dot near 0) sit
  outside the arc and get no counter. Shaping named:
  if Micheal wants the side hemisphere to count, the
  gate becomes dot > 0, one line each side.
- Hit-attempted law otherwise unchanged: a front melee
  attempt counters even at zero damage, bow in hand or
  not, swing clock bypassed as before.
- Atlas back-only retaliation unchanged, pinned as
  control both directions. Wukong any-facing unchanged.
- Round thirty-one pin strikes moved from the side to
  the front under the new law, count unchanged 38.

## Proof

- Baseline untouched first: suite 561 PASS exact, floor
  561, controls 1 green + 6 red, boot clean.
- Pin first: tests/test_overnight_round33_1219.gd red
  5 FAIL (side and back countered both sides), Atlas
  controls green. Green 10/10 after.
- Neighbors green: round31 38/38, Atlas retaliation
  12/12, damage reaction toolkit 28/28, Wukong 24/24.
- Full suite exact, INDEX triplicated identical,
  manifest row added (pin, 10).

## Phone verdict owed

Artemis counter feel from the front, backstabbing her
free, side angle boundary feel.
