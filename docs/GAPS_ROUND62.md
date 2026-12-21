# Gaps round sixty-two (2026-12-21)

Baseline pushed `daab657`, suite 561. Micheal 05:33 EST:
"I don't know why we have a hitbox on the side of the plots
to begin with we didn't before and it was beautiful. And
now my guy is walking around all funky"
Micheal 05:37 EST: "test emails worked, mailbox looks
good, need a delete button for individual mail and a
delete all read button. remove close button. click off
anywhere to close is the standard."

## Plot hitbox gone, beautiful restored

- Mechanism: SG3-10 audit fix added a `BedCollision`
  static box to every plot bed so feet would not bury in
  soil; step-up then lifted the body 0.40m onto the bed
  and edges stuck/tilted him (round sixty-one capped the
  tilt, the hitbox stayed). Micheal rejects the hitbox
  itself: beds were mesh only before and it was beautiful.
- `game/plot_stage_visuals.gd`: bed collision deleted.
  Beds mesh only, walk straight through/over a plot at
  ground height, no lift, no stuck edge.
- `game/farm.gd`: farm floor-angle override (60 degrees,
  "plot sides stay walls") removed with its reason gone;
  player default walks the farm.
- Neighbor pin round thirteen moved with the law: bed
  carries no collision, walk through no lift. 15/15.

## Walking funky: slope plant deadband

- Mechanism: slope plant (round fifty-six, Act 3/4
  bouncing) tilted the visual on any slope over ~2.5
  degrees, so gentle farm ground leaned him constantly
  as the floor normal wandered.
- `addons/slope_plant/slope_plant.gd`: under 20 degrees
  is walking, not planting, plain upright. Past the
  deadband tilt ramps in (fraction 0.75 of slope past
  20), cap ~24 degrees unchanged, lift ramps with tilt
  so onset never pops. Steep Act faces plant as before;
  round fifty-six pin 18/18, round sixty-one 37/37.

## Mailbox delete, no close button

- `game/meta.gd`: `delete_mail(entry)` exact identity,
  identical mails never eat each other;
  `delete_read_mail()` removes read mail, keeps unread
  and keeps unclaimed grants (opening one marks it read;
  delete-all must never quietly burn unclaimed shards).
  Individual delete of an unclaimed grant stays his
  explicit tap.
- `game/farm.gd`: fat Delete button per mail row,
  Delete all read under the header (grey ready-light
  when nothing read), both close buttons gone (header
  cross and bottom Close), click-off overlay closes the
  panel, cleared when bag/shop opens. Grey popup claim
  flow unchanged.

## Proof

- Pin `tests/test_overnight_round62_1219.gd` 19/19, red
  first (6 FAIL plots/tilt, then mailbox script error
  on missing delete), controls green throughout.
- Neighbors: round61 37/37, round13 15/15, round56
  18/18, plot stage visuals 28/28, farm visuals 35/35.
- Suite 561 PASS exact / floor 561 / boot clean,
  truth-gate 1 green + 6 red.
- Eyes: `docs/shots/round62_farm_plots.png` standing in
  a watered bed upright at ground height;
  `docs/shots/round62_mailbox.png` Delete per row,
  Delete all read grey (all unread), no close button.

Phone verdicts owed: plots walk-through beautiful again,
farm walking straight, mailbox delete/delete-all-read,
click-off close.
