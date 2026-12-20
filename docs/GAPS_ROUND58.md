# Gaps round fifty-eight (2026-12-20)

LANDED-HEADLESS, not pushed. Parent pipes.
Nothing phone-verified yet.

## Micheal ruling landed

- 12:04 "counts good, can't see any seed type
  icon, though."

## Seed icon invisible in the plots

Count showed, icon did not read. Two mechanisms
stacked:

1. The chip was a bare 40px dark medallion at
   offset_top 2, no backing plate, against a
   bright sky at the very top edge. Headless it
   rendered (round57 shot, tiny dark disc beside
   x12); on the phone it read as nothing.
2. The icon loaded by string path only. A stale
   or missing import cache on the phone makes
   load() of a fresh PNG return null, and the
   chip renders count-only, exactly the report.

Fix in game/farm.gd:

- Chip is a gold-trim backing plate
  (PanelContainer), icon 52px, amount font 28,
  row offset_top 8 clear of the edge, still
  center top above the water can, fence only,
  in-hand seed only.
- Water bar and hoe bar stepped down (76 and
  110) so the taller chip sits above them
  without overlap.
- _icon_texture() fallback: imported texture
  first, raw PNG bytes via Image.load_from_file
  when load() returns null, so a stale phone
  import cannot blank the icon. Wired for seed
  chips and every _hud_icon (water can, hoe,
  rod). Exported builds load the import and
  never touch the fallback.

## Proof

- Pin tests/test_overnight_round58_1219.gd
  12/12, red first 4 FAIL (icon 40px, no backing
  plate, chip at y=2, no fallback loader).
  Count x12 pinned as positive control.
- Neighbors green: round57 13/13, round55
  18/18, round50 14/14.
- Eyes: docs/shots/round58_seed_chip.png in the
  fence, chip reads above the water can;
  docs/shots/round58_seed_chip_big.png enlarged
  crop, herb medallion and x12 on the plate.
- Suite and INDEX in parent report.

Phone verdict owed: seed icon visible in the
plots at phone size, water and hoe bars clear
below it.
