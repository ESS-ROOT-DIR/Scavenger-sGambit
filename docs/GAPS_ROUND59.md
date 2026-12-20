# Gaps round fifty-nine (2026-12-20)

LANDED-HEADLESS, not pushed. Parent pipes.
Nothing phone-verified yet.

## Micheal ruling landed

- 12:56 Godot Spike: "that was it, perfect!
  same love for baits next?" Seed chip pinned
  perfect, untouched.

## Bait chip, same love as seeds

The bait HUD was still a text button
("Bait: Glow Grub x7") at top left. Now it is
the seed chip treatment exactly, in game/farm.gd:

- Four new painted medallion icons in the seed
  style (ornate gold ring, purple disc):
  bait_worm, bait_bread, bait_glow_grub,
  bait_koi_lure, each eyes-inspected enlarged,
  .import pairs present.
- Chip row center top above the reel bar, pier
  context only (fishing state or standing on
  the pier), hides off the pier.
- Only the selected bait shows: icon 52px +
  amount, no name, gold-trim backing plate,
  lit when stocked, dimmed at zero. Bag still
  picks the bait; display only.
- Raw-PNG fallback via _icon_texture, same
  round58 law, so a stale phone import cannot
  blank the icon.
- Neighbor pin moved with the law: round40
  "bait hud context wired" now reads BaitChip_
  instead of the deleted BaitButton.

## Proof

- Pin tests/test_overnight_round59_1219.gd
  15/15, red first (no bait row). Seed chip
  still perfect pinned as positive control.
- Neighbors green: round58 12/12, round57
  13/13, fishing bait 20/20, fishing selection
  17/17. Stale named pre-existing: round40
  "green center yellow sides" reads the cast
  bar label text deleted in round57; untouched
  area, bait check itself passes.
- Eyes: docs/shots/round59_bait_chip.png chip
  center top; docs/shots/round59_bait_chip_big.png
  enlarged crop, koi lure medallion and x3 on
  the plate. All four icons inspected enlarged
  before wiring.
- Suite 561 PASS exact / floor 561 / boot
  clean, controls 1 green + 6 red.
- INDEX triplicated, manifest rows added.

Phone verdict owed: bait icon visible on the
pier at phone size, selected bait reads without
a name, switching bait in the bag swaps the chip.
