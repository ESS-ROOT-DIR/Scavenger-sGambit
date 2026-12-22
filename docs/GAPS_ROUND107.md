# Round one hundred seven: premium decorations sexy + touch place

Baseline 05ce7b5. Micheal 2026-12-22 bought the first
four premium decorations: art super super sexy with big
eyes on, and touch the items in game to turn them and
drop them where he wants.

## What was wrong

Owned decorations were one plain glowing cylinder each
at a fixed spot. No art, no moving, no turning.

## Landed

- New modular `addons/premium_decorations/` (+ README,
  one preload line in farm): detailed layered props for
  all six catalog decorations, gold trim, sparkles.
  - Stone Lantern: tiered stone base, moss, lattice
    firebox, amber heart, real flickering OmniLight,
    sweeping roof, gold finial.
  - Flower Arch: twisted vine posts, blossom clusters,
    leaves, hanging purple/blue/pink gems.
  - Koi Statue: stone basin, blue water, ripple rings,
    leaping orange koi with cream patches, eye, whiskers,
    fins, lily pads, lotus, reeds.
  - Crystal Garden: rock bed, gold veins, eight glowing
    purple/violet/cyan shards, purple light, floating gem.
  - Golden Scarecrow and Vine Gem Gate got the same love
    so the next purchases are not cylinders either.
  - `animate()` breathes lights, sparkles, bobbing gems,
    swaying blossoms/leaves from farm `_process`.
- Touch placing, in game on the farm:
  - Tap a decoration (fat 120px pick radius, nearest
    wins): gold selection ring pulses under it, place
    bar pops bottom center with its name.
  - Drag: it lifts a touch and follows your finger on
    the ground, terrain height respected, clamped to
    the farm rim; dropped in the pond it floats.
  - Release drops it and persists at once.
  - Turn ⟲ / Turn ⟳ buttons rotate 15 degrees a tap,
    persisted; Q/E turn and Esc finishes on keyboard.
  - Done clears ring and bar. Player movement freezes
    while dragging so the stick cannot walk him off.
  - Touch layer: new `world_pick` hook; a claimed finger
    is a world finger, never look-drag/stick/buttons.
    Panels and the PC still block picking.
- Persistence: `premium_decor_placements` in meta
  (catalog-cleaned: known ids, finite, rim-clamped, yaw
  wrapped), defaults are the old fixed spots, survives
  New Game wipe with the decorations themselves.
- Shop buy line now says touch it to move and turn it.

## Proof

- Pin `tests/test_overnight_round107_1219.gd` 13/13,
  red-first (clean_placements did not exist). Covers
  placement clean/clamp, defaults, save/load roundtrip,
  wipe survival, detailed mesh counts, lantern light,
  tap pick, drag move, drop persist, rotate bar +
  rotate persist, Done, world finger never look-drags.
- Neighbors: round68 23/23, round104 11/11,
  touch_layout 49/49. Named stale red untouched:
  farm_touch_targets manifest expects 13, test body
  carries 11 checks, all 11 pass.
- Eyes: `docs/shots/round107_decorations.png` (+import),
  enlarged crop viewed twice; first pass caught gold
  rings standing vertical (torus default is flat),
  fixed in addon and selection ring, re-shot. Lantern,
  arch, koi, crystal read sexy; scarecrow and gate
  behind them.
- Suite 561/561 exact, boot clean, truth-gate controls
  1 green + 6 red. INDEX 1,607 files, triplicated
  md5-identical.

Phone verdicts owed: tap/drag/turn feel on his four,
place bar reach, lantern/crystal glow at dusk/night,
arch and koi read at farm camera distance.
