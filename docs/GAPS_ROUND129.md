# Round 129: Dev News and build number

Micheal 2026-12-22 16:43 EST: Dev News button next
to the dedication (Credits) button, short game
description plus a home for updates, and build
number in smaller white text bottom right.

- Footer is Privacy Policy / Terms of Use / Credits /
  Dev News. Dev News opens the same framed overlay
  as Credits, taller panel, scrolls as updates grow.
- Copy lives in the modular `addons/dev_news/`
  toolkit, one preload line. Short description from
  the listing line, then Updates with the current
  build first. Future updates go at the top of the
  Updates list there. No discovery-layer secrets.
- Build number bottom right inside the frame, white,
  15px against the footer's 17, mouse-ignore. One
  source: `application/config/version`, currently
  Build 0.1.0. Bump the project version and both the
  corner label and the Dev News build line follow.

Pin tests/test_overnight_round129_1219.gd 9/9,
red-first 8 FAIL. Eyes docs/shots/round129_title.png
and round129_dev_news.png: first pass build number
sat on the border vine and the last update line
clipped; label lifted inside the frame and copy
tightened, second pass reads clean.

Phone verdict owed: Dev News tap and panel read,
build number clear of the border on his aspect.
