# Round one hundred nineteen: base HP four classes

Baseline `f22a136`, parent pushing.
Micheal 2026-12-22: base HP Artemis 90,
Vesta 105, Merlin 80, Hyperion 95, parity.

## Audit

Base HP is level 1 before passives, relics,
Iron Skin, gear affixes, or difficulty scaling.
Player bases were 100 plus a class adjustment
in `_recompute_stats`: Artemis 80 (-20),
Vesta 75 (-25), Merlin 70 (-30), Hyperion 60
(-40). Class select text carried the same
adjustments as cons. Character sheet carried
the same four numbers.

Rival bases in `rival_roster.gd` sat at an
inconsistent offset under the player body:
Mara 70 (ten under), Sable 75 (equal),
Koda 65 (five under), Sol 50 (ten under).

## Landed

- Player base HP exact: Artemis 90 (-10),
  Vesta 105 (+5), Merlin 80 (-20),
  Hyperion 95 (-5), full at start.
- Rival parity keeps the round ninety law,
  ten under the player body before difficulty,
  level, relic, nemesis, and Endless scaling:
  Mara 80, Sable 95, Koda 70, Sol 85.
  Interpretation named: parity is the
  established rival offset, not equal bodies.
- Class text carries the new adjustments;
  Vesta sits above the 100 base now, so HP
  leaves her con line and reads "+5 HP."
- Character sheet Stats lines moved.
- Round ninety pin Merlin control moved
  70 to 80, same count.

Passives, relics, Iron Skin, and gear still
add on top through the shared formula.
Merlin latent bubble stays 20% of max HP,
so it grows with his base.

## Proof

- Pin `tests/test_overnight_round119_1219.gd`
  12/12, red-first with 10 FAIL: four player
  bases, four rival bases, class text, sheet.
  Atlas 140 and Vulcan 120 controls green
  before and after.
- Manifest row added, expected 12.
- Neighbors green: round ninety 7/7,
  rival roster prestige 29/29, rival card 19/19.
- Scaffold stale checks moved to current law,
  same count: Vesta reveal 105, Hyperion
  reveal 95, Vesta dash bubble full 50
  (shield cap 52.5 no longer binds it).
- Suite 561/561 exact, boot clean, controls
  1 green + 6 red. One rival-facing check
  failed once at dot -0.026, green on rerun;
  named flaky, untouched.
- INDEX 1,641 files, triplicated
  md5-identical.

Phone verdict owed: four classes start at
the new HP and Mara, Sable, Koda, Sol feel
right at ten under.
