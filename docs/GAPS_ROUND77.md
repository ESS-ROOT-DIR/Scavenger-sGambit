# Gaps round seventy-seven (2026-12-21)

Baseline a482724. No push from this round; parent
pipes and reports hash.

## Spawn drop height (Micheal 11:52 EST)

"all Rivals drop from same height when spawning?
that might be the stuck in map issue"

Audit answer: death respawn yes, every rival dropped
exactly 3.1 m over terrain centre height. Act spawn
no: placement respawn set the same drop, then reveal
cancelled it, flush-placing every rival at ground
+ 0.2 with brain live and respawn_settling still set.
Flush placement is the buried-body shape the drop was
built to avoid.

Fix: reveal keeps the drop, brain and marker wait
for landing exactly like a death respawn. Then
higher, same height all rivals: SPAWN_DROP_HEIGHT
6.0 in game/rival.gd is the single seam, respawn
adds it, reveal reads it, dy 6.1 every rival every
act and every death respawn.

Heads and feet hitbox audit: capsule radius 0.35,
height 1.7, centre +0.85, so feet hitbox bottom sits
exactly at the origin and head top at 1.7, player
parity. Collision mask is terrain layer only, bodies
never collide with each other, so nobody stands on a
head; player separation is horizontal, dy under 1.2,
no head standing by design. Rival-rival has no
separation and bodies pass through each other, named.

## Climbers stuck scaling building

Only Zephyr full climber, Lilith half: climb rules
phantom 2.4 to 1.8, exactly half Zephyr 3.6, player
and rival. Rival climb speed never read the rules at
all, feel default 3.0 made Vex and Nyx equal; rival
setup now reads climb_speed from the rules.

Reproduced halfway stuck: synthetic 6 m wall with
roof lip, climber max height 3.43 then eject loop.
Mechanisms: the roof-lip eject ray reached 3.3 m
over the feet, and the brain auto-climb gate was
dead, its body-name check ("hero", a gym name) never
matched a Scavenger rival, so Vex and Nyx auto-grabbed
any wall lipped or tall and looped grab-climb-eject.

Fix: eject ray is head clearance only, lip at head
height mantles up and over instead of ejecting, brain
bodies keep a long regrab after a failed mantle so
the stuck check can sidestep, and the auto-climb gate
applies to brain bodies: plain wall top 0.9 to 4 m
ok, lipped wall refused, tall wall refused, brain
routes around.

## Proof

Pin tests/test_overnight_round77_1219.gd 11/11:
half climb speed, rival speeds read rules, feet
hitbox, no head standing mask, brain gate plain ok
lipped and tall refused, reveal drop same height,
brain waits settling, rivals land and wake, drop
raised. Probes round77_spawn/climb/wall listed in
manifest. Neighbors climb rules 8/8 (phantom speed
expectation moved 2.4 to 1.8 with the law), climber
fall brain 1/1, spawn spaces 12/12, round69 11/11.

Phone verdict owed: rival drop-in at act start and
respawn, Vex and Nyx around lipped buildings, Lilith
climb pace at half Zephyr.
