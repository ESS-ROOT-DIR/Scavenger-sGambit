# Gaps Round Forty-Six

Micheal 2026-12-20 08:44 EST: "Neutral Rival, half
as likely to engage Player, full on defense if
player is attacking Neutral."

## Neutral engage

Before: neutrals never hunted the player at all;
foe policy admitted enemy, nemesis, aggressive only.

Now `addons/neutral_engage` decides: enemy and
nemesis always engage, friendly never, neutral on
a per-act roll at 0.5, half the enemy rate. The
roll is stamped once per rival per act, so a
neutral's stance holds for the act instead of
flickering per brain tick. Exactly two neutrals
weekly, so about one of them comes for you in a
given act on average, shaping by his feel.

## Full defense

Any player-side hit attempt on a neutral provokes
it: player, charmed beast, or player summon dealer,
dodged or soaked included, hit_attempted wired at
rival creation plus the damaged hook. Provoked
neutral hunts the player regardless of its roll
for a 10 second linger after the last attempt,
shaping. Its class kit reads aggressive while
engaging or provoked, so neutral Lilith veils and
shadow steps in full defense; friendly kit
unchanged. Neutral still never blocks the center
portal, minimap amber unchanged.

## Proof

Pin tests/test_overnight_round46_1219.gd 13/13,
red first (toolkit missing), seeded sweep measures
neutral at half the enemy engage rate. Neighbors
green: tag team 13/13, weekly friend/neutral 9/9,
rival card 19/19. Stale neighbors named: round28
currency controls superseded by shard/gold halving,
match clock center block enemy/nemesis checks red
outside this round's paths. Suite 561 PASS exact
floor 561 boot clean, controls 1 green + 6 red.
INDEX triplicated md5 identical, 1398 files,
4499 functions. Manifest 648 rows each once.

Phone verdicts owed: neutral engage pace across
acts, provoked defense feel and linger.
