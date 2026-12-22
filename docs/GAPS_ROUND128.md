# Round 128: relic anim patch

Claude patch `relic-anim-patch.patch` from RookStash, based
on b0d8aa8, applied over round 127 tree. The
vengeful_spirits.tres deletion was already true in this
tree, so that hunk was skipped; the rest applied clean.

- Gravity Vortex foes tween to center over 0.35s, both sides.
- Static Core chain bounces draw a beam via arc hook,
  reusing _beam_cylinder, both sides.
- Crit Explosion draws a ring, both sides.
- Auto Mend heal/shield draws green burst, both sides.
- docs/RELICS.md levels 3 and 5 add abilities, 2 and 4 amplify.

Pin tests/test_overnight_round128_1219.gd 10/10.
Phone verdict owed: vortex slide feel, chain beam read,
crit ring, mend burst in a real match.

Suite caught parse error: pull_tween := cannot infer
from untyped foe; typed Tween both sides. Suite then
561 PASS exact, boot clean, controls 1 green + 6 red.
