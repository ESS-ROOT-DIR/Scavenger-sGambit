# Gaps round one hundred sixteen

Baseline `9b81786` plus rounds 114 and 115 already
in the VM tree. Micheal asked for the pest display
without the plot-number box beside it: just the pest.

## Landed: pest only

- The floating farm pest marker now displays only
  the pest kind image: aphids, blight, or moles.
  Unknown kinds keep the fallback pest image.
- The plot number is gone from the marker. The
  marker still sits over the exact pested plot, so
  the plot itself carries the location.
- Nothing else moved: same height over the crop,
  billboard, no-depth display, bob, and pulse
  animation Micheal liked.
- Clearing the pest still removes the marker.

## Proof

- Pin `tests/test_overnight_round116_1219.gd`
  7/7, red-first 5 FAIL: all three pest kinds plus
  the fallback, no digits in any marker, exact-plot
  anchor, and clear removal.
- Neighbors: weather visual truth 51/51, including
  pest marker height, no-depth, and bob/pulse;
  farm pests 11/11.
- Eyes: `docs/shots/round116_pest_markers.png`
  (+ `.import`), viewed enlarged: aphid, blight,
  and mole markers over full plots, pest only, no
  number or box beside any of them.
- Suite 561/561 exact, boot clean, truth-gate
  controls 1 green + 6 red. INDEX 1,636 files,
  three copies md5-identical.

Phone verdict owed: pest markers read clean at farm
camera distance with no number beside them.
