# Gaps round thirty-five

Micheal 2026-12-20 04:49 to 04:50 EST. Landed headless,
not pushed by this round.

## Same cap, same hearts

"They all need the same cap I don't even understand what
the hell you just said let alone another player. Have to
have the same cap, the same amount of hearts"

Every rival now has the same friendship cap: 1000, ten
hearts, friendly, neutral, enemy, and nemesis alike.
Card reads plainly: hearts x/10 and number/1000.
Disposition behavior unchanged: enemy flips neutral at
100, nemesis never flips and refuses gifts, displays
0/1000 with ten empty hearts. Betrayal drops disposition
one step only, cap and friendship no longer drop.

Old mechanism owned: caps were 100 enemy, 600 neutral,
1000 friendly, betrayal cut the cap by 200. That was
incomprehensible on the card. Gone.

## Classes popup framed

"When I hit the classes button the pop up is still not
framed correctly the right side of it is halfway off of
my screen."

Round thirty clamp missed this path in practice: center
anchors plus offsets let content minimum size (three
312px cards, long stat labels, fat scrollbar gutter)
force the panel wider than its offsets, growing right
off the phone. Fix: full-rect anchors with centered
margins, clip contents, horizontal scroll disabled,
adaptive grid columns, wrapping card labels, refit on
viewport resize. Rivals panel uses the same fit.
Pinned framed at 1280x720, 2400x1080, 1920x1080,
1600x720. Eyes: docs/shots/round35_classes.png and
docs/shots/round35_rivals.png, personally inspected.

## Earned relics kept, period

"And why are my relics that I earned through acts
disappearing"
"I never made that roll I made the exact opposite rule.
If you earn the relic you keep the fucking relic."

Old mechanism owned plainly: drafted relics were
run-only, never saved. Death or incomplete Act 4
deleted every unretained relic, Act 4 victory retained
exactly one. That rule was ours, not his. Removed.

Now every earned relic records into its class
collection with its affix and saves at earn time.
Death, incomplete Act 4, run end, and new runs delete
nothing. Act 1 still starts clean, earned relics join
at Act 2, five active cap and swap choice stay.
Swapping changes the active five, the swapped-out
relic stays earned in the collection. Act 4 victory
choice is now only the prestige upgrade target, one
upgrade per week unchanged. New Game wipe still clears
everything, by its own confirm text.

Pinned: earn Act 1, die, keep; new run Act 1 clean,
earned joins Act 2; earn Act 3, incomplete, keep.

## Proof

Pin tests/test_overnight_round35_1219.gd red 11 FAIL
first with controls green, green 22/22 after.
Neighbors: rival card, endless gifts, class relics,
relic overhaul, round thirty-four.
Baseline suite before edits showed 2 fails untouched
(rival turns toward facing, auto-farm yields wood);
final suite result recorded in the round report.

## Phone verdicts owed

Rivals cards all ten hearts at phone size, Classes
popup fully framed on his aspect, earned relic still
there after death and into Act 2 of the next run.
