# Gaps round one hundred fourteen

Baseline `9b81786`. Docs and pin only, no gameplay
change, no phone verdict owed.

## Play About copy: no Easter eggs

- Player-facing short and full description checked
  term by term: no cartridges, radio, Victrola,
  companions, eat-anytime, seed codes, or Home PC.
  Hidden systems stay discovery, pinned so a future
  copy edit cannot leak them quietly.
- Listing now says so plainly: the About copy is the
  whole public story, screenshots and feature
  graphic included.

## Requirements, truth from the preset

New Requirements section in `docs/PLAY_LISTING.md`,
read from the Android Release preset, not invented:

- Android 7.0 or newer (API 24 minimum).
- 64-bit ARM only (arm64-v8a; 32-bit excluded).
- Landscape, either way up.
- No internet, no account, vibrate only permission.
- Download size and memory unknown until the first
  signed AAB is built and measured. No quoted number
  before then.

## Bundle decided for v1

- Not sold in v1, never in a release build. The
  $9.99 placeholder stays debug-only behind the
  release gate and grants nothing; it breaks Store
  Charter rules 1, 3, 5, and 9 as written, so that
  exact form will not ship.
- A future bundle is a new charter-compliant design:
  under $8, no power, no sold shards, no sold
  friendship, exact grants before pay, Micheal's
  final call, landed with billing.
- Aligned in STORE_CHARTER, PLAY_STORE, README,
  INDEX_HUMAN, and RUN_ECONOMY. Stale README wording
  ("until Micheal calls hide-for-v1") removed; hide
  is the call, already landed in the release gate.

## Proof

- Pin `tests/test_overnight_round114_1219.gd` 21/21,
  red-first 7 FAIL. Manifest row added.
- Neighbors: round110 listing 22/22, bundle 9/9,
  play release 16/16, release gate privacy 21/21.
