# Round eighty-three: grasses are herbs

Micheal 2026-12-21 13:57 EST: "did we remove grasses
for herbs? that's fine, but we need to ensure grasses
in recipes change to herbs or something."

Audit: the resource id was already "herb" in every
recipe, node, stock, and save seam. No recipe consumed
a separate grasses item. Only display text still said
grasses, including "1 grasses" in recipe popups.

Renamed every player-facing grasses/Grasses to
herb/herbs, count-aware where a number rides along:
recipe ingredient labels (foods, farm recipes), match
bag name, farm bag line, mini quest title, supply
cache and bundle text, Artemis/Merlin/Vesta class
descriptions, current docs. Ground texture, grass
tufts, and thatch naming left alone: scenery, not
the resource. Historical round docs left as history.

Pin: tests/test_overnight_round83_1219.gd, 8 checks.
Red first: 6 FAIL (recipe/bag/quest text said
grasses); elixir-no-herb and herb-spend controls
green. After: 8/8 PASS.

Phone verdict owed: herbs naming in recipes, bag,
quest, class text.
