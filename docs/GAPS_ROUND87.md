# Round eighty-seven: deer/boar, brains, rival damage

Micheal 2026-12-21 15:26 EST: still no deer or
boar seen, are they invisible; tune all rivals,
brains own synergies and combos (Vulcan dropping
a bomb when attacked and blasting off, Vesta
attacking from the sky), then team synergies;
rivals attack each other but do little damage.
15:29 EST: Endless design, doc only, no build
(docs/ENDLESS_DESIGN.md). Baseline 0540357.
Landed headless in VM; parent pipes, reports hash.

## Deer/boar: not invisible, unrecognizable

Probe: counts right (Act 4 fawn 3, boar 4, spring
so fawns not stags), visible, meshed, above
terrain. Mechanism stack: fawn wore the rabbit
body, boar/stag wore the beast body with no tusks
or antlers and near-identical colour; spawn mean
46m from player against a 44m render cull; deer
had no minimap dot, boar shared beast orange;
Act 3 dusk, Act 4 eclipse fog. He has seen boars
and read them as beasts.

Fix: own bodies (stag antlers, fawn spots/long
neck/splayed ears, boar tusks/snout/ridge,
charcoal-blue against beast brown), anchored deer
pair and boar pair 16-26m from player spawn
(boar 25m+ outside spawn aggro), deer sky dot,
boar magenta dot, 72m cull parity, reveal sets
creature visible = alive. Eyes enlarged:
docs/shots/round87_animals_crop.png. Boar body is
dark; ridge/snout/tusk/dot carry it, his call if
lighter. Pin animals 12/12 red-first.

## Rival vs rival damage: delivery veto

Targeting intended rival fights; every non-friend
rival shared team "rival" and Attacker/Projectile
skip same-team bodies, so weapon damage was
exactly 0. Only kit trickle landed, heal outpaced
it. Probe: sword rival-to-rival 0.0 HP in 5s,
control 201.8.

Fix: unique team per non-friend rival
("rival:<name>"), friend stays "player". Kit,
slam, zones, cracker, big bomb, companion hits
carry the body's actual team, so bleed/hostile
read true. Cleave/splash are disposition-blind
now (a neutral cleave can clip the teammate it
would not target); targeting still respects
rival_foe. Disposition-exact cleave is the bigger
fix if he wants it. Stats law innocent, untouched:
cards still record player-rival only.

## Brains: combos

Structural blocker: one shared kit_cd locked dash
tech and jump tech against each other 3-45s, so
sequences were impossible, not just unplanned.
Now split kit_dash_cd / kit_jump_cd like the
player, slot fallback when the preferred slot is
down, combo_next/combo_at/combo_until seam in
fire(): armed step fires in its window.

Own combos: big_bomb -> rocket blast-off (up and
away, was straight up), leap -> bash, trap ->
scatter, frost -> blink, kick <-> fof, flash ->
blink_out, hearth -> ascension.

Vulcan reactive: damaged up close arms big_bomb
(L5+) or rocket (L3+) in _on_body_damaged; bomb
then arms the blast-off. Exactly his example.

Vesta sky: ascension was player-only. Rival plan
L5 ascension cd30, hover invulnerable 5s at roost
height, tick_sky beams nearest foe 12/s and mends
hurt ally 5%/s below, slow fall after. Shaping
numbers, his feel call. Player air-attack-heals
is still comment-only player-side, named.

Team synergies arm the same seam: shield_leap
landing -> bash, cover_trap root -> scatter.

Named gaps: Zephyr skyhook/double-jump and
Wukong uppercut still player-only; Lilith no
forced follow-up stab; Atlas kit/synergy leap
share synergy_leap meta (distinguished by
kit_leap_slam).

## Endless

Design doc only, docs/ENDLESS_DESIGN.md: single
act, all animals/rivals, center relic, shrine
heal, shard shop only Endless, three turrets
center safe zone, rivals kill turrets not player,
leave/death/keep and eleventh-day drops open
calls. No build.

## Proof

Pins: round87 7/7 (unique teams, rival weapon
hits rival, friendly spares friendly, bomb arms
rocket, blast-off velocity, Vesta ascends, sky
beam/mend), animals 12/12. Neighbors: rival class
dispatch, tag team, team synergy toolkit, rival
tick toolkit (pin moved to split-clock law) green.
Suite 561/561 exact, boot clean, controls 1 green
+ 6 red. INDEX 1,547 files triplicated.

Phone verdicts owed: deer/boar seen and read in
Acts 3/4, rival fights actually killing each
other, Vulcan bomb-blast when jumped, Vesta in
the sky, combo feel per class.
