# Gaps round 176: alignment slice sixteen

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline e17b0b9. Slices one to fifteen landed
at debt 11. This slice is duplicate invented
tools armor_toolkit, music_loop,
hero_controller_2d. All three synced
byte-identical from clean b1d69a3, plugin
shells gained where missing, consumer script
uids kept. Mirrors verified identical except
uids. Shipped API, numbers, and feel preserved
through named adapters outside the synced
files; no diverged-approved needed.

Audio is inaudible to Rook: loop points, gaps,
and track selection are proved by timing and
state checks below. The ear verdict is
Micheal's. No licensed or personal tracks
entered through this slice; selection is the
shipped SG_ paths only.

## Synced, shipped law exact

- armor_toolkit: catalog form is table-passing
  instance. Adapter game/armor_adapter.gd owns
  shipped tables and seams: class armor lines,
  recipes, tier order, worn flat values cloth
  2, leather 4, iron 6, mithril 8, base armor
  per class, monk born leather step past line,
  affix roller with plain grey below tier 3,
  blast callable, unknown-class base 1.0, and
  the caller blast resist multiplier. Worn
  replaces base only when higher, passive
  rides both sides, craft spends the exact
  recipe and unaffordable spends nothing.
  Armor law outside the toolkit untouched:
  flat armor with minimum one damage, any
  shield or bubble from any source grants
  flat plus five armor while up, pools never
  stack it, all pinned in the round pin
  against combat health. Catalog junk guards
  land: unknown armor never crafts free, junk
  step, negative or NaN passive, and junk ids
  read inert. Neighbor pins round12, round55,
  and atlas armor repointed to the adapter,
  same assertions, green.
- music_loop: catalog form is an instance kit
  with caller vars at shipped defaults (Music
  bus, music_path and music_looped meta).
  Adapter game/music_adapter.gd holds the one
  live kit so the finished replay connection
  stays bound to a living owner; title, hub,
  matches, and main call sites keep the
  shipped static API exact. Fight track shape
  exact: SG_Acts or SG_Endless loaded at match
  build with looped=false, not started, starts
  at the reveal tick in main, 5 second breath
  between repeats owned by main, death does
  not restart it (music wiring truth pin
  green). Menu tracks loop on the duplicated
  stream itself. Missing track returns false
  and keeps the old stream. Farm music keeps
  its own player in farm.gd, SG_Farm on farm
  load with a 30 second breath, untouched.
  Catalog junk guards land: junk autostart
  never plays, blank bus reads shipped Music
  and creates no blank bus, junk finished
  meta never replays.
- hero_controller_2d: four files plus README
  synced, plugin shell already identical, no
  adapter needed. Arcade gym wiring and
  data/feel_2d.tres tuning exact (run 360,
  jump 140 px, fall cap 900, pixel_units).
  Known route before and after digit exact:
  settle (100, 531.9805), run 60 frames to
  x 436.0 at velocity 360, jump peak
  y 398.0215 with 40 air frames ending
  x 976.0004, back 30 frames to x 898.0004
  facing -1. Catalog junk guards land: room
  skips junk and degenerate rects, camera
  NaN follow never poisons position, motor
  and input junk reads inert or default.

## Proof

- Red first pin 20 PASS, 13 FAIL: settled
  armor, music state, and 2D route green;
  catalog instance forms, junk guards, shells,
  and manifest red.
- After: test_overnight_round176_1219.gd
  33/33 truth gate, manifest row exact 33.
- Neighbors green: round12 armor 16/16,
  round55 18/18, music wiring truth 7/7,
  atlas armor 17/17, arcade pc 58/58.
  Named stale red untouched: diagnostic p2
  index human current rulings, INDEX_HUMAN
  content, no armor, music, or 2D import in
  that check.
- Compliance vs real catalog: identical 33,
  diverged-approved 24, debt 11 to 8,
  game-only-approved 11, unapproved 0,
  missing 44. Ratchet lowered to measured 8.
- Full suite 561 PASS exact, floor 561, boot
  clean, controls 1 green plus 6 red.
- INDEX 1,874 files rebuilt triplicated, three
  copies md5-identical 9b21ba51.

## Phone verdict owed

Armor numbers in a real fight (worn tier,
shield plus five, minimum one), music loops
by ear (menu loop seam, fight track after
countdown, 5 second breath, farm track and
its breath, no restart on death), and 2D
movement feel in the arcade gym. Nothing
closes on tree alone.
