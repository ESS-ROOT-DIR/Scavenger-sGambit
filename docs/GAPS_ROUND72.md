# Round seventy-two

Baseline round seventy-one (pushing). Micheal
2026-12-21 10:31 EST: "Vulcan firecracker 5 sec CD
between swings and bomb attack 3 seconds".
No push, no pipe; parent pipes and reports hash.

## Vulcan swing cooldowns

Weapon resources carry the swing clock
(`_swing_cooldown` seam one, Attacker wait seam
two, both read `weapon.cooldown`):

- Firecracker `data/weapons/firecracker.tres`:
  cooldown 0.6 to **5.0s** between swings.
- Iron Bomb `data/weapons/bomb.tres`: 0.6 to
  **3.0s** attack cooldown.
- Mithril Rocket `data/weapons/cluster_bomb.tres`:
  0.6 to **3.0s** attack cooldown.

Rival cadence law rides on top unchanged: rival
Vulcan swings firecracker every 6.25s, bombs every
3.75s (base attack speed -20%). Swift +10% attack
speed still divides player cadence. Auto-Cracker
L10 passive (firecracker at every enemy every 3s)
is a separate passive clock, untouched. Bomb fuse
3s and proximity trigger from rounds 66/70
untouched; this round is swing cadence only.

Character sheet cooldown figures updated to match
(sheet damage figures predate later rounds, left
as found).

## Proof

Pin `tests/test_overnight_round72_1219.gd` 6/6
red-first (five cooldown checks failed at 0.6/0.75,
sword positive control green), manifest row added.
Neighbors round70 24/24, round66 21/21. Suite
561/561 exact, boot clean, truth-gate controls
1 green + 6 red. INDEX rebuilt triplicated
md5-identical (see handoff).

Phone verdict owed: Vulcan swing pace feel,
firecracker 5s and bomb 3s in real matches.
