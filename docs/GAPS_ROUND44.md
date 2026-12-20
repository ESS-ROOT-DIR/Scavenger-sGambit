# Gaps round forty-four

Micheal 2026-12-20 08:07 EST: "neutral Rivals
shouldn't be read on minimap and when friends hit
friends should be green on minimap." Correction
same minute: "No neutrals should not be red."

## Minimap disposition dots

- Was: every rival red, disposition unread.
- Now: friendly/teammate green, neutral amber
  (never red), enemy/nemesis/aggressive/unknown
  red, nemesis ally green. Pure
  `rival_dot_color` in game/minimap.gd, live
  `dot_color_for` reads saved disposition.
- Eyes: docs/shots/round44_minimap_crop.png,
  amber up-right, green up-left, red down-right,
  gold portal, teal landmarks.

## Oven/grill recipe balance (08:10 EST)

"Let's try to balance the recipes between the oven
and the grill." Cauldron untouched.

Before: grill 1 row (grilled fish meal), oven 10
(bread bait, Basic/Rare/Legendary, Golden Loaf,
Herb Meal, Fishing Meal, Storm Tea, Ember Stew,
Shadow Broth), cauldron 4.

After, 6 and 6, shaping named:

| Grill | Oven |
|---|---|
| Grilled fish meal (1 fish) | Bread bait x3 (1 gold wheat) |
| Basic Meal (1 fish) | Legendary Banquet (3 fish 5 herb 10 ember) |
| Rare Feast (2 fish 2 herb) | Golden Loaf (2 gold wheat) |
| Fishing Meal (fish berry mint ember) | Herb Meal (2 herb 1 wheat) |
| Ember Stew (2 pepper 1 wheat) | Storm Tea (2 mint 1 herb) |
| Pepper Skewer NEW (1 pepper 1 herb, +10% dmg +6% haste, crit) | Shadow Broth (2 cap 1 mint) |

Station is explicit per recipe (`station_of`),
kind fallback keeps elixirs in the cauldron.
Farm panels filter by station; grill panel gained
the recipe section.

## Chub, not minnow (08:12 EST)

"I'm not supposed to be catching minnows, if that
type is still in the table, the name is Chub (like
a river chub)." Id and title renamed everywhere:
fish table, bag, log, cooking, market, trophies,
tiers, tests, docs. Pre-rename saves fold legacy
"minnow" stock and log counts into chub.

## Fishing action icons (08:12 EST)

Eyes on the shipped files, Micheal was right:
SET was hands over a basket/net trap with a tiny
hook, REEL a jumping fish, DRAG a hand dragging a
crate. Old set/reel/drag assets are missing,
searched Hero mirror and icon staging, plainly
gone. Recreated painted in the same medallion
style, eyes inspected enlarged
(docs/shots/round44_fishing_icons.png):

- SET: silver hook with red feather lure yanked
  up out of splash, taut line. No hands, no net.
- REEL: spinning reel close-up, crank handle,
  line arcs off the spool. No fish.
- DRAG: red/white bobber dragged sideways,
  wake and ripples, taut line. No crate.

## Perfect catch ember (08:15 EST)

"finally caught a fish on perfect and no ember."
Hunt: quality carry cast to catch is sound in
current tree. Pin drives the full path twice,
pond adapter and live farm: perfect cast, bite,
set hook, reel, caught chub, perfect_ember 1,
meta embers 7 to 8, ding armed. Likely mechanism
on phone: perfect ember landed round forty-one,
so a round-forty build pays nothing. Phone
verdict owed on the new pull: perfect catch,
ding, ember count up one.

## Proof

- Pin tests/test_overnight_round44_1219.gd 36/36,
  red first (minimap color fn missing, station_of
  missing).
- Neighbors green: minimap round 13/13, cooking
  stations 21/21, fish log 29/29, round40 44/44,
  round43 13/13. Farm rulings pin moved with law
  (craft mode deleted round forty-one; recipes
  list at stations, synergy tag text), 18/18.
- Suite 561 PASS exact, floor 561, boot clean,
  controls 1 green + 6 red. First run one bow-aim
  flake (560), rerun green; named, not hidden.
- INDEX triplicated md5
  babed0b1dcadb77583eab71c1207e8dc, 1391 files,
  4487 functions. Manifest 645 test files each
  exactly once. Import/uid pairs present.
- Phone verdicts owed: minimap colors at size,
  grill/oven panels, Pepper Skewer feel, Chub
  name in bag/log, new SET/REEL/DRAG icons,
  perfect catch ember plus ding.
