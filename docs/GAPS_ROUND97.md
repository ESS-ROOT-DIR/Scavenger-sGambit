# Round ninety-seven: why only Vulcan jumps right

Baseline `a091867`. Micheal 2026-12-22 06:50 EST:
"explain why Vulcan is the only one with a fucked
up jump, please? now he's jumping to the right"
In game right now. Then: "Vulcan reflect melee
range only", corrected "range, not restricted to
a melee hit", then rival hits only, not wasting
the one minute cooldown on a bat.

## Mechanism, reproduced through real input

Vulcan is the only class with all three at once:

- His weapon is a projectile (firecracker, bomb,
  rocket), so holding Attack snaps character
  facing onto the target every frame, overriding
  the movement facing. The per-frame snap branch
  in main and the snap inside `_player_aim` both
  wrote `facing_yaw`.
- His dash tech is the rocket boost riding the
  heroic leap trajectory, which travels character
  facing locked for the whole arc
  (`_leap_velocity` in player.gd).
- At level 5 his jump button is the big bomb, so
  the rocket boost is the jump he feels.

Probe through the real main scene, stick forward,
camera forward, rival right-front, attack held:
facing snapped to -0.83 rad, regular jump drifted
straight forward (0.0, -2.62), rocket leap drifted
(5.17, -4.73), diagonal right at the target.
Attack released, same setup, leap drifted
(0.0, -7.01) straight forward. Atlas leaps facing
too, but his weapon is melee, so no projectile
snap steals his facing at range; Merlin and
Hyperion blink facing but the travel is instant,
not an arc that reads as a jump.

Rounds eighty-nine to ninety-five each fixed a
real layer of the regular jump; the regular jump
was already clean on this input. The remaining
rightward travel was the rocket reading a facing
the aim snap had stolen.

## Landed

- Aim snap is for the shot, never for travel:
  `_snap_facing` returns while the stick is held
  (move_input length over 0.35), so movement owns
  facing and every facing-travel ability (rocket
  boost, leap, dash, blink) travels where he is
  running. The shot still aims at the target.
  Standing, the snap still faces the target.
- Vulcan Living Fuse reflect: attacker within
  melee range, any hit type, rival hits only,
  never a bat. Melee range is the longest melee
  connect envelope, greatsword reach 3.0 plus
  the 0.6 melee tolerance, narrowed to a melee
  weapon's own reach plus tolerance when the hit
  carries one; vertical tolerance mirrors melee
  at 3.2. A far hit of any type and a close bat
  land normally and never spend the 60s ICD. A
  rival standing close reflects projectile, kit,
  and melee back hits alike. Person gate reads
  rival_name or class_id on the attacker body, so
  Bram still reflects the player's close back hit
  and creatures never spend either side's ICD.
- Round ninety-six pin attacker fixture moved to
  current law (rival body), same count.

## Proof

- Pin `tests/test_overnight_round97_1219.gd` 7/7.
  Jump red-first: facing stolen -0.83, rocket
  drift (5.17, -4.73). Reflect correction
  red-first against the melee-hit-only gate: far
  rival melee reflected, close rival projectile
  landed. After: close bat lands, far rival
  projectile and melee land without spending ICD,
  close rival projectile reflects and stuns.
  Standing snap control green before and after.
  Manifest rows pin + probe
  (`tests/round97_probe.gd`, the level/action
  matrix that isolated it).
- Neighbors green: round ninety-six 13/13, round
  ninety-five 10/10, round seventy-five 10/10,
  aim snap 31/31.
- Suite 561/561 exact, boot clean, truth-gate
  controls 1 green + 6 red. INDEX 1,576 files
  triplicated md5-identical across INDEX.json,
  index.json, docs/INDEX.json.

Phone verdict owed: Vulcan attack held, stick
forward, rocket boost travels forward; standing
attack still faces the target; reflect only when
a rival is within melee range behind Vulcan,
whatever hit type they use, never a bat and
never a far hit.
