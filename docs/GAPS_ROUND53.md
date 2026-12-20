# Gaps round fifty-three

Micheal 2026-12-20 10:21 EST: border for the
choose difficulty and match page, border for
soul shard shop page, then archetype pick stage.
Same things, view before and after, eyes on.

All three pages live in game/matches.gd, so one
MatchesBorder (title_border toolkit, vine gem)
melds over the art on every page, layout inset
48 inside the 28 frame. One page at a time:

- Match page. Before eyes
  docs/shots/round53_menu_before.png: difficulty
  stack flush top right, Back flush corner, Acts
  and Endless same length, selected Normal gold
  fill. After docs/shots/round53_menu.png:
  border reads, Acts 340 popped purple/gold
  default, Endless 300, heights both 56, Shard
  Shop 460 centered, difficulty 300x52 all same
  height inset top right, selected tier popped
  last-choice style, Back 170x48 inset corner.
- Soul shard shop. Before
  docs/shots/round53_shop_before.png: head and
  Back sprawled full list width over the logo.
  After docs/shots/round53_shop.png: head 460
  popped centered, scroll 700 inside border,
  class rows 600x48 same height, unlock rows
  600x72, Back 260x48 centered. Locks and green
  ready-light unchanged (round 48 law).
- Archetype pick. Before
  docs/shots/round53_classes_before.png: seed
  stack flush right and bottom, shard tally flush
  top right, no last-choice mark. After
  docs/shots/round53_classes.png: nine cells
  320x56 same size inside border, last class
  (Atlas) popped, seed/paste/back stack inset
  48, tally inset top right.

Button lengths flex, heights same per type,
default/last choice popped Continue style
(purple depth, bright gold edge, shadow) via
one _pop helper in matches.gd.

Proof:

- Pin tests/test_overnight_round53_1219.gd
  30/30, red first (20 FAIL, controls green).
  Border present and layout inside frame at
  1280x720 and 2400x1080 on all three pages.
- Neighbors green: matches layout 24/24,
  difficulty buttons visible 8/8, round32
  13/13, round48 14/14. Neighbor pins moved
  with the border inset law, named:
  test_matches_layout stack/back offsets,
  round30 seed/back corner bounds.
- Stale neighbor named: round30 remaining
  4 FAIL pre-existing superseded (Zephyr stun
  removed round 34, relics always round 37,
  floor clamp rounds 42/47; named in round42
  doc).
- Suite 561 PASS exact / floor 561 / boot
  clean, controls 1 green + 6 red.
- INDEX triplicated md5-identical
  dd14d07ae659c1cfa96191844731afe8, 1422 files,
  4550 functions. Manifest rows added, uid and
  import pairs present.

Phone verdicts owed: border meld on the three
pages at phone size, Acts/selected/last-class
pop, difficulty and seed stack reach inset.
