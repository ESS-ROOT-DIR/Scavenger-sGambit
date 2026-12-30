# Gaps round 169: alignment slice nine

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline bcb2cf8. Slices one to eight landed at
debt 26.

## Synced byte-identical

heightmap shared .gd and README copied from the
clean catalog (GodotSpike b1d69a3, threedassests
769568c, mirrors verified identical except .uid;
consumer .uid kept). No plugin shell either side.
Diffs audited firsthand with call sites; junk
guards and perf land, shipped terrain stays:

- Pad spatial buckets, lattice memo cache, async
  sample seam (begin_sample_async, sample_grid,
  sample_ready, wait_sample), junk path width
  reads the 1.8 m default, clear_paths. Same seed
  heights exact: seed 169 forest with pads and
  path sums 217.457442139124 before and after,
  walkable true both runs, all four biomes
  deterministic and walkable, pad centers flat.
  Pad timing preserved: pads and paths still land
  before build_begin, chunked build_body null
  while stepping and lands on the finishing step.
- FLAG, not quiet: the catalog carries no
  height_at_fast. The round 148 baked grid moved
  game-side to game/height_fast.gd, same 121x121
  grid, same key and pad invalidation, five
  main.gd call sites repointed, round 148 and 158
  pins updated to the new seam with the same
  assertions. No terrain change.

quest shared interactable.gd and interaction.gd
were already byte-identical; README synced
byte-identical, plugin shell already identical.

## Catalog-only and tweaked decisions, explicit

- quest dialogue.gd, dialogue_box.gd, quest.gd,
  quest_log.gd omitted with exact manifest
  diverged-approved reason: the game has no
  dialogue or quest-log surface, Quests stays
  prestige locked, mini_quests owns shipped quest
  rows, farm interactables are the shipped
  surface. No dead UI for count.
- character_creator stays diverged-approved with
  exact reason. It is tweaked for the game and
  the catalog generic would regress ruled law
  with no config to restore it: Vesta white,
  green and gold and Lilith red and black Dracula
  cape plus curved horns (Micheal 2026-12-21),
  leg slider separate from limb, accessory colour
  row, 44px swatches, skirt secondary band and
  hem trim, phantom preview fix, readable
  duplicate part names, SaveClean normalize and
  AtomicJson save. Catalog hex junk guard ported
  in: junk outfit or accessory hex refused and
  changes nothing, valid hex normalized and the
  whole outfit takes it. README synced.

## Eyes

docs/shots/round169_terrain_before.png and
round169_terrain_after.png are md5-identical
(aace6013), same seed, pads, and path.
round169_creator_land and round169_creator_port
before/after at 2400x1080 and 1080x2400, enlarged
reads: panel rect (1140, 30) size (440, 660)
landscape and (820, 1092) size (440, 660)
portrait printed identical before and after,
sliders including Leg, starting looks, and
Confirm unchanged. Only turntable facing differs
between runs. No visual or panel drift flagged.

## Manifest and ratchet truth

Manifest: heightmap identical, quest and
character_creator diverged-approved with exact
reasons, vendored_from b1d69a3 where synced;
audited round169. Checker against the real
catalog measures identical 21, diverged-approved
21, diverged-debt 23, game-only-approved 11,
unapproved 0, missing 44. Ratchet lowered 26 to
the measured 23 in tests/compliance_debt.txt,
may only fall.

## Proof

Red first: pin 16 PASS / 14 FAIL before the sync
(settled heights, walkable, ruled presets, leg
data, omissions absent green; README, junk path
width, clear_paths, async seam, height_fast
helper, hex guard, manifest, ratchet red).
After: tests/test_overnight_round169_1219.gd
32/32 truth gate, manifest row exact 32 plus shot
row, .uid pairs present, shot .import pairs
present.

Neighbors green: interaction 13/13, creator
presets 10/10, round158 26/26, biome identity
61/61. Named stale red in untouched path: mini
quests panel claim 12 PASS / 1 FAIL with a null
pressed script error, no quest, heightmap, or
creator import in that pin or mini_quests.gd.

Full suite 561 PASS exact / floor 561 / boot
clean, truth-gate controls 1 green + 6 red.
INDEX 1,827 files, three copies md5-identical.

Phone verdict owed: first match and farm terrain
feel and act transition timing, creator panel in
hand both orientations, farm interactables
(mailbox, plots, pond) still prompt and use.
Nothing closes on tree alone.
