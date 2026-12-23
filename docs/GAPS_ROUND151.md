# Round 151: Artemis Arrows Dive at Bonded Rabbit

Baseline `5380201` (round 150). Micheal 2026-12-23
15:22 EST: "Artemis, on my new save. when I got to
act 2, her arrows made the noise when it rendered,
then just falls straight to the ground , lol"

## Mechanism

The bow was fine. Hunting Bow speed 24, drop 9.8,
Artemis projectile speed scale 1.5, arrow velocity
36 m/s flat in a clean Act 1 and Act 2 probe with
no target near.

Bonded rabbits gather at her feet: attraction pulls
every rabbit inside 25m in and stops it 1.8m from
her. Rabbits were also player foe candidates, so
aim snap scored the rabbit at her feet ahead of
anything downrange and the lead point sat below
the attacker origin. Every arrow dived at the
rabbit: velocity y -4.1 hunting, -4.4 ironwood,
-6.9 repeater, rabbit dead in two shots. Snap lock
is sticky, so turning away still shot the rabbit
behind her. Act 2 is where a new save Artemis
lives on the bow with rabbits already gathered.

## Fix

Bonded rabbits are not Artemis foes. Player foe
candidates exclude rabbits when the class is
archer, so aim snap, autos, and traps spare them.
Mara's rival foe list never carried rabbits, so
this is parity, not a new favor. Other classes
still snap-hunt rabbits.

Artemis arrows also pass through rabbits, the same
pass-through resource nodes get, because a flat
arrow downrange still clipped the rabbit standing
in the line at her feet. Melee swings are
untouched; a manual dagger can still take one.

Bow damage, pen, cooldown, sound, projectile
farming ban, structure blocking, and friendly
snap sparing are unchanged.

## Proof

Red first: pin 3 PASS / 10 FAIL, every arrow
diving, rabbit killed by her own shot Act 1 and
Act 2. After: `tests/test_overnight_round151_1219.gd`
13/13 through the truth gate. Act 1 hunting bow,
Act 2 ironwood after the real act advance, and
repeater all fly flat past a rabbit at her feet,
rabbit unharmed, stale sticky rabbit lock ignored
with the camera turned away, rival downrange
snapped over the rabbit, Mara candidates carry no
rabbit, Atlas candidates still do.

Neighbors: bow damage 8/8, aim snap 31/31.
Stale red named, proven pre-existing by rerunning
with the fix reverted: artemis rabbit stacks
8 FAIL cadence numbers, projectile farm aim swing
4 FAIL stone dagger start, artemis rabbit grasses
3 FAIL. None touched by this round.

Full suite 561 PASS exact, floor 561, boot clean,
truth-gate controls 1 green + 6 red. INDEX
rebuilt, three copies md5-identical.

## Phone verdict owed

Artemis Act 2 with rabbits at her feet: arrows
fly to range, rabbits live, snap takes the rival
downrange. LANDED-HEADLESS until Micheal pulls
and shoots.
