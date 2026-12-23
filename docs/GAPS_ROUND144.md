# Round one hundred forty-four: Lilith buttons black and red

Micheal 2026-12-22 20:01 EST, screenshot in
hand: "lilith button love. let's make them
black and red styled. new images, eyes on,
brother. one for vanish, probably something
sexy with red mist and then her shadow step,
it's like a good night kiss, but with the
teleport, idk, it's sexy, so images sexy.
also, black square still there."

- The black square was the shadow step art
  itself. jump_phantom.png carried opaque
  black corners and the button draws the
  texture as a rect, so the square rode the
  medallion. Every other button medallion is
  transparent in the corners. Round 123 fixed
  bleed splatter shards; this square was the
  icon file all along.
- New painted medallions, black and red, no
  purple: dash vanish (skill_phantom.png) is
  Lilith in red dress and black cape with bat
  wings dissolving into red mist and bats.
  Jump shadow step (jump_phantom.png) is the
  goodnight kiss: she blows a crimson kiss
  mark into a black-red teleport portal,
  dagger trailing through it.
- Both cut to 512 medallions with transparent
  corners, same filenames and wiring, so dash
  at level 3 and jump at level 5 pick them up
  with no code path change. Generation
  sources kept flat in assets/icons as webp
  plus import sidecars, export-excluded,
  asset manifest rows added and byte counts
  moved.
- Eyes viewed docs/shots/
  round144_lilith_buttons.png (+ .import):
  both medallions on grass green, big and at
  96px phone-button size. No black square,
  no white halo, kiss and mist read small.

Pin tests/test_overnight_round144_1219.gd
7/7, red-first 3 FAIL (vanish purple, shadow
step opaque corners and purple). Manifest
row added. Suite 561/561 exact, boot clean,
controls 1 green + 6 red (first run one
flake, rival facing -0.052, green exact
rerun). INDEX 1,712 files, triplicated
md5-identical. Named neighbor red untouched:
round 63 pin timed out 43/62 with 2 script
errors, unrelated to icon art.

Phone verdict owed: vanish and shadow step
buttons read sexy at his size, black square
gone in a real match.
