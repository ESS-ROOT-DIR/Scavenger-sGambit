# Round sixty-seven: reel/drag unswitched, fish pull harder

Baseline fdcdcec. Micheal 2026-12-21 08:46 EST:
"reel and drag icons switched, all fish pull harder."
No push, no pipe; parent pipes and reports hash.

## Icons switched

Mechanism: the art files were right all along, reel
art is a spinning reel and drag art is a bobber
dragged sideways, eyes enlarged on both files. The
switch was in when each showed: the button mirrored
the held state, held showed REEL and released showed
DRAG, so it read backwards as an instruction. Now
the button names the next move. Released shows REEL,
hold to reel in. Held shows DRAG, ease off and let
the drag work. SET untouched.

Eyes sequence at 1600x720: round67_released_reel.png
shows the reel medallion on the Action button with
the fish on; round67_held_drag.png shows the bobber
drag medallion while held. Both read clean.

Neighbor pins moved with the law: action label truth
held DRAG / released REEL, fishing epic label machine
string.

## All fish pull harder

Released shore loss per second by rarity, shaping:
1.95 / 3.9 / 5.85, x1.5 over the old 1.3 / 2.6 / 3.9
on the twig rod, single-sourced as PULL_PER_SEC.
Better rods work the drag, pull divides by sqrt(rod
reel speed): net x1.5 twig, x1.29 reed, x1.12
ironwood over old, harder on every rod. Struggle
still multiplies pull 2.3x.

Named trade: flat x1.5 with the old 800ms struggle
made the best fish impossible even on reed, breaking
the rod ladder law (impossible on twig, reed flips
it). Struggle now runs 650ms, which keeps the flip
with the harder pull. Holding still gains shore as
before; the harder pull only bites on release.

## Crafting menus click off close

Micheal 2026-12-21: crafting menus click off
anywhere close. Grill, cauldron, and oven menus
now sit on a dim click-off overlay, same standard
as the mailbox: a click anywhere off the panel
closes menu and overlay together. Close X, toggle,
back, and every other close path clear the overlay
too, no invisible blocker left behind. Bag and shop
unchanged. Eyes: round67_grill_menu.png menu open
over dimmed farm, round67_grill_clickoff.png back
on the pier after the click.

## Proof

Pin tests/test_overnight_round67_1219.gd 20/20, red
first (8 fails icons/pull, then 6 fails click-off).
Neighbors green: fishing sexy 11/11, action label
truth 18/18, fishing epic 29/29, fish tiers 10/10,
plus station neighbors in the handoff report.
Suite and INDEX in the handoff report.
Phone verdicts owed: icon read in the hand, pull
feel per rod, struggle length, click-off feel.
