# Round one hundred twenty-two: Vesta bubble rides her

Baseline `3e84f65`. Micheal 2026-12-22 15:33 EST:
"vestas ascension bubble doesn't follow her in the air.
plus, we could probably use a sexy actor animation for that!"

## Mechanism

The gold ascension bubble was pinned to the ground as a
landing mark, so she rose out of it. Rival Sable had no
ascension bubble or pose at all. Princess float was static.

## Landed

- Player bubble wraps her at body centre and follows rise,
  hover, and slow fall. Rival bubble is a child of Sable and
  follows her. Cancel or land hides it.
- Princess float animated: arms spread wide and wave out of
  phase, legs scissor pointed, head up with sway tilt, soft
  elbows, rig bob and roll. Idle-breath branch no longer
  stomps the pose flags.
- Bubble material softened after eyes: unshaded gold,
  alpha 0.22. First eyes pass caught a solid olive disc and
  T-pose arms; second pass gold tint reads, arms wave
  between phases, legs scissor.
- Eyes: `docs/shots/round122_vesta_float.png`.
- Pin `tests/test_overnight_round122_1219.gd` 9/9,
  red-first 7 FAIL. Neighbors round 87 7/7, round 113 9/9,
  `test_vesta_luigi_float` 10/10.

## Phone verdict owed

Bubble rides her in a real ascension; float sway feel.
